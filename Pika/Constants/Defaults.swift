import Cocoa
import Defaults
import SwiftUI

enum ColorFormat: String, Codable, CaseIterable, Equatable {
    case hex = "Hex"
    case rgb = "RGB"
    case hsb = "HSB"
    case hsl = "HSL"
    case lab = "LAB"
    case opengl = "OpenGL"
    case oklch = "OKLCH"
    case p3 = "P3"

    /// What copying `color` in this format gives, for the example in Settings.
    func getExample(color: NSColor, style: CopyFormat) -> String {
        color.toFormat(format: self, style: style)
    }

    static func withLabel(_ label: String) -> ColorFormat? {
        allCases.first { label == "\($0)" }
    }
}

enum CopyFormat: String, Codable, CaseIterable {
    case css = "preferences.copy.options.css"
    case design = "preferences.copy.options.design"
    case swiftUI = "preferences.copy.options.swiftui"
    case unformatted = "preferences.copy.options.unformatted"

    func localizedString() -> String {
        NSLocalizedString(rawValue, comment: "Copy Format")
    }
}

enum ContrastStandard: String, Codable, CaseIterable {
    case wcag = "WCAG"
    case apca = "APCA"
    case both = "BOTH"

    func localizedString() -> String {
        switch self {
        case .wcag, .apca:
            return rawValue
        case .both:
            return NSLocalizedString("color.standard.both", comment: "Both")
        }
    }
}

/// How palette swatches are drawn: "Aa" in the pair's own colours, or the two colours stacked.
enum PaletteSwatchStyle: String, Codable, CaseIterable {
    case text = "TEXT"
    case stacked = "STACKED"

    func localizedString() -> String {
        switch self {
        case .text: return "Aa"
        case .stacked: return NSLocalizedString("preferences.swatches.stacked", comment: "Stacked")
        }
    }
}

enum WindowShadow: String, Codable, CaseIterable {
    case always = "preferences.shadow.options.always"
    case hiddenWhilePicking = "preferences.shadow.options.hiddenWhilePicking"
    case never = "preferences.shadow.options.never"

    func localizedString() -> String {
        NSLocalizedString(rawValue, comment: "Window Shadow")
    }

    /// The window's resting shadow state. `.hiddenWhilePicking` keeps the shadow at
    /// rest and only drops it during an active pick (handled by the picker).
    var showsShadowAtRest: Bool { self != .never }
}

enum PickerStyle: String, Codable, CaseIterable, Equatable {
    case system // NSColorSampler (default, today's behaviour)
    case custom // Pika-native loupe
}

enum LoupeTheme: String, Codable, CaseIterable, Equatable {
    case lens // colour-filled rim engraved with the format + colour name (SF Pro)
    case badge // white rounded badges hugging the inside edge (monospaced)
    case card // plain magnifier with a readout card beside it

    var localizedName: String {
        switch self {
        case .lens: return PikaText.textLoupeThemeLens
        case .badge: return PikaText.textLoupeThemeBadge
        case .card: return PikaText.textLoupeThemeCard
        }
    }
}

/// A macOS system sound played when a colour is picked (#68). The raw value is the
/// sound's name in /System/Library/Sounds, which `NSSound(named:)` finds, sandboxed or not.
enum PickSound: String, Codable, CaseIterable, Equatable {
    case pop = "Pop"
    case tink = "Tink"
    case bottle = "Bottle"
    case glass = "Glass"
    case morse = "Morse"
    case purr = "Purr"

    func play() {
        guard let sound = NSSound(named: rawValue) else { return }
        // Restart rather than queue when picks come in quick succession (a chained pair).
        sound.stop()
        sound.play()
    }
}

enum AppMode: String, Codable, CaseIterable {
    case menubar = "preferences.app.mode.menubar"
    case regular = "preferences.app.mode.regular"
    case hidden = "preferences.app.mode.hidden"
    case menubarPopover = "preferences.app.mode.menubarPopover"

    func localizedString() -> String {
        NSLocalizedString(rawValue, comment: "App Mode")
    }

    var activationPolicy: NSApplication.ActivationPolicy {
        switch self {
        case .regular: return .regular
        case .menubar, .menubarPopover, .hidden: return .accessory
        }
    }

    var usesStatusBarItem: Bool { self == .menubar || self == .menubarPopover }
    var usesPopover: Bool { self == .menubarPopover }
}

extension Defaults.Keys {
    static let colorFormat = Key<ColorFormat>("colorFormat", default: .hex)
    static let viewedSplash = Key<Bool>("viewedSplash", default: false)
    // The colour-name list to use, keyed to color.pizza's `/v1/lists/`. `default` is the
    // list bundled at build time as the offline fallback.
    static let colorNameList = Key<String>("colorNameList", default: "default")
    // When false, the splash is shown on launch. The splash's pre-selected "Don't show
    // this again" checkbox sets this to true on dismissal.
    static let hideSplashOnLaunch = Key<Bool>("hideSplashOnLaunch", default: false)
    // The `PikaConstants.currentSplashVersion` last shown to the user. Bumping that constant
    // re-shows the splash once for everyone (even those who ticked "Don't show again"), so a
    // release with new onboarding gets in front of existing users.
    static let lastSeenSplashVersion = Key<Int>("lastSeenSplashVersion", default: 0)
    static let hidePikaWhilePicking = Key<Bool>("hidePikaWhilePicking", default: false)
    static let windowShadow = Key<WindowShadow>("windowShadow", default: .always)
    static let pickContrastingColor = Key<Bool>("pickContrastingColor", default: false)
    static let pickerStyle = Key<PickerStyle>("pickerStyle", default: .system)
    static let loupeTheme = Key<LoupeTheme>("loupeTheme", default: .lens)
    static let copyColorOnPick = Key<Bool>("copyColorOnPick", default: false)
    static let playSoundOnPick = Key<Bool>("playSoundOnPick", default: false)
    static let pickSound = Key<PickSound>("pickSound", default: .pop)
    static let hideMenuBarIcon = Key<Bool>("hideMenuBarIcon", default: false)
    static let betaUpdates = Key<Bool>("betaUpdates", default: false)
    static let combineCompliance = Key<Bool>("combineCompliance", default: false)
    // sRGB, so a picked hex matches the one in CSS or Figma. Before 2.0.2 this was the main
    // display's profile, which reads web colours differently (#ff0000 as #ea3323 on a P3 panel).
    static let colorSpace = NSSecureCodingKey<NSColorSpace>("colorSpace", default: .sRGB)
    // Keeps `colorSpace` on the profile of the display being picked on. See `ColorSpacePreference`.
    static let colorSpaceMatchesDisplay = Key<Bool>("colorSpaceMatchesDisplay", default: false)
    static let colorSpaceMigrated = Key<Bool>("colorSpaceMigrated", default: false)
    static let hideColorNames = Key<Bool>("hideColorNames", default: false)
    static let formatColorsForCSS = Key<Bool>("formatColorsForCSS", default: false)
    static let copyFormat = Key<CopyFormat>("copyFormat", default: .css)
    static let appMode = Key<AppMode>("appMode", default: .menubar)
    static let appFloating = Key<Bool>("appFloating", default: true)
    static let alwaysShowOnLaunch = Key<Bool>("alwaysShowOnLaunch", default: false)
    static let contrastStandard = Key<ContrastStandard>("contrastStandard", default: .wcag)
    static let paletteSwatchStyle = Key<PaletteSwatchStyle>("paletteSwatchStyle", default: .text)
    static let showColorOverlay = Key<Bool>("showColorOverlay", default: true)
    static let colorOverlayDuration = Key<Double>("colorOverlayDuration", default: 2.0)
    static let colorHistory = Key<[ColorPair]>("colorHistory", default: [])
    static let palettes = Key<[Palette]>("palettes", default: [
        Palette(id: UUID(), name: nil, pairs: [], createdAt: Date()),
    ])
    static let activePaletteIndex = Key<Int>("activePaletteIndex", default: 0)
    /// Syncs saved palettes through iCloud. See `PaletteSync`.
    static let syncPalettesWithICloud = Key<Bool>("syncPalettesWithICloud", default: false)
    /// The palettes as last synced, with when each changed: a `PaletteSyncState` as JSON.
    static let paletteSyncState = Key<Data>("paletteSyncState", default: Data())
    static let undoStack = Key<[[ColorPair]]>("undoStack", default: [])
    static let redoStack = Key<[[ColorPair]]>("redoStack", default: [])
    static let historyDrawerVisible = Key<Bool>("historyDrawerVisible", default: false)
    static let showColorPreview = Key<Bool>("showColorPreview", default: false)
    static let showCompliance = Key<Bool>("showCompliance", default: true)
}
