import Foundation

/// Locates the real Fortnite data container instead of blindly taking the
/// first container that happens to contain a FortniteGame log. Multiple
/// side-loaded builds leave several containers behind, and watching the
/// wrong one silently breaks lobby and sniper detection.
enum FortniteContainer {
    static let bundlePrefix = "com.epicgames.FortniteGame"

    static func containerURL() -> URL? {
        let fm = FileManager.default
        let containers = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first?
            .deletingLastPathComponent()
            .appendingPathComponent("Containers", isDirectory: true)
            ?? URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/Containers")

        guard let dirs = try? fm.contentsOfDirectory(at: containers,
                                                     includingPropertiesForKeys: nil,
                                                     options: [.skipsHiddenFiles]) else {
            return nil
        }

        var matches: [URL] = []
        var fallback: URL?
        for dir in dirs {
            let metadata = dir.appendingPathComponent(".com.apple.containermanagerd.metadata.plist")
            if let data = try? Data(contentsOf: metadata),
               let plist = try? PropertyListSerialization.propertyList(from: data,
                                                                       options: [],
                                                                       format: nil) as? [String: Any],
               let identifier = plist["MCMMetadataIdentifier"] as? String,
               identifier.hasPrefix(bundlePrefix) {
                matches.append(dir)
                continue
            }
            if fallback == nil {
                let log = dir.appendingPathComponent("Data/Documents/FortniteGame/Saved/Logs/FortniteGame.log")
                if fm.fileExists(atPath: log.path) { fallback = dir }
            }
        }

        if matches.count > 1 {
            // Several side-loaded builds: prefer the container whose log was
            // written most recently.
            matches.sort { a, b in
                let la = a.appendingPathComponent("Data/Documents/FortniteGame/Saved/Logs/FortniteGame.log")
                let lb = b.appendingPathComponent("Data/Documents/FortniteGame/Saved/Logs/FortniteGame.log")
                let da = (try? la.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
                let db = (try? lb.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
                return da > db
            }
        }
        return matches.first ?? fallback
    }

    static func dataURL() -> URL? {
        containerURL()?.appendingPathComponent("Data", isDirectory: true)
    }

    static func logURL() -> URL? {
        guard let data = dataURL() else { return nil }
        let url = data.appendingPathComponent("Documents/FortniteGame/Saved/Logs/FortniteGame.log")
        return FileManager.default.fileExists(atPath: url.path) ? url : nil
    }

    static func settingsURL() -> URL? {
        guard let data = dataURL() else { return nil }
        let url = data.appendingPathComponent("Documents/FortniteGame/Saved/Config/IOS/GameUserSettings.ini")
        return FileManager.default.fileExists(atPath: url.path) ? url : nil
    }
}
