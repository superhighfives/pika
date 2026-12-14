import Combine
import Defaults
import SwiftUI

class Eyedropper: ObservableObject {
    enum Types: String, CustomStringConvertible {
        case foreground
        case background

        var description: String {
            switch self {
            case .foreground: return PikaText.textColorForeground
            case .background: return PikaText.textColorBackground
            }
        }

        var copySelector: Selector {
            switch self {
            case .foreground: return #selector(AppDelegate.triggerCopyForeground)
            case .background: return #selector(AppDelegate.triggerCopyBackground)
            }
        }

        var pickSelector: Selector {
            switch self {
            case .foreground: return #selector(AppDelegate.triggerPickForeground)
            case .background: return #selector(AppDelegate.triggerPickBackground)
            }
        }

        var systemPickerSelector: Selector {
            switch self {
            case .foreground: return #selector(AppDelegate.triggerSystemPickerForeground)
            case .background: return #selector(AppDelegate.triggerSystemPickerBackground)
            }
        }

        var pickNotification: Notification.Name {
            switch self {
            case .foreground: return .triggerPickForeground
            case .background: return .triggerPickBackground
            }
        }

        var copyNotification: Notification.Name {
            switch self {
            case .foreground: return .triggerCopyForeground
            case .background: return .triggerCopyBackground
            }
        }

        var systemPickerNotification: Notification.Name {
            switch self {
            case .foreground: return .triggerSystemPickerForeground
            case .background: return .triggerSystemPickerBackground
            }
        }
    }

    let type: Types
    var forceShow = false
    /// Whether Pika was the active app when `forceShow` was set, so restoring the window
    /// after the pick only re-activates Pika if it was active to begin with.
    var reactivateAfterPick = false
    var pendingChainCommit = false

    // Retains the in-flight pick session for the duration of an async pick so it
    // (and its event monitors / capture engine, for the custom loupe) stays alive.
    private var activeSession: ColorPickSession?

    // Colour names come from the shared manager (cached network list, or the bundled
    // default offline). Rebuilt whenever the manager broadcasts `.colorNamesUpdated`.
    private var colorNames: [ColorName] = []
    private var closestVector: ClosestVector?

    @objc @Published public var color: NSColor

    private var overlayWindow = ColorPickOverlayWindow()

    init(type: Types, color: NSColor) {
        self.type = type
        // Extended sRGB, not sRGB: plain sRGB clips anything outside its gamut, so a Display P3
        // colour (typed, picked, from the panel or a URL) came back shifted. Each format converts
        // to the space it needs when it reads components, clamping there where it must.
        self.color = color.usingColorSpace(.extendedSRGB) ?? color

        // Load colours and rebuild whenever the active list changes or a refresh lands.
        reloadColorNames()
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleColorNamesUpdated),
            name: .colorNamesUpdated,
            object: nil
        )
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    @objc private func handleColorNamesUpdated() {
        reloadColorNames()
        // Nudge observing views (the eyedropper label) to recompute the name.
        DispatchQueue.main.async { self.objectWillChange.send() }
    }

    private func reloadColorNames() {
        DispatchQueue.global(qos: .utility).async { [weak self] in
            let names = ColorNamesManager.shared.currentColorNames()
            let vector = ClosestVector(names.map { $0.color.toRGB8BitArray() })
            DispatchQueue.main.async {
                self?.colorNames = names
                self?.closestVector = vector
            }
        }
    }

    func getClosestColor() -> String {
        guard let closestVector, !colorNames.isEmpty else { return "" }
        return colorNames[closestVector.compare(color)].name
    }

    func set(_ selectedColor: NSColor) {
        color = selectedColor.usingColorSpace(.extendedSRGB) ?? selectedColor
    }

    @objc func colorDidChange(sender: AnyObject) {
        if let picker = sender as? NSColorPanel {
            guard let extendedColor = picker.color.usingColorSpace(.extendedSRGB) else { return }
            color = extendedColor
            NotificationCenter.default.post(name: .systemColorChanged, object: nil)
        }
    }

    /// Shows the system colour panel. `activate` is for user-initiated opens; the post-pick
    /// refresh passes `false` so it doesn't pull focus back to Pika.
    func picker(activate: Bool = true) {
        let panel = NSColorPanel.shared
        panel.showsAlpha = false
        panel.title = "\(type.rawValue.capitalized)"
        panel.titleVisibility = .visible
        panel.setTarget(self)
        panel.color = color
        panel.mode = .RGB
        panel.colorSpace = Defaults[.colorSpace]
        // NSColorPanel hides while its app is inactive, so opened from the status bar menu, a
        // shortcut or a pika:// URL with Pika in the background it never appeared. Activate
        // first: the panel is interactive, so focus belongs with it anyway.
        if activate {
            NSApp.activate(ignoringOtherApps: true)
        }
        panel.orderFrontRegardless()
        panel.setAction(#selector(colorDidChange))
        panel.isContinuous = true
    }
}

// MARK: - Screen sampling

extension Eyedropper {
    func start(chainContrasting: Bool = false) {
        if Defaults[.hidePikaWhilePicking] {
            // Ask the coordinator rather than `NSApp.mainWindow`, which is nil whenever Pika
            // isn't active (a pick from the global shortcut in another app), so the window was
            // hidden and never brought back.
            if AppDelegate.shared?.windowCoordinator.pikaWindow?.isVisible == true {
                forceShow = true
                reactivateAfterPick = NSApp.isActive
            }
            NSApp.sendAction(#selector(AppDelegate.hidePika), to: nil, from: nil)
        }

        // Drop the window's shadow while the sampler is up so it can't tint pixels
        // picked near the window edge. Restored on every terminal pick path below;
        // a chained background pick simply re-suppresses when it starts. The call is
        // a no-op unless the shadow preference is `.hiddenWhilePicking`.
        AppDelegate.shared?.windowCoordinator.setPickingShadowSuppressed(true)

        DispatchQueue.main.asyncAfter(deadline: .now()) {
            if Defaults[.appMode].usesPopover {
                NSApp.activate(ignoringOtherApps: true)
            }

            // Choose the picking UI by preference. The commit path below is shared
            // and identical for both sessions — only the pick surface differs, so
            // downstream behaviour (set / history / undo / overlay / chaining)
            // cannot fork. With `.system` this is byte-for-byte today's flow.
            let willChain = chainContrasting && self.type == .foreground
            // `AppDelegate.shared`, not `NSApp.delegate` — the latter is SwiftUI's forwarding
            // wrapper under `@NSApplicationDelegateAdaptor`, so `as? AppDelegate` is always
            // nil and the loupe would never get a comparison colour (no live contrast).
            let comparison: NSColor? = AppDelegate.shared.map {
                self.type == .foreground ? $0.eyedroppers.background.color : $0.eyedroppers.foreground.color
            }
            let useCustom = Defaults[.pickerStyle] == .custom && CustomColorPickSession.isAvailable
            if Defaults[.pickerStyle] == .custom, !useCustom, !CustomColorPickSession.isAwaitingRelaunch {
                // Permission was revoked since the picker was enabled: fall back to
                // the system sampler for this pick and revert the preference, telling
                // the user once. A pick must never fail because custom is unavailable.
                // Not while a grant is waiting on a relaunch: this pick still falls back,
                // but the choice stays for when the relaunch makes it work.
                Defaults[.pickerStyle] = .system
                CustomColorPickSession.notePermissionRevertedOnce()
            }
            let session: ColorPickSession = useCustom
                ? CustomColorPickSession()
                : SystemColorPickSession()
            self.activeSession = session
            // A loupe pick on the other eyedropper is about to be cancelled by this one (see
            // `PickerLoupeController.begin`). Take over bringing Pika back, as a chained pick
            // does, so its completion doesn't show the window under this loupe.
            if useCustom, let eyedroppers = AppDelegate.shared?.eyedroppers {
                let other = self.type == .foreground ? eyedroppers.background : eyedroppers.foreground
                if other.activeSession is CustomColorPickSession, other.forceShow {
                    other.forceShow = false
                    self.forceShow = true
                    self.reactivateAfterPick = other.reactivateAfterPick
                }
            }
            session.begin(target: self.type, comparison: comparison, willChain: willChain) { selectedColor in
                if let selectedColor = selectedColor {
                    self.commitPick(selectedColor, chainContrasting: chainContrasting, useCustom: useCustom)
                } else if self.pendingChainCommit {
                    self.commitCancelledChain()
                } else {
                    // Fresh pick cancelled: restore the shadow the sampler suppressed.
                    AppDelegate.shared?.windowCoordinator.setPickingShadowSuppressed(false)
                }

                // Cancelled because a newer pick on this eyedropper replaced it (see
                // `PickerLoupeController.begin`): that pick now owns the window and the session.
                guard self.activeSession === session else { return }

                if self.forceShow {
                    self.forceShow = false
                    if !Defaults[.appMode].usesPopover {
                        AppDelegate.shared?.windowCoordinator.restoreAfterPick(activate: self.reactivateAfterPick)
                    }
                }

                let panel = NSColorPanel.shared
                if panel.isVisible {
                    self.picker(activate: false)
                }

                self.activeSession = nil
            }
            // Beginning may have cancelled a pick it replaced, whose completion restored the
            // shadow. This pick is still running, so take it away again.
            AppDelegate.shared?.windowCoordinator.setPickingShadowSuppressed(true)
        }
    }

    private func commitPick(_ selectedColor: NSColor, chainContrasting: Bool, useCustom: Bool) {
        // Read the pick in the profile of the display it was made on, when matching the display.
        ColorSpacePreference.followDisplay(ColorSpacePreference.screen(containing: NSEvent.mouseLocation))
        let normalizedColor = selectedColor.usingColorSpace(.extendedSRGB) ?? selectedColor

        if Defaults[.playSoundOnPick] {
            Defaults[.pickSound].play()
        }

        // The custom loupe already shows the colour live during the pick, so the
        // post-pick overlay is redundant when it's active.
        if Defaults[.showColorOverlay], !useCustom {
            let colorText = normalizedColor.toFormat(
                format: Defaults[.colorFormat], style: Defaults[.copyFormat]
            )
            let cursorPosition = NSEvent.mouseLocation
            overlayWindow.show(
                colorText: colorText,
                pickedColor: normalizedColor,
                nearCursor: cursorPosition,
                duration: Defaults[.colorOverlayDuration]
            )
        }

        set(normalizedColor)

        if chainContrasting,
           type == .foreground,
           let appDelegate = AppDelegate.shared
        {
            startChainedBackgroundPick(using: appDelegate, useCustom: useCustom)
        } else {
            pendingChainCommit = false
            NotificationCenter.default.post(name: .colorPicked, object: nil)
            finishPick(copySelector: type.copySelector)
        }
    }

    private func startChainedBackgroundPick(using appDelegate: AppDelegate, useCustom: Bool) {
        // Defer committing the foreground pick — we'll record once the
        // background is also picked (or the chained pick is cancelled).
        let background = appDelegate.eyedroppers.background
        background.pendingChainCommit = true
        // Don't bounce Pika back into view between picks: forward the
        // forceShow intent to the background pick instead.
        if forceShow {
            forceShow = false
            background.forceShow = true
            background.reactivateAfterPick = reactivateAfterPick
        }
        let delay: Double = (Defaults[.showColorOverlay] && !useCustom) ? 0.4 : 0.05
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
            background.start()
        }
    }

    private func commitCancelledChain() {
        // Chained background pick was cancelled; commit the foreground change
        // that was deferred so it isn't lost. self.type is .background here, so
        // route copy-on-pick to the foreground selector explicitly.
        pendingChainCommit = false
        NotificationCenter.default.post(name: .colorPicked, object: nil)
        finishPick(copySelector: Eyedropper.Types.foreground.copySelector)
    }

    private func finishPick(copySelector: Selector) {
        if Defaults[.copyColorOnPick] {
            NSApp.sendAction(copySelector, to: nil, from: nil)
        } else if Defaults[.appMode].usesPopover {
            NSApp.sendAction(#selector(AppDelegate.showPopover), to: nil, from: nil)
        } else {
            NSApp.sendAction(#selector(AppDelegate.showPika), to: nil, from: nil)
        }

        // Terminal path for a committed pick (or a cancelled chain): bring the
        // window's shadow back. No-op unless the shadow preference suppressed it.
        AppDelegate.shared?.windowCoordinator.setPickingShadowSuppressed(false)
    }
}
