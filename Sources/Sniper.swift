import AppKit

/// Watches Fortnite's local log for the weapon named by the reticle reload
/// indicator. That line is emitted for the local player's equipped weapon, so
/// it can recognise a sniper without touching game memory.
final class SniperWatcher {
    private(set) var isSniper = false
    var onChange: ((Bool) -> Void)?

    private var timer: Timer?
    private var fileURL: URL?
    private var offset: UInt64 = 0
    private var tail = Data()
    private let formatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy.MM.dd-HH.mm.ss"
        f.timeZone = TimeZone(secondsFromGMT: 0)
        f.locale = Locale(identifier: "en_US_POSIX")
        return f
    }()

    init() {
        fileURL = FortniteContainer.logURL()
        if let url = fileURL, let size = try? FileManager.default.attributesOfItem(atPath: url.path)[.size] as? UInt64 {
            let start = size > 512_000 ? size - 512_000 : 0
            offset = start
            if let h = try? FileHandle(forReadingFrom: url) {
                try? h.seek(toOffset: start)
                tail = h.readDataToEndOfFile()
                try? h.close()
                scan(tail, initial: true)
            }
        }
        timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            self?.poll()
        }
        if let t = timer { RunLoop.main.add(t, forMode: .common) }
    }

    deinit { timer?.invalidate() }

    func reset() {
        guard isSniper else { return }
        isSniper = false
        DispatchQueue.main.async { [weak self] in self?.onChange?(false) }
    }

    private func poll() {
        guard let url = fileURL ?? FortniteContainer.logURL() else {
            reset()
            return
        }
        fileURL = url
        guard let attrs = try? FileManager.default.attributesOfItem(atPath: url.path),
              let size = attrs[.size] as? UInt64 else { return }
        if size < offset {
            offset = 0
            tail.removeAll()
            reset()
        }
        guard size > offset, let h = try? FileHandle(forReadingFrom: url) else { return }
        try? h.seek(toOffset: offset)
        let data = h.readDataToEndOfFile()
        try? h.close()
        offset = size
        guard !data.isEmpty else { return }
        scan(data, initial: false)
    }

    private func scan(_ data: Data, initial: Bool) {
        let text = String(decoding: data, as: UTF8.self)
        var changed = false
        for line in text.split(separator: "\n", omittingEmptySubsequences: true) {
            guard line.contains("LogFortReticleReload") else { continue }
            if initial, !isRecent(String(line)) { continue }
            guard let cls = weaponClass(in: String(line)) else { continue }
            let sniper = SniperWatcher.isSniperClass(cls)
            if sniper != isSniper {
                isSniper = sniper
                changed = true
            }
        }
        if changed {
            let value = isSniper
            DispatchQueue.main.async { [weak self] in self?.onChange?(value) }
        }
    }

    private func isRecent(_ line: String) -> Bool {
        guard let open = line.firstIndex(of: "["),
              let close = line[open...].firstIndex(of: "]") else { return false }
        let stamp = String(line[line.index(after: open)..<close])
        // [2026.12.01-16.39.40:123] -> 2026.12.01-16.39.40
        let pieces = stamp.split(separator: ":")
        guard pieces.count >= 2 else { return false }
        let datePart = pieces.dropLast().joined(separator: ":")
        guard let date = formatter.date(from: datePart) else { return false }
        return abs(date.timeIntervalSinceNow) < 180
    }

    private func weaponClass(in line: String) -> String? {
        let pattern = #"B_[A-Za-z0-9_]+"#
        guard let re = try? NSRegularExpression(pattern: pattern) else { return nil }
        let ns = line as NSString
        let matches = re.matches(in: line, range: NSRange(location: 0, length: ns.length))
        for m in matches {
            let s = ns.substring(with: m.range)
            if s.contains("Athena") || s.contains("_C_") { return s }
        }
        return matches.first.map { ns.substring(with: $0.range) }
    }

    private static func isSniperClass(_ cls: String) -> Bool {
        let c = cls.lowercased()
        return c.contains("sniper") || c.contains("huntingrifle") || c.contains("marksman")
            || c.contains("dmr") || c.contains("railgun")
    }
}
