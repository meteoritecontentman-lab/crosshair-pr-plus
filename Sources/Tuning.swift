import AppKit

/// Writes the legitimate performance/aim profile into Fortnite's own
/// GameUserSettings.ini. It never touches gameplay code, input binds, or
/// anti-cheat state, and it only runs while Fortnite is closed because the
/// game rewrites this file from memory on exit.
enum FortniteTuning {
    struct Result {
        var ok: Bool
        var message: String
    }

    private static let desired: [(String, String)] = [
        ("bUseVSync", "False"),
        ("bMotionBlur", "False"),
        ("sg.ResolutionQuality", "100"),
        ("sg.ViewDistanceQuality", "2"),
        ("sg.TextureQuality", "2"),
        ("sg.PostProcessQuality", "1"),
        ("sg.EffectsQuality", "1"),
        ("sg.ShadowQuality", "1"),
        ("sg.FoliageQuality", "1")
    ]

    static func isGameRunning() -> Bool {
        FortniteApp.isRunning()
    }

    static func settingsURLs() -> [URL] {
        if let url = FortniteContainer.settingsURL() { return [url] }
        // Fallback for unusual container layouts.
        let fm = FileManager.default
        let containers = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first?
            .deletingLastPathComponent()
            .appendingPathComponent("Containers", isDirectory: true)
            ?? URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/Containers")
        guard let dirs = try? fm.contentsOfDirectory(at: containers,
                                                     includingPropertiesForKeys: nil,
                                                     options: [.skipsHiddenFiles]) else { return [] }
        var out: [URL] = []
        for d in dirs {
            let candidate = d.appendingPathComponent("Data/Documents/FortniteGame/Saved/Config/IOS/GameUserSettings.ini")
            if fm.fileExists(atPath: candidate.path) { out.append(candidate) }
        }
        return out
    }

    private static func update(_ text: String, key: String, value: String) -> (String, Bool) {
        var lines = text.components(separatedBy: "\n")
        let prefix = key + "="
        var found = false
        for i in lines.indices where lines[i].hasPrefix(prefix) {
            if lines[i] != prefix + value {
                lines[i] = prefix + value
            }
            found = true
        }
        if !found {
            if lines.last?.isEmpty == false { lines.append("") }
            lines.append(prefix + value)
        }
        return (lines.joined(separator: "\n"), found)
    }

    @discardableResult
    static func apply() -> Result {
        guard !isGameRunning() else {
            return Result(ok: false, message: "Fortnite is running. The game would overwrite these settings; they will be applied automatically when it closes.")
        }
        let urls = settingsURLs()
        guard !urls.isEmpty else {
            return Result(ok: false, message: "Could not find Fortnite's GameUserSettings.ini. macOS may require Full Disk Access for Crosshair Pr+ (menu → Full Disk Access).")
        }
        var messages: [String] = []
        for url in urls {
            guard var text = try? String(contentsOf: url, encoding: .utf8) else { continue }
            let backup = url.deletingLastPathComponent().appendingPathComponent("GameUserSettings.ini.aim-backup")
            if !FileManager.default.fileExists(atPath: backup.path) {
                try? FileManager.default.copyItem(at: url, to: backup)
            }
            for (key, value) in desired {
                text = update(text, key: key, value: value).0
            }
            do {
                try text.write(to: url, atomically: true, encoding: .utf8)
                messages.append(url.lastPathComponent + " updated")
            } catch {
                messages.append("write failed: \(error.localizedDescription)")
            }
        }
        return Result(ok: !messages.isEmpty, message: messages.joined(separator: "\n"))
    }

    static func applyIfClosed() {
        guard !isGameRunning() else { return }
        _ = apply()
    }
}
