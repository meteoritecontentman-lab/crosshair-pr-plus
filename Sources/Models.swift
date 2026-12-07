import AppKit

struct CodableColor: Codable, Equatable {
    var r: Double
    var g: Double
    var b: Double
    var a: Double

    init(r: Double, g: Double, b: Double, a: Double = 1) {
        self.r = r; self.g = g; self.b = b; self.a = a
    }

    init(_ color: NSColor) {
        let c = color.usingColorSpace(.sRGB) ?? NSColor.white
        self.init(r: Double(c.redComponent),
                  g: Double(c.greenComponent),
                  b: Double(c.blueComponent),
                  a: Double(c.alphaComponent))
    }

    var nsColor: NSColor {
        NSColor(srgbRed: CGFloat(r), green: CGFloat(g), blue: CGFloat(b), alpha: CGFloat(a))
    }

    static let white   = CodableColor(r: 1, g: 1, b: 1)
    static let black   = CodableColor(r: 0, g: 0, b: 0)
    static let green   = CodableColor(r: 0.10, g: 1.0, b: 0.25)
    static let cyan    = CodableColor(r: 0.0, g: 0.92, b: 1.0)
    static let red     = CodableColor(r: 1.0, g: 0.18, b: 0.18)
    static let pink    = CodableColor(r: 1.0, g: 0.30, b: 0.75)
    static let yellow  = CodableColor(r: 1.0, g: 0.85, b: 0.15)
    static let orange  = CodableColor(r: 1.0, g: 0.55, b: 0.10)
    static let gold    = CodableColor(r: 1.0, g: 0.78, b: 0.25)
    static let blue    = CodableColor(r: 0.20, g: 0.55, b: 1.0)
    static let purple  = CodableColor(r: 0.65, g: 0.35, b: 1.0)
    static let gray    = CodableColor(r: 0.65, g: 0.65, b: 0.65)
}

enum CrosshairShape: String, Codable, CaseIterable {
    case cross, dot, circle, tStyle, chevron, x, brackets, triangle, square, hybrid, triple, quad, diamond, arrows

    var title: String {
        switch self {
        case .cross: return "Cross"
        case .dot: return "Dot"
        case .circle: return "Circle"
        case .tStyle: return "T-Shape"
        case .chevron: return "Chevron"
        case .x: return "X"
        case .brackets: return "Brackets"
        case .triangle: return "Triangle"
        case .square: return "Square"
        case .hybrid: return "Hybrid"
        case .triple: return "Triple Dot"
        case .quad: return "Quad Dots"
        case .diamond: return "Diamond"
        case .arrows: return "Arrows"
        }
    }
}

struct CrosshairStyle: Codable, Equatable {
    var shape: CrosshairShape = .cross

    var color: CodableColor = .white
    var outlineColor: CodableColor = .black
    var showOutline: Bool = true
    var outlineWidth: Double = 1.5

    var gap: Double = 4
    var length: Double = 9
    var thickness: Double = 2

    var showDot: Bool = false
    var dotSize: Double = 2

    var showCircle: Bool = false
    var circleRadius: Double = 12

    // Valorant-style outer lines
    var showOuter: Bool = false
    var outerGap: Double = 12
    var outerLength: Double = 4
    var outerThickness: Double = 1

    var opacity: Double = 1
    var scale: Double = 1
    var offsetX: Double = 0
    var offsetY: Double = 0
    var rotation: Double = 0

    // Simulated bloom
    var bloom: Double = 6
    var bloomSpeed: Double = 10
    var movementBloom: Double = 4
    var bloomEnabled: Bool? = nil

    init() {}
}

struct CrosshairPreset: Codable, Identifiable, Equatable {
    var id: UUID
    var name: String
    var style: CrosshairStyle
    var category: String?

    init(id: UUID = UUID(), name: String, style: CrosshairStyle, category: String? = nil) {
        self.id = id; self.name = name; self.style = style; self.category = category
    }

    var displayCategory: String { category ?? "Custom" }
}

struct AppConfig: Codable {
    var style: CrosshairStyle = CrosshairStyle()
    var enabled: Bool = true
    var presets: [CrosshairPreset] = []
    var selectedPreset: String = "Fortnite Classic"
    var launchAtLogin: Bool = false
    var autoLaunch: Bool = false
    var hideSniperADS: Bool? = true
    var previewInLobby: Bool? = false
    var aimScale: Double? = 0.55

    init() {}

    private enum CodingKeys: String, CodingKey {
        case style, enabled, presets, selectedPreset, launchAtLogin, autoLaunch
        case hideSniperADS, previewInLobby, aimScale
    }

    // Tolerant decoding: older config files do not have autoLaunch, and must
    // not be discarded on upgrade.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        style = try c.decodeIfPresent(CrosshairStyle.self, forKey: .style) ?? CrosshairStyle()
        enabled = try c.decodeIfPresent(Bool.self, forKey: .enabled) ?? true
        presets = try c.decodeIfPresent([CrosshairPreset].self, forKey: .presets) ?? []
        selectedPreset = try c.decodeIfPresent(String.self, forKey: .selectedPreset) ?? "Fortnite Classic"
        launchAtLogin = try c.decodeIfPresent(Bool.self, forKey: .launchAtLogin) ?? false
        autoLaunch = try c.decodeIfPresent(Bool.self, forKey: .autoLaunch) ?? false
        hideSniperADS = try c.decodeIfPresent(Bool.self, forKey: .hideSniperADS)
        previewInLobby = try c.decodeIfPresent(Bool.self, forKey: .previewInLobby)
        aimScale = try c.decodeIfPresent(Double.self, forKey: .aimScale)
    }
}

extension Notification.Name {
    static let crosshairConfigChanged = Notification.Name("FortniteCrosshairConfigChanged")
}

extension Notification.Name {
    static let crosshairEquippedChanged = Notification.Name("FortniteCrosshairEquippedChanged")
}
