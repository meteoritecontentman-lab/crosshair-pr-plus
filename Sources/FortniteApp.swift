import AppKit
import CoreGraphics

enum FortniteApp {
    static let bundleID = "com.epicgames.FortniteGame"

    static func runningApplication() -> NSRunningApplication? {
        let apps = NSWorkspace.shared.runningApplications

        if let exact = apps.first(where: { $0.bundleIdentifier == bundleID }) {
            return exact
        }
        if let legacy = apps.first(where: {
            ($0.bundleIdentifier ?? "").hasPrefix("com.epicgames.FortniteGame.")
        }) {
            return legacy
        }
        return apps.first { app in
            let id = app.bundleIdentifier ?? ""
            return (app.localizedName ?? "") == "Fortnite"
                && !id.hasPrefix("local.fnmacinstaller")
        }
    }

    static func isRunning() -> Bool { runningApplication() != nil }

    static func isFrontmost() -> Bool {
        guard let game = runningApplication() else { return false }
        let gamePID = game.processIdentifier

        if let front = NSWorkspace.shared.frontmostApplication,
           front.processIdentifier == gamePID {
            return true
        }
        if let front = NSWorkspace.shared.frontmostApplication {
            let id = front.bundleIdentifier ?? ""
            if id == bundleID || id.hasPrefix("com.epicgames.FortniteGame.") {
                return true
            }
        }

        guard let list = CGWindowListCopyWindowInfo([.optionAll, .excludeDesktopElements],
                                                    kCGNullWindowID) as? [[String: Any]] else {
            return false
        }

        var firstVisibleLayerZero: pid_t = 0
        var gameFullscreenOnscreen = false

        for info in list {
            let layer = (info[kCGWindowLayer as String] as? NSNumber)?.intValue ?? -1
            guard layer == 0 else { continue }
            let alpha = (info[kCGWindowAlpha as String] as? NSNumber)?.doubleValue ?? 1
            guard alpha > 0.05 else { continue }
            guard let b = info[kCGWindowBounds as String] as? [String: Any] else { continue }
            let w = (b["Width"] as? NSNumber)?.doubleValue ?? 0
            let h = (b["Height"] as? NSNumber)?.doubleValue ?? 0
            guard w > 300, h > 200 else { continue }

            let owner = pid_t(((info[kCGWindowOwnerPID as String] as? NSNumber)?.int32Value) ?? 0)
            let onscreen = (info[kCGWindowIsOnscreen as String] as? Bool) ?? false

            if onscreen, firstVisibleLayerZero == 0 {
                firstVisibleLayerZero = owner
            }
            if owner == gamePID, onscreen {
                let screenSized = NSScreen.screens.contains {
                    abs($0.frame.width - w) < 4 && abs($0.frame.height - h) < 4
                }
                if screenSized { gameFullscreenOnscreen = true }
            }
        }

        if firstVisibleLayerZero == gamePID { return true }
        if gameFullscreenOnscreen, firstVisibleLayerZero == 0 { return true }
        return false
    }
}
