import Cocoa
import Defaults
import os
import Security

/// What iCloud holds for palettes: every saved palette with when it last changed, and the
/// palettes deleted and when. Colour history (the palette with no name) stays on each Mac.
///
/// The palettes are encoded as they are, so the sync follows any change to `Palette`.
struct PaletteSyncState: Codable {
    struct Entry: Codable {
        var palette: Palette
        /// When this palette last changed, on whichever Mac changed it.
        var modified: Date
    }

    struct Deletion: Codable, Equatable {
        let id: UUID
        let date: Date
    }

    var version = 1
    var entries: [Entry] = []
    var deletions: [Deletion] = []

    var palettes: [Palette] { entries.map(\.palette) }
}

/// Merging palettes from several Macs. Kept apart from the store so it can be tested.
///
/// Each palette is merged by its id, and the copy changed last wins. A deletion wins over any
/// change made before it, and loses to one made after, so a palette edited on one Mac after
/// it was deleted on another comes back. Both Macs end up with the same palettes in the same
/// order whichever merges first, so a merge never sets off another.
enum PaletteSyncMerge {
    /// Deletions kept, newest first. Past this, the oldest are dropped: a Mac that has been
    /// offline long enough could then bring one of those palettes back.
    static let maximumDeletions = 200

    /// The state after the palettes in `palettes` were saved here at `now`: palettes that
    /// changed since `previous` are stamped `now`, and palettes gone since are recorded as deleted.
    static func record(_ palettes: [Palette], since previous: PaletteSyncState, at now: Date) -> PaletteSyncState {
        let saved = palettes.filter { !$0.isAutoHistory }
        let before = Dictionary(previous.entries.map { ($0.palette.id, $0) }, uniquingKeysWith: { first, _ in first })
        let entries = saved.map { palette -> PaletteSyncState.Entry in
            if let entry = before[palette.id], fingerprint(entry.palette) == fingerprint(palette) {
                return entry
            }
            return PaletteSyncState.Entry(palette: palette, modified: now)
        }
        let ids = Set(saved.map(\.id))
        let removed = previous.entries
            .filter { !ids.contains($0.palette.id) }
            .map { PaletteSyncState.Deletion(id: $0.palette.id, date: now) }
        let deletions = (previous.deletions + removed).filter { !ids.contains($0.id) }
        return normalized(PaletteSyncState(entries: entries, deletions: deletions))
    }

    /// The palettes from both states, each id's newest copy, less those deleted since.
    static func merge(_ local: PaletteSyncState, _ remote: PaletteSyncState) -> PaletteSyncState {
        var newest: [UUID: PaletteSyncState.Entry] = [:]
        for entry in local.entries + remote.entries {
            guard let current = newest[entry.palette.id] else {
                newest[entry.palette.id] = entry
                continue
            }
            if isNewer(entry, than: current) { newest[entry.palette.id] = entry }
        }
        var deleted: [UUID: Date] = [:]
        for deletion in local.deletions + remote.deletions {
            deleted[deletion.id] = max(deleted[deletion.id] ?? deletion.date, deletion.date)
        }
        var entries: [PaletteSyncState.Entry] = []
        for entry in newest.values {
            if let date = deleted[entry.palette.id] {
                if date >= entry.modified { continue }
                deleted[entry.palette.id] = nil
            }
            entries.append(entry)
        }
        let deletions = deleted.map { PaletteSyncState.Deletion(id: $0.key, date: $0.value) }
        return normalized(PaletteSyncState(entries: entries, deletions: deletions))
    }

    /// Whether two states hold the same palettes, changes and deletions.
    static func isEqual(_ lhs: PaletteSyncState, _ rhs: PaletteSyncState) -> Bool {
        encode(lhs) == encode(rhs)
    }

    static func encode(_ state: PaletteSyncState) -> Data? {
        try? encoder.encode(state)
    }

    static func decode(_ data: Data) -> PaletteSyncState? {
        guard let state = try? JSONDecoder().decode(PaletteSyncState.self, from: data),
              state.version == PaletteSyncState().version
        else { return nil }
        return normalized(state)
    }

    /// The same palette, byte for byte, gives the same fingerprint.
    static func fingerprint(_ palette: Palette) -> Data {
        (try? encoder.encode(palette)) ?? Data()
    }

    // MARK: - Private

    private static let encoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        return encoder
    }()

    /// Palettes in the order they were made, and the newest deletions, so every Mac lays a
    /// state out the same way. Pika has no way to reorder palettes, so this is the order shown.
    private static func normalized(_ state: PaletteSyncState) -> PaletteSyncState {
        var state = state
        state.entries.sort { lhs, rhs in
            if lhs.palette.createdAt != rhs.palette.createdAt { return lhs.palette.createdAt < rhs.palette.createdAt }
            return lhs.palette.id.uuidString < rhs.palette.id.uuidString
        }
        state.deletions.sort { lhs, rhs in
            if lhs.date != rhs.date { return lhs.date > rhs.date }
            return lhs.id.uuidString < rhs.id.uuidString
        }
        if state.deletions.count > maximumDeletions {
            state.deletions = Array(state.deletions.prefix(maximumDeletions))
        }
        return state
    }

    /// The later change wins. A tie, from two Macs saving at the same instant, goes to the same
    /// copy on both, so they agree.
    private static func isNewer(_ entry: PaletteSyncState.Entry, than current: PaletteSyncState.Entry) -> Bool {
        if entry.modified != current.modified { return entry.modified > current.modified }
        let lhs = fingerprint(entry.palette), rhs = fingerprint(current.palette)
        return rhs.lexicographicallyPrecedes(lhs)
    }
}

/// Syncs saved palettes between Macs through iCloud's key-value store, when
/// `Defaults[.syncPalettesWithICloud]` is on.
///
/// Needs the `com.apple.developer.ubiquity-kvstore-identifier` entitlement. A build without it
/// never touches the store, and Settings doesn't offer the option.
final class PaletteSync {
    static let shared = PaletteSync()

    /// The store's key. Versioned so a different layout can live alongside it.
    static let storeKey = "palettes.v1"
    /// The store holds 1 MB in all, and one key can use all of it.
    static let maximumSize = 1_000_000

    /// Whether this build is signed with iCloud key-value storage.
    static let isAvailable: Bool = {
        guard let task = SecTaskCreateFromSelf(nil) else { return false }
        let value = SecTaskCopyValueForEntitlement(
            task, "com.apple.developer.ubiquity-kvstore-identifier" as CFString, nil
        )
        return value != nil
    }()

    private let logger = Logger(subsystem: "com.superhighfives.Pika", category: "PaletteSync")
    private var isRunning = false
    private var palettesObservation: Defaults.Observation?
    private var storeObserver: NSObjectProtocol?
    private var pendingRecord: DispatchWorkItem?

    /// Starts or stops syncing as the setting changes. Call once, on launch.
    func start() {
        guard Self.isAvailable else {
            logger.info("Palette sync is off: this build has no iCloud key-value storage entitlement")
            return
        }
        Defaults.observe(.syncPalettesWithICloud) { [weak self] change in
            DispatchQueue.main.async {
                if change.newValue { self?.resume() } else { self?.pause() }
            }
        }.tieToLifetime(of: self)
    }

    // MARK: - Private

    private var store: NSUbiquitousKeyValueStore { .default }

    private var localState: PaletteSyncState {
        get { PaletteSyncMerge.decode(Defaults[.paletteSyncState]) ?? PaletteSyncState() }
        set { Defaults[.paletteSyncState] = PaletteSyncMerge.encode(newValue) ?? Data() }
    }

    /// iCloud's copy: `.none` before anything's synced, `.unreadable` if it's from a later
    /// version of Pika (or damaged), which this one mustn't overwrite.
    private enum Remote {
        case none, unreadable, state(PaletteSyncState)
    }

    private var remote: Remote {
        guard let data = store.data(forKey: Self.storeKey) else { return .none }
        return PaletteSyncMerge.decode(data).map(Remote.state) ?? .unreadable
    }

    private func resume() {
        guard !isRunning else { return }
        isRunning = true
        storeObserver = NotificationCenter.default.addObserver(
            forName: NSUbiquitousKeyValueStore.didChangeExternallyNotification,
            object: store,
            queue: .main
        ) { [weak self] notification in
            self?.storeDidChange(notification)
        }
        palettesObservation = Defaults.observe(.palettes, options: []) { [weak self] _ in
            DispatchQueue.main.async { self?.scheduleRecord() }
        }
        if !store.synchronize() {
            logger.error("Couldn't reach iCloud's key-value store; palettes will sync once it's available")
        }
        recordLocalChanges()
    }

    private func pause() {
        guard isRunning else { return }
        isRunning = false
        pendingRecord?.cancel()
        pendingRecord = nil
        palettesObservation?.invalidate()
        palettesObservation = nil
        if let storeObserver { NotificationCenter.default.removeObserver(storeObserver) }
        storeObserver = nil
    }

    /// Waits for a burst of edits, such as dragging a colour in a palette, to settle.
    private func scheduleRecord() {
        pendingRecord?.cancel()
        let work = DispatchWorkItem { [weak self] in self?.recordLocalChanges() }
        pendingRecord = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0, execute: work)
    }

    private func recordLocalChanges() {
        guard isRunning else { return }
        let recorded = PaletteSyncMerge.record(Defaults[.palettes], since: localState, at: Date())
        reconcile(recorded)
    }

    private func storeDidChange(_ notification: Notification) {
        guard isRunning else { return }
        let reason = notification.userInfo?[NSUbiquitousKeyValueStoreChangeReasonKey] as? Int
        switch reason {
        case NSUbiquitousKeyValueStoreQuotaViolationChange:
            logger.error("iCloud's key-value store is over its quota; palettes aren't syncing")
        case NSUbiquitousKeyValueStoreServerChange,
             NSUbiquitousKeyValueStoreInitialSyncChange,
             NSUbiquitousKeyValueStoreAccountChange:
            let changedKeys = notification.userInfo?[NSUbiquitousKeyValueStoreChangedKeysKey] as? [String]
            guard changedKeys?.contains(Self.storeKey) ?? true else { return }
            // Records edits made here first, so they merge rather than being overwritten.
            pendingRecord?.cancel()
            pendingRecord = nil
            recordLocalChanges()
        default:
            break
        }
    }

    /// Merges `local` with iCloud's copy, then saves the result here and, if it differs, there.
    private func reconcile(_ local: PaletteSyncState) {
        let merged: PaletteSyncState
        switch remote {
        case .none:
            merged = local
        case let .state(remote):
            merged = PaletteSyncMerge.merge(local, remote)
            if PaletteSyncMerge.isEqual(merged, remote) {
                localState = merged
                apply(merged)
                return
            }
        case .unreadable:
            logger.error("iCloud has palettes from a newer version of Pika; not syncing until this one updates")
            localState = local
            return
        }
        localState = merged
        apply(merged)

        guard let data = PaletteSyncMerge.encode(merged) else { return }
        guard data.count + Self.storeKey.utf8.count <= Self.maximumSize else {
            logger.error("Palettes are \(data.count) bytes, over iCloud's \(Self.maximumSize) byte limit; not syncing")
            return
        }
        store.set(data, forKey: Self.storeKey)
        store.synchronize()
    }

    /// Puts the merged palettes after this Mac's colour history, keeping the same palette open.
    private func apply(_ merged: PaletteSyncState) {
        let palettes = Defaults[.palettes]
        let saved = palettes.filter { !$0.isAutoHistory }
        let incoming = merged.palettes
        if saved.map(PaletteSyncMerge.fingerprint) == incoming.map(PaletteSyncMerge.fingerprint) { return }

        let history = palettes.first(where: \.isAutoHistory)
            ?? Palette(id: UUID(), name: nil, pairs: [], createdAt: Date())
        let activeIndex = Defaults[.activePaletteIndex]
        let activeID = palettes.indices.contains(activeIndex) ? palettes[activeIndex].id : nil
        let updated = [history] + incoming

        // Writing here also triggers `palettesObservation`, which finds nothing new to record.
        Defaults[.palettes] = updated
        let newIndex = updated.firstIndex { $0.id == activeID } ?? 0
        if newIndex != activeIndex {
            Defaults[.activePaletteIndex] = newIndex
            if newIndex == 0 { AppDelegate.shared?.eyedroppers?.restoreAutoHistorySelection() }
        }
    }
}
