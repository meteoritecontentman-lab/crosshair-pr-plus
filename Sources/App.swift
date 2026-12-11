import AppKit
import ApplicationServices

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let store = ConfigStore.shared
    private var overlay: OverlayController!
    private var tracker: FortniteWindowTracker!
    private var mouse: MouseMonitor!
    private var sniperWatcher: SniperWatcher!
    private var gameStateWatcher: GameStateWatcher!
    private var previewInLobby = false
    private var lastGameFrame: CGRect?
    private var lastGameFront = false
    private var builder: BuilderWindowController?
    private var statusItem: NSStatusItem!
    private let hotkeys = GlobalHotkeys.shared
    private var refreshTimer: Timer?
    private var inputTimer: Timer?

    private var toggleItem: NSMenuItem!
    private var launchItem: NSMenuItem!
    private var autoLaunchItem: NSMenuItem!
    private var lobbyItem: NSMenuItem!
    private var bloomItem: NSMenuItem!
    private var fortniteStatusItem: NSMenuItem!
    private var stateItem: NSMenuItem!
    private var lastGameRunning = false
    private var lastVisibilityLog = ""

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Single instance: the login item, the Fortnite watcher and a manual
        // launch must never stack two overlays.
        let otherInstance = NSRunningApplication
            .runningApplications(withBundleIdentifier: Brand.bundleID)
            .first { $0.processIdentifier != getpid() }
        let isToolMode = CommandLine.arguments.contains("--screenshot")
            || CommandLine.arguments.contains("--diagnose")
        if otherInstance != nil && !isToolMode {
            NSApp.terminate(nil)
            return
        }

        overlay = OverlayController(style: store.config.style)
        overlay.enabled = store.config.enabled
        overlay.aimScale = CGFloat(store.config.aimScale ?? 0.55)

        tracker = FortniteWindowTracker()
        tracker.onUpdate = { [weak self] rect, front in
            guard let self else { return }
            self.lastGameFrame = rect
            self.lastGameFront = front
            self.updateOverlayVisibility()
        }
        tracker.start()

        previewInLobby = store.config.previewInLobby ?? false
        gameStateWatcher = GameStateWatcher()
        gameStateWatcher.onChange = { [weak self] lobby in
            NSLog("[crosshair] lobby=%@", lobby ? "yes" : "no")
            self?.updateOverlayVisibility()
        }

        mouse = MouseMonitor()
        mouse.onLeftDown = { [weak self] in self?.overlay.setFiring(true) }
        mouse.onLeftUp = { [weak self] in self?.overlay.setFiring(false) }
        mouse.onRightDown = { [weak self] in
            self?.overlay.setADS(true)
            self?.updateSniperState()
        }
        mouse.onRightUp = { [weak self] in
            self?.overlay.setADS(false)
            self?.updateSniperState()
        }
        mouse.onMove = { [weak self] speed in self?.overlay.addMovementBloom(speed) }
        mouse.start()

        sniperWatcher = SniperWatcher()
        sniperWatcher.onChange = { [weak self] _ in self?.updateSniperState() }
        updateSniperState()
        NotificationCenter.default.addObserver(forName: .crosshairConfigChanged,
                                               object: nil, queue: .main) { [weak self] _ in
            self?.updateSniperState()
        }

        setupStatusItem()
        setupHotkeys()
        FortniteAutoLaunch.cleanupLegacy()
        FortniteAutoLaunch.installIfNeeded(store.config.autoLaunch)
        if store.config.launchAtLogin {
            if !LaunchAtLogin.isEnabled() { _ = LaunchAtLogin.set(true) }
        } else if LaunchAtLogin.isEnabled() {
            _ = LaunchAtLogin.set(false)
        }

        // Native fullscreen lives in a separate Space. Re-assert the
        // overlay's Space flags and re-track immediately when it changes.
        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.activeSpaceDidChangeNotification,
            object: nil, queue: .main
        ) { [weak self] _ in
            self?.overlay.reassertSpace()
            self?.tracker.refreshNow()
        }
        NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil, queue: .main
        ) { [weak self] _ in
            self?.overlay.reassertSpace()
            self?.tracker.refreshNow()
        }
        // Start false so the first refresh treats an already-running game as a
        // fresh launch and re-centres the crosshair.
        lastGameRunning = false

        refreshTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            self?.refreshMenu()
        }
        if let t = refreshTimer { RunLoop.main.add(t, forMode: .common) }

        inputTimer = Timer.scheduledTimer(withTimeInterval: 0.2, repeats: true) { [weak self] _ in
            guard let self else { return }
            let rightDown = CGEventSource.buttonState(.combinedSessionState, button: .right)
            if rightDown != self.overlay.isADS {
                self.overlay.setADS(rightDown)
                self.updateSniperState()
            }
        }
        if let t = inputTimer { RunLoop.main.add(t, forMode: .common) }
        refreshMenu()

        // Accessibility is optional (bloom/mouse effects only). Do not
        // prompt on first launch; the menu item requests it when needed.

        FortniteTuning.applyIfClosed()

        if !UserDefaults.standard.bool(forKey: "didShowBuilder") {
            UserDefaults.standard.set(true, forKey: "didShowBuilder")
            DispatchQueue.main.async { [weak self] in self?.openBuilder() }
        }

        // Release tooling: render the builder to a PNG without needing
        // Screen Recording permission.
        if let index = CommandLine.arguments.firstIndex(of: "--screenshot"),
           index + 1 < CommandLine.arguments.count {
            let path = CommandLine.arguments[index + 1]
            DispatchQueue.main.async { [weak self] in self?.openBuilder() }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
                self?.exportBuilderScreenshot(to: path)
            }
        }

        if CommandLine.arguments.contains("--diagnose") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
                guard let self else { return }
                let front = NSWorkspace.shared.frontmostApplication
                print("frontmost=\(front?.localizedName ?? "-") id=\(front?.bundleIdentifier ?? "-")")
                if let app = FortniteApp.runningApplication() {
                    print("game=\(app.processIdentifier) id=\(app.bundleIdentifier ?? "-") name=\(app.localizedName ?? "-") active=\(app.isActive)")
                } else {
                    print("game=nil")
                }
                if let url = FortniteContainer.logURL() {
                    print("log=\(url.path) readable=\(FileManager.default.isReadableFile(atPath: url.path))")
                } else {
                    print("log=nil")
                }
                print("inLobby=\(self.gameStateWatcher?.inLobby ?? true)")
                print("frame=\(self.lastGameFrame.map(NSStringFromRect) ?? "nil") front=\(self.lastGameFront)")
                NSApp.terminate(nil)
            }
        }
    }

    private func exportBuilderScreenshot(to path: String) {
        guard let window = builder?.window else {
            NSApp.terminate(nil)
            return
        }
        // Capture our own window. CGWindowListCreateImage needs Screen
        // Recording for other apps, but not for the caller's window.
        let windowID = CGWindowID(window.windowNumber)
        if let cgImage = CGWindowListCreateImage(.null,
                                                 .optionIncludingWindow,
                                                 windowID,
                                                 [.boundsIgnoreFraming, .bestResolution]) {
            let rep = NSBitmapImageRep(cgImage: cgImage)
            if let data = rep.representation(using: .png, properties: [:]) {
                try? data.write(to: URL(fileURLWithPath: path))
                NSLog("[crosshair] wrote window screenshot to %@", path)
                NSApp.terminate(nil)
                return
            }
        }
        // Fallback: render the view hierarchy.
        guard let view = window.contentView,
              let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) else {
            NSApp.terminate(nil)
            return
        }
        view.cacheDisplay(in: view.bounds, to: rep)
        if let data = rep.representation(using: .png, properties: [:]) {
            try? data.write(to: URL(fileURLWithPath: path))
            NSLog("[crosshair] wrote cached builder screenshot to %@", path)
        }
        NSApp.terminate(nil)
    }

    func applicationWillTerminate(_ notification: Notification) {
        inputTimer?.invalidate()
        refreshTimer?.invalidate()
        store.flush()
        hotkeys.unregister()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        openBuilder()
        return true
    }

    // MARK: - Menu

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = statusItem.button {
            if let img = NSImage(systemSymbolName: "scope", accessibilityDescription: "Crosshair") {
                img.isTemplate = true
                button.image = img
            } else {
                button.title = "✛"
            }
        }

        let menu = NSMenu()
        menu.autoenablesItems = false

        fortniteStatusItem = NSMenuItem(title: "Fortnite: checking…", action: nil, keyEquivalent: "")
        fortniteStatusItem.isEnabled = false
        menu.addItem(fortniteStatusItem)

        stateItem = NSMenuItem(title: "Game state: checking…", action: nil, keyEquivalent: "")
        stateItem.isEnabled = false
        menu.addItem(stateItem)

        let toggle = NSMenuItem(title: "Crosshair: On", action: #selector(toggleOverlay), keyEquivalent: "x")
        toggle.keyEquivalentModifierMask = [.command, .shift]
        toggle.target = self
        menu.addItem(toggle)
        toggleItem = toggle

        let lobby = NSMenuItem(title: "Preview Crosshair in Lobby", action: #selector(toggleLobbyPreview), keyEquivalent: "")
        lobby.target = self
        menu.addItem(lobby)
        lobbyItem = lobby

        let bloom = NSMenuItem(title: "Bloom: Off", action: #selector(toggleBloom), keyEquivalent: "")
        bloom.target = self
        menu.addItem(bloom)
        bloomItem = bloom

        let builderItem = NSMenuItem(title: "Open Builder…", action: #selector(openBuilder), keyEquivalent: "b")
        builderItem.keyEquivalentModifierMask = [.command, .shift]
        builderItem.target = self
        menu.addItem(builderItem)

        let next = NSMenuItem(title: "Next Preset", action: #selector(nextPreset), keyEquivalent: "n")
        next.keyEquivalentModifierMask = [.command, .shift]
        next.target = self
        menu.addItem(next)

        let prev = NSMenuItem(title: "Previous Preset", action: #selector(previousPreset), keyEquivalent: "p")
        prev.keyEquivalentModifierMask = [.command, .shift]
        prev.target = self
        menu.addItem(prev)

        let bigger = NSMenuItem(title: "Size +", action: #selector(sizeUp), keyEquivalent: "=")
        bigger.keyEquivalentModifierMask = [.command, .shift]
        bigger.target = self
        menu.addItem(bigger)

        let smaller = NSMenuItem(title: "Size −", action: #selector(sizeDown), keyEquivalent: "-")
        smaller.keyEquivalentModifierMask = [.command, .shift]
        smaller.target = self
        menu.addItem(smaller)

        let recenter = NSMenuItem(title: "Recenter", action: #selector(recenter), keyEquivalent: "0")
        recenter.keyEquivalentModifierMask = [.command, .shift]
        recenter.target = self
        menu.addItem(recenter)

        let refresh = NSMenuItem(title: "Refresh Overlay", action: #selector(refreshOverlay), keyEquivalent: "")
        refresh.target = self
        menu.addItem(refresh)

        let fullscreen = NSMenuItem(title: "Fullscreen Help…", action: #selector(showFullscreenHelp), keyEquivalent: "")
        fullscreen.target = self
        menu.addItem(fullscreen)

        menu.addItem(.separator())

        let tune = NSMenuItem(title: "Reapply Aim / Performance Settings", action: #selector(reapplyAimSettings), keyEquivalent: "")
        tune.target = self
        menu.addItem(tune)

        let auto = NSMenuItem(title: "Launch with Fortnite", action: #selector(toggleAutoLaunch), keyEquivalent: "")
        auto.target = self
        menu.addItem(auto)
        autoLaunchItem = auto

        let launch = NSMenuItem(title: "Launch at Login", action: #selector(toggleLaunchAtLogin), keyEquivalent: "")
        launch.target = self
        menu.addItem(launch)
        launchItem = launch

        let perm = NSMenuItem(title: "Accessibility / Permissions…", action: #selector(openAccessibility), keyEquivalent: "")
        perm.target = self
        menu.addItem(perm)

        let fda = NSMenuItem(title: "Full Disk Access (lobby & sniper detection)…", action: #selector(openFullDiskAccess), keyEquivalent: "")
        fda.target = self
        menu.addItem(fda)

        menu.addItem(.separator())

        let about = NSMenuItem(title: "About \(Brand.name)…", action: #selector(showAbout), keyEquivalent: "")
        about.target = self
        menu.addItem(about)

        let github = NSMenuItem(title: "Crosshair Pr+ on GitHub", action: #selector(openGitHub), keyEquivalent: "")
        github.target = self
        menu.addItem(github)

        let quit = NSMenuItem(title: "Quit \(Brand.name)", action: #selector(quit), keyEquivalent: "q")
        quit.target = self
        menu.addItem(quit)

        statusItem.menu = menu
    }

    private func refreshMenu() {
        toggleItem?.title = "Crosshair: \(store.config.enabled ? "On" : "Off")"
        toggleItem?.state = store.config.enabled ? .on : .off
        launchItem?.state = LaunchAtLogin.isEnabled() ? .on : .off
        autoLaunchItem?.state = store.config.autoLaunch ? .on : .off
        lobbyItem?.state = previewInLobby ? .on : .off
        lobbyItem?.title = "Preview Crosshair in Lobby: \(previewInLobby ? "On" : "Off")"
        let bloomOn = store.config.style.bloomEnabled ?? false
        bloomItem?.state = bloomOn ? .on : .off
        bloomItem?.title = "Bloom: \(bloomOn ? "On" : "Off")"
        let running = FortniteApp.isRunning()
        fortniteStatusItem?.title = running ? "Fortnite: running" : "Fortnite: not running"
        let lobby = gameStateWatcher?.inLobby ?? true
        let lobbyKnown = gameStateWatcher?.isAvailable ?? false
        if running {
            stateItem?.title = lobbyKnown
                ? (lobby ? "Game state: Lobby" : "Game state: In match")
                : "Game state: unknown · grant Full Disk Access"
        } else {
            stateItem?.title = "Game state: —"
        }

        // Fresh Fortnite launch: re-centre automatically. The overlay is
        // aligned to the game's content rect, so zero is the correct aim point.
        if running && !lastGameRunning {
            if store.config.style.offsetX != 0 || store.config.style.offsetY != 0 {
                store.config.style.offsetX = 0
                store.config.style.offsetY = 0
                overlay.style = store.config.style
                store.save()
                NSLog("[crosshair] auto-centre on Fortnite launch")
            }
        }

        // If the game rewrites GameUserSettings.ini on exit, re-apply the
        // aim/performance profile once it is closed.
        if lastGameRunning && !running {
            overlay.resetInputState()
            sniperWatcher?.reset()
            overlay.setSniperScoped(false)
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
                FortniteTuning.applyIfClosed()
            }
        }
        lastGameRunning = running
    }

    @objc private func toggleOverlay() {
        store.config.enabled.toggle()
        overlay.enabled = store.config.enabled
        overlay.style = store.config.style
        sniperWatcher?.reset()
        overlay.setSniperScoped(false)
        if store.config.enabled {
            updateOverlayVisibility()
        } else {
            overlay.hide()
        }
        store.save()
        refreshMenu()
    }

    @objc private func openBuilder() {
        if builder == nil {
            builder = BuilderWindowController(store: store, overlay: overlay)
        }
        builder?.showWindow(nil)
        builder?.window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        refreshMenu()
    }

    @objc private func nextPreset() { cyclePreset(forward: true) }
    @objc private func previousPreset() { cyclePreset(forward: false) }

    private func cyclePreset(forward: Bool) {
        let presets = store.allPresets
        guard !presets.isEmpty else { return }
        let current = presets.firstIndex { $0.name == store.config.selectedPreset } ?? 0
        let next = forward ? (current + 1) % presets.count : (current - 1 + presets.count) % presets.count
        store.applyPreset(named: presets[next].name)
        overlay.style = store.config.style
        NotificationCenter.default.post(name: .crosshairEquippedChanged, object: nil)
        refreshMenu()
    }

    @objc private func sizeUp() { changeSize(by: 0.05) }
    @objc private func sizeDown() { changeSize(by: -0.05) }

    private func changeSize(by delta: Double) {
        store.config.style.scale = min(3, max(0.4, store.config.style.scale + delta))
        overlay.style = store.config.style
        store.save()
        NotificationCenter.default.post(name: .crosshairEquippedChanged, object: nil)
    }

    @objc private func recenter() {
        store.config.style.offsetX = 0
        store.config.style.offsetY = 0
        overlay.style = store.config.style
        store.save()
        NotificationCenter.default.post(name: .crosshairEquippedChanged, object: nil)
    }

    @objc private func refreshOverlay() {
        sniperWatcher?.reset()
        overlay.setSniperScoped(false)
        tracker.refreshNow()
        overlay.reassertSpace()
        updateOverlayVisibility()
    }

    @objc private func showFullscreenHelp() {
        alert("Fullscreen",
              """
              Crosshair Pr+ works over native macOS fullscreen and borderless/windowed fullscreen.

              Native fullscreen (green button or ⌃⌘F) puts the game in its own Space. Crosshair Pr+ follows that Space and sits above the game.

              Exclusive fullscreen — where the game takes over the display — cannot be overlaid by any Mac app. If the crosshair disappears in that mode, switch Fortnite to Windowed Fullscreen / Borderless in its display settings.

              If the overlay is ever missing after a Space change, choose Refresh Overlay or press ⌘⇧X twice.
              """)
    }

    @objc private func reapplyAimSettings() {
        if FortniteTuning.isGameRunning() {
            alert("Fortnite is running",
                  "The game rewrites GameUserSettings.ini when it exits, so these settings are applied automatically after it closes. Use this menu item when Fortnite is not running to apply them immediately.")
            return
        }
        let result = FortniteTuning.apply()
        alert(result.ok ? "Aim / performance settings applied" : "Could not apply settings",
              result.message)
    }

    @objc private func toggleBloom() {
        let on = !(store.config.style.bloomEnabled ?? false)
        store.config.style.bloomEnabled = on
        overlay.style = store.config.style
        store.save()
        NotificationCenter.default.post(name: .crosshairEquippedChanged, object: nil)
        refreshMenu()
    }

    @objc private func toggleLobbyPreview() {
        previewInLobby.toggle()
        store.config.previewInLobby = previewInLobby
        store.save()
        refreshMenu()
        updateOverlayVisibility()
    }

    @objc private func toggleAutoLaunch() {
        let enable = !store.config.autoLaunch
        store.config.autoLaunch = enable
        if FortniteAutoLaunch.set(enable) {
            store.save()
        } else {
            store.config.autoLaunch = !enable
            alert("Could not update auto-launch",
                  "The launch agent could not be installed. Check ~/Library/LaunchAgents permissions.")
        }
        refreshMenu()
    }

    private func updateOverlayVisibility() {
        guard let rect = lastGameFrame, lastGameFront else {
            sniperWatcher?.reset()
            overlay.setSniperScoped(false)
            overlay.hide()
            return
        }
        let lobbyKnown = gameStateWatcher?.isAvailable ?? false
        let inLobby = gameStateWatcher?.inLobby ?? false
        // If the log is unreadable (no Full Disk Access), never hide the
        // crosshair: showing it is the safe default.
        let show = previewInLobby || !lobbyKnown || !inLobby
        let desc = "rect=\(NSStringFromRect(rect)) front=\(lastGameFront) known=\(lobbyKnown) lobby=\(inLobby) show=\(show)"
        if desc != lastVisibilityLog {
            NSLog("[crosshair] visibility %@", desc)
            lastVisibilityLog = desc
        }
        if show {
            overlay.update(frame: rect)
            overlay.show()
        } else {
            overlay.hide()
        }
    }

    private func updateSniperState() {
        let enabled = store.config.hideSniperADS ?? true
        let hide = enabled && overlay.isADS && (sniperWatcher?.isSniper ?? false)
        NSLog("[crosshair] sniper=%@ ads=%@ hide=%@",
              (sniperWatcher?.isSniper ?? false) ? "yes" : "no",
              overlay.isADS ? "yes" : "no",
              hide ? "yes" : "no")
        overlay.setSniperScoped(hide)
    }

    @objc private func toggleLaunchAtLogin() {
        let enable = !LaunchAtLogin.isEnabled()
        if LaunchAtLogin.set(enable) {
            store.config.launchAtLogin = enable
            store.save()
        }
        refreshMenu()
    }

    @objc private func openAccessibility() {
        let opts = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(opts)
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    @objc private func openFullDiskAccess() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles") {
            NSWorkspace.shared.open(url)
        }
    }

    @objc private func openGitHub() {
        if let url = URL(string: Brand.github) {
            NSWorkspace.shared.open(url)
        }
    }

    @objc private func showAbout() {
        alert("\(Brand.name) \(Brand.version)",
              """
              \(Brand.tagline)

              \(Brand.credit)

              • \(Brand.presetCount) built-in crosshairs, including the Pr+ Pro pack.
              • Click-through, always on top, hidden from screen capture.
              • Live builder with shape, colors, gap/length/thickness, dot, circle, outline, outer lines, rotation, opacity and scale.
              • Global hotkeys work without Accessibility. Bloom and movement effects use the mouse monitor and may ask for it.
              • Hides automatically in the lobby when Fortnite's log is readable; "Preview Crosshair in Lobby" forces it there. Without Full Disk Access the log is private, so the crosshair stays visible (safe default).
              • Hides while scoped with a sniper when Fortnite's log is readable (uses the reticle log).
              • Auto-centres on Fortnite's content rect at every launch.
              • Launch with Fortnite and Launch at Login are opt-in.

              Hotkeys: ⌘⇧B builder, ⌘⇧X crosshair, ⌘⇧N/⌘⇧P presets, ⌘⇧= / ⌘⇧- size, ⌘⇧0 recenter.

              \(Brand.github)
              """)
    }

    private func alert(_ title: String, _ text: String) {
        let a = NSAlert()
        a.messageText = title
        a.informativeText = text
        a.addButton(withTitle: "OK")
        a.runModal()
    }

    @objc private func quit() {
        store.save()
        NSApp.terminate(nil)
    }

    // MARK: - Hotkeys

    private func setupHotkeys() {
        hotkeys.onAction = { [weak self] id in
            guard let self else { return }
            switch id {
            case 1: self.openBuilder()
            case 2: self.toggleOverlay()
            case 3: self.nextPreset()
            case 4: self.previousPreset()
            case 5: self.sizeUp()
            case 6: self.sizeDown()
            case 7: self.recenter()
            default: break
            }
        }
        hotkeys.register()
    }
}
