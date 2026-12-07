import AppKit

/// Installs a tiny launchd watcher that starts Crosshair Pr+ when Fortnite is
/// running and the app is not. It never launches Fortnite.
enum FortniteAutoLaunch {
    static var supportDir: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
            .appendingPathComponent("CrosshairPrPlus", isDirectory: true)
    }
    static var scriptURL: URL { supportDir.appendingPathComponent("launch-with-fortnite.sh") }
    static var plistURL: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/LaunchAgents/\(Brand.bundleID).watch.plist")
    }

    private static var legacyPlistURLs: [URL] {
        let home = FileManager.default.homeDirectoryForCurrentUser
        return [
            home.appendingPathComponent("Library/LaunchAgents/com.meteorite.FortniteCrosshair.watch.plist"),
            home.appendingPathComponent("Library/LaunchAgents/com.meteorite.FortniteCrosshair.plist")
        ]
    }

    static func isEnabled() -> Bool {
        FileManager.default.fileExists(atPath: plistURL.path)
    }

    /// Remove the old app's helpers so they cannot start a second overlay.
    static func cleanupLegacy() {
        for url in legacyPlistURLs where FileManager.default.fileExists(atPath: url.path) {
            runLaunchctl(["unload", "-w", url.path])
            try? FileManager.default.removeItem(at: url)
        }
    }

    @discardableResult
    static func set(_ enabled: Bool) -> Bool {
        if !enabled {
            runLaunchctl(["unload", "-w", plistURL.path])
            try? FileManager.default.removeItem(at: plistURL)
            try? FileManager.default.removeItem(at: scriptURL)
            return true
        }
        do {
            try FileManager.default.createDirectory(at: supportDir, withIntermediateDirectories: true)
            try FileManager.default.createDirectory(at: plistURL.deletingLastPathComponent(),
                                                    withIntermediateDirectories: true)
            let script = """
            #!/bin/zsh
            # Start Crosshair Pr+ when Fortnite is running.
            if pgrep -f "FortniteClient-IOS-Shipping" >/dev/null 2>&1; then
              if ! pgrep -x "CrosshairPrPlus" >/dev/null 2>&1; then
                APP="/Applications/Crosshair Pr+.app"
                [ -d "$APP" ] || APP="$HOME/Applications/Crosshair Pr+.app"
                [ -d "$APP" ] && open -g "$APP"
              fi
            fi
            """
            try script.write(to: scriptURL, atomically: true, encoding: .utf8)
            try FileManager.default.setAttributes([.posixPermissions: 0o755],
                                                  ofItemAtPath: scriptURL.path)
            let plist: [String: Any] = [
                "Label": "\(Brand.bundleID).watch",
                "ProgramArguments": [scriptURL.path],
                "RunAtLoad": true,
                "StartInterval": 5,
                "StandardOutPath": supportDir.appendingPathComponent("watch.log").path,
                "StandardErrorPath": supportDir.appendingPathComponent("watch.err").path,
                "ProcessType": "Background"
            ]
            let data = try PropertyListSerialization.data(fromPropertyList: plist,
                                                          format: .xml, options: 0)
            try data.write(to: plistURL, options: .atomic)
            runLaunchctl(["unload", "-w", plistURL.path])
            runLaunchctl(["load", "-w", plistURL.path])
            return isEnabled()
        } catch {
            NSLog("[crosshair] auto-launch install failed: \(error)")
            return false
        }
    }

    static func installIfNeeded(_ enabled: Bool) {
        if enabled {
            if !isEnabled() { _ = set(true) }
        } else if isEnabled() {
            _ = set(false)
        }
    }

    private static func runLaunchctl(_ args: [String]) {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/bin/launchctl")
        p.arguments = args
        try? p.run()
        p.waitUntilExit()
    }
}
