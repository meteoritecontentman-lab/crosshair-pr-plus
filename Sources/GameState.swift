import AppKit

/// Tracks whether Fortnite is in the frontend/lobby or in a match by reading
/// the game's own HUD state transitions from FortniteGame.log.
final class GameStateWatcher {
    private(set) var inLobby = true
    /// True only when the log could actually be read. Without Full Disk
    /// Access macOS hides other apps' containers, so this stays false and
    /// the overlay must not assume "lobby".
    private(set) var isAvailable = false
    var onChange: ((Bool) -> Void)?

    private var timer: Timer?
    private var fileURL: URL?
    private var offset: UInt64 = 0

    init() {
        fileURL = FortniteContainer.logURL()
        if let url = fileURL,
           let size = try? FileManager.default.attributesOfItem(atPath: url.path)[.size] as? UInt64 {
            let start = size > 8_000_000 ? size - 8_000_000 : 0
            offset = start
            if let h = try? FileHandle(forReadingFrom: url) {
                try? h.seek(toOffset: start)
                let data = h.readDataToEndOfFile()
                try? h.close()
                isAvailable = true
                apply(data, initial: true)
            }
        }
        timer = Timer.scheduledTimer(withTimeInterval: 0.6, repeats: true) { [weak self] _ in
            self?.poll()
        }
        if let t = timer { RunLoop.main.add(t, forMode: .common) }
    }

    deinit { timer?.invalidate() }

    private func poll() {
        guard let url = fileURL ?? FortniteContainer.logURL() else { return }
        fileURL = url
        guard let attrs = try? FileManager.default.attributesOfItem(atPath: url.path),
              let size = attrs[.size] as? UInt64 else { return }
        if size < offset { offset = 0 }
        guard size > offset, let h = try? FileHandle(forReadingFrom: url) else { return }
        try? h.seek(toOffset: offset)
        let data = h.readDataToEndOfFile()
        try? h.close()
        offset = size
        isAvailable = true
        guard !data.isEmpty else { return }
        apply(data, initial: false)
    }

    private func apply(_ data: Data, initial: Bool) {
        let text = String(decoding: data, as: UTF8.self)
        var state: Bool?
        for line in text.split(separator: "\n", omittingEmptySubsequences: true) {
            guard line.contains("New HUD Widget loaded for UI state") else { continue }
            let s = String(line)
            if s.contains("UI.State.Athena.BattleRoyale") || s.contains("[AthenaHUD") {
                state = false
            } else if s.contains("UI.State.Athena.Frontend")
                        || s.contains("UI.State.Startup.Login")
                        || s.contains("[AthenaFrontend")
                        || s.contains("[LoginScreen") {
                state = true
            } else if s.contains("is None") {
                continue
            }
        }
        guard let newState = state, newState != inLobby else { return }
        inLobby = newState
        let value = inLobby
        DispatchQueue.main.async { [weak self] in self?.onChange?(value) }
    }
}
