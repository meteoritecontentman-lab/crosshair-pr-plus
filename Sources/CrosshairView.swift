import AppKit

final class CrosshairView: NSView {
    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
    }

    required init?(coder: NSCoder) { fatalError() }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        wantsLayer = true
        layer?.backgroundColor = NSColor.clear.cgColor
        layer?.isOpaque = false
        layer?.needsDisplayOnBoundsChange = true
        layerContentsRedrawPolicy = .onSetNeedsDisplay
        needsDisplay = true
    }

    var style = CrosshairStyle() {
        didSet { needsDisplay = true }
    }
    var bloom: CGFloat = 0 {
        didSet { if abs(bloom - oldValue) > 0.01 { needsDisplay = true } }
    }
    var ads: CGFloat = 1 {
        didSet { if abs(ads - oldValue) > 0.002 { needsDisplay = true } }
    }
    var zoom: CGFloat = 1 {
        didSet { if abs(zoom - oldValue) > 0.002 { needsDisplay = true } }
    }

    override var isOpaque: Bool { false }

    override func draw(_ dirtyRect: NSRect) {
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        ctx.clear(bounds)

        guard style.opacity > 0.001 else { return }
        let scale = CGFloat(style.scale) * ads * zoom
        guard scale > 0.01 else { return }

        let center = CGPoint(x: bounds.midX + CGFloat(style.offsetX),
                             y: bounds.midY + CGFloat(style.offsetY))

        ctx.saveGState()
        ctx.translateBy(x: center.x, y: center.y)
        ctx.rotate(by: CGFloat(style.rotation) * .pi / 180)
        ctx.scaleBy(x: scale, y: scale)
        ctx.setShouldAntialias(true)
        ctx.setAllowsAntialiasing(true)
        ctx.setLineCap(.butt)
        ctx.setLineJoin(.miter)

        let baseAlpha = CGFloat(max(0, min(1, style.opacity)))
        let alpha = baseAlpha * CGFloat(max(0, min(1, style.color.a)))
        let outlineAlpha = baseAlpha * CGFloat(max(0, min(1, style.outlineColor.a)))
        let gap = CGFloat(style.gap) + bloom
        let len = CGFloat(style.length)
        let th = max(0.5, CGFloat(style.thickness))
        let ow = style.showOutline ? max(0, CGFloat(style.outlineWidth)) : 0

        if ow > 0 {
            let outline = style.outlineColor.nsColor.withAlphaComponent(outlineAlpha)
            drawShape(ctx, color: outline, gap: gap, len: len,
                      thickness: th + ow * 2, extra: ow,
                      drawDot: style.showDot, drawCircle: style.showCircle)
        }

        let main = style.color.nsColor.withAlphaComponent(alpha)
        drawShape(ctx, color: main, gap: gap, len: len,
                  thickness: th, extra: 0,
                  drawDot: style.showDot, drawCircle: style.showCircle)

        if style.showOuter {
            let og = CGFloat(style.outerGap) + bloom
            let ol = max(0, CGFloat(style.outerLength))
            let ot = max(0.5, CGFloat(style.outerThickness))
            if ow > 0 {
                let outline = style.outlineColor.nsColor.withAlphaComponent(outlineAlpha)
                drawOuterArms(ctx, color: outline, gap: og, len: ol, thickness: ot + ow * 2)
            }
            drawOuterArms(ctx, color: main, gap: og, len: ol, thickness: ot)
        }

        ctx.restoreGState()
    }

    // MARK: - Shape

    private func drawShape(_ ctx: CGContext,
                           color: NSColor,
                           gap: CGFloat,
                           len: CGFloat,
                           thickness: CGFloat,
                           extra: CGFloat,
                           drawDot: Bool,
                           drawCircle: Bool) {
        ctx.setStrokeColor(color.cgColor)
        ctx.setFillColor(color.cgColor)
        ctx.setLineWidth(thickness)

        switch style.shape {
        case .cross:
            drawCrossArms(ctx, gap: gap, len: len)
            if drawCircle { drawRing(ctx, radius: CGFloat(style.circleRadius), width: thickness) }
            if drawDot { drawDotShape(ctx, radius: CGFloat(style.dotSize) / 2 + extra) }

        case .dot:
            drawDotShape(ctx, radius: max(0.5, CGFloat(style.dotSize) / 2) + extra)

        case .circle:
            drawRing(ctx, radius: CGFloat(style.circleRadius), width: thickness)
            if drawDot { drawDotShape(ctx, radius: CGFloat(style.dotSize) / 2 + extra) }

        case .tStyle:
            let path = CGMutablePath()
            addLine(path, 0, gap, 0, gap + len)
            addLine(path, -gap, 0, -gap - len, 0)
            addLine(path, gap, 0, gap + len, 0)
            ctx.addPath(path); ctx.strokePath()
            if drawDot { drawDotShape(ctx, radius: CGFloat(style.dotSize) / 2 + extra) }

        case .chevron:
            let path = CGMutablePath()
            addLine(path, -gap - len, -gap, 0, gap + len * 0.6)
            addLine(path, gap + len, -gap, 0, gap + len * 0.6)
            ctx.addPath(path); ctx.strokePath()
            if drawDot { drawDotShape(ctx, radius: CGFloat(style.dotSize) / 2 + extra) }

        case .x:
            let path = CGMutablePath()
            addLine(path, gap, gap, gap + len, gap + len)
            addLine(path, -gap, gap, -gap - len, gap + len)
            addLine(path, gap, -gap, gap + len, -gap - len)
            addLine(path, -gap, -gap, -gap - len, -gap - len)
            ctx.addPath(path); ctx.strokePath()
            if drawDot { drawDotShape(ctx, radius: CGFloat(style.dotSize) / 2 + extra) }

        case .brackets:
            let path = CGMutablePath()
            addLine(path, -gap, gap + len, -gap, gap)
            addLine(path, -gap, gap, -gap - len, gap)
            addLine(path, gap, gap + len, gap, gap)
            addLine(path, gap, gap, gap + len, gap)
            addLine(path, -gap, -gap - len, -gap, -gap)
            addLine(path, -gap, -gap, -gap - len, -gap)
            addLine(path, gap, -gap - len, gap, -gap)
            addLine(path, gap, -gap, gap + len, -gap)
            ctx.addPath(path); ctx.strokePath()
            if drawDot { drawDotShape(ctx, radius: CGFloat(style.dotSize) / 2 + extra) }

        case .triangle:
            let half = gap + len * 0.8
            let top = gap + len * 1.3
            let path = CGMutablePath()
            path.move(to: CGPoint(x: 0, y: top))
            path.addLine(to: CGPoint(x: -half, y: -gap))
            path.addLine(to: CGPoint(x: half, y: -gap))
            path.closeSubpath()
            ctx.addPath(path); ctx.strokePath()
            if drawDot { drawDotShape(ctx, radius: CGFloat(style.dotSize) / 2 + extra) }

        case .square:
            let half = gap + len * 0.5
            let rect = CGRect(x: -half, y: -half, width: half * 2, height: half * 2)
            ctx.stroke(rect)
            if drawDot { drawDotShape(ctx, radius: CGFloat(style.dotSize) / 2 + extra) }

        case .hybrid:
            drawCrossArms(ctx, gap: gap, len: len)
            drawRing(ctx, radius: CGFloat(style.circleRadius), width: max(1, thickness * 0.6))
            drawDotShape(ctx, radius: max(0.5, CGFloat(style.dotSize) / 2) + extra)

        case .triple:
            let spacing = gap + len
            let r = max(0.5, CGFloat(style.dotSize) / 2) + extra
            drawDotShape(ctx, radius: r, at: CGPoint(x: -spacing, y: 0))
            drawDotShape(ctx, radius: r, at: CGPoint(x: 0, y: 0))
            drawDotShape(ctx, radius: r, at: CGPoint(x: spacing, y: 0))

        case .quad:
            let spacing = gap + len * 0.6
            let r = max(0.5, CGFloat(style.dotSize) / 2) + extra
            drawDotShape(ctx, radius: r, at: CGPoint(x: -spacing, y: spacing))
            drawDotShape(ctx, radius: r, at: CGPoint(x: spacing, y: spacing))
            drawDotShape(ctx, radius: r, at: CGPoint(x: -spacing, y: -spacing))
            drawDotShape(ctx, radius: r, at: CGPoint(x: spacing, y: -spacing))

        case .diamond:
            let half = gap + len * 0.55
            let path = CGMutablePath()
            path.move(to: CGPoint(x: 0, y: half))
            path.addLine(to: CGPoint(x: half, y: 0))
            path.addLine(to: CGPoint(x: 0, y: -half))
            path.addLine(to: CGPoint(x: -half, y: 0))
            path.closeSubpath()
            ctx.addPath(path); ctx.strokePath()
            if drawDot { drawDotShape(ctx, radius: CGFloat(style.dotSize) / 2 + extra) }

        case .arrows:
            let tip = gap
            let wing = gap + len
            let path = CGMutablePath()
            addLine(path, 0, tip, -len * 0.55, wing)
            addLine(path, 0, tip, len * 0.55, wing)
            addLine(path, 0, -tip, -len * 0.55, -wing)
            addLine(path, 0, -tip, len * 0.55, -wing)
            addLine(path, tip, 0, wing, -len * 0.55)
            addLine(path, tip, 0, wing, len * 0.55)
            addLine(path, -tip, 0, -wing, -len * 0.55)
            addLine(path, -tip, 0, -wing, len * 0.55)
            ctx.addPath(path); ctx.strokePath()
            if drawDot { drawDotShape(ctx, radius: CGFloat(style.dotSize) / 2 + extra) }
        }
    }

    private func drawCrossArms(_ ctx: CGContext, gap: CGFloat, len: CGFloat) {
        guard len > 0 else { return }
        let path = CGMutablePath()
        addLine(path, 0, gap, 0, gap + len)
        addLine(path, 0, -gap, 0, -gap - len)
        addLine(path, -gap, 0, -gap - len, 0)
        addLine(path, gap, 0, gap + len, 0)
        ctx.addPath(path)
        ctx.strokePath()
    }

    private func drawOuterArms(_ ctx: CGContext, color: NSColor, gap: CGFloat, len: CGFloat, thickness: CGFloat) {
        guard len > 0 else { return }
        ctx.setStrokeColor(color.cgColor)
        ctx.setLineWidth(thickness)
        let path = CGMutablePath()
        addLine(path, 0, gap, 0, gap + len)
        addLine(path, 0, -gap, 0, -gap - len)
        addLine(path, -gap, 0, -gap - len, 0)
        addLine(path, gap, 0, gap + len, 0)
        ctx.addPath(path)
        ctx.strokePath()
    }

    private func drawRing(_ ctx: CGContext, radius: CGFloat, width: CGFloat) {
        guard radius > 0 else { return }
        ctx.setLineWidth(max(0.5, width))
        ctx.strokeEllipse(in: CGRect(x: -radius, y: -radius, width: radius * 2, height: radius * 2))
    }

    private func drawDotShape(_ ctx: CGContext, radius: CGFloat, at point: CGPoint = .zero) {
        guard radius > 0 else { return }
        ctx.fillEllipse(in: CGRect(x: point.x - radius, y: point.y - radius,
                                   width: radius * 2, height: radius * 2))
    }

    private func addLine(_ path: CGMutablePath, _ x1: CGFloat, _ y1: CGFloat, _ x2: CGFloat, _ y2: CGFloat) {
        path.move(to: CGPoint(x: x1, y: y1))
        path.addLine(to: CGPoint(x: x2, y: y2))
    }
}
