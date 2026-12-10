import AppKit
import ApplicationServices
import CoreMedia
import Defaults
import ScreenCaptureKit
import SwiftUI

/// The Pika-native loupe picker. Conforms to `ColorPickSession` and forwards to the
/// shared `PickerLoupeController`, which owns the capture engine, event monitors and
/// floating panel. Keeping that state in a singleton lets the loupe stay visible
/// across a foreground → background pair pick instead of tearing down between shots.
///
/// See `plans/ready/2026-07-19-custom-color-picker.md`.
final class CustomColorPickSession: ColorPickSession {
    /// Whether the pick previews live into the app's foreground or background. Off for a pick
    /// that belongs to something else (Check a Color), so the app's colours stay as they are.
    var previewsIntoApp = true

    func begin(
        target: Eyedropper.Types,
        comparison: NSColor?,
        willChain: Bool,
        completion: @escaping (NSColor?) -> Void
    ) {
        PickerLoupeController.shared.begin(
            target: target,
            comparison: comparison,
            willChain: willChain,
            previewsIntoApp: previewsIntoApp,
            completion: completion
        )
    }

    func cancel() {
        PickerLoupeController.shared.cancel()
    }

    // MARK: - Permission

    /// The custom picker is only usable once Screen Recording (TCC) is granted.
    static var isAvailable: Bool {
        CGPreflightScreenCaptureAccess()
    }

    /// Requests Screen Recording permission, calling back on the main thread with the
    /// result. Used by the enabling flow (Settings / splash). `CGRequestScreenCaptureAccess`
    /// blocks until the user responds the first time, so it runs off the main thread.
    ///
    /// Note: a first-time grant only takes effect after the app relaunches, so this
    /// typically calls back `false` even when the user goes on to allow it in System
    /// Settings — the caller surfaces relaunch guidance in that case.
    static func requestAccess(_ completion: @escaping (Bool) -> Void) {
        if CGPreflightScreenCaptureAccess() {
            completion(true)
            return
        }
        // The system permission dialog appears above the requesting window: even
        // when Pika's secondary windows ride `.floating` (see `createSecondaryWindow`),
        // system dialogs sit above that level.
        DispatchQueue.global(qos: .userInitiated).async {
            let granted = CGRequestScreenCaptureAccess()
            DispatchQueue.main.async { completion(granted) }
        }
    }

    /// Relaunches Pika so a newly granted Screen Recording permission takes effect (the
    /// running process caches the pre-grant state until it restarts). Sandbox-safe: asks
    /// the workspace to spawn a fresh instance, then terminates this one.
    static func relaunch() {
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.createsNewApplicationInstance = true
        NSWorkspace.shared.openApplication(at: Bundle.main.bundleURL, configuration: configuration) { _, _ in
            DispatchQueue.main.async { NSApp.terminate(nil) }
        }
    }

    /// Set when this launch asked for Screen Recording and wasn't granted it yet. A grant only
    /// takes effect after a relaunch, so until then the Pro picker being unavailable isn't a
    /// revoke: picks fall back to the system sampler, but the choice is kept for the relaunch.
    static var isAwaitingRelaunch = false

    private static var didNotePermissionRevert = false

    /// Explains once, per launch, that the picker fell back to the system sampler
    /// because Screen Recording permission was revoked.
    static func notePermissionRevertedOnce() {
        guard !didNotePermissionRevert else { return }
        didNotePermissionRevert = true
        DispatchQueue.main.async {
            let alert = NSAlert()
            alert.messageText = PikaText.textPickerCustomRevertedTitle
            alert.informativeText = PikaText.textPickerCustomRevertedBody
            alert.alertStyle = .informational
            alert.runModal()
        }
    }
}

/// Shared owner of the loupe UI, ScreenCaptureKit capture loop, and the full-screen
/// catcher that drives cursor tracking and swallows the committing click.
// swiftlint:disable:next type_body_length
final class PickerLoupeController {
    static let shared = PickerLoupeController()
    private init() {
        // A display plugged in, unplugged or rearranged mid-pick: re-cover what's there now.
        NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main
        ) { [weak self] _ in
            guard let self, self.isActive else { return }
            self.coverScreens()
            self.keyCatcherUnderCursor()
        }
    }

    let viewModel = LoupeViewModel()

    // The loupe is two stacked panels: the lens (a circular magnifier with the readouts
    // engraved around its rim) centred on the cursor, and a full-screen catcher on every
    // screen that swallows the committing click so it never reaches the desktop.
    private var circlePanel: LoupeCirclePanel?
    private var catchers: [LoupeClickCatcherPanel] = []
    // Only shown for the `.card` theme: the readout card tucked beside the magnifier.
    private var cardPanel: LoupeCardPanel?
    private var completion: ((NSColor?) -> Void)?
    private var willChain = false

    // Keep-alive across a pair pick: after the foreground commit we expect the caller
    // to re-arm for the background almost immediately, so we don't tear the panel down.
    private var rearmSafety: Timer?

    // Event capture. Preferred: a session `CGEventTap` that intercepts (and swallows) clicks,
    // scroll and keys globally — the only reliable way to catch input over *other* apps, which
    // needs Accessibility. Fallback (no Accessibility): `NSEvent` monitors, which only see input
    // dispatched to Pika (so they work over Pika's own window but not over other apps).
    private var eventTap: CFMachPort?
    private var eventTapSource: CFRunLoopSource?
    private var localMonitors: [Any] = []

    // True while the loupe is up (shown, not torn down). A pair pick keeps this set across
    // the foreground → background handoff; a cancel/commit teardown clears it. `begin` uses
    // it to tell a re-arm (reuse the visible loupe) from a fresh pick (build it again) —
    // panels are held for reuse and stay non-nil after teardown, so their presence alone
    // can't distinguish the two.
    private var isActive = false

    // Set when we activated Pika (Accessibility not granted) to receive keys during a pick;
    // its value is the app to restore focus to on teardown.
    private var appToRestore: NSRunningApplication?

    // Tracks whether we've hidden the system cursor for the pick, so hide/show stay balanced.
    private var cursorHidden = false

    // Closest-colour-name lookup for the lens theme, built once per pick from the active list.
    private var colorNames: [ColorName] = []
    private var closestVector: ClosestVector?

    // Live preview: while picking, the sampled colour is pushed into the target eyedropper so
    // the main window (swatches, colour names, and the contrast footer) updates in realtime.
    // `previewOriginal` is the target's colour at the start of the pick, restored on cancel.
    // History is gated on the `.colorPicked` notification (posted only at commit), so these
    // live writes never record undo steps.
    private var previewOriginal: NSColor?
    // Bumped whenever a pick begins or ends. `performCapture` is async, so a grab can resume
    // after the pick it belongs to was cancelled/committed; it applies its result only if the
    // generation still matches, so a straggler can't write a colour into a finished pick.
    private var pickGeneration = 0

    // Capture state.
    private var configuredDisplayID: CGDirectDisplayID?
    private var baseFilter: SCContentFilter?
    private var loupeWindowIDs: [CGWindowID] = []
    private var isCapturing = false
    private var pendingCapture = false
    /// The flat point under the current sample, waiting to be read as drawn (see `commit`).
    private var pendingRefinement: Refinement?
    private var refineTask: Task<Void, Never>?
    /// The cursor position whose point was last read as drawn.
    private var refinedCursor: NSPoint?
    /// A commit waiting on that read.
    private var isCommitting = false
    /// See `CustomColorPickSession.previewsIntoApp`.
    private var previewsIntoApp = true
    private var currentCursor: NSPoint = .zero

    // MARK: - Session lifecycle

    func begin(
        target: Eyedropper.Types,
        comparison: NSColor?,
        willChain: Bool,
        previewsIntoApp: Bool = true,
        completion: @escaping (NSColor?) -> Void
    ) {
        // A pick can start while another is live: ⌘D and the global shortcuts pass through the
        // event tap, and a pika:// link arrives as an Apple event. Cancel the old one first, so
        // its caller hears back once, as `ColorPickSession` promises. Replacing its completion
        // silently left Check a Color's Pick button disabled, and a pair pick's
        // `pendingChainCommit` set, until relaunch.
        if let superseded = self.completion {
            if let previewOriginal { targetEyedropper?.set(previewOriginal) }
            previewOriginal = nil
            self.completion = nil
            superseded(nil)
        }

        pickGeneration += 1
        resetRefinement()
        self.completion = completion
        self.willChain = willChain
        self.previewsIntoApp = previewsIntoApp
        rearmSafety?.invalidate()
        rearmSafety = nil

        viewModel.target = target
        viewModel.comparison = comparison
        viewModel.comparisonName = comparison.map { closestColorName(for: $0) } ?? ""
        // Snapshot the target's colour so a cancelled pick can restore it (we mutate it live
        // for the realtime preview below).
        previewOriginal = targetEyedropper?.color
        currentCursor = NSEvent.mouseLocation
        // Set the over-app state (dismiss disc vs picker) BEFORE the loupe is shown, without
        // animation — otherwise a reused panel starts in the picker state and visibly flashes
        // the loupe before animating to the dismiss disc when the pick begins over Pika.
        var noAnimation = Transaction()
        noAnimation.disablesAnimations = true
        withTransaction(noAnimation) { viewModel.isOverApp = isCursorOverAppWindow() }

        // Pair-pick re-arm: the loupe is already up, so just refresh it.
        if isActive {
            reposition()
            requestCapture()
            return
        }

        // Fresh pick: capture one frame *before* showing the loupe, so it appears already
        // showing the live sample — no flash of the previous pick's colour, no black frame,
        // and on a launch's first pick the macOS consent prompt appears ahead of the loupe.
        isCapturing = true
        Task { @MainActor in
            await self.performCapture()
            self.isCapturing = false
            // The pick may have been cancelled while the consent prompt was up.
            guard self.completion != nil else { self.teardown(); return }
            self.showPanel()
            self.installMonitors()
            // That frame was captured before the loupe existed; rebuild the filter so the
            // loupe windows are excluded from subsequent frames.
            self.configuredDisplayID = nil
            self.reposition()
            self.requestCapture()
        }
    }

    func cancel() {
        finish(with: nil)
    }

    // MARK: - Panel

    private func showPanel() {
        if circlePanel == nil { circlePanel = LoupeCirclePanel(viewModel: viewModel) }
        if cardPanel == nil { cardPanel = LoupeCardPanel(viewModel: viewModel) }

        // The catchers must be the front-most surfaces so they swallow clicks/scroll; they're
        // ordered last (after the circle and card) and re-fronted on every cursor move (see
        // `updateCardPanel`). Being transparent, they don't hide the lens. The one under the
        // cursor also takes key status so Escape / zoom / nudge reach us without activating Pika.
        circlePanel?.orderFrontRegardless()
        updateCardPanel()
        coverScreens()

        // Activate (fallback) before taking key status so the catcher stays key afterwards.
        activateForKeysIfNeeded()
        keyCatcherUnderCursor()

        // The loupe circle sits on the cursor, so hide the system cursor for the pick.
        if !cursorHidden {
            // With Accessibility granted Pika stays in the background for the pick, and macOS
            // ignores a background app's request to hide the cursor.
            BackgroundCursor.setAllowed(true)
            CGDisplayHideCursor(CGMainDisplayID())
            cursorHidden = true
        }

        isActive = true
    }

    /// Puts one catcher on every screen, reusing the panels from the last pick.
    private func coverScreens() {
        let frames = LoupeClickCatcherPanel.frames(coveringScreens: NSScreen.screens.map(\.frame))
        while catchers.count < frames.count {
            let catcher = LoupeClickCatcherPanel()
            catcher.onCommit = { [weak self] in self?.commit() }
            catcher.onCancel = { [weak self] in self?.cancel() }
            catcher.onMoved = { [weak self] event in self?.handlePointerMoved(event) }
            catcher.onScroll = { [weak self] event in self?.handleScroll(deltaY: Double(event.deltaY)) }
            catchers.append(catcher)
        }
        for catcher in catchers.dropFirst(frames.count) {
            catcher.orderOut(nil)
        }
        catchers.removeLast(catchers.count - frames.count)
        for (catcher, frame) in zip(catchers, frames) {
            catcher.cover(frame)
            catcher.orderFrontRegardless()
        }

        loupeWindowIDs = ([circlePanel?.windowNumber, cardPanel?.windowNumber] + catchers.map(\.windowNumber))
            .compactMap { $0 }
            .map { CGWindowID($0) }
    }

    /// Keys follow the key window, so the catcher on the cursor's screen holds key status.
    private func keyCatcherUnderCursor() {
        let location = NSEvent.mouseLocation
        let catcher = catchers.first { NSMouseInRect(location, $0.frame, false) } ?? catchers.first
        if let catcher, !catcher.isKeyWindow { catcher.makeKey() }
    }

    /// A non-activating panel only receives keys while Pika is frontmost. If Pika is trusted
    /// for Accessibility the global key monitor covers Escape/zoom/nudge without stealing
    /// focus; otherwise fall back to briefly activating Pika (restoring focus on teardown) so
    /// the local key monitor works — the pick already covers the screen with the catcher, so
    /// the sampled app going inactive for the pick's duration is acceptable.
    private func activateForKeysIfNeeded() {
        guard appToRestore == nil, !AXIsProcessTrusted() else { return }
        appToRestore = NSWorkspace.shared.frontmostApplication
        NSApp.activate(ignoringOtherApps: true)
    }

    private func reposition() {
        let scale = screenUnderCursor()?.backingScaleFactor ?? 2.0
        circlePanel?.center(on: currentCursor, scale: scale)
        updateCardPanel()
    }

    /// Shows the readout card beside the cursor for the `.card` theme (and positions it as the
    /// cursor moves); orders it away for the other themes, which carry their readouts on the disc.
    private func updateCardPanel() {
        guard let cardPanel else { return }
        if Defaults[.loupeTheme] == .card {
            cardPanel.position(near: currentCursor, circleRadius: LoupeCircle.cardGlass / 2)
            cardPanel.orderFrontRegardless()
            // The card just jumped to the front; keep the click-catchers above it so clicks and
            // scroll still land on a catcher rather than falling through.
            catchers.forEach { $0.orderFrontRegardless() }
        } else {
            cardPanel.orderOut(nil)
        }
    }

    // MARK: - Commit / cancel / teardown

    /// The eyedropper being picked into, for the live preview. Resolved live so it always
    /// reflects `viewModel.target` (which flips to `.background` on a chained pair pick).
    private var targetEyedropper: Eyedropper? {
        guard previewsIntoApp, let eyedroppers = AppDelegate.shared?.eyedroppers else { return nil }
        return viewModel.target == .foreground ? eyedroppers.foreground : eyedroppers.background
    }

    private func commit() {
        // Ignore stray events once the pick has ended (e.g. an orphaned catcher tracking area
        // still delivering after teardown): only a live pick has a completion.
        guard completion != nil, !isCommitting else { return }
        // A flat point not yet read as drawn (the cursor hadn't settled): read it now, so the
        // committed colour is always the one the system picker would give. One point capture,
        // ~60 ms; moves and clicks are ignored meanwhile, and Escape still cancels.
        guard let refinement = pendingRefinement, refinedCursor != refinement.cursor else {
            finish(with: viewModel.sampleColor)
            return
        }
        isCommitting = true
        refineTask?.cancel()
        let generation = pickGeneration
        Task { @MainActor in
            let refined = await self.refine(refinement)
            // Cancelled while reading, or replaced by a new pick: that pick isn't ours to finish.
            guard generation == self.pickGeneration, self.completion != nil else { return }
            self.isCommitting = false
            self.finish(with: refined ?? self.viewModel.sampleColor)
        }
    }

    private func resetRefinement() {
        refineTask?.cancel()
        refineTask = nil
        pendingRefinement = nil
        refinedCursor = nil
        isCommitting = false
    }

    /// A flat point under the sample, to read as drawn once the cursor settles.
    private struct Refinement {
        let point: CGPoint
        let filter: SCContentFilter
        let cursor: NSPoint
    }

    /// Reads the sampled point as drawn once the cursor has rested on it, so the live sample and
    /// readout match the system picker without a second capture on every frame of a drag.
    private func scheduleRefinement(_ refinement: Refinement?) {
        refineTask?.cancel()
        refineTask = nil
        pendingRefinement = refinement
        // A new frame has just replaced the sample with its device pixel, so nothing is read as
        // drawn yet, even if an earlier read was at this same position.
        refinedCursor = nil
        guard let refinement else { return }
        refineTask = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(120))
            guard !Task.isCancelled else { return }
            _ = await self.refine(refinement)
        }
    }

    /// Captures `refinement`'s point and, if the pick is still on it, makes it the sample.
    @discardableResult
    private func refine(_ refinement: Refinement) async -> NSColor? {
        let generation = pickGeneration
        guard let color = try? await Self.sourceColor(ofPointAt: refinement.point, filter: refinement.filter),
              generation == pickGeneration, currentCursor == refinement.cursor
        else { return nil }
        viewModel.sampleColor = color
        refinedCursor = refinement.cursor
        if isActive, completion != nil {
            targetEyedropper?.set(color)
        }
        updateColorName()
        return color
    }

    private func finish(with color: NSColor?) {
        guard completion != nil else { return }
        pickGeneration += 1 // invalidate any in-flight capture belonging to this pick
        // A cancelled pick reverts the live preview; a committed one keeps it (the caller's
        // completion re-sets the same colour and posts `.colorPicked`, which records history).
        if color == nil, let previewOriginal {
            targetEyedropper?.set(previewOriginal)
        }
        previewOriginal = nil

        let callback = completion
        completion = nil

        if color != nil, willChain {
            // A foreground pick that hands off to the background: keep the loupe up so
            // the next `begin` reuses it. Guard against a handoff that never arrives.
            rearmSafety?.invalidate()
            rearmSafety = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: false) { [weak self] _ in
                self?.teardown()
            }
        } else {
            // Commit/cancel can arrive from inside the CGEventTap callback (click, right-click,
            // Escape). Tearing down there removes the tap and its run-loop source from within the
            // tap's own callback, which leaves teardown half-done — the catcher keeps tracking and
            // the tap keeps firing. Mark inactive now (so nothing re-arms), and run teardown on the
            // next tick, cleanly outside the callback.
            isActive = false
            DispatchQueue.main.async { [weak self] in self?.teardown() }
        }

        callback?(color)
    }

    private func teardown() {
        isActive = false
        if cursorHidden {
            // While zoom-scaled sensitivity was active, the real cursor was left to free-run
            // ahead of the (slower) virtual position tracked in `currentCursor` — resync it now
            // so the cursor reappears where the loupe left off rather than wherever unscaled
            // hardware movement carried it.
            warpCursor(to: currentCursor)
            CGDisplayShowCursor(CGMainDisplayID())
            BackgroundCursor.setAllowed(false)
            cursorHidden = false
        }
        rearmSafety?.invalidate()
        rearmSafety = nil
        removeMonitors()
        isCapturing = false
        pendingCapture = false
        resetRefinement()
        configuredDisplayID = nil
        baseFilter = nil
        // Rebuild the name lookup next pick so it reflects the active colour list.
        closestVector = nil
        colorNames = []
        circlePanel?.orderOut(nil)
        cardPanel?.orderOut(nil)
        catchers.forEach { $0.orderOut(nil) }

        // Restore focus to whatever app we took it from for key handling.
        if let appToRestore {
            appToRestore.activate()
            self.appToRestore = nil
        }
    }

    // MARK: - Event monitors

    private func installMonitors() {
        guard localMonitors.isEmpty, eventTap == nil else { return }
        // Prefer the global event tap; fall back to NSEvent monitors only if it can't be created
        // (Accessibility not granted). NSEvent monitors only see input dispatched to Pika, so
        // they work over Pika's own window but NOT over other apps — the tap works everywhere.
        // Pointer *movement* always rides the catcher's tracking area (`onMoved`).
        if installEventTap() { return }
        let localKey = NSEvent.addLocalMonitorForEvents(matching: [.keyDown]) { [weak self] event in
            (self?.handleKeyDown(event) ?? false) ? nil : event
        }
        let globalKey = NSEvent.addGlobalMonitorForEvents(matching: [.keyDown]) { [weak self] event in
            _ = self?.handleKeyDown(event)
        }
        let scroll = NSEvent.addLocalMonitorForEvents(matching: [.scrollWheel]) { [weak self] event in
            self?.handleScroll(deltaY: Double(event.deltaY)); return nil
        }
        let leftDown = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown]) { [weak self] _ in
            self?.commit(); return nil
        }
        let rightDown = NSEvent.addLocalMonitorForEvents(matching: [.rightMouseDown]) { [weak self] _ in
            self?.cancel(); return nil
        }
        localMonitors.append(contentsOf: [localKey, globalKey, scroll, leftDown, rightDown].compactMap { $0 })
    }

    /// Installs a session-level event tap that intercepts and swallows clicks/scroll/keys for the
    /// duration of the pick, over ANY app. Returns false if it can't be created (no Accessibility).
    private func installEventTap() -> Bool {
        let mask: CGEventMask = (1 << CGEventType.leftMouseDown.rawValue)
            | (1 << CGEventType.rightMouseDown.rawValue)
            | (1 << CGEventType.scrollWheel.rawValue)
            | (1 << CGEventType.keyDown.rawValue)
        // A capture-less closure so it bridges to a C function pointer; `self` arrives via refcon.
        let callback: CGEventTapCallBack = { _, type, event, refcon in
            guard let refcon else { return Unmanaged.passUnretained(event) }
            let controller = Unmanaged<PickerLoupeController>.fromOpaque(refcon).takeUnretainedValue()
            return controller.handleTapEvent(type: type, event: event)
        }
        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap, // .defaultTap can alter/discard events; requires Accessibility
            eventsOfInterest: mask,
            callback: callback,
            userInfo: Unmanaged.passUnretained(self).toOpaque()
        ) else { return false }

        eventTap = tap
        let source = CFMachPortCreateRunLoopSource(nil, tap, 0)
        eventTapSource = source
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        return true
    }

    /// Handles a tapped event on the main run loop. Returns nil to swallow, or the event to pass.
    private func handleTapEvent(type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        switch type {
        case .leftMouseDown:
            commit(); return nil
        case .rightMouseDown:
            cancel(); return nil
        case .scrollWheel:
            handleScroll(deltaY: event.getDoubleValueField(.scrollWheelEventDeltaAxis1)); return nil
        case .keyDown:
            let handled = NSEvent(cgEvent: event).map { handleKeyDown($0) } ?? false
            return handled ? nil : Unmanaged.passUnretained(event)
        case .tapDisabledByTimeout, .tapDisabledByUserInput:
            if let eventTap { CGEvent.tapEnable(tap: eventTap, enable: true) }
            return Unmanaged.passUnretained(event)
        default:
            return Unmanaged.passUnretained(event)
        }
    }

    private func removeMonitors() {
        if let eventTap {
            CGEvent.tapEnable(tap: eventTap, enable: false)
            if let eventTapSource { CFRunLoopRemoveSource(CFRunLoopGetMain(), eventTapSource, .commonModes) }
            self.eventTap = nil
            eventTapSource = nil
        }
        for monitor in localMonitors {
            NSEvent.removeMonitor(monitor)
        }
        localMonitors.removeAll()
    }

    private func handlePointerMoved(_ event: NSEvent) {
        // The catcher's tracking area can keep firing after teardown (orderOut doesn't always
        // stop it); ignore moves unless a pick is live so the preview can't drift afterwards.
        // A commit reading its point (see `commit`) holds the cursor where it was clicked.
        guard isActive, !isCommitting else { return }
        keyCatcherUnderCursor()
        let scale = viewModel.mouseSensitivityScale
        guard scale < 1 else {
            currentCursor = NSEvent.mouseLocation
            reposition()
            requestCapture()
            return
        }
        // At higher zoom, the same physical mouse movement should cover less ground so fine
        // detail is easier to hit precisely. Accumulate scaled raw deltas into a virtual
        // position instead of following the real cursor 1:1 — the real (hidden) cursor is
        // resynced to it in `teardown()` so it reappears where the loupe left off rather than
        // wherever unscaled hardware movement carried it while zoomed in.
        currentCursor.x += event.deltaX * CGFloat(scale)
        currentCursor.y -= event.deltaY * CGFloat(scale)
        // Clamp to the containing screen so a sustained drag while zoomed in can't walk the
        // virtual position past every display's edge — `teardown()` later warps the real cursor
        // straight to `currentCursor`, and an unclamped target risks stranding it off-screen.
        if let screen = screenUnderCursor() {
            currentCursor.x = min(max(currentCursor.x, screen.frame.minX), screen.frame.maxX)
            currentCursor.y = min(max(currentCursor.y, screen.frame.minY), screen.frame.maxY)
        }
        reposition()
        requestCapture()
    }

    private func handleScroll(deltaY: Double) {
        // Scroll up zooms in (fewer pixels across), down zooms out.
        if deltaY > 0 {
            viewModel.zoomIn()
        } else if deltaY < 0 {
            viewModel.zoomOut()
        }
        requestCapture()
    }

    /// Returns `true` when the key was handled (and should be swallowed).
    private func handleKeyDown(_ event: NSEvent) -> Bool {
        // Arrow keys nudge one device pixel; Shift+arrow jumps ten for coarser moves.
        let step = event.modifierFlags.contains(.shift) ? 10 : 1
        switch event.keyCode {
        case 53: // Escape
            cancel()
            return true
        case 36, 76: // Return and keypad Enter — commit the current sample (pairs with arrow nudging)
            commit()
            return true
        case 24, 69: // = / + and keypad +
            viewModel.zoomIn(); requestCapture(); return true
        case 27, 78: // - and keypad -
            viewModel.zoomOut(); requestCapture(); return true
        case 123: nudge(dx: -step, dy: 0); return true // left
        case 124: nudge(dx: step, dy: 0); return true // right
        case 125: nudge(dx: 0, dy: -step); return true // down
        case 126: nudge(dx: 0, dy: step); return true // up
        case 48 where !event.modifierFlags.contains(.command):
            cycleLoupeTheme(reverse: event.modifierFlags.contains(.shift)); return true // Tab
        case 9 where event.modifierFlags.contains(.command) && NSApp.isActive: // ⌘V
            pickFromClipboard(); return true
        default:
            // Swallow bare keys so Pika's own single-key shortcuts (x to swap, h/p/c, the
            // format keys) can't fire mid-pick — but ONLY while Pika is frontmost. The
            // CGEventTap is session-wide, so if the user ⌘-Tabs to another app during a pick we
            // must let that app's keystrokes through: they aren't ours to eat, and Pika's
            // shortcuts can't fire when it isn't active anyway. Command combos always pass.
            return NSApp.isActive && !event.modifierFlags.contains(.command)
        }
    }

    /// Picks the colour on the clipboard as if it were under the loupe (#285): a hex or any of
    /// Pika's formats, read in the current colour space like a typed value. It ends the pick the
    /// way a click does, so it's recorded, copied on pick and chains to the background.
    private func pickFromClipboard() {
        guard completion != nil, !isCommitting else { return }
        guard let text = NSPasteboard.general.string(forType: .string),
              let expected = ExpectedColor.parse(text, fallback: Defaults[.colorFormat]),
              let color = expected.color(in: Defaults[.colorSpace])
        else {
            NSSound.beep()
            return
        }
        refineTask?.cancel()
        viewModel.sampleColor = color
        targetEyedropper?.set(color)
        finish(with: color)
    }

    /// Steps the live loupe through the available themes (Shift+Tab reverses), so you can
    /// switch styles mid-pick without going into Settings. Persists the choice.
    private func cycleLoupeTheme(reverse: Bool) {
        let themes = LoupeTheme.allCases
        guard let index = themes.firstIndex(of: Defaults[.loupeTheme]) else { return }
        let next = (index + (reverse ? -1 : 1) + themes.count) % themes.count
        Defaults[.loupeTheme] = themes[next]
        // Show/hide the card beside the disc for the new theme, and rebuild the capture
        // filter so a newly-shown card panel is excluded from the magnified image.
        updateCardPanel()
        configuredDisplayID = nil
        requestCapture()
    }

    /// Nudges the sample point by one device pixel by warping the cursor, for precise
    /// single-pixel picks. `dy` is in Cocoa orientation (up is positive).
    private func nudge(dx: Int, dy: Int) {
        guard let screen = screenUnderCursor() else { return }
        let step = 1.0 / screen.backingScaleFactor
        let target = NSPoint(x: currentCursor.x + CGFloat(dx) * step,
                             y: currentCursor.y + CGFloat(dy) * step)
        warpCursor(to: target)
        currentCursor = target
        reposition()
        requestCapture()
    }

    /// Moves the real system cursor to `point` (Cocoa's bottom-left-origin coordinate space).
    /// CGWarp uses a top-left origin anchored on the primary display.
    private func warpCursor(to point: NSPoint) {
        let primaryHeight = (NSScreen.screens.first { $0.frame.origin == .zero }
            ?? screenUnderCursor() ?? NSScreen.main)?.frame.height ?? 0
        CGWarpMouseCursorPosition(CGPoint(x: point.x, y: primaryHeight - point.y))
    }

    // MARK: - Capture

    private func screenUnderCursor() -> NSScreen? {
        NSScreen.screens.first { NSMouseInRect(currentCursor, $0.frame, false) } ?? NSScreen.main
    }

    /// Whether the cursor is over one of Pika's own windows (excluding the loupe panels). Used to
    /// fall back to the current colours instead of sampling — and feeding back — Pika's own UI.
    /// Windows that ignore the mouse are decoration (the custom shadow and hairline border around
    /// the main window), not UI: counting them blocked picking across the whole shadow, even
    /// while it was faded out for the pick.
    private func isCursorOverAppWindow() -> Bool {
        let loupeNumbers = Set(loupeWindowIDs.map { Int($0) })
        return NSApp.windows.contains { window in
            window.isVisible
                && !window.ignoresMouseEvents
                && !loupeNumbers.contains(window.windowNumber)
                && window.frame.contains(currentCursor)
        }
    }

    private func requestCapture() {
        guard isActive else { return } // no captures once the pick has ended
        guard !isCapturing else { pendingCapture = true; return }
        isCapturing = true
        Task { @MainActor in
            await performCapture()
            isCapturing = false
            if pendingCapture {
                pendingCapture = false
                requestCapture()
            }
        }
    }

    @MainActor
    private func performCapture() async {
        let generation = pickGeneration
        let cursor = currentCursor
        guard let screen = screenUnderCursor() else { return }
        let displayID = screen.displayID

        if configuredDisplayID != displayID || baseFilter == nil {
            await configureFilter(for: displayID)
        }
        guard let filter = baseFilter else { return }

        do {
            let frame = try await Self.captureWindow(
                around: cursor, on: screen, pixelCount: viewModel.pixelCount, filter: filter
            )
            // The grab is async: if the pick was cancelled/committed (or a new one began) while
            // it was in flight, this result is stale — discard it so it can't write a colour
            // into a finished pick (the cause of a straggler landing on Escape or a drag).
            guard generation == pickGeneration else { return }
            viewModel.image = frame.image
            let pixel = frame.pixel ?? viewModel.sampleColor
            // Over Pika's own UI, fall back to the colour the pick started with so sampling
            // doesn't feed the swatch back into itself (and fade the loupe to signal that).
            let overApp = isCursorOverAppWindow()
            viewModel.isOverApp = overApp
            if overApp, let previewOriginal {
                viewModel.sampleColor = previewOriginal
                scheduleRefinement(nil)
            } else {
                viewModel.sampleColor = pixel
                scheduleRefinement(frame.flatPoint.map { Refinement(point: $0, filter: filter, cursor: cursor) })
            }
            // Live-preview the sample into the app (footer / swatches track the cursor) only
            // while a leg is actively sampling. `completion` is nil between the foreground commit
            // and the deferred background `begin()` of a pair pick — the loupe stays up
            // (`isActive`) but `viewModel.target` is still `.foreground`, so pushing here would
            // overwrite the just-committed foreground colour with whatever's under the cursor.
            if isActive, completion != nil {
                targetEyedropper?.set(viewModel.sampleColor)
            }
            updateColorName()
        } catch {
            // Transient capture failures (display reconfigured, filter stale) are ignored;
            // the next mouse move retries. Force a filter rebuild so we recover.
            configuredDisplayID = nil
        }
    }

    /// Updates the closest colour name for the sample (both themes show it). The lookup
    /// vector is built once per pick from the active colour list.
    private func updateColorName() {
        viewModel.colorName = closestColorName(for: viewModel.sampleColor)
    }

    /// Closest colour name for `color`, building the lookup vector on first use.
    private func closestColorName(for color: NSColor) -> String {
        if closestVector == nil {
            colorNames = ColorNamesManager.shared.currentColorNames()
            closestVector = ClosestVector(colorNames.map { $0.color.toRGB8BitArray() })
        }
        guard let closestVector, !colorNames.isEmpty else { return "" }
        let index = closestVector.compare(color)
        return colorNames.indices.contains(index) ? colorNames[index].name : ""
    }

    private func configureFilter(for displayID: CGDirectDisplayID) async {
        do {
            let content = try await SCShareableContent.current
            guard let display = content.displays.first(where: { $0.displayID == displayID }) else { return }
            let excluded = content.windows.filter { loupeWindowIDs.contains($0.windowID) }
            baseFilter = SCContentFilter(display: display, excludingWindows: excluded)
            configuredDisplayID = displayID
        } catch {
            baseFilter = nil
            configuredDisplayID = nil
        }
    }
}

/// Lets Pika hide the cursor while it isn't the frontmost app.
///
/// `CGDisplayHideCursor` only works for the frontmost app, and a pick started from the global
/// shortcut or the menu bar runs with another app in front (deliberately: activating Pika would
/// change what's being picked), so the system cursor stayed visible on top of the loupe. The
/// window server has a per-connection `SetsCursorInBackground` property that lifts this. It is
/// not public API, so the two functions are looked up at runtime: if a future macOS drops
/// them, this returns false and the cursor simply shows again, as it did before.
enum BackgroundCursor {
    private typealias ConnectionID = Int32
    private typealias DefaultConnection = @convention(c) () -> ConnectionID
    private typealias SetConnectionProperty = @convention(c) (ConnectionID, ConnectionID, CFString, CFTypeRef) -> Int32

    @discardableResult
    static func setAllowed(_ allowed: Bool) -> Bool {
        let anyImage = UnsafeMutableRawPointer(bitPattern: -2) // RTLD_DEFAULT
        guard let connectionSymbol = dlsym(anyImage, "_CGSDefaultConnection"),
              let setPropertySymbol = dlsym(anyImage, "CGSSetConnectionProperty")
        else { return false }
        let connection = unsafeBitCast(connectionSymbol, to: DefaultConnection.self)()
        let setProperty = unsafeBitCast(setPropertySymbol, to: SetConnectionProperty.self)
        let value: CFBoolean = allowed ? kCFBooleanTrue : kCFBooleanFalse
        return setProperty(connection, connection, "SetsCursorInBackground" as CFString, value) == 0
    }
}

extension NSScreen {
    /// The `CGDirectDisplayID` backing this screen.
    var displayID: CGDirectDisplayID {
        (deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID) ?? CGMainDisplayID()
    }
}

/// Observable state driving the loupe SwiftUI view. Updated on the main thread by the
/// controller after each capture.
final class LoupeViewModel: ObservableObject {
    @Published var image: CGImage?
    @Published var sampleColor: NSColor = .black
    @Published var colorName: String = ""
    @Published var target: Eyedropper.Types = .foreground
    @Published var comparison: NSColor?
    /// Closest-colour name for `comparison`, resolved once per pick (the pair doesn't change).
    @Published var comparisonName: String = ""
    @Published var pixelCount: Int = 15
    /// True while the cursor is over one of Pika's own windows — the loupe fades to signal it
    /// won't sample there (it falls back to the current colours instead).
    @Published var isOverApp: Bool = false

    private let minPixels = 5
    private let maxPixels = 41
    private let zoomStep = 4

    func zoomIn() { pixelCount = max(minPixels, pixelCount - zoomStep) }
    func zoomOut() { pixelCount = min(maxPixels, pixelCount + zoomStep) }

    // How much a scroll/keyboard nudge, and how heavily to slow raw mouse movement, at the
    // current zoom: 0 at `maxPixels` (least zoomed), 1 at `minPixels` (most zoomed).
    private var zoomFraction: Double {
        Double(maxPixels - pixelCount) / Double(maxPixels - minPixels)
    }

    /// Scales raw mouse-movement deltas so a fixed physical movement covers less ground at
    /// high zoom, where a screen pixel of travel corresponds to much less magnified detail.
    /// 1.0 (unchanged) at the least-zoomed step, tapering linearly to `minMouseSensitivity` at
    /// the most-zoomed step.
    private let minMouseSensitivity = 0.3
    var mouseSensitivityScale: Double {
        1.0 - zoomFraction * (1.0 - minMouseSensitivity)
    }
}
