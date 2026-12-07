import AppKit

enum FortniteApp {
    static let bundleID = "com.epicgames.FortniteGame.V2PPFGVV2K"

    static func runningApplication() -> NSRunningApplication? {
        NSWorkspace.shared.runningApplications.first { app in
            if app.bundleIdentifier == bundleID { return true }
            return (app.localizedName ?? "") == "Fortnite"
        }
    }

    static func isRunning() -> Bool { runningApplication() != nil }

    static func isFrontmost() -> Bool {
        guard let front = NSWorkspace.shared.frontmostApplication else { return false }
        if front.bundleIdentifier == bundleID { return true }
        return (front.localizedName ?? "") == "Fortnite"
    }
}
