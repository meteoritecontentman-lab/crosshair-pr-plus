import AppKit
import QuartzCore
import ApplicationServices

final class OverlayWindow: NSWindow {
    let crosshairView: CrosshairView

    init() {
        let view = CrosshairView(frame: NSRect(x: 0, y: 0, width: 200, height: 200))
        crosshairView = view

        super.init(contentRect: NSRect(x: 0, y: 0, width: 200, height: 200),
                   styleMask: [.borderless],
                   backing: .buffered,
                   defer: false)
        isOpaque = false
        backgroundColor = .clear
        level = .screenSaver
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        ignoresMouseEvents = true
        hasShadow = false
        isMovable = false
        isMovableByWindowBackground = false
        isReleasedWhenClosed = false
        hidesOnDeactivate = false
        canHide = false
        isExcludedFromWindowsMenu = true
        animationBehavior = .none
        sharingType = .none
        acceptsMouseMovedEvents = false
        contentView = view
        view.autoresizingMask = [.width, .height]
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

final class OverlayController {
    private let window = OverlayWindow()
    private let view: CrosshairView

    var style: CrosshairStyle {
        didSet {
            view.style = style
            view.needsDisplay = true
        }
    }

    var aimScale: CGFloat = 0.55

    var enabled = true {
        didSet { if !enabled { hide() } }
    }
    private(set) var isADS = false
    private var sniperScoped = false
    private var wasVisibleBeforeSniper = false

    private var bloom: CGFloat = 0
    private var ads: CGFloat = 1
    private var targetADS: CGFloat = 1
    private var firing = false
    private var movementBloom: CGFloat = 0
    private var timer: Timer?
    private var visible = false

    init(style: CrosshairStyle) {
        self.style = style
        self.view = window.crosshairView
        self.view.style = style
        self.timer = Timer.scheduledTimer(withTimeInterval: 1.0 / 60.0, repeats: true) { [weak self] _ in
            self?.tick()
        }
        if let t = timer { RunLoop.main.add(t, forMode: .common) }
    }

    deinit { timer?.invalidate() }

    func update(frame: CGRect) {
        guard frame.width > 10, frame.height > 10 else { hide(); return }
        if window.frame != frame {
            window.setFrame(frame, display: true)
            view.needsDisplay = true
        }
    }

    func show() {
        guard enabled, !visible, !sniperScoped else { return }
        // Re-assert the Space/level flags: a native fullscreen game puts its
        // window in a separate Space, and the overlay must join it at a level
        // above the game.
        reassertSpace()
        window.orderFrontRegardless()
        visible = true
        view.needsDisplay = true
        NSLog("[crosshair] show frame=%@", NSStringFromRect(window.frame))
    }

    /// Keep the overlay eligible for the active Space and above a fullscreen
    /// game. Safe to call repeatedly (space change, screen change, show).
    func reassertSpace() {
        window.collectionBehavior = [.canJoinAllSpaces,
                                     .fullScreenAuxiliary,
                                     .stationary,
                                     .ignoresCycle]
        window.level = .screenSaver
        window.hidesOnDeactivate = false
        if visible {
            window.orderFrontRegardless()
        }
    }

    func hide() {
        guard visible else { return }
        window.orderOut(nil)
        visible = false
        NSLog("[crosshair] hide")
    }

    func setFiring(_ value: Bool) { firing = value }
    func setADS(_ value: Bool) {
        isADS = value
        targetADS = value ? aimScale : 1
        if !value { targetADS = 1 }
    }

    func setAimScale(_ value: Double) {
        aimScale = CGFloat(max(0.20, min(1.20, value)))
        if isADS { targetADS = aimScale }
    }

    func resetInputState() {
        firing = false
        isADS = false
        targetADS = 1
        ads = 1
        bloom = 0
        movementBloom = 0
        view.ads = 1
        view.bloom = 0
        view.needsDisplay = true
    }

    func setSniperScoped(_ value: Bool) {
        guard sniperScoped != value else { return }
        sniperScoped = value
        if value {
            wasVisibleBeforeSniper = visible
            hide()
        } else if wasVisibleBeforeSniper, enabled {
            wasVisibleBeforeSniper = false
            show()
        }
    }

    func addMovementBloom(_ speed: CGFloat) {
        guard (style.bloomEnabled ?? false) else { movementBloom = 0; return }
        guard speed.isFinite, speed > 0 else { return }
        let target = CGFloat(style.movementBloom)
        movementBloom = min(target, max(movementBloom, speed * 0.16))
    }

    private func tick() {
        let dt: CGFloat = 1.0 / 60.0

        ads += (targetADS - ads) * min(1, dt * 18)

        // While aiming, the crosshair must stay still: no firing bloom and no
        // movement bloom. The game's own ADS reticle is handled separately.
        let aiming = targetADS < 0.999
        let bloomOn = style.bloomEnabled ?? false
        let targetBloom = (bloomOn && !aiming)
            ? ((firing ? CGFloat(style.bloom) : 0) + movementBloom)
            : 0
        bloom += (targetBloom - bloom) * min(1, dt * CGFloat(max(1, style.bloomSpeed)))
        movementBloom *= exp((aiming ? -25 : -7) * dt)
        if !bloomOn { movementBloom = 0 }

        if abs(view.ads - ads) > 0.002 {
            view.ads = ads
        }
        if abs(view.bloom - bloom) > 0.02 {
            view.bloom = bloom
        }
    }
}

final class FortniteWindowTracker {
    var onUpdate: ((CGRect?, Bool) -> Void)?
    private var timer: Timer?
    private var axObserver: AXObserver?
    private var observedPID: pid_t = 0
    private var cachedTitlebar: CGFloat?
    private var cachedTitlebarPID: pid_t = 0

    func start() {
        timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            self?.tick()
        }
        if let t = timer { RunLoop.main.add(t, forMode: .common) }
        tick()
    }

    func refreshNow() { tick() }

    deinit {
        timer?.invalidate()
        if let obs = axObserver {
            CFRunLoopRemoveSource(CFRunLoopGetCurrent(),
                                  AXObserverGetRunLoopSource(obs),
                                  CFRunLoopMode.commonModes)
        }
    }

    private func observe(pid: pid_t) {
        guard AXIsProcessTrusted(), pid != observedPID else { return }
        if let obs = axObserver {
            CFRunLoopRemoveSource(CFRunLoopGetCurrent(),
                                  AXObserverGetRunLoopSource(obs),
                                  CFRunLoopMode.commonModes)
        }
        var obs: AXObserver?
        guard AXObserverCreate(pid, axWindowEvent, &obs) == .success, let obs else { return }
        let app = AXUIElementCreateApplication(pid)
        for name in [kAXWindowMovedNotification,
                     kAXWindowResizedNotification,
                     kAXMovedNotification,
                     kAXResizedNotification] {
            AXObserverAddNotification(obs, app, name as CFString,
                                      Unmanaged.passUnretained(self).toOpaque())
        }
        CFRunLoopAddSource(CFRunLoopGetCurrent(),
                           AXObserverGetRunLoopSource(obs),
                           CFRunLoopMode.commonModes)
        axObserver = obs
        observedPID = pid
    }

    private func tick() {
        let frontIsGame = FortniteApp.isFrontmost()
        let gamePID = FortniteApp.runningApplication()?.processIdentifier ?? 0
        if gamePID != 0 { observe(pid: gamePID) }

        var best: CGRect?
        var bestArea: CGFloat = 0
        var bestPID: pid_t = 0

        if gamePID != 0,
           let list = CGWindowListCopyWindowInfo([.optionAll, .excludeDesktopElements],
                                                 kCGNullWindowID) as? [[String: Any]] {
            for info in list {
                let pid = pid_t(((info[kCGWindowOwnerPID as String] as? NSNumber)?.int32Value) ?? 0)
                guard pid == gamePID else { continue }
                guard let layer = (info[kCGWindowLayer as String] as? NSNumber)?.intValue, layer == 0 else { continue }
                let alpha = (info[kCGWindowAlpha as String] as? NSNumber)?.doubleValue ?? 1
                guard alpha > 0.05 else { continue }
                guard let b = info[kCGWindowBounds as String] as? [String: Any] else { continue }
                let x = (b["X"] as? NSNumber)?.doubleValue ?? 0
                let y = (b["Y"] as? NSNumber)?.doubleValue ?? 0
                let w = (b["Width"] as? NSNumber)?.doubleValue ?? 0
                let h = (b["Height"] as? NSNumber)?.doubleValue ?? 0
                let r = CGRect(x: x, y: y, width: w, height: h)
                guard r.width > 300, r.height > 200 else { continue }
                let area = r.width * r.height
                if area > bestArea {
                    bestArea = area
                    best = r
                    bestPID = pid
                }
            }
        }

        guard let cg = best else {
            cachedTitlebar = nil
            cachedTitlebarPID = 0
            onUpdate?(nil, false)
            return
        }
        if bestPID != cachedTitlebarPID {
            cachedTitlebar = nil
            cachedTitlebarPID = bestPID
        }

        // CGWindow bounds are top-left based; NSScreen is bottom-left based.
        // The conversion is relative to the primary display, not whichever
        // screen happens to be first after a display reconfiguration.
        let primary = NSScreen.screens.first(where: { $0.frame.origin == .zero })
            ?? NSScreen.main
            ?? NSScreen.screens.first
        let mainH = primary?.frame.height ?? 900
        let windowCocoa = CGRect(x: cg.origin.x,
                                 y: mainH - cg.origin.y - cg.height,
                                 width: cg.width,
                                 height: cg.height)

        // Native macOS fullscreen puts the game in its own Space and its
        // window covers the whole display. The overlay must use the full
        // screen rect (centred reticle), not the windowed content rect.
        let windowScreen = NSScreen.screens.first {
            $0.frame.intersects(windowCocoa)
        } ?? primary
        let screenFrame = windowScreen?.frame
            ?? CGRect(x: 0, y: 0, width: cg.width, height: cg.height)
        let screenW = windowScreen?.frame.width ?? 0
        let screenH = windowScreen?.frame.height ?? mainH
        if abs(cg.width - screenFrame.width) < 4,
           abs(cg.height - screenFrame.height) < 4 {
            onUpdate?(screenFrame, frontIsGame)
            return
        }

        // The window frame includes the 32 px Catalyst title bar. The game's aim
        // point is the center of the *content*, so ask Accessibility for it and
        // fall back to subtracting the title bar.
        var contentTopLeft: CGRect?
        if bestPID > 0 {
            contentTopLeft = axContentRect(pid: bestPID, cgWindow: cg)
        }

        let cocoa: CGRect
        if let c = contentTopLeft {
            cocoa = CGRect(x: c.origin.x,
                           y: mainH - c.origin.y - c.height,
                           width: c.width,
                           height: c.height)
        } else {
            // Some builds (KBM/Ammar) use a full-size content view: the
            // window size is already the game content, with the traffic
            // lights drawn over it. Only subtract a titlebar when the
            // window aspect shows one.
            let screenAspect: CGFloat = (screenW > 0 && screenH > 0)
                ? screenW / screenH
                : cg.width / max(1, cg.height)
            let windowAspect = cg.width / max(1, cg.height)
            var titlebar: CGFloat = 0
            if abs(cg.width - screenW) < 4 && cg.height >= screenH - 40 {
                titlebar = 0
                cachedTitlebar = 0
            } else if let cached = cachedTitlebar {
                titlebar = cached
            } else {
                // A near-screen-aspect window is the full-size content rect
                // (the new FnMacInstaller/KBM wrappers). A clearly different
                // aspect is the old Catalyst window with a 32 px titlebar.
                if abs(windowAspect - screenAspect) > 0.05 {
                    let impliedContent = cg.width / max(0.1, screenAspect)
                    let inferred = cg.height - impliedContent
                    titlebar = (inferred >= 8 && inferred <= 80) ? inferred : 32
                }
                cachedTitlebar = titlebar
            }
            cocoa = CGRect(x: cg.origin.x,
                           y: windowCocoa.minY,
                           width: cg.width,
                           height: max(50, cg.height - titlebar))
        }

        onUpdate?(cocoa, frontIsGame)
    }
}

private func axWindowEvent(_ observer: AXObserver,
                           _ element: AXUIElement,
                           _ notification: CFString,
                           _ refcon: UnsafeMutableRawPointer?) {
    guard let refcon else { return }
    let tracker = Unmanaged<FortniteWindowTracker>.fromOpaque(refcon).takeUnretainedValue()
    DispatchQueue.main.async { tracker.refreshNow() }
}


    private func axValue(_ el: AXUIElement, _ attr: String) -> CFTypeRef? {
        var value: CFTypeRef?
        let err = AXUIElementCopyAttributeValue(el, attr as CFString, &value)
        return err == .success ? value : nil
    }

    private func axPoint(_ value: CFTypeRef?) -> CGPoint? {
        guard let value, CFGetTypeID(value) == AXValueGetTypeID() else { return nil }
        var p = CGPoint.zero
        guard AXValueGetValue(value as! AXValue, .cgPoint, &p) else { return nil }
        return p
    }

    private func axSize(_ value: CFTypeRef?) -> CGSize? {
        guard let value, CFGetTypeID(value) == AXValueGetTypeID() else { return nil }
        var s = CGSize.zero
        guard AXValueGetValue(value as! AXValue, .cgSize, &s) else { return nil }
        return s
    }

    /// Returns the game content rect in top-left screen coordinates.
    private func axContentRect(pid: pid_t, cgWindow: CGRect) -> CGRect? {
        guard AXIsProcessTrusted() else { return nil }
        let app = AXUIElementCreateApplication(pid)
        guard let winsRef = axValue(app, kAXWindowsAttribute),
              let windows = winsRef as? [AXUIElement] else { return nil }

        for win in windows {
            guard let pos = axPoint(axValue(win, kAXPositionAttribute)),
                  let size = axSize(axValue(win, kAXSizeAttribute)) else { continue }
            guard abs(pos.x - cgWindow.origin.x) < 3,
                  abs(pos.y - cgWindow.origin.y) < 3,
                  abs(size.width - cgWindow.width) < 3,
                  abs(size.height - cgWindow.height) < 3 else { continue }

            guard let childrenRef = axValue(win, kAXChildrenAttribute),
                  let children = childrenRef as? [AXUIElement] else { continue }

            var best: CGRect?
            var bestArea: CGFloat = 0
            for child in children {
                let role = (axValue(child, kAXRoleAttribute) as? String) ?? ""
                guard role == "AXGroup" else { continue }
                guard let cp = axPoint(axValue(child, kAXPositionAttribute)),
                      let cs = axSize(axValue(child, kAXSizeAttribute)) else { continue }
                guard cs.width > cgWindow.width * 0.8,
                      cs.height > cgWindow.height * 0.5 else { continue }
                let area = cs.width * cs.height
                if area > bestArea {
                    bestArea = area
                    best = CGRect(x: cp.x, y: cp.y, width: cs.width, height: cs.height)
                }
            }
            if let best { return best }
        }
        return nil
    }

final class MouseMonitor {
    var onLeftDown: (() -> Void)?
    var onLeftUp: (() -> Void)?
    var onRightDown: (() -> Void)?
    var onRightUp: (() -> Void)?
    var onMove: ((CGFloat) -> Void)?

    private var monitors: [Any] = []

    func start() {
        let mask: NSEvent.EventTypeMask = [.leftMouseDown, .leftMouseUp,
                                           .rightMouseDown, .rightMouseUp,
                                           .mouseMoved]
        if let m = NSEvent.addGlobalMonitorForEvents(matching: mask, handler: { [weak self] event in
            DispatchQueue.main.async {
                switch event.type {
                case .leftMouseDown: self?.onLeftDown?()
                case .leftMouseUp: self?.onLeftUp?()
                case .rightMouseDown: self?.onRightDown?()
                case .rightMouseUp: self?.onRightUp?()
                case .mouseMoved:
                    let s = hypot(event.deltaX, event.deltaY)
                    if s > 0.01 { self?.onMove?(s) }
                default: break
                }
            }
        }) {
            monitors.append(m)
        }
    }

    deinit {
        for m in monitors { NSEvent.removeMonitor(m) }
    }
}
