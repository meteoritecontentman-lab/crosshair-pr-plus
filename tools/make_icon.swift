import AppKit
import CoreGraphics

let output = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "AppIcon-1024.png"
let S: CGFloat = 1024

func rgb(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: r, green: g, blue: b, alpha: a)
}

let mint = rgb(0.09, 0.89, 0.65)
let mintDeep = rgb(0.03, 0.62, 0.44)
let gold = rgb(0.95, 0.78, 0.36)
let goldDeep = rgb(0.66, 0.48, 0.16)

guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil,
                                 pixelsWide: Int(S), pixelsHigh: Int(S),
                                 bitsPerSample: 8, samplesPerPixel: 4,
                                 hasAlpha: true, isPlanar: false,
                                 colorSpaceName: .deviceRGB,
                                 bytesPerRow: 0, bitsPerPixel: 0) else {
    fatalError("bitmap")
}
rep.size = NSSize(width: S, height: S)
NSGraphicsContext.saveGraphicsState()
let gc = NSGraphicsContext(bitmapImageRep: rep)!
NSGraphicsContext.current = gc
let ctx = gc.cgContext
ctx.setShouldAntialias(true)
ctx.interpolationQuality = .high

let tile = CGRect(x: 30, y: 30, width: S - 60, height: S - 60)
let tilePath = CGPath(roundedRect: tile, cornerWidth: 228, cornerHeight: 228, transform: nil)

// Tile fill
ctx.saveGState()
ctx.addPath(tilePath)
ctx.clip()
let bg = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                    colors: [rgb(0.10, 0.15, 0.19), rgb(0.035, 0.055, 0.075)] as CFArray,
                    locations: [0, 1])!
ctx.drawLinearGradient(bg,
                       start: CGPoint(x: 120, y: S - 90),
                       end: CGPoint(x: S - 120, y: 90),
                       options: [])

// Soft mint glow behind the reticle
let glow = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                      colors: [rgb(0.09, 0.89, 0.65, 0.38), rgb(0.09, 0.89, 0.65, 0)] as CFArray,
                      locations: [0, 1])!
ctx.drawRadialGradient(glow, startCenter: CGPoint(x: S / 2, y: S / 2), startRadius: 0,
                       endCenter: CGPoint(x: S / 2, y: S / 2), endRadius: 430,
                       options: [])

// Concentric guide ring
ctx.setStrokeColor(rgb(1, 1, 1, 0.07))
ctx.setLineWidth(2)
ctx.strokeEllipse(in: CGRect(x: S / 2 - 330, y: S / 2 - 330, width: 660, height: 660))

// Diagonal sheen
let sheen = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                       colors: [rgb(1, 1, 1, 0.07), rgb(1, 1, 1, 0)] as CFArray,
                       locations: [0, 1])!
ctx.drawLinearGradient(sheen,
                       start: CGPoint(x: 90, y: S - 60),
                       end: CGPoint(x: 560, y: 300),
                       options: [])
ctx.restoreGState()

// Tile rim
ctx.addPath(tilePath)
ctx.setStrokeColor(rgb(1, 1, 1, 0.12))
ctx.setLineWidth(3)
ctx.strokePath()

// Crosshair arms
let center = CGPoint(x: S / 2, y: S / 2)
let gap: CGFloat = 86
let arm: CGFloat = 196

func armsPath(thickness: CGFloat) -> CGPath {
    let p = CGMutablePath()
    let dirs: [(CGFloat, CGFloat)] = [(0, 1), (0, -1), (1, 0), (-1, 0)]
    for (dx, dy) in dirs {
        p.move(to: CGPoint(x: center.x + dx * gap, y: center.y + dy * gap))
        p.addLine(to: CGPoint(x: center.x + dx * (gap + arm), y: center.y + dy * (gap + arm)))
    }
    return p
}

ctx.setLineCap(.round)
ctx.setLineJoin(.round)

// Gold keyline
ctx.setStrokeColor(goldDeep)
ctx.setLineWidth(66)
ctx.addPath(armsPath(thickness: 66))
ctx.strokePath()

// Mint arm body
ctx.setStrokeColor(mint)
ctx.setLineWidth(46)
ctx.addPath(armsPath(thickness: 46))
ctx.strokePath()

// Arm highlight
ctx.setStrokeColor(rgb(1, 1, 1, 0.20))
ctx.setLineWidth(12)
ctx.addPath(armsPath(thickness: 12))
ctx.strokePath()

// Centre dot with gold ring
ctx.setFillColor(gold)
ctx.fillEllipse(in: CGRect(x: center.x - 42, y: center.y - 42, width: 84, height: 84))
ctx.setFillColor(mintDeep)
ctx.fillEllipse(in: CGRect(x: center.x - 31, y: center.y - 31, width: 62, height: 62))
ctx.setFillColor(mint)
ctx.fillEllipse(in: CGRect(x: center.x - 22, y: center.y - 22, width: 44, height: 44))

// "PR+" monogram
let mark = NSAttributedString(string: "PR+", attributes: [
    .font: NSFont.systemFont(ofSize: 112, weight: .heavy),
    .foregroundColor: NSColor(srgbRed: 0.95, green: 0.78, blue: 0.36, alpha: 1),
    .kern: 1.0
])
let markSize = mark.size()
let markPoint = NSPoint(x: S - 66 - markSize.width, y: 58)
mark.draw(at: markPoint)

NSGraphicsContext.restoreGraphicsState()

guard let data = rep.representation(using: .png, properties: [:]) else {
    fatalError("png")
}
try data.write(to: URL(fileURLWithPath: output))
print(output)
