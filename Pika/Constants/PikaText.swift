import Foundation

// swiftlint:disable:next type_body_length
enum PikaText {
    static let textAppName = NSLocalizedString("app.name", comment: "Pika")

    /*
     * General
     */

    static let textCancel = NSLocalizedString("general.cancel", comment: "Cancel")
    static let textClear = NSLocalizedString("general.clear", comment: "Clear")

    /*
     * Colors
     */

    static let textColorForeground = NSLocalizedString("color.foreground", comment: "Foreground")
    static let textColorBackground = NSLocalizedString("color.background", comment: "Background")
    static let textColorEditInvalid = NSLocalizedString("color.edit.invalid", comment: "Invalid input")
    static let textColorOutsideGamut = NSLocalizedString(
        "color.gamut.outside", comment: "Outside the display's color range"
    )
    static let textColorPass = NSLocalizedString("color.wcag.pass", comment: "Pass")
    static let textColorFail = NSLocalizedString("color.wcag.fail", comment: "Fail")
    static let textColorRatio = NSLocalizedString("color.ratio", comment: "Contrast Ratio")
    // swiftlint:disable:next line_length
    static let textColorRatioDescription = NSLocalizedString("color.ratio.description", comment: "Contrast ratio is a measure of the difference in perceived brightness between two colors, used to calculate the contrast ratio.")
    static let textLightnessContrastValue = NSLocalizedString("color.lc", comment: "Lightness Contrast Level")
    // swiftlint:disable:next line_length
    static let textLightnessContrastValueDescription = NSLocalizedString("color.lc.description", comment: "Lightness contrast (Lc) is a measure of the lightness difference between two colors, used to calculate the contrast value.")
    static let textColorWCAG = NSLocalizedString("color.wcag", comment: "WCAG Compliance")
    static let textColorAPCA = NSLocalizedString("color.apca", comment: "APCA Compliance")
    static let textColorWCAG30 = NSLocalizedString("color.wcag.30", comment: "WCAG 3:1")
    static let textColorWCAG45 = NSLocalizedString("color.wcag.45", comment: "WCAG 4.5:1")
    static let textColorWCAG70 = NSLocalizedString("color.wcag.70", comment: "WCAG 7:1")
    static let textColorSwap = NSLocalizedString("color.swap", comment: "Swap")
    static let textColorSwapDetail = NSLocalizedString("color.swap.detail", comment: "Swap colors")
    static let textColorUndo = NSLocalizedString("color.undo", comment: "Undo")
    static let textColorRedo = NSLocalizedString("color.redo", comment: "Redo")
    static let textColorCopy = NSLocalizedString("color.copy", comment: "Copy")
    static let textColorPaste = NSLocalizedString("color.paste", comment: "Paste")
    static let textColorSystemPicker = NSLocalizedString("color.system", comment: "System picker")
    static let textColorCopied = NSLocalizedString("color.copy.toast", comment: "Copied")
    static let textColorCopyAs = NSLocalizedString("color.copy.as", comment: "Copy a colour in a format other than the shown one")
    static func textSwatchActions(_ type: Eyedropper.Types) -> String {
        type == .foreground
            ? NSLocalizedString("color.actions.foreground", comment: "Foreground colour actions menu")
            : NSLocalizedString("color.actions.background", comment: "Background colour actions menu")
    }

    /*
     * Menu
     */

    static let textMenuHelp = NSLocalizedString("menu.help", comment: "Help")
    static let textHelpDescription = NSLocalizedString("help.description", comment: "Help description")
    static let textHelpKeyboardShortcuts = NSLocalizedString("help.shortcuts", comment: "Keyboard Shortcuts")
    static let textHelpURLTriggers = NSLocalizedString("help.url_triggers", comment: "URL Triggers")
    static let textHelpURLTriggersDescription = NSLocalizedString("help.url_triggers.description", comment: "URL Triggers description")
    static let textHelpFormats = NSLocalizedString("help.formats", comment: "Formats")
    static let textHelpOpenSource = NSLocalizedString("help.open_source", comment: "Open Source")
    static let textHelpOpenSourceDescription = NSLocalizedString("help.open_source.description", comment: "Open Source description")
    static let textHelpViewOnGitHub = NSLocalizedString("help.github", comment: "View on GitHub")
    static let textHelpSupportOnMAS = NSLocalizedString("help.mas", comment: "Support on the Mac App Store")
    static let textHelpShortcutsDescription = NSLocalizedString(
        "help.shortcuts.description", comment: "Which keyboard shortcuts are global and which need Pika focused"
    )

    // Help Basics
    static let textHelpBasics = NSLocalizedString("help.basics", comment: "Basics")
    static let textHelpBasicsIntro = [
        NSLocalizedString("help.basics.intro.1", comment: "Basics intro: what color contrast is"),
        NSLocalizedString("help.basics.intro.2", comment: "Basics intro: accessibility guidelines"),
        NSLocalizedString("help.basics.intro.3", comment: "Basics intro: where Pika fits"),
    ]
    static let textHelpBasicsIntroMore = NSLocalizedString("help.basics.intro.more", comment: "Expand the Basics intro")
    static let textHelpBasicsIntroLess = NSLocalizedString("help.basics.intro.less", comment: "Collapse the Basics intro")
    static let textHelpBasicsPairTitle = NSLocalizedString("help.basics.pair.title", comment: "Foreground and background")
    static let textHelpBasicsPair = NSLocalizedString("help.basics.pair", comment: "Foreground and background description")
    static let textHelpBasicsContrastTitle = NSLocalizedString("help.basics.contrast.title", comment: "Why check contrast")
    static let textHelpBasicsContrast = NSLocalizedString("help.basics.contrast", comment: "Why check contrast description")
    static let textHelpBasicsStandardsTitle = NSLocalizedString("help.basics.standards.title", comment: "WCAG and APCA")
    static let textHelpBasicsStandards = NSLocalizedString("help.basics.standards", comment: "WCAG and APCA description")
    static let textHelpBasicsPickersTitle = NSLocalizedString("help.basics.pickers.title", comment: "Ways to pick a color")
    static let textHelpBasicsPickers = NSLocalizedString("help.basics.pickers", comment: "Basic, Pro and system color picker description")
    static let textHelpBasicsEditingTitle = NSLocalizedString("help.basics.editing.title", comment: "Editing values")
    static let textHelpBasicsEditing = NSLocalizedString("help.basics.editing", comment: "Editing values description")
    static let textHelpBasicsSpacesTitle = NSLocalizedString("help.basics.spaces.title", comment: "Color spaces")
    static let textHelpBasicsSpaces = NSLocalizedString("help.basics.spaces", comment: "Color spaces description")
    static let textHelpReferenceWCAG = NSLocalizedString("help.reference.wcag", comment: "Link to WCAG contrast guidance")
    static let textHelpReferenceAPCA = NSLocalizedString("help.reference.apca", comment: "Link to APCA guidance")

    static let textMenuAbout = NSLocalizedString("menu.about", comment: "About")
    static let textMenuShowSplash = NSLocalizedString(
        "menu.showSplash", value: "Show Splash", comment: "Show the welcome splash"
    )
    static let textMenuShowPika = NSLocalizedString("menu.showPika", comment: "Show Pika")
    static let textMenuUpdates = NSLocalizedString("menu.updates", comment: "Check for updates")

    // Inline update control
    static let textUpdateAvailable = NSLocalizedString("update.available", comment: "Inline update control: an update was found")
    static let textUpdateUpdate = NSLocalizedString("update.update", comment: "Inline update control: start downloading the update")
    static let textUpdateIgnore = NSLocalizedString("update.ignore", comment: "Inline update control: skip this version")
    static let textUpdateRestart = NSLocalizedString("update.restart", comment: "Inline update control: install the downloaded update and relaunch")
    static let textUpdateWhatsNew = NSLocalizedString("update.whats_new", comment: "Inline update control: link to the release notes")
    static let textUpdateUpToDate = NSLocalizedString("update.up_to_date", comment: "Inline update control: no newer version was found")
    static let textUpdateFailed = NSLocalizedString("update.failed", comment: "Inline update control: the update failed")
    static let textUpdateTryAgain = NSLocalizedString("update.try_again", comment: "Inline update control: retry after a failure")
    static let textUpdateChecking = NSLocalizedString("update.checking", comment: "Inline update control: a check by hand is in progress")
    static let textUpdateDownloading = NSLocalizedString("update.downloading", comment: "Inline update control: the update is downloading")
    static let textUpdateInstalling = NSLocalizedString("update.installing", comment: "Inline update control: the update is installing")
    static let textUpdateDismiss = NSLocalizedString("update.dismiss", comment: "Inline update control: dismiss a message")
    static let textUpdateVersion = NSLocalizedString("update.version", comment: "Inline update control: the version on offer, linking to its release notes")
    static let textMenuPreferences = NSLocalizedString("menu.preferences", comment: "Preferences")
    static let textMenuWebsite = NSLocalizedString("menu.website", comment: "Pika website")
    static let textMenuGitHubIssue = NSLocalizedString("menu.issue", comment: "Report feedback")
    static let textMenuQuit = NSLocalizedString("menu.quit", comment: "Quit Pika")

    // Navigation
    static let textMenuCopyAllAsText = NSLocalizedString("color.copy.text", comment: "Copy all as text")
    static let textMenuCopyAllAsJSON = NSLocalizedString("color.copy.data", comment: "Copy all as JSON")

    /*
     * Touchbar
     */

    static let textColorNormal = NSLocalizedString("color.wcag.normal", comment: "Normal")
    static let textColorLargeAbbr = NSLocalizedString("color.wcag.large.abbr", comment: "LG")
    static let textColorLarge = NSLocalizedString("color.wcag.large", comment: "Large")

    /*
     * Splash
     */

    static let textSplashLaunch = NSLocalizedString("splash.hotkey", comment: "Global shortcut")
    static let textSplashHotkey = NSLocalizedString("splash.launch", comment: "Launch at login")
    static let textSplashStart = NSLocalizedString("splash.start", comment: "Get started")

    // Splash setup list (two-column redesign)
    static let textSplashSetupTitle = NSLocalizedString(
        "splash.setup.title", value: "Welcome to Pika", comment: "Splash setup heading"
    )
    static let textSplashSetupSubtitle = NSLocalizedString(
        "splash.setup.subtitle", value: "A few quick choices to get you started.",
        comment: "Splash setup subheading"
    )
    static let textSplashShortcutSubtitle = NSLocalizedString(
        "splash.shortcut.subtitle", value: "Show and hide Pika from anywhere",
        comment: "Global shortcut row subtitle"
    )
    static let textSplashPairSubtitle = NSLocalizedString(
        "splash.pair.subtitle", value: "Grab a foreground, then a background",
        comment: "Pick-pair shortcut row subtitle"
    )
    static let textSplashLaunchSubtitle = NSLocalizedString(
        "splash.launch.subtitle", value: "Open Pika when you log in",
        comment: "Launch at login row subtitle"
    )
    static let textSplashPickerRecommended = NSLocalizedString(
        "splash.picker.recommended", value: "Recommended", comment: "Custom picker recommended badge"
    )
    static let textPickerRequiresScreenRecording = NSLocalizedString(
        "picker.requiresScreenRecording", value: "Requires Screen Recording",
        comment: "Pro picker capability note: needs the Screen Recording permission"
    )
    static let textPickerGrantAccessibilityButton = NSLocalizedString(
        "picker.grantAccessibility", value: "Grant Accessibility",
        comment: "Button to grant the optional Accessibility permission for the Pro picker"
    )
    static let textLoupeTheme = NSLocalizedString(
        "loupe.theme", value: "Loupe style", comment: "Label for the Pro picker loupe theme setting"
    )
    static let textLoupeThemeLens = NSLocalizedString(
        "loupe.theme.lens", value: "Lens", comment: "Loupe theme: colored rim with engraved text"
    )
    static let textLoupeThemeBadge = NSLocalizedString(
        "loupe.theme.badge", value: "Badge", comment: "Loupe theme: white badges on the inside edge"
    )
    static let textLoupeThemeCard = NSLocalizedString(
        "loupe.theme.card", value: "Card", comment: "Loupe theme: plain magnifier with a readout card beside it"
    )
    static let textPickerPermissionsIntro = NSLocalizedString(
        "picker.permissions.intro", value: "To enable the Pro picker, you’ll need to grant the following permissions:",
        comment: "Intro line above the Pro picker permission buttons"
    )
    static let textPickerPermScreenRecording = NSLocalizedString(
        "picker.perm.screenRecording", value: "Screen Recording",
        comment: "Permission pill label: Screen Recording"
    )
    static let textPickerPermAccessibility = NSLocalizedString(
        "picker.perm.accessibility", value: "Accessibility",
        comment: "Permission pill label: Accessibility"
    )
    static let textPermissionDragHint = NSLocalizedString(
        "permission.drag.hint", comment: "Under the drag instruction: switch Pika on if it's already listed"
    )
    static let textPermissionDragScreenRecording = NSLocalizedString(
        "permission.drag.screenRecording", comment: "Where to drop Pika for Screen Recording"
    )
    static let textPermissionDragAccessibility = NSLocalizedString(
        "permission.drag.accessibility", comment: "Where to drop Pika for Accessibility"
    )
    static let textPermissionDragClose = NSLocalizedString("permission.drag.close", comment: "Close the drag panel")
    static let textPickerAccessibilityNote = NSLocalizedString(
        "picker.accessibilityNote",
        value: "Optional — lets Escape and arrow-key nudging work while picking over other apps.",
        comment: "Explains what the optional Accessibility permission adds to the Pro picker"
    )
    static let textSplashPickerPermission = NSLocalizedString(
        "splash.picker.permission", value: "Needs Screen Recording permission",
        comment: "Custom picker permission note"
    )
    static let textSplashPickerFallback = NSLocalizedString(
        "splash.picker.fallback", value: "Not now? You’ll use the Basic picker.",
        comment: "Pro picker declined fallback note"
    )
    static let textSplashFooter = NSLocalizedString(
        "splash.footer", value: "You can change all of this in Settings.",
        comment: "Splash footer note"
    )
    static let textSplashDontShowAgain = NSLocalizedString(
        "splash.dontShowAgain", value: "Don’t show this again",
        comment: "Splash: pre-selected checkbox to stop showing the splash on launch"
    )
    static let textSplashConfirmTitle = NSLocalizedString(
        "splash.confirm.title", value: "Use Pika’s Pro picker?",
        comment: "Get started confirmation title when the Basic picker is selected"
    )
    static let textSplashConfirmBody = NSLocalizedString(
        "splash.confirm.body",
        value: "The Pro picker shows the color, its format, and live contrast right in the "
            + "loupe as you pick — a much nicer experience than the macOS sampler. "
            + "You can always switch later in Settings.",
        comment: "Get started confirmation body"
    )
    static let textSplashConfirmEnable = NSLocalizedString(
        "splash.confirm.enable", value: "Enable Pro Picker", comment: "Confirmation: enable Pro picker"
    )
    static let textSplashConfirmContinue = NSLocalizedString(
        "splash.confirm.continue", value: "Continue with Basic Picker",
        comment: "Confirmation: keep the Basic picker"
    )

    /*
     * About
     */

    static let textAboutWebsite = NSLocalizedString("app.website", comment: "Website")
    static let textAboutGitHub = NSLocalizedString("app.github", comment: "GitHub")
    static let textAboutBy = NSLocalizedString("app.designed", comment: "Designed by")
    static let textAboutVersion = NSLocalizedString("app.version", comment: "Version")
    static let textAboutBuild = NSLocalizedString("app.build", comment: "Build")
    static let textAboutUnknown = NSLocalizedString("app.unknown", comment: "Unknown")
    static let textAboutMacAppStore = NSLocalizedString("app.store.mas", comment: "Mac App Store")
    static let textAboutDownloaded = NSLocalizedString("app.store.download", comment: "Downloaded from the internet")

    // APCA Compliance Labels
    static let textAPCABaseline = NSLocalizedString("color.apca.baseline", comment: "Baseline")
    static let textAPCAHeadline = NSLocalizedString("color.apca.headline", comment: "Headline")
    static let textAPCATitle = NSLocalizedString("color.apca.title", comment: "Title")
    static let textAPCABody = NSLocalizedString("color.apca.body", comment: "Body Text")

    // APCA Tooltips
    static let textColorAPCA30 = NSLocalizedString("color.apca.30", comment: "APCA ≥30")
    static let textColorAPCA45 = NSLocalizedString("color.apca.45", comment: "APCA ≥45")
    static let textColorAPCA60 = NSLocalizedString("color.apca.60", comment: "APCA ≥60")
    static let textColorAPCA75 = NSLocalizedString("color.apca.75", comment: "APCA ≥75")

    // History
    static let textHistoryTitle = NSLocalizedString("history.title", comment: "History")
    static let textHistoryToggle = NSLocalizedString("history.toggle", comment: "Toggle palettes")
    static let textColorPreviewToggle = NSLocalizedString("color.preview.toggle", comment: "Toggle color preview")
    static let textComplianceToggle = NSLocalizedString("compliance.toggle", comment: "Toggle compliance")
    static let textHistoryApplyForeground = NSLocalizedString("history.apply.foreground", comment: "Apply foreground only")
    static let textHistoryApplyBackground = NSLocalizedString("history.apply.background", comment: "Apply background only")
    static let textHistoryRemove = NSLocalizedString("history.remove", comment: "Remove from history")
    static let textHistoryClear = NSLocalizedString("history.clear", comment: "Clear history")

    // Palettes
    static let textPaletteNew = NSLocalizedString("palette.new", comment: "New palette…")
    static let textPaletteRename = NSLocalizedString("palette.rename", comment: "Rename palette")
    static let textPaletteDelete = NSLocalizedString("palette.delete", comment: "Delete palette")
    static let textPaletteRemoveChip = NSLocalizedString("palette.remove", comment: "Remove from palette")
    static let textPaletteNamePrompt = NSLocalizedString("palette.name.prompt", comment: "Palette name")
    static let textPaletteNamePlaceholder = NSLocalizedString("palette.name.placeholder", comment: "My palette")
    static let textPaletteAddColor = NSLocalizedString("palette.add", comment: "Add to palette")
    static let textPaletteExport = NSLocalizedString("palette.export", comment: "Export palette")
    static let textPaletteAddPair = NSLocalizedString("palette.add.pair", comment: "Add the foreground and background to a palette as a pair")
    static let textPaletteAddForeground = NSLocalizedString("palette.add.foreground", comment: "Add the foreground to a palette as a single color")
    static let textPaletteAddBackground = NSLocalizedString("palette.add.background", comment: "Add the background to a palette as a single color")
    static let textPaletteColors = NSLocalizedString("palette.colors", comment: "Heading for a palette's single colors")
    static let textPaletteApplyForeground = NSLocalizedString("palette.apply.foreground", comment: "Use a palette's single color as the foreground")
    static let textPaletteApplyBackground = NSLocalizedString("palette.apply.background", comment: "Use a palette's single color as the background")
    static let textPaletteColorHelp = NSLocalizedString("palette.color.help", comment: "Tooltip on a palette's single color")
    static let textHistoryExport = NSLocalizedString("history.export", comment: "Export color history")
    static let textHistoryClearConfirm = NSLocalizedString("history.clear.confirm", comment: "Are you sure you want to clear all history?")

    // Keyboard shortcuts
    static let textPickForeground = NSLocalizedString("color.pick.foreground", comment: "Pick foreground")
    static let textPickBackground = NSLocalizedString("color.pick.background", comment: "Pick background")
    static let textPickContrast = NSLocalizedString(
        "color.pick.contrast",
        comment: "Pick foreground then background"
    )
    static let textCopyForeground = NSLocalizedString("color.copy.foreground", comment: "Copy foreground")
    static let textCopyBackground = NSLocalizedString("color.copy.background", comment: "Copy background")
    static let textPasteForeground = NSLocalizedString("color.paste.foreground", comment: "Paste foreground")
    static let textPasteBackground = NSLocalizedString("color.paste.background", comment: "Paste background")
    static let textColorSystemPickerForeground = NSLocalizedString(
        "color.system.foreground",
        comment: "Use foreground system color picker"
    )
    static let textColorSystemPickerBackground = NSLocalizedString(
        "color.system.background",
        comment: "Use background system color picker"
    )
    static let textColorSystemPickerForegroundSimple = NSLocalizedString(
        "color.system.foreground.simple",
        comment: "System foreground"
    )
    static let textColorSystemPickerBackgroundSimple = NSLocalizedString(
        "color.system.background.simple",
        comment: "System background"
    )

    /*
     * Preferences
     */

    // General Settings
    static let textLaunchDescription = NSLocalizedString(
        "preferences.launch.description",
        comment: "Launch at login"
    )
    static let textBetaDescription = NSLocalizedString(
        "preferences.beta.description",
        comment: "Subscribe to beta releases"
    )
    static let textPickHide = NSLocalizedString("preferences.pick.hide", comment: "Hide Pika while picking")
    static let textPickContrasting = NSLocalizedString(
        "preferences.pick.contrasting",
        comment: "Pick a contrasting background color after the foreground"
    )
    static let textWindowShadow = NSLocalizedString(
        "preferences.shadow.description",
        comment: "Window shadow"
    )
    static let textExpandToFit = NSLocalizedString(
        "content.expandToFit",
        comment: "Expand the window to fit hidden elements"
    )
    static let textIconDescription = NSLocalizedString(
        "preferences.icon.description",
        comment: "Hide menu bar icon"
    )
    static let textColorNamesDescription = NSLocalizedString(
        "preferences.names.description",
        comment: "Hide color names"
    )
    static let textColorListTitle = NSLocalizedString(
        "preferences.colornames.title", value: "Color Names", comment: "Color name list section title"
    )
    static let textColorListSubtitle = NSLocalizedString(
        "preferences.colornames.subtitle",
        value: "Choose the list Pika uses to name colors. Lists come from color.pizza and "
            + "update automatically; the default works offline.",
        comment: "Color name list section subtitle"
    )
    static let textColorListDefault = NSLocalizedString(
        "preferences.colornames.default", value: "Default", comment: "Default color list name"
    )
    static let textColorListStatusChecking = NSLocalizedString(
        "preferences.colornames.status.checking", value: "Checking color.pizza for updates…",
        comment: "Color list tooltip: a refresh is in progress"
    )
    static let textColorListStatusUpdatedFormat = NSLocalizedString(
        "preferences.colornames.status.updated", value: "Updated %@",
        comment: "Color list tooltip: when the list was last refreshed (%@ is a date)"
    )
    static let textColorListStatusOffline = NSLocalizedString(
        "preferences.colornames.status.offline",
        value: "Couldn’t reach color.pizza. Using the saved color list.",
        comment: "Color list tooltip: the last refresh failed, cached/bundled names are in use"
    )
    static let textColorListStatusBuiltIn = NSLocalizedString(
        "preferences.colornames.status.builtin", value: "Using the built-in color list.",
        comment: "Color list tooltip: no network refresh has happened yet"
    )
    static let textFloatDescription = NSLocalizedString(
        "preferences.float.description",
        comment: "Float above windows"
    )
    static let textAlwaysShowOnLaunch = NSLocalizedString(
        "preferences.show.description",
        comment: "Always show Pika on launch"
    )

    // App Settings
    static let textAppMenubarTitle = NSLocalizedString("preferences.app.menubar.title", comment: "Menu bar")
    static let textAppMenubarDescription = NSLocalizedString(
        "preferences.app.menubar.description", comment: "Show in menu bar"
    )
    static let textAppDockTitle = NSLocalizedString("preferences.app.dock.title", comment: "Dock")
    static let textAppDockDescription = NSLocalizedString("preferences.app.dock.description", comment: "Show in dock")
    static let textAppHiddenTitle = NSLocalizedString("preferences.app.hidden.title", comment: "Hidden")
    static let textAppHiddenDescription = NSLocalizedString("preferences.app.hidden.description", comment: "Hide app")
    static let textAppMenubarPopoverTitle = NSLocalizedString(
        "preferences.app.menubarPopover.title",
        comment: "Popover"
    )
    static let textAppMenubarPopoverDescription = NSLocalizedString(
        "preferences.app.menubarPopover.description",
        comment: "Show as menu bar popover"
    )

    // Appearance Settings
    static let textAppearanceTitle = NSLocalizedString("preferences.appearance.title", comment: "Appearance")
    static let textAppearanceWeightTitle = NSLocalizedString("preferences.appearance.weight.title", comment: "Weight")
    static let textAppearanceWeightDescription = NSLocalizedString(
        "preferences.appearance.weight.description",
        comment: "View WCAG compliance by weight, from normal to large"
    )
    static let textAppearanceContrastTitle = NSLocalizedString(
        "preferences.appearance.contrast.title",
        comment: "Contrast"
    )
    static let textAppearanceContrastDescription = NSLocalizedString(
        "preferences.appearance.contrast.description",
        comment: "View WCAG compliance by contrast, from 3:1 to 7:1"
    )
    static let textAppearanceAPCATitle = NSLocalizedString(
        "preferences.appearance.apca.title",
        comment: "Contrast Value"
    )
    static let textAppearanceAPCADescription = NSLocalizedString(
        "preferences.appearance.apca.description",
        comment: "View APCA contrast value by lightness contrast (Lc), from 30 to 75"
    )
    static let textContrastStandard = NSLocalizedString(
        "preferences.contrast.standard",
        comment: "Contrast Standard"
    )
    // Settings tabs and sections
    static let textSettingsGeneral = NSLocalizedString("settings.tab.general", comment: "Settings tab: startup and updates")
    static let textSettingsPicking = NSLocalizedString("settings.tab.picking", comment: "Settings tab: the picker and what happens on a pick")
    static let textSettingsColor = NSLocalizedString("settings.tab.color", comment: "Settings tab: color space, copy format and color names")
    static let textSettingsShortcuts = NSLocalizedString("settings.tab.shortcuts", comment: "Settings tab: global keyboard shortcuts")
    static let textSettingsUpdates = NSLocalizedString("settings.updates", comment: "Settings section heading for updates")
    static let textSettingsShowIn = NSLocalizedString(
        "settings.showIn", comment: "Settings heading above the menu bar, popover and Dock choices"
    )
    static let textLoupeTabHint = NSLocalizedString(
        "settings.loupe.tab", comment: "Note under Loupe style: Tab cycles the loupe's style while picking"
    )
    static let textPaletteSwatches = NSLocalizedString(
        "preferences.swatches.title",
        comment: "How palette swatches are drawn: \"Aa\" in the pair's colours, or the two colours stacked"
    )

    // Copy Settings
    static let textCopyTitle = NSLocalizedString("preferences.copy.title", comment: "Copy Settings")
    static let textCopyExport = NSLocalizedString("preferences.copy.export", comment: "Export color for")
    static let textCopyExportExample = NSLocalizedString("preferences.copy.export.example", comment: "Export example")
    static let textCopyFormat = NSLocalizedString("preferences.copy.format", comment: "Export Format")
    static let textCopyAutomatic = NSLocalizedString(
        "preferences.copy.automatic",
        comment: "Automatically copy color to clipboard on pick"
    )

    // Color Format
    static let textFormatTitle = NSLocalizedString("preferences.format.title", comment: "Color Format")

    // Color Space
    static let textSpaceTitle = NSLocalizedString("preferences.space.title", comment: "Color Space")
    static let textSpaceLabel = NSLocalizedString("preferences.space.label", comment: "Read colors in")
    static let textSpaceDisplay = NSLocalizedString("preferences.space.display", comment: "Match display (%@)")
    static let textSpaceShortDisplay = NSLocalizedString(
        "color.space.short.display", comment: "Short label for Match display, in the toolbar"
    )
    static let textSpaceLearn = NSLocalizedString("color.space.learn", comment: "About Color Spaces")
    static let textViewMenu = NSLocalizedString("toolbar.view", comment: "Toolbar menu of what the window shows")
    static let textViewPreview = NSLocalizedString("toolbar.view.preview", comment: "View menu: text preview pill")
    static let textViewContrast = NSLocalizedString("toolbar.view.contrast", comment: "View menu: contrast footer")
    static let textViewPalettes = NSLocalizedString("toolbar.view.palettes", comment: "View menu: palettes drawer")
    static let textToolbarMore = NSLocalizedString("toolbar.more", comment: "Toolbar menu of actions")
    static let textSpaceMatchDisplay = NSLocalizedString("toolbar.space.display", comment: "Color space menu: follow the display being picked on")
    static let textSpaceSubtitleSRGB = NSLocalizedString("toolbar.space.srgb.subtitle", comment: "Color space menu: what sRGB is for")
    static let textSpaceSubtitleP3 = NSLocalizedString("toolbar.space.p3.subtitle", comment: "Color space menu: what Display P3 is for")
    static let textSpaceHintSRGB = NSLocalizedString(
        "preferences.space.hint.srgb", comment: "Recommended for color space"
    )
    static let textSpaceHintP3 = NSLocalizedString("preferences.space.hint.p3", comment: "Display P3 hint")
    static let textSpaceHintDisplay = NSLocalizedString(
        "preferences.space.hint.display", comment: "Match display hint"
    )
    static let textSpaceHintDisplayP3 = NSLocalizedString(
        "preferences.space.hint.display.p3", comment: "Match display hint on a P3 screen"
    )
    static let textSpaceHintOther = NSLocalizedString(
        "preferences.space.hint.other", comment: "Other color space hint"
    )
    static let textSpaceMismatch = NSLocalizedString("color.space.mismatch", comment: "Colors don't match?")
    static let textSpaceMismatchPrompt = NSLocalizedString(
        "color.space.mismatch.prompt", comment: "Colors don’t match? (before the Check a Color link)"
    )
    static let textMatchTitle = NSLocalizedString("match.title", comment: "Check a Color window title")
    static let textMatchMenu = NSLocalizedString("match.menu", comment: "Check a Color (toolbar color space menu item)")
    static let textMatchWindow = NSLocalizedString("match.window", comment: "Check Color (window title)")
    static let textMatchIntro = NSLocalizedString("match.intro", comment: "Check a Color introduction")
    static let textMatchExpected = NSLocalizedString("match.expected", comment: "Expected value field")
    static let textMatchExact = NSLocalizedString("match.exact", comment: "Exact match")
    static let textMatchClose = NSLocalizedString("match.close", comment: "Match within rounding")
    static let textMatchOff = NSLocalizedString("match.off", comment: "Channels off by")
    static let textMatchCurrent = NSLocalizedString(
        "match.result.current", comment: "Matches the current space"
    )
    static let textMatchOther = NSLocalizedString("match.result.other", comment: "Matches another space")
    static let textMatchNone = NSLocalizedString("match.result.none", comment: "No space matches")
    static let textMatchUse = NSLocalizedString("match.use", comment: "Use color space button")
    static let textMatchPick = NSLocalizedString("match.pick", comment: "Pick again button")
    static let textMatchLearn = NSLocalizedString("match.learn", comment: "Learn more link")
    static let textMatchPicked = NSLocalizedString("match.picked", comment: "Picked color card title")
    static let textMatchExpectedTitle = NSLocalizedString("match.expected.title", comment: "Expected color card title")
    static let textMatchPickFirst = NSLocalizedString("match.pick.first", comment: "Pick a color button")
    static let textMatchCurrentBadge = NSLocalizedString("match.badge.current", comment: "Badge on the color space in use")
    static let textMatchEmpty = NSLocalizedString("match.empty", comment: "Check a Color empty state")
    static let textMatchAnySpace = NSLocalizedString(
        "match.space.any", comment: "Lab and OKLCH: one reading for every space"
    )
    static let textMatchAbsolute = NSLocalizedString("match.result.absolute", comment: "Lab or OKLCH value matches")
    static let textMatchAbsoluteNone = NSLocalizedString(
        "match.result.absolute.none", comment: "Lab or OKLCH value doesn't match"
    )

    static let textFormatHex = NSLocalizedString("color.format.hex", comment: "Hex format")
    static let textFormatRGB = NSLocalizedString("color.format.rgb", comment: "RGB format")
    static let textFormatHSL = NSLocalizedString("color.format.hsl", comment: "HSL format")
    static let textFormatHSB = NSLocalizedString("color.format.hsb", comment: "HSB format")
    static let textFormatOpenGL = NSLocalizedString("color.format.opengl", comment: "OpenGL format")
    static let textFormatLAB = NSLocalizedString("color.format.lab", comment: "LAB format")
    static let textFormatOKLCH = NSLocalizedString("color.format.oklch", comment: "OKLCH format")
    static let textFormatP3 = NSLocalizedString("color.format.p3", comment: "Display P3 format")

    // Global Shortcut
    static let textHotkeyTitle = NSLocalizedString("preferences.hotkey.title", comment: "Global Shortcut")
    static let textHotkeyDescription = NSLocalizedString(
        "preferences.hotkey.description",
        comment: "Set a global hotkey shortcut to invoke Pika"
    )

    // Color Preview
    static let textShowColorPreview = NSLocalizedString(
        "preferences.preview.show",
        comment: "Show foreground color on background color"
    )

    // Color Overlay
    static let textShowColorOverlay = NSLocalizedString(
        "preferences.overlay.show",
        comment: "Show color overlay after picking"
    )
    static let textDuration = NSLocalizedString("preferences.overlay.duration", comment: "Duration:")

    // URL Trigger Group Titles
    static let textUrlGroupPick = NSLocalizedString("help.url.group.pick", comment: "Pick")
    static let textUrlGroupCopy = NSLocalizedString("help.url.group.copy", comment: "Copy")
    static let textUrlGroupChangeFormat = NSLocalizedString("help.url.group.change_format", comment: "Change Format")
    static let textUrlGroupActions = NSLocalizedString("help.url.group.actions", comment: "Actions")
    static let textUrlGroupSetColor = NSLocalizedString("help.url.group.set_color", comment: "Set Color")
    static let textUrlGroupHistory = NSLocalizedString("help.url.group.history", comment: "History")
    static let textUrlGroupWindow = NSLocalizedString("help.url.group.window", comment: "Window")
    static let textUrlGroupAppearance = NSLocalizedString("help.url.group.appearance", comment: "Appearance")
    static let textUrlGroupCompliance = NSLocalizedString("help.url.group.compliance", comment: "Compliance")
    static let textUrlGroupPreview = NSLocalizedString("help.url.group.preview", comment: "Preview")

    // URL Trigger Descriptions — Pick/Copy in Format
    static let textUrlPickForegroundFormat = NSLocalizedString(
        "help.url.pick.foreground_format",
        comment: "Pick foreground in a specific format"
    )
    static let textUrlPickBackgroundFormat = NSLocalizedString(
        "help.url.pick.background_format",
        comment: "Pick background in a specific format"
    )
    static let textUrlCopyForegroundFormat = NSLocalizedString(
        "help.url.copy.foreground_format",
        comment: "Copy foreground in a specific format"
    )
    static let textUrlCopyBackgroundFormat = NSLocalizedString(
        "help.url.copy.background_format",
        comment: "Copy background in a specific format"
    )

    // URL Trigger Descriptions — Set Color
    static let textUrlSetForeground = NSLocalizedString("help.url.set.foreground", comment: "Set foreground color")
    static let textUrlSetBackground = NSLocalizedString("help.url.set.background", comment: "Set background color")

    // URL Trigger Descriptions — History
    static let textUrlHistoryShow = NSLocalizedString("help.url.history.show", comment: "Show the history drawer")
    static let textUrlHistoryHide = NSLocalizedString("help.url.history.hide", comment: "Hide the history drawer")
    static let textUrlHistoryToggle = NSLocalizedString("help.url.history.toggle", comment: "Toggle the history drawer")

    // URL Trigger Descriptions — Window
    static let textUrlWindowAbout = NSLocalizedString("help.url.window.about", comment: "Open the About window")
    static let textUrlWindowHelp = NSLocalizedString("help.url.window.help", comment: "Open the Help window")
    static let textUrlWindowSettings = NSLocalizedString(
        "help.url.window.settings",
        comment: "Open the Settings window"
    )
    static let textUrlWindowSplash = NSLocalizedString("help.url.window.splash", comment: "Open the Splash window")
    static let textUrlWindowCheck = NSLocalizedString("help.url.window.check", comment: "Open the Check Color window")
    static let textUrlWindowResize = NSLocalizedString("help.url.window.resize", comment: "Resize window")

    // URL Trigger Descriptions — Compliance
    static let textUrlComplianceShow = NSLocalizedString("help.url.compliance.show", comment: "Show compliance")
    static let textUrlComplianceHide = NSLocalizedString("help.url.compliance.hide", comment: "Hide compliance")
    static let textUrlComplianceToggle = NSLocalizedString("help.url.compliance.toggle", comment: "Toggle compliance")

    // URL Trigger Descriptions — Preview
    static let textUrlPreviewShow = NSLocalizedString("help.url.preview.show", comment: "Show color preview")
    static let textUrlPreviewHide = NSLocalizedString("help.url.preview.hide", comment: "Hide color preview")
    static let textUrlPreviewToggle = NSLocalizedString("help.url.preview.toggle", comment: "Toggle color preview")

    // URL Trigger Descriptions — Appearance
    static let textUrlAppearanceLight = NSLocalizedString("help.url.appearance.light", comment: "Force light appearance")
    static let textUrlAppearanceDark = NSLocalizedString("help.url.appearance.dark", comment: "Force dark appearance")
    static let textUrlAppearanceSystem = NSLocalizedString(
        "help.url.appearance.system",
        comment: "Restore system appearance"
    )

    /*
     * Custom color picker
     */

    // Settings — picker style tiles
    static let textPickerStyleTitle = NSLocalizedString(
        "preferences.picker.title", value: "Color Picker", comment: "Color picker style section title"
    )
    static let textPickerSystemTitle = NSLocalizedString(
        "preferences.picker.system.title", value: "Basic Picker", comment: "Basic Picker tile title"
    )
    static let textPickerSystemDescription = NSLocalizedString(
        "preferences.picker.system.description", value: "macOS color sampler", comment: "Basic picker tile subtitle"
    )
    static let textPickerCustomTitle = NSLocalizedString(
        "preferences.picker.custom.title", value: "Pro Picker", comment: "Pro Picker tile title"
    )
    static let textPickerCustomDescription = NSLocalizedString(
        "preferences.picker.custom.description",
        value: "Live contrast & format", comment: "Pro picker tile subtitle"
    )
    static let textPickerPairMode = NSLocalizedString(
        "preferences.picker.pair",
        value: "Pick a background straight after the foreground", comment: "Pair pick mode toggle"
    )
    static let textPickerPermissionNeeded = NSLocalizedString(
        "preferences.picker.permission",
        value: "Pika needs Screen Recording permission to sample pixels for the Pro picker.",
        comment: "Screen recording permission explanation"
    )
    static let textPickerRelaunchNote = NSLocalizedString(
        "preferences.picker.relaunch.note",
        value: "Allow Screen Recording for Pika in System Settings, then relaunch Pika to finish enabling the Pro picker.",
        comment: "Screen recording relaunch guidance"
    )
    static let textPickerRelaunchButton = NSLocalizedString(
        "preferences.picker.relaunch.button", value: "Relaunch Pika",
        comment: "Relaunch Pika button"
    )
    static let textPickerGrantButton = NSLocalizedString(
        "preferences.picker.grant.button", value: "Grant Permission",
        comment: "Grant Screen Recording permission button"
    )

    // Permission revoked alert
    static let textPickerCustomRevertedTitle = NSLocalizedString(
        "picker.reverted.title", value: "Switched to the Basic picker",
        comment: "Permission revoked alert title"
    )
    static let textPickerCustomRevertedBody = NSLocalizedString(
        "picker.reverted.body",
        value: "Pika’s Pro picker needs Screen Recording permission, which isn’t currently granted. "
            + "You can re-enable it in Settings once permission is allowed.",
        comment: "Permission revoked alert body"
    )

    // Splash picker choice
    static let textSplashPickerPrompt = NSLocalizedString(
        "splash.picker.prompt", value: "Color Picker", comment: "Splash picker choice label"
    )

    // Pick pair shortcut
    static let textPickPair = NSLocalizedString(
        "color.pick.pair", value: "Pick pair", comment: "Pick a foreground then background pair"
    )
}
