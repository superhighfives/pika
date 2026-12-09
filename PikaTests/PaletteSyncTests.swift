@testable import Pika
import XCTest

/// Tests how palettes from several Macs merge for iCloud sync. The store itself needs a signed
/// build, so only the recording and merging are covered here.
final class PaletteSyncTests: XCTestCase {
    private let t0 = Date(timeIntervalSinceReferenceDate: 1000)
    private let t1 = Date(timeIntervalSinceReferenceDate: 2000)
    private let t2 = Date(timeIntervalSinceReferenceDate: 3000)

    private func pair(_ hex: String) -> ColorPair {
        ColorPair(id: UUID(), foregroundHex: hex, backgroundHex: "#000000", date: t0,
                  foregroundComponents: [0.5, 0.5, 0.5], backgroundComponents: [0, 0, 0])
    }

    private func palette(_ name: String?, created: Date? = nil, pairs: [ColorPair] = []) -> Palette {
        Palette(id: UUID(), name: name, pairs: pairs, createdAt: created ?? t0)
    }

    private func names(_ state: PaletteSyncState) -> [String?] {
        state.palettes.map(\.name)
    }

    // MARK: - record

    func test_record_skipsHistory() {
        let state = PaletteSyncMerge.record([palette(nil), palette("Brand")], since: PaletteSyncState(), at: t1)
        XCTAssertEqual(names(state), ["Brand"])
        XCTAssertEqual(state.entries.first?.modified, t1)
    }

    func test_record_keepsDateOfUnchangedPalette() {
        let brand = palette("Brand")
        let first = PaletteSyncMerge.record([brand], since: PaletteSyncState(), at: t1)
        let second = PaletteSyncMerge.record([brand], since: first, at: t2)
        XCTAssertEqual(second.entries.first?.modified, t1)
    }

    func test_record_stampsChangedPalette() {
        var brand = palette("Brand")
        let first = PaletteSyncMerge.record([brand], since: PaletteSyncState(), at: t1)
        brand.name = "Brand 2"
        let second = PaletteSyncMerge.record([brand], since: first, at: t2)
        XCTAssertEqual(second.entries.first?.modified, t2)
    }

    func test_record_notesDeletion() {
        let brand = palette("Brand")
        let first = PaletteSyncMerge.record([brand], since: PaletteSyncState(), at: t1)
        let second = PaletteSyncMerge.record([], since: first, at: t2)
        XCTAssertTrue(second.entries.isEmpty)
        XCTAssertEqual(second.deletions, [PaletteSyncState.Deletion(id: brand.id, date: t2)])
    }

    // MARK: - merge

    func test_merge_unionsPalettesFromEachMac() {
        let local = PaletteSyncMerge.record([palette("A", created: t0)], since: PaletteSyncState(), at: t1)
        let remote = PaletteSyncMerge.record([palette("B", created: t1)], since: PaletteSyncState(), at: t1)
        XCTAssertEqual(names(PaletteSyncMerge.merge(local, remote)), ["A", "B"])
    }

    func test_merge_laterChangeWins() {
        var brand = palette("Brand")
        let base = PaletteSyncMerge.record([brand], since: PaletteSyncState(), at: t0)
        brand.name = "Local"
        let local = PaletteSyncMerge.record([brand], since: base, at: t1)
        brand.name = "Remote"
        let remote = PaletteSyncMerge.record([brand], since: base, at: t2)
        XCTAssertEqual(names(PaletteSyncMerge.merge(local, remote)), ["Remote"])
        XCTAssertEqual(names(PaletteSyncMerge.merge(remote, local)), ["Remote"])
    }

    func test_merge_deletionWinsOverEarlierEdit() {
        var brand = palette("Brand")
        let base = PaletteSyncMerge.record([brand], since: PaletteSyncState(), at: t0)
        brand.name = "Edited"
        let edited = PaletteSyncMerge.record([brand], since: base, at: t1)
        let deleted = PaletteSyncMerge.record([], since: base, at: t2)
        XCTAssertTrue(PaletteSyncMerge.merge(edited, deleted).entries.isEmpty)
        XCTAssertTrue(PaletteSyncMerge.merge(deleted, edited).entries.isEmpty)
    }

    func test_merge_editAfterDeletionBringsPaletteBack() {
        var brand = palette("Brand")
        let base = PaletteSyncMerge.record([brand], since: PaletteSyncState(), at: t0)
        let deleted = PaletteSyncMerge.record([], since: base, at: t1)
        brand.name = "Edited"
        let edited = PaletteSyncMerge.record([brand], since: base, at: t2)
        let merged = PaletteSyncMerge.merge(deleted, edited)
        XCTAssertEqual(names(merged), ["Edited"])
        XCTAssertTrue(merged.deletions.isEmpty)
    }

    func test_merge_deletedPaletteStaysDeletedAgainstStaleCopy() {
        let brand = palette("Brand")
        let base = PaletteSyncMerge.record([brand], since: PaletteSyncState(), at: t0)
        let deleted = PaletteSyncMerge.record([], since: base, at: t1)
        // Another Mac still has the palette as it was before it was deleted.
        XCTAssertTrue(PaletteSyncMerge.merge(base, deleted).entries.isEmpty)
    }

    func test_merge_isTheSameWhicheverMacMerges() {
        var shared = palette("Shared")
        let base = PaletteSyncMerge.record([shared], since: PaletteSyncState(), at: t0)
        shared.pairs = [pair("#ff0000")]
        let local = PaletteSyncMerge.record([shared, palette("Local", created: t1)], since: base, at: t1)
        let remote = PaletteSyncMerge.record([palette("Remote", created: t2)], since: base, at: t1)
        let merged = PaletteSyncMerge.merge(local, remote)
        let reversed = PaletteSyncMerge.merge(remote, local)
        XCTAssertTrue(PaletteSyncMerge.isEqual(merged, reversed))
        // Merging the result again changes nothing, so a merge doesn't set off another.
        XCTAssertTrue(PaletteSyncMerge.isEqual(PaletteSyncMerge.merge(merged, reversed), merged))
    }

    func test_merge_tieGoesToTheSameCopyOnBothMacs() {
        var brand = palette("Brand")
        let base = PaletteSyncMerge.record([brand], since: PaletteSyncState(), at: t0)
        brand.name = "One"
        let one = PaletteSyncMerge.record([brand], since: base, at: t1)
        brand.name = "Two"
        let two = PaletteSyncMerge.record([brand], since: base, at: t1)
        XCTAssertTrue(PaletteSyncMerge.isEqual(PaletteSyncMerge.merge(one, two), PaletteSyncMerge.merge(two, one)))
    }

    func test_merge_capsDeletions() {
        let deletions = (0 ..< PaletteSyncMerge.maximumDeletions + 10).map {
            PaletteSyncState.Deletion(id: UUID(), date: Date(timeIntervalSinceReferenceDate: Double($0)))
        }
        let merged = PaletteSyncMerge.merge(PaletteSyncState(deletions: deletions), PaletteSyncState())
        XCTAssertEqual(merged.deletions.count, PaletteSyncMerge.maximumDeletions)
        XCTAssertEqual(merged.deletions.first?.date, deletions.last?.date)
    }

    // MARK: - Encoding

    func test_encode_roundTrips() throws {
        let state = PaletteSyncMerge.record(
            [palette("Brand", pairs: [pair("#123456"), pair("#abcdef")])], since: PaletteSyncState(), at: t1
        )
        let data = try XCTUnwrap(PaletteSyncMerge.encode(state))
        let decoded = try XCTUnwrap(PaletteSyncMerge.decode(data))
        XCTAssertTrue(PaletteSyncMerge.isEqual(state, decoded))
    }

    func test_decode_refusesLaterVersion() throws {
        var state = PaletteSyncState()
        state.version = 2
        let data = try XCTUnwrap(PaletteSyncMerge.encode(state))
        XCTAssertNil(PaletteSyncMerge.decode(data))
    }

    func test_encode_twentyPalettesFitInTheStore() throws {
        let palettes = (0 ..< 20).map { index in
            palette("Palette \(index)", pairs: (0 ..< ColorPair.maxHistory).map { _ in pair("#123456") })
        }
        let state = PaletteSyncMerge.record(palettes, since: PaletteSyncState(), at: t1)
        let data = try XCTUnwrap(PaletteSyncMerge.encode(state))
        XCTAssertLessThan(data.count, PaletteSync.maximumSize)
    }
}
