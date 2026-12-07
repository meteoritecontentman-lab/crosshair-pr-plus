import AppKit
import CoreGraphics

enum FortniteApp {
    static let bundleID = "com.epicgames.FortniteGame.V2PPFGVV2K"

    static func runningApplication() -> NSRunningApplication? {
        NSWorkspace.shared.runningApplications.first { app in
            if app.bundleIdentifier == bundleID { return true }
            return (app.localizedName ?? "") == "Fortnite"
        }
    }

    static func isRunning() -> Bool { runningApplication() != nil }

    /// True when the game is visually frontmost.
    ///
    /// `NSWorkspace.frontmostApplication` is unreliable in native fullscreen:
    /// macOS can report a helper (StoreKit's `storeuid`, for example) as
    /// frontmost while the game's fullscreen Space is the one on screen.
    /// A fullscreen game window is `kCGWindowIsOnscreen == true` only while
    /// its Space is active, so combine that with the front-to-back window
    /// order for windowed mode.
    static func isFrontmost() -> Bool {
        if let front = NSWorkspace.shared.frontmostApplication {
            if front.bundleIdentifier == bundleID { return true }
            if (front.localizedName ?? "") == "Fortnite" { return true }
        }

        guard let game = runningApplication() else { return false }
        let gamePID = game.processIdentifier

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
        // Native fullscreen: the game's Space is active (its window is
        // onscreen) and no other app window is above it.
        if gameFullscreenOnscreen, firstVisibleLayerZero == 0 { return true }
        return false
    }
}
