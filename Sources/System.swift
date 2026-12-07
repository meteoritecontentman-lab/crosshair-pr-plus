import AppKit

enum LaunchAtLogin {
    static var agentURL: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/LaunchAgents/\(Brand.bundleID).plist")
    }

    static func isEnabled() -> Bool {
        FileManager.default.fileExists(atPath: agentURL.path)
    }

    static func set(_ enabled: Bool) -> Bool {
        if enabled {
            guard let exe = Bundle.main.executablePath else { return false }
            let plist: [String: Any] = [
                "Label": Brand.bundleID,
                "ProgramArguments": [exe],
                "RunAtLoad": true,
                "KeepAlive": false,
                "ProcessType": "Interactive"
            ]
            do {
                let data = try PropertyListSerialization.data(fromPropertyList: plist,
                                                              format: .xml,
                                                              options: 0)
                try FileManager.default.createDirectory(at: agentURL.deletingLastPathComponent(),
                                                        withIntermediateDirectories: true)
                try data.write(to: agentURL, options: .atomic)
                runLaunchctl(["unload", "-w", agentURL.path])
                runLaunchctl(["load", "-w", agentURL.path])
                return true
            } catch {
                return false
            }
        } else {
            runLaunchctl(["unload", "-w", agentURL.path])
            try? FileManager.default.removeItem(at: agentURL)
            return true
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

final class ConfigStore {
    static let shared = ConfigStore()

    let dir: URL
    let file: URL
    var config: AppConfig

    private var pendingSave: DispatchWorkItem?

    private init() {
        let base = FileManager.default.urls(for: .applicationSupportDirectory,
                                            in: .userDomainMask).first!
        dir = base.appendingPathComponent("CrosshairPrPlus", isDirectory: true)
        file = dir.appendingPathComponent("config.json")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)

        // Seamless upgrade: import the config from the old
        // Fortnite Crosshair Studio app the first time Crosshair Pr+ runs.
        let legacyFile = base.appendingPathComponent("FortniteCrosshair/config.json")
        let isNewConfig = !FileManager.default.fileExists(atPath: file.path)
        if isNewConfig, let data = try? Data(contentsOf: legacyFile) {
            try? data.write(to: file, options: .atomic)
        }

        if let data = try? Data(contentsOf: file),
           let c = try? JSONDecoder().decode(AppConfig.self, from: data) {
            config = c
        } else {
            config = AppConfig()
            config.style = BuiltinPresets.preset(named: "Fortnite Classic")?.style ?? CrosshairStyle()
        }

        // Old installs always had the watcher installed; keep that behaviour
        // for the first upgraded launch, but let the user turn it off later.
        if isNewConfig {
            let legacyWatch = FileManager.default.homeDirectoryForCurrentUser
                .appendingPathComponent("Library/LaunchAgents/com.meteorite.FortniteCrosshair.watch.plist")
            let legacyScript = base.appendingPathComponent("FortniteCrosshair/launch-with-fortnite.sh")
            if FileManager.default.fileExists(atPath: legacyWatch.path)
                || FileManager.default.fileExists(atPath: legacyScript.path) {
                config.autoLaunch = true
            }
            save()
        }
    }

    func save() {
        pendingSave?.cancel()
        pendingSave = nil
        do {
            let data = try JSONEncoder().encode(config)
            try data.write(to: file, options: .atomic)
        } catch {
            NSLog("[crosshair] failed to save config: \(error)")
        }
    }

    /// Debounced save for continuous controls such as the Aim-size slider.
    func saveSoon() {
        pendingSave?.cancel()
        let work = DispatchWorkItem { [weak self] in self?.save() }
        pendingSave = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35, execute: work)
    }

    func flush() {
        save()
    }

    var allPresets: [CrosshairPreset] {
        BuiltinPresets.all + config.presets
    }

    func applyPreset(named name: String) {
        if let p = allPresets.first(where: { $0.name == name }) {
            config.style = p.style
            config.selectedPreset = name
            save()
        }
    }
}
