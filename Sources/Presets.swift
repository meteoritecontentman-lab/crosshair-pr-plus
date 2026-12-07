import Foundation

enum BuiltinPresets {
    static func style(_ configure: (inout CrosshairStyle) -> Void) -> CrosshairStyle {
        var s = CrosshairStyle()
        configure(&s)
        return s
    }

    static func preset(_ name: String, _ category: String,
                       _ configure: (inout CrosshairStyle) -> Void) -> CrosshairPreset {
        CrosshairPreset(name: name, style: style(configure), category: category)
    }

    static let all: [CrosshairPreset] = [
        // MARK: Fortnite
        preset("Fortnite Classic", "Fortnite") { s in
            s.shape = .cross; s.color = .white; s.outlineColor = .black
            s.showOutline = true; s.outlineWidth = 1.5
            s.gap = 4; s.length = 9; s.thickness = 2
        },
        preset("Fortnite Dot", "Fortnite") { s in
            s.shape = .dot; s.color = .white; s.showDot = true; s.dotSize = 3
            s.showOutline = true; s.outlineWidth = 1.2; s.gap = 0; s.length = 0; s.thickness = 0
        },
        preset("Fortnite Fine", "Fortnite") { s in
            s.shape = .cross; s.color = .white; s.gap = 5; s.length = 7; s.thickness = 1.2
            s.showDot = true; s.dotSize = 1.2; s.showOutline = true; s.outlineWidth = 1
        },
        preset("Fortnite Blue", "Fortnite") { s in
            s.shape = .cross; s.color = .cyan; s.gap = 3; s.length = 8; s.thickness = 2
            s.showOutline = true; s.outlineColor = .black; s.outlineWidth = 1.2
        },
        preset("Fortnite Green", "Fortnite") { s in
            s.shape = .cross; s.color = .green; s.gap = 3; s.length = 8; s.thickness = 2
            s.showDot = true; s.dotSize = 1.5; s.showOutline = true; s.outlineWidth = 1
        },
        preset("Fortnite Ring", "Fortnite") { s in
            s.shape = .circle; s.color = .white; s.showCircle = true; s.circleRadius = 12
            s.thickness = 1.5; s.showDot = true; s.dotSize = 2; s.gap = 0; s.length = 0
        },

        // MARK: Crosshair X style
        preset("CX Classic", "Crosshair X") { s in
            s.shape = .cross; s.color = .green; s.gap = 4; s.length = 10; s.thickness = 2
            s.showOutline = true; s.outlineColor = .black; s.outlineWidth = 1.5
        },
        preset("CX Dot", "Crosshair X") { s in
            s.shape = .dot; s.color = .green; s.showDot = true; s.dotSize = 3
            s.showOutline = true; s.outlineWidth = 1; s.gap = 0; s.length = 0; s.thickness = 0
        },
        preset("CX Precision", "Crosshair X") { s in
            s.shape = .cross; s.color = .white; s.gap = 3; s.length = 6; s.thickness = 1
            s.showDot = true; s.dotSize = 1.2; s.showOutline = true; s.outlineWidth = 1
        },
        preset("CX Circle", "Crosshair X") { s in
            s.shape = .circle; s.color = .cyan; s.showCircle = true; s.circleRadius = 11
            s.thickness = 1.5; s.showDot = true; s.dotSize = 2; s.gap = 0; s.length = 0
        },
        preset("CX Tactical", "Crosshair X") { s in
            s.shape = .tStyle; s.color = .green; s.gap = 4; s.length = 10; s.thickness = 2
            s.showDot = true; s.dotSize = 1.5
        },
        preset("CX Chevron", "Crosshair X") { s in
            s.shape = .chevron; s.color = .yellow; s.gap = 3; s.length = 9; s.thickness = 2
            s.showDot = true; s.dotSize = 1.5
        },
        preset("CX Bracket", "Crosshair X") { s in
            s.shape = .brackets; s.color = .white; s.gap = 5; s.length = 7; s.thickness = 1.5
        },
        preset("CX Triangle", "Crosshair X") { s in
            s.shape = .triangle; s.color = .orange; s.gap = 2; s.length = 10; s.thickness = 1.5
            s.showDot = true; s.dotSize = 1.4
        },
        preset("CX Square", "Crosshair X") { s in
            s.shape = .square; s.color = .purple; s.gap = 3; s.length = 9; s.thickness = 1.5
        },
        preset("CX Diamond", "Crosshair X") { s in
            s.shape = .diamond; s.color = .cyan; s.gap = 3; s.length = 9; s.thickness = 1.5
            s.showDot = true; s.dotSize = 1.4
        },
        preset("CX Quad", "Crosshair X") { s in
            s.shape = .quad; s.color = .green; s.gap = 2; s.length = 9; s.thickness = 1
            s.showDot = true; s.dotSize = 2
        },
        preset("CX Arrows", "Crosshair X") { s in
            s.shape = .arrows; s.color = .red; s.gap = 2; s.length = 8; s.thickness = 1.5
            s.showDot = true; s.dotSize = 1.4
        },
        preset("CX Hybrid", "Crosshair X") { s in
            s.shape = .hybrid; s.color = .white; s.gap = 4; s.length = 8; s.thickness = 1.6
            s.showDot = true; s.dotSize = 2; s.showCircle = true; s.circleRadius = 12
            s.showOuter = true; s.outerGap = 14; s.outerLength = 2; s.outerThickness = 1
        },
        preset("CX Triple", "Crosshair X") { s in
            s.shape = .triple; s.color = .green; s.gap = 4; s.length = 4; s.thickness = 1.5
            s.showDot = true; s.dotSize = 1.8
        },
        preset("CX X", "Crosshair X") { s in
            s.shape = .x; s.color = .pink; s.gap = 3; s.length = 8; s.thickness = 1.8
            s.showDot = true; s.dotSize = 1.3
        },

        // MARK: Tactical
        preset("Valorant Cyan", "Tactical") { s in
            s.shape = .cross; s.color = .cyan; s.gap = 3; s.length = 6; s.thickness = 2
            s.showDot = true; s.dotSize = 1.5
            s.showOuter = true; s.outerGap = 10; s.outerLength = 3; s.outerThickness = 1
        },
        preset("CS2 Green", "Tactical") { s in
            s.shape = .cross; s.color = .green; s.gap = 4; s.length = 7; s.thickness = 2
        },
        preset("CS2 Classic", "Tactical") { s in
            s.shape = .cross; s.color = .green; s.gap = 3; s.length = 9; s.thickness = 2
            s.showOutline = true; s.outlineColor = .black; s.outlineWidth = 1
        },
        preset("Apex Dot", "Tactical") { s in
            s.shape = .dot; s.color = .red; s.showDot = true; s.dotSize = 4
            s.gap = 0; s.length = 0; s.thickness = 0; s.bloom = 8
        },
        preset("Tactical T", "Tactical") { s in
            s.shape = .tStyle; s.color = .green; s.gap = 4; s.length = 10; s.thickness = 2
            s.showDot = true; s.dotSize = 1.5
        },
        preset("Tactical Bracket", "Tactical") { s in
            s.shape = .brackets; s.color = .cyan; s.gap = 7; s.length = 6; s.thickness = 1.5
        },
        preset("Tactical Chevron", "Tactical") { s in
            s.shape = .chevron; s.color = .yellow; s.gap = 3; s.length = 9; s.thickness = 2
            s.showDot = true; s.dotSize = 1.5
        },
        preset("Tactical X", "Tactical") { s in
            s.shape = .x; s.color = .white; s.gap = 3; s.length = 8; s.thickness = 1.8
            s.showOutline = true; s.outlineWidth = 1
        },

        // MARK: Dots
        preset("Micro Dot", "Dots") { s in
            s.shape = .dot; s.color = .white; s.showDot = true; s.dotSize = 2
            s.showOutline = true; s.outlineWidth = 1; s.gap = 0; s.length = 0; s.thickness = 0
        },
        preset("Green Dot", "Dots") { s in
            s.shape = .dot; s.color = .green; s.showDot = true; s.dotSize = 3
            s.gap = 0; s.length = 0; s.thickness = 0
        },
        preset("Red Dot", "Dots") { s in
            s.shape = .dot; s.color = .red; s.showDot = true; s.dotSize = 3.5
            s.gap = 0; s.length = 0; s.thickness = 0
        },
        preset("Dot + Ring", "Dots") { s in
            s.shape = .circle; s.color = .white; s.showCircle = true; s.circleRadius = 9
            s.thickness = 1; s.showDot = true; s.dotSize = 2; s.gap = 0; s.length = 0
        },
        preset("Quad Dots", "Dots") { s in
            s.shape = .quad; s.color = .green; s.gap = 2; s.length = 10; s.thickness = 1
            s.showDot = true; s.dotSize = 2
        },
        preset("Triple Dot", "Dots") { s in
            s.shape = .triple; s.color = .green; s.gap = 5; s.length = 5; s.thickness = 1.5
            s.showDot = true; s.dotSize = 1.8
        },
        preset("Big Dot", "Dots") { s in
            s.shape = .dot; s.color = .orange; s.showDot = true; s.dotSize = 6
            s.showOutline = true; s.outlineWidth = 1.5; s.gap = 0; s.length = 0; s.thickness = 0
        },

        // MARK: Circles
        preset("Circle + Dot", "Circles") { s in
            s.shape = .circle; s.color = .white; s.showCircle = true; s.circleRadius = 10
            s.thickness = 1.5; s.showDot = true; s.dotSize = 2; s.gap = 0; s.length = 0
        },
        preset("Wide Ring", "Circles") { s in
            s.shape = .circle; s.color = .cyan; s.showCircle = true; s.circleRadius = 15
            s.thickness = 1.5; s.showDot = true; s.dotSize = 2; s.gap = 0; s.length = 0
        },
        preset("Thin Ring", "Circles") { s in
            s.shape = .circle; s.color = .green; s.showCircle = true; s.circleRadius = 12
            s.thickness = 1; s.gap = 0; s.length = 0
        },
        preset("Double Ring", "Circles") { s in
            s.shape = .hybrid; s.color = .pink; s.gap = 3; s.length = 6; s.thickness = 1.4
            s.showCircle = true; s.circleRadius = 13; s.showDot = true; s.dotSize = 2
            s.showOuter = true; s.outerGap = 17; s.outerLength = 2; s.outerThickness = 1
        },

        // MARK: Minimal
        preset("Minimal", "Minimal") { s in
            s.shape = .cross; s.color = .white; s.gap = 3; s.length = 5; s.thickness = 1.5
            s.showOutline = false; s.bloom = 3; s.movementBloom = 2
        },
        preset("Tiny Cross", "Minimal") { s in
            s.shape = .cross; s.color = .white; s.gap = 2; s.length = 4; s.thickness = 1
            s.showOutline = true; s.outlineWidth = 0.8
        },
        preset("Plus", "Minimal") { s in
            s.shape = .cross; s.color = .white; s.gap = 0; s.length = 7; s.thickness = 1.5
            s.showOutline = true; s.outlineWidth = 1
        },
        preset("Hairline", "Minimal") { s in
            s.shape = .cross; s.color = .white; s.gap = 6; s.length = 12; s.thickness = 0.8
            s.showOutline = true; s.outlineWidth = 0.8
        },

        // MARK: Bold
        preset("Neon Pink", "Bold") { s in
            s.shape = .cross; s.color = .pink; s.gap = 4; s.length = 9; s.thickness = 2
            s.showDot = true; s.dotSize = 1.5; s.showOutline = true
            s.outlineColor = CodableColor(r: 0.35, g: 0, b: 0.2)
        },
        preset("Ice Blue", "Bold") { s in
            s.shape = .cross; s.color = .blue; s.gap = 4; s.length = 8; s.thickness = 2
            s.showOutline = true; s.outlineColor = .black
        },
        preset("Gold Standard", "Bold") { s in
            s.shape = .cross; s.color = .gold; s.gap = 4; s.length = 9; s.thickness = 2
            s.showDot = true; s.dotSize = 1.5
        },
        preset("Toxic", "Bold") { s in
            s.shape = .cross; s.color = CodableColor(r: 0.55, g: 1, b: 0.1)
            s.gap = 3; s.length = 10; s.thickness = 2.5; s.showDot = true; s.dotSize = 2
            s.showOutline = true; s.outlineColor = CodableColor(r: 0.05, g: 0.2, b: 0)
        },
        preset("Blood Red", "Bold") { s in
            s.shape = .cross; s.color = .red; s.gap = 4; s.length = 9; s.thickness = 2.2
            s.showDot = true; s.dotSize = 1.5; s.showOutline = true; s.outlineColor = .black
        },

        // MARK: Sniper
        preset("Sniper Fine", "Sniper") { s in
            s.shape = .cross; s.color = .white; s.gap = 7; s.length = 15; s.thickness = 1
            s.showDot = true; s.dotSize = 1; s.showOutline = true; s.outlineWidth = 1
        },
        preset("Sniper Cross", "Sniper") { s in
            s.shape = .cross; s.color = .white; s.gap = 5; s.length = 14; s.thickness = 1.2
            s.showOutline = true; s.outlineWidth = 1.2
        },
        preset("Scope Ring", "Sniper") { s in
            s.shape = .circle; s.color = .white; s.showCircle = true; s.circleRadius = 18
            s.thickness = 1; s.showDot = true; s.dotSize = 1.2; s.gap = 0; s.length = 0
        },
        preset("Hunting Rifle", "Sniper") { s in
            s.shape = .chevron; s.color = .green; s.gap = 4; s.length = 12; s.thickness = 1.2
            s.showDot = true; s.dotSize = 1.2
        },

        // MARK: Pro (Crosshair Pr+ pack)
        preset("Pr+ Mint", "Pro") { s in
            s.shape = .cross; s.color = CodableColor(r: 0.09, g: 0.89, b: 0.65)
            s.gap = 4; s.length = 8; s.thickness = 2
            s.showDot = true; s.dotSize = 1.4
            s.showOutline = true; s.outlineColor = .black; s.outlineWidth = 1.2
        },
        preset("Pr+ Aurora", "Pro") { s in
            s.shape = .hybrid; s.color = .cyan; s.gap = 4; s.length = 7; s.thickness = 1.8
            s.showCircle = true; s.circleRadius = 13; s.showDot = true; s.dotSize = 1.8
            s.showOuter = true; s.outerGap = 17; s.outerLength = 3; s.outerThickness = 1
            s.showOutline = true; s.outlineColor = CodableColor(r: 0.01, g: 0.09, b: 0.12)
        },
        preset("Pr+ Voltage", "Pro") { s in
            s.shape = .cross; s.color = .yellow; s.gap = 3; s.length = 7; s.thickness = 2
            s.showDot = true; s.dotSize = 1.3
            s.showOutline = true; s.outlineColor = CodableColor(r: 0.16, g: 0.1, b: 0)
        },
        preset("Pr+ Onyx", "Pro") { s in
            s.shape = .cross; s.color = .white; s.gap = 5; s.length = 10; s.thickness = 2.6
            s.showOutline = true; s.outlineColor = .black; s.outlineWidth = 2
        },
        preset("Pr+ Nova", "Pro") { s in
            s.shape = .diamond; s.color = .purple; s.gap = 3; s.length = 9; s.thickness = 1.6
            s.showDot = true; s.dotSize = 1.6
            s.showOuter = true; s.outerGap = 14; s.outerLength = 3; s.outerThickness = 0.9
        },
        preset("Pr+ Ghost", "Pro") { s in
            s.shape = .brackets; s.color = CodableColor(r: 0.92, g: 0.96, b: 1)
            s.gap = 7; s.length = 8; s.thickness = 1.2
            s.showOutline = true; s.outlineColor = CodableColor(r: 0.1, g: 0.15, b: 0.2); s.outlineWidth = 1
        },
        preset("Pr+ Ember", "Pro") { s in
            s.shape = .chevron; s.color = .orange; s.gap = 3; s.length = 9; s.thickness = 2
            s.showDot = true; s.dotSize = 1.5
            s.showOutline = true; s.outlineColor = CodableColor(r: 0.18, g: 0.05, b: 0)
        },
        preset("Pr+ Royal", "Pro") { s in
            s.shape = .cross; s.color = .gold; s.gap = 4; s.length = 9; s.thickness = 2
            s.showDot = true; s.dotSize = 1.5
            s.showOutline = true; s.outlineColor = CodableColor(r: 0.12, g: 0.09, b: 0.02); s.outlineWidth = 1.4
        },
    ]

    static func preset(named name: String) -> CrosshairPreset? {
        all.first { $0.name == name }
    }

    static var categories: [String] {
        var seen = Set<String>()
        var out: [String] = []
        for p in all {
            let c = p.displayCategory
            if !seen.contains(c) { seen.insert(c); out.append(c) }
        }
        return out
    }
}
