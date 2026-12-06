import Defaults
@testable import Pika
import XCTest

/// Tests the hex-to-NSColor conversion and round-trip behaviour of ColorPair.
/// ColorPair is the on-disk representation of a swatch in the auto-history
/// and saved palettes, so drift here would corrupt user-visible history.
final class ColorPairTests: XCTestCase {
    override func setUp() {
        super.setUp()
        Defaults[.colorSpace] = .sRGB
    }

    // MARK: - Construction and identity

    func test_equality_ignoresIdAndDate() {
        let lhs = ColorPair(id: UUID(), foregroundHex: "#ff0000", backgroundHex: "#00ff00", date: Date())
        let rhs = ColorPair(id: UUID(), foregroundHex: "#ff0000", backgroundHex: "#00ff00",
                            date: Date(timeIntervalSince1970: 0))
        XCTAssertEqual(lhs, rhs)
    }

    func test_equality_distinguishesByHex() {
        let lhs = ColorPair(id: UUID(), foregroundHex: "#ff0000", backgroundHex: "#00ff00", date: Date())
        let rhs = ColorPair(id: UUID(), foregroundHex: "#ff0001", backgroundHex: "#00ff00", date: Date())
        XCTAssertNotEqual(lhs, rhs)
    }

    // MARK: - foregroundColor / backgroundColor

    func test_foregroundColor_parsesHashedHex() {
        let pair = ColorPair(id: UUID(), foregroundHex: "#ff0000", backgroundHex: "#000000", date: Date())
        let color = pair.foregroundColor.usingColorSpace(.sRGB)!
        XCTAssertEqual(color.redComponent, 1.0, accuracy: 0.001)
        XCTAssertEqual(color.greenComponent, 0.0, accuracy: 0.001)
        XCTAssertEqual(color.blueComponent, 0.0, accuracy: 0.001)
    }

    func test_backgroundColor_parsesUnhashedHex() {
        let pair = ColorPair(id: UUID(), foregroundHex: "#000000", backgroundHex: "0000ff", date: Date())
        let color = pair.backgroundColor.usingColorSpace(.sRGB)!
        XCTAssertEqual(color.redComponent, 0.0, accuracy: 0.001)
        XCTAssertEqual(color.greenComponent, 0.0, accuracy: 0.001)
        XCTAssertEqual(color.blueComponent, 1.0, accuracy: 0.001)
    }

    func test_hexRoundTrip_noChannelDrift() {
        // Stored hex should reconstruct to a color whose re-serialized hex matches.
        let original = "#3a7bd5"
        let pair = ColorPair(id: UUID(), foregroundHex: original, backgroundHex: "#000000", date: Date())
        XCTAssertEqual(pair.foregroundColor.toHexString(style: .css), original)
    }

    // MARK: - Malformed input

    func test_invalidLength_fallsBackToBlack() {
        let pair = ColorPair(id: UUID(), foregroundHex: "#abc", backgroundHex: "#000000", date: Date())
        let color = pair.foregroundColor.usingColorSpace(.sRGB)!
        XCTAssertEqual(color.redComponent, 0.0, accuracy: 0.001)
        XCTAssertEqual(color.greenComponent, 0.0, accuracy: 0.001)
        XCTAssertEqual(color.blueComponent, 0.0, accuracy: 0.001)
    }

    func test_emptyHex_fallsBackToBlack() {
        let pair = ColorPair(id: UUID(), foregroundHex: "", backgroundHex: "#000000", date: Date())
        let color = pair.foregroundColor.usingColorSpace(.sRGB)!
        XCTAssertEqual(color.redComponent, 0.0, accuracy: 0.001)
        XCTAssertEqual(color.greenComponent, 0.0, accuracy: 0.001)
        XCTAssertEqual(color.blueComponent, 0.0, accuracy: 0.001)
    }

    func test_nonHexCharacters_fallBackToBlack() {
        let pair = ColorPair(id: UUID(), foregroundHex: "#zzzzzz", backgroundHex: "#000000", date: Date())
        let color = pair.foregroundColor.usingColorSpace(.sRGB)!
        XCTAssertEqual(color.redComponent, 0.0, accuracy: 0.001)
        XCTAssertEqual(color.greenComponent, 0.0, accuracy: 0.001)
        XCTAssertEqual(color.blueComponent, 0.0, accuracy: 0.001)
    }

    // MARK: - Codable

    func test_isCodable_roundTripsThroughJSON() throws {
        let original = ColorPair(
            id: UUID(uuidString: "11111111-2222-3333-4444-555555555555")!,
            foregroundHex: "#123456",
            backgroundHex: "#abcdef",
            date: Date(timeIntervalSince1970: 1_700_000_000)
        )
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(ColorPair.self, from: data)
        XCTAssertEqual(decoded.id, original.id)
        XCTAssertEqual(decoded.foregroundHex, original.foregroundHex)
        XCTAssertEqual(decoded.backgroundHex, original.backgroundHex)
        XCTAssertEqual(decoded.date.timeIntervalSince1970, original.date.timeIntervalSince1970, accuracy: 0.001)
    }

    // MARK: - Palette

    func test_palette_isAutoHistory_whenNameIsNil() {
        let palette = Palette(id: UUID(), name: nil, pairs: [], createdAt: Date())
        XCTAssertTrue(palette.isAutoHistory)
    }

    func test_palette_isAutoHistory_falseWhenNamed() {
        let palette = Palette(id: UUID(), name: "Brand", pairs: [], createdAt: Date())
        XCTAssertFalse(palette.isAutoHistory)
    }

    /// A palette as stored before single colours: no `colors` key. It must decode, with none.
    func test_palette_decodesFormatWithoutColors() throws {
        let legacy = """
        {
          "id": "11111111-2222-3333-4444-555555555555",
          "name": "Brand",
          "createdAt": 700000000,
          "pairs": [
            {
              "id": "66666666-7777-8888-9999-000000000000",
              "foregroundHex": "#123456",
              "backgroundHex": "#abcdef",
              "date": 700000000,
              "foregroundComponents": [0.07, 0.2, 0.34],
              "backgroundComponents": [0.67, 0.8, 0.94]
            },
            {
              "id": "66666666-7777-8888-9999-000000000001",
              "foregroundHex": "#ff0000",
              "backgroundHex": "#000000",
              "date": 600000000
            }
          ]
        }
        """
        let palette = try JSONDecoder().decode(Palette.self, from: Data(legacy.utf8))
        XCTAssertEqual(palette.id, UUID(uuidString: "11111111-2222-3333-4444-555555555555"))
        XCTAssertEqual(palette.name, "Brand")
        XCTAssertEqual(palette.pairs.count, 2)
        XCTAssertEqual(palette.pairs[0].foregroundHex, "#123456")
        XCTAssertEqual(palette.pairs[0].foregroundComponents, [0.07, 0.2, 0.34])
        XCTAssertNil(palette.pairs[1].foregroundComponents)
        XCTAssertEqual(palette.createdAt.timeIntervalSinceReferenceDate, 700_000_000, accuracy: 0.001)
        XCTAssertTrue(palette.colors.isEmpty)
        XCTAssertEqual(palette.count, 2)
    }

    /// The history as stored before single colours: `name` absent.
    func test_palette_decodesHistoryWithoutNameOrColors() throws {
        let legacy = """
        {"id": "11111111-2222-3333-4444-555555555555", "createdAt": 0, "pairs": []}
        """
        let palette = try JSONDecoder().decode(Palette.self, from: Data(legacy.utf8))
        XCTAssertTrue(palette.isAutoHistory)
        XCTAssertTrue(palette.colors.isEmpty)
    }

    /// With no single colours, a palette stores exactly the keys it did before, so a build
    /// without them reads it unchanged.
    func test_palette_withoutColors_encodesNoColorsKey() throws {
        let palette = Palette(id: UUID(), name: "Brand", pairs: [], createdAt: Date())
        let object = try JSONSerialization.jsonObject(with: JSONEncoder().encode(palette))
        let keys = try Set(XCTUnwrap(object as? [String: Any]).keys)
        XCTAssertEqual(keys, ["id", "name", "pairs", "createdAt"])
    }

    func test_palette_withColors_roundTrips() throws {
        let red = try XCTUnwrap(NSColor.fromHex("#ff0000", in: .sRGB))
        let palette = Palette(
            id: UUID(), name: "Brand", pairs: [],
            colors: [PaletteColor(color: red), PaletteColor(hex: "#00ff00")], createdAt: Date()
        )
        let decoded = try JSONDecoder().decode(Palette.self, from: JSONEncoder().encode(palette))
        XCTAssertEqual(decoded.colors.map(\.id), palette.colors.map(\.id))
        XCTAssertEqual(decoded.colors[0].color.toHexString(style: .css), "#ff0000")
        XCTAssertNotNil(decoded.colors[0].components)
        // Hex only, as a fallback.
        XCTAssertEqual(decoded.colors[1].color.toHexString(style: .css), "#00ff00")
        XCTAssertEqual(decoded.count, 2)
    }

    func test_maxHistory_is20() {
        // Changing this bound without auditing the history/undo stack truncation
        // logic in Eyedroppers would silently drop user data.
        XCTAssertEqual(ColorPair.maxHistory, 20)
    }
}
