import Foundation

enum Brand {
    static let name = "Crosshair Pr+"
    static let shortName = "CrosshairPrPlus"
    static let version = "1.0.0"
    static let build = "1"
    static let bundleID = "com.meteorite.CrosshairPrPlus"
    static let github = "https://github.com/meteoritecontentman-lab/crosshair-pr-plus"
    static let tagline = "Premium crosshair overlay for Fortnite on Mac"
    static let credit = "Built by meteorite with Alexito · for the FnMacAssistant community"

    static var presetCount: Int { BuiltinPresets.all.count }
}
