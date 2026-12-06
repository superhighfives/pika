import Defaults
import SwiftUI

class Eyedroppers: ObservableObject {
    @Default(.colorFormat) var colorFormat

    @Published var foreground: Eyedropper
    @Published var background: Eyedropper
    @Published var activeHistoryID: UUID?
    private var lastAutoHistoryID: UUID?

    init() {
        if let latest = Defaults[.palettes].first?.pairs.first {
            foreground = Eyedropper(type: .foreground, color: latest.foregroundColor)
            background = Eyedropper(type: .background, color: latest.backgroundColor)
            activeHistoryID = latest.id
        } else {
            foreground = Eyedropper(type: .foreground, color: PikaConstants.initialColors.randomElement()!)
            background = Eyedropper(type: .background, color: NSColor.black)
        }
    }

    func updateActiveEntry() {
        let paletteIndex = Defaults[.activePaletteIndex]
        var palettes = Defaults[.palettes]
        guard paletteIndex >= 0, paletteIndex < palettes.count,
              let id = activeHistoryID,
              let index = palettes[paletteIndex].pairs.firstIndex(where: { $0.id == id })
        else { return }

        let entry = palettes[paletteIndex].pairs[index]
        if entry.holds(foreground: foreground.color, background: background.color) { return }

        palettes[paletteIndex].pairs[index] = ColorPair(
            id: entry.id, foreground: foreground.color, background: background.color, date: entry.date
        )
        Defaults[.palettes] = palettes
    }

    func recordHistory() {
        let history = autoHistory
        if let last = history.first, last.holds(foreground: foreground.color, background: background.color) {
            return
        }

        if !history.isEmpty { pushUndo() }
        let pair = ColorPair(foreground: foreground.color, background: background.color)
        var updated = [pair] + history
        if updated.count > ColorPair.maxHistory {
            updated = Array(updated.prefix(ColorPair.maxHistory))
        }
        autoHistory = updated
        activeHistoryID = pair.id
    }

    func swap() {
        let paletteIndex = Defaults[.activePaletteIndex]
        if paletteIndex == 0 { pushUndo() }
        let temp = foreground.color
        foreground.color = background.color
        background.color = temp
        var palettes = Defaults[.palettes]
        guard paletteIndex >= 0, paletteIndex < palettes.count else { return }

        guard let id = activeHistoryID,
              let index = palettes[paletteIndex].pairs.firstIndex(where: { $0.id == id })
        else { return }

        palettes[paletteIndex].pairs[index] = palettes[paletteIndex].pairs[index].swapped
        Defaults[.palettes] = palettes
    }

    func undo() {
        var undoStack = Defaults[.undoStack]
        guard !undoStack.isEmpty else { return }
        let current = autoHistory
        let snapshot = undoStack.removeFirst()
        Defaults[.undoStack] = undoStack
        var redoStack = Defaults[.redoStack]
        redoStack.insert(current, at: 0)
        Defaults[.redoStack] = redoStack
        autoHistory = snapshot
        applyRestoredSnapshot(snapshot, previous: current)
    }

    func redo() {
        var redoStack = Defaults[.redoStack]
        guard !redoStack.isEmpty else { return }
        let current = autoHistory
        let snapshot = redoStack.removeFirst()
        Defaults[.redoStack] = redoStack
        var undoStack = Defaults[.undoStack]
        undoStack.insert(current, at: 0)
        Defaults[.undoStack] = undoStack
        autoHistory = snapshot
        applyRestoredSnapshot(snapshot, previous: current)
    }

    private func applyRestoredSnapshot(_ snapshot: [ColorPair], previous: [ColorPair]) {
        let previousIDs = Set(previous.map(\.id))
        if let restored = snapshot.first(where: { !previousIDs.contains($0.id) }) {
            applyHistoryEntry(restored)
        } else if let first = snapshot.first {
            applyHistoryEntry(first)
        }
    }

    /// Clears history down to the pair you're on, which stays as it is.
    func clearHistory() {
        pushUndo()
        let pair = ColorPair(foreground: foreground.color, background: background.color)
        autoHistory = [pair]
        activeHistoryID = pair.id
    }

    /// Deleting the only entry left: starts again from a fresh pair, since keeping the current
    /// one would leave the delete looking like it did nothing.
    private func resetHistory() {
        pushUndo()
        foreground.color = PikaConstants.initialColors.randomElement()!
        background.color = NSColor.black
        let pair = ColorPair(foreground: foreground.color, background: background.color)
        autoHistory = [pair]
        activeHistoryID = pair.id
    }

    func deleteCurrentEntry() {
        let paletteIndex = Defaults[.activePaletteIndex]
        if paletteIndex == 0 {
            deleteCurrentHistoryEntry()
        } else if let id = activeHistoryID {
            deleteChipFromPalette(paletteIndex: paletteIndex, pairID: id)
            let palettes = Defaults[.palettes]
            if paletteIndex < palettes.count, let first = palettes[paletteIndex].pairs.first {
                applyEntry(first)
            }
        }
    }

    func deleteCurrentHistoryEntry() {
        var history = autoHistory

        if history.count <= 1 {
            resetHistory()
            return
        }

        let index = activeIndex

        pushUndo()
        history.remove(at: index)
        autoHistory = history

        let newIndex = index > 0 ? index - 1 : 0
        applyHistoryEntry(history[newIndex])
    }

    func deleteHistoryEntry(id: UUID) {
        var history = autoHistory

        if history.count <= 1 {
            resetHistory()
            return
        }

        guard let index = history.firstIndex(where: { $0.id == id }) else { return }

        let isActive = id == activeHistoryID

        pushUndo()
        history.remove(at: index)
        autoHistory = history

        if isActive {
            let newIndex = index > 0 ? index - 1 : 0
            applyHistoryEntry(history[newIndex])
        }
    }

    func navigatePrevious() {
        let pairs = activePairs
        guard !pairs.isEmpty else { return }
        if !hasActiveSelection {
            applyEntry(pairs[pairs.count - 1])
            return
        }
        let nextIndex = activeIndex + 1
        guard nextIndex < pairs.count else { return }
        applyEntry(pairs[nextIndex])
    }

    func navigateNext() {
        let pairs = activePairs
        guard !pairs.isEmpty else { return }
        if !hasActiveSelection {
            applyEntry(pairs[0])
            return
        }
        let nextIndex = activeIndex - 1
        guard nextIndex >= 0 else { return }
        applyEntry(pairs[nextIndex])
    }

    func applyEntry(_ pair: ColorPair) {
        foreground.color = pair.foregroundColor
        background.color = pair.backgroundColor
        if Defaults[.activePaletteIndex] != 0 {
            recordHistory()
            lastAutoHistoryID = activeHistoryID
        }
        activeHistoryID = pair.id
    }

    func applyHistoryEntry(_ pair: ColorPair) {
        applyEntry(pair)
    }

    func restoreAutoHistorySelection() {
        if let id = lastAutoHistoryID,
           autoHistory.contains(where: { $0.id == id })
        {
            activeHistoryID = id
        } else if let first = autoHistory.first {
            activeHistoryID = first.id
        }
        lastAutoHistoryID = nil
    }
}

// MARK: - Storage helpers

private extension Eyedroppers {
    var autoHistory: [ColorPair] {
        get { Defaults[.palettes].first?.pairs ?? [] }
        set {
            var palettes = Defaults[.palettes]
            guard !palettes.isEmpty else { return }
            palettes[0].pairs = newValue
            Defaults[.palettes] = palettes
        }
    }

    func pushUndo() {
        var stack = Defaults[.undoStack]
        stack.insert(autoHistory, at: 0)
        if stack.count > ColorPair.maxHistory {
            stack = Array(stack.prefix(ColorPair.maxHistory))
        }
        Defaults[.undoStack] = stack
        Defaults[.redoStack] = []
    }

    var activePairs: [ColorPair] {
        let palettes = Defaults[.palettes]
        let idx = Defaults[.activePaletteIndex]
        guard idx >= 0, idx < palettes.count else { return autoHistory }
        return palettes[idx].pairs
    }

    var activeIndex: Int {
        let pairs = activePairs
        if let id = activeHistoryID,
           let index = pairs.firstIndex(where: { $0.id == id })
        {
            return index
        }
        return 0
    }

    var hasActiveSelection: Bool {
        guard let id = activeHistoryID else { return false }
        return activePairs.contains { $0.id == id }
    }
}

// MARK: - Palette management

extension Eyedroppers {
    func savePalette(name: String) {
        let current = ColorPair(foreground: foreground.color, background: background.color)
        let palette = Palette(id: UUID(), name: name, pairs: [current], createdAt: Date())
        var palettes = Defaults[.palettes]
        palettes.append(palette)
        Defaults[.palettes] = palettes
        Defaults[.activePaletteIndex] = palettes.count - 1
        activeHistoryID = current.id
    }

    func renamePalette(at index: Int, to name: String) {
        var palettes = Defaults[.palettes]
        guard index > 0, index < palettes.count else { return }
        palettes[index].name = name
        Defaults[.palettes] = palettes
    }

    func deletePalette(at index: Int) {
        var palettes = Defaults[.palettes]
        guard index > 0, index < palettes.count else { return }
        palettes.remove(at: index)
        Defaults[.palettes] = palettes
        let currentIndex = Defaults[.activePaletteIndex]
        if currentIndex >= palettes.count {
            Defaults[.activePaletteIndex] = 0
            restoreAutoHistorySelection()
        } else if currentIndex > index {
            Defaults[.activePaletteIndex] = currentIndex - 1
        }
    }

    func addCurrentToPalette(at index: Int) {
        var palettes = Defaults[.palettes]
        guard index > 0, index < palettes.count else { return }
        let pair = ColorPair(foreground: foreground.color, background: background.color)
        palettes[index].pairs.insert(pair, at: 0)
        Defaults[.palettes] = palettes
        activeHistoryID = pair.id
    }

    func deleteChipFromPalette(paletteIndex: Int, pairID: UUID) {
        var palettes = Defaults[.palettes]
        guard paletteIndex > 0, paletteIndex < palettes.count else { return }
        palettes[paletteIndex].pairs.removeAll { $0.id == pairID }
        Defaults[.palettes] = palettes
        if activeHistoryID == pairID { activeHistoryID = nil }
    }

    /// Adds the current foreground or background to a named palette as a single colour, first.
    func addColorToPalette(at index: Int, from type: Eyedropper.Types) {
        var palettes = Defaults[.palettes]
        guard index > 0, index < palettes.count else { return }
        let color = type == .foreground ? foreground.color : background.color
        palettes[index].colors.insert(PaletteColor(color: color), at: 0)
        Defaults[.palettes] = palettes
    }

    func deleteColorFromPalette(paletteIndex: Int, colorID: UUID) {
        var palettes = Defaults[.palettes]
        guard paletteIndex > 0, paletteIndex < palettes.count else { return }
        palettes[paletteIndex].colors.removeAll { $0.id == colorID }
        Defaults[.palettes] = palettes
    }

    /// Sets a palette's single colour as the foreground or background, and records the new pair
    /// in the history, as applying one side of a pair does.
    func applyPaletteColor(_ paletteColor: PaletteColor, to type: Eyedropper.Types) {
        (type == .foreground ? foreground : background).set(paletteColor.color)
        recordHistory()
    }
}
