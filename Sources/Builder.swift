import AppKit

final class ActionTarget: NSObject {
    private let handler: () -> Void
    init(_ handler: @escaping () -> Void) { self.handler = handler }
    @objc func fire(_ sender: Any?) { handler() }
}

private let accent = NSColor(calibratedRed: 0.10, green: 0.85, blue: 0.65, alpha: 1)
private let gold = NSColor(calibratedRed: 0.95, green: 0.78, blue: 0.36, alpha: 1)
private let studioPanel = NSColor(calibratedRed: 0.065, green: 0.075, blue: 0.10, alpha: 1)
private let cardBG = NSColor(calibratedRed: 0.095, green: 0.11, blue: 0.145, alpha: 1)
private let hairline = NSColor(calibratedWhite: 1, alpha: 0.07)

private func label(_ text: String, size: CGFloat, weight: NSFont.Weight = .regular,
                   color: NSColor = .labelColor) -> NSTextField {
    let l = NSTextField(labelWithString: text)
    l.font = NSFont.systemFont(ofSize: size, weight: weight)
    l.textColor = color
    return l
}

private func smallCaps(_ text: String) -> NSTextField {
    let l = label(text.uppercased(), size: 10, weight: .semibold, color: .secondaryLabelColor)
    l.maximumNumberOfLines = 1
    return l
}

final class FlippedView: NSView {
    override var isFlipped: Bool { true }
}

// MARK: - Preset row

final class PresetCellView: NSTableCellView {
    let preview = CrosshairView(frame: NSRect(x: 0, y: 0, width: 44, height: 44))
    let nameLabel = NSTextField(labelWithString: "")
    let categoryLabel = NSTextField(labelWithString: "")

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layer?.cornerRadius = 10
        layer?.backgroundColor = NSColor(calibratedWhite: 1, alpha: 0.035).cgColor
        layer?.borderWidth = 1
        layer?.borderColor = NSColor(calibratedWhite: 1, alpha: 0.06).cgColor

        preview.translatesAutoresizingMaskIntoConstraints = false
        preview.zoom = 0.9
        addSubview(preview)

        nameLabel.font = NSFont.systemFont(ofSize: 12.5, weight: .medium)
        nameLabel.textColor = .labelColor
        nameLabel.lineBreakMode = .byTruncatingTail
        nameLabel.translatesAutoresizingMaskIntoConstraints = false
        addSubview(nameLabel)

        categoryLabel.font = NSFont.systemFont(ofSize: 10, weight: .regular)
        categoryLabel.textColor = .secondaryLabelColor
        categoryLabel.lineBreakMode = .byTruncatingTail
        categoryLabel.translatesAutoresizingMaskIntoConstraints = false
        addSubview(categoryLabel)

        NSLayoutConstraint.activate([
            preview.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 9),
            preview.centerYAnchor.constraint(equalTo: centerYAnchor),
            preview.widthAnchor.constraint(equalToConstant: 44),
            preview.heightAnchor.constraint(equalToConstant: 44),

            nameLabel.leadingAnchor.constraint(equalTo: preview.trailingAnchor, constant: 11),
            nameLabel.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -10),
            nameLabel.topAnchor.constraint(equalTo: centerYAnchor, constant: -17),
            categoryLabel.leadingAnchor.constraint(equalTo: nameLabel.leadingAnchor),
            categoryLabel.trailingAnchor.constraint(equalTo: nameLabel.trailingAnchor),
            categoryLabel.topAnchor.constraint(equalTo: nameLabel.bottomAnchor, constant: 2)
        ])
    }

    required init?(coder: NSCoder) { fatalError() }

    func configure(_ p: CrosshairPreset) {
        preview.style = p.style
        preview.needsDisplay = true
        nameLabel.stringValue = p.name
        categoryLabel.stringValue = p.displayCategory
    }

    override var backgroundStyle: NSView.BackgroundStyle {
        didSet {
            layer?.backgroundColor = backgroundStyle == .emphasized
                ? accent.withAlphaComponent(0.16).cgColor
                : NSColor(calibratedWhite: 1, alpha: 0.035).cgColor
            layer?.borderColor = backgroundStyle == .emphasized
                ? accent.withAlphaComponent(0.55).cgColor
                : NSColor(calibratedWhite: 1, alpha: 0.06).cgColor
        }
    }
}

// MARK: - Preview canvas

final class PreviewCanvas: NSView {
    let crosshair = CrosshairView(frame: .zero)

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layer?.cornerRadius = 16
        layer?.masksToBounds = true
        layer?.borderWidth = 1
        layer?.borderColor = NSColor(calibratedWhite: 1, alpha: 0.08).cgColor
        layer?.backgroundColor = NSColor(calibratedRed: 0.045, green: 0.055, blue: 0.075, alpha: 1).cgColor
        layer?.needsDisplayOnBoundsChange = true
        layerContentsRedrawPolicy = .onSetNeedsDisplay

        crosshair.translatesAutoresizingMaskIntoConstraints = false
        addSubview(crosshair)
        NSLayoutConstraint.activate([
            crosshair.leadingAnchor.constraint(equalTo: leadingAnchor),
            crosshair.trailingAnchor.constraint(equalTo: trailingAnchor),
            crosshair.topAnchor.constraint(equalTo: topAnchor),
            crosshair.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])
        needsDisplay = true
    }

    required init?(coder: NSCoder) { fatalError() }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        wantsLayer = true
        layer?.cornerRadius = 16
        layer?.masksToBounds = true
        layer?.backgroundColor = NSColor(calibratedRed: 0.045, green: 0.055, blue: 0.075, alpha: 1).cgColor
        layer?.needsDisplayOnBoundsChange = true
        layerContentsRedrawPolicy = .onSetNeedsDisplay
        needsDisplay = true
    }

    override func draw(_ dirtyRect: NSRect) {
        NSColor(calibratedRed: 0.045, green: 0.055, blue: 0.075, alpha: 1).setFill()
        bounds.fill()
        let g = NSGradient(colors: [
            NSColor(calibratedRed: 0.10, green: 0.13, blue: 0.18, alpha: 1),
            NSColor(calibratedRed: 0.035, green: 0.045, blue: 0.065, alpha: 1)
        ])
        g?.draw(in: bounds, angle: -90)

        // grid
        NSColor(calibratedWhite: 1, alpha: 0.035).setStroke()
        let grid = NSBezierPath()
        let step: CGFloat = 34
        var x = bounds.midX.truncatingRemainder(dividingBy: step)
        while x < bounds.maxX {
            grid.move(to: NSPoint(x: x, y: 0)); grid.line(to: NSPoint(x: x, y: bounds.maxY))
            x += step
        }
        var y = bounds.midY.truncatingRemainder(dividingBy: step)
        while y < bounds.maxY {
            grid.move(to: NSPoint(x: 0, y: y)); grid.line(to: NSPoint(x: bounds.maxX, y: y))
            y += step
        }
        grid.lineWidth = 1
        grid.stroke()

        // centre glow
        if let glow = NSGradient(colors: [
            accent.withAlphaComponent(0.12),
            accent.withAlphaComponent(0.0)
        ]) {
            let r = min(bounds.width, bounds.height) * 0.24
            glow.draw(in: NSBezierPath(ovalIn: NSRect(x: bounds.midX - r, y: bounds.midY - r,
                                                     width: r * 2, height: r * 2)),
                      relativeCenterPosition: .zero)
        }

        // corner marks
        NSColor(calibratedWhite: 1, alpha: 0.10).setStroke()
        let marks = NSBezierPath()
        let inset: CGFloat = 18
        let len: CGFloat = 14
        for (px, py, dx, dy) in [
            (inset, inset, 1.0, 1.0),
            (bounds.maxX - inset, inset, -1.0, 1.0),
            (inset, bounds.maxY - inset, 1.0, -1.0),
            (bounds.maxX - inset, bounds.maxY - inset, -1.0, -1.0)
        ] {
            marks.move(to: NSPoint(x: px, y: py))
            marks.line(to: NSPoint(x: px + len * dx, y: py))
            marks.move(to: NSPoint(x: px, y: py))
            marks.line(to: NSPoint(x: px, y: py + len * dy))
        }
        marks.lineWidth = 1
        marks.stroke()
    }
}

// MARK: - Window

final class BuilderWindowController: NSWindowController {
    convenience init(store: ConfigStore, overlay: OverlayController) {
        let vc = BuilderViewController(store: store, overlay: overlay)
        let w = NSWindow(contentViewController: vc)
        w.title = Brand.name
        w.styleMask = [.titled, .closable, .miniaturizable, .resizable]
        w.setContentSize(NSSize(width: 1180, height: 780))
        w.minSize = NSSize(width: 980, height: 640)
        w.center()
        w.isReleasedWhenClosed = false
        w.appearance = NSAppearance(named: .darkAqua)
        w.backgroundColor = studioPanel
        w.titlebarAppearsTransparent = true
        w.titleVisibility = .hidden
        w.isMovableByWindowBackground = true
        self.init(window: w)
    }
}

// MARK: - Controller

final class BuilderViewController: NSViewController, NSTableViewDataSource, NSTableViewDelegate {
    private let store: ConfigStore
    private let overlay: OverlayController

    private var targets: [ActionTarget] = []
    private var inspectorTargetStart = 0
    private var frameTimer: Timer?

    private var previewCanvas: PreviewCanvas!
    private var preview: CrosshairView { previewCanvas.crosshair }
    private var tableView: NSTableView!
    private var presetScroll: NSScrollView!
    private var searchField: NSSearchField!
    private var categoryPopup: NSPopUpButton!
    private var inspectorStack: NSStackView!
    private var inspectorScroll: NSScrollView!
    private var inspectorDoc: FlippedView!
    private var selectedLabel: NSTextField!
    private var equipButton: NSButton!
    private var statusDot: NSView!
    private var statusLabel: NSTextField!

    private var draftStyle: CrosshairStyle
    private var draftPresetName: String
    private var searchText = ""
    private var categoryFilter = "All"
    private var zoom: CGFloat = 3
    private var previewAim = false
    private var visiblePresets: [CrosshairPreset] = []
    private var suppressSelection = false

    init(store: ConfigStore, overlay: OverlayController) {
        self.store = store
        self.overlay = overlay
        self.draftStyle = store.config.style
        self.draftPresetName = store.config.selectedPreset
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError() }

    private var style: CrosshairStyle {
        get { draftStyle }
        set { draftStyle = newValue }
    }

    private var aimScale: Double { store.config.aimScale ?? 0.55 }

    private func setAimScale(_ v: Double) {
        store.config.aimScale = v
        store.saveSoon()
        overlay.setAimScale(v)
        if previewAim {
            preview.ads = CGFloat(v)
            preview.needsDisplay = true
        }
    }

    override func loadView() {
        let root = NSView(frame: NSRect(x: 0, y: 0, width: 1180, height: 780))
        root.wantsLayer = true
        root.layer?.backgroundColor = studioPanel.cgColor
        view = root

        let header = buildHeader()
        let body = buildBody()
        root.addSubview(header)
        root.addSubview(body)
        header.translatesAutoresizingMaskIntoConstraints = false
        body.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            header.leadingAnchor.constraint(equalTo: root.leadingAnchor),
            header.trailingAnchor.constraint(equalTo: root.trailingAnchor),
            header.topAnchor.constraint(equalTo: root.topAnchor),
            header.heightAnchor.constraint(equalToConstant: 92),
            body.leadingAnchor.constraint(equalTo: root.leadingAnchor),
            body.trailingAnchor.constraint(equalTo: root.trailingAnchor),
            body.topAnchor.constraint(equalTo: header.bottomAnchor),
            body.bottomAnchor.constraint(equalTo: root.bottomAnchor)
        ])

        reloadPresets()
        rebuildInspector()
        refreshPreview()
        refreshStatus()
        frameTimer = Timer.scheduledTimer(withTimeInterval: 0.8, repeats: true) { [weak self] _ in
            self?.refreshStatus()
        }
        if let t = frameTimer { RunLoop.main.add(t, forMode: .common) }

        NotificationCenter.default.addObserver(forName: .crosshairEquippedChanged,
                                               object: nil, queue: .main) { [weak self] _ in
            self?.refreshPreview()
            self?.reloadPresets()
        }
    }

    deinit { frameTimer?.invalidate() }

    // MARK: Layout

    private func buildHeader() -> NSView {
        let h = NSView()
        h.wantsLayer = true
        h.layer?.backgroundColor = NSColor(calibratedRed: 0.05, green: 0.06, blue: 0.085, alpha: 1).cgColor

        let title = label("CROSSHAIR", size: 19, weight: .bold, color: .white)
        let accentTitle = label("PR+", size: 19, weight: .bold, color: gold)
        let titleRow = NSStackView(views: [title, accentTitle])
        titleRow.orientation = .horizontal
        titleRow.spacing = 6
        titleRow.translatesAutoresizingMaskIntoConstraints = false
        h.addSubview(titleRow)

        let sub = label("Premium overlay  ·  live preview  ·  click-through", size: 11, color: .secondaryLabelColor)
        sub.translatesAutoresizingMaskIntoConstraints = false
        h.addSubview(sub)

        statusDot = NSView()
        statusDot.wantsLayer = true
        statusDot.layer?.cornerRadius = 4
        statusDot.translatesAutoresizingMaskIntoConstraints = false
        h.addSubview(statusDot)

        statusLabel = label("Fortnite: checking…", size: 11, weight: .medium, color: .secondaryLabelColor)
        statusLabel.translatesAutoresizingMaskIntoConstraints = false
        h.addSubview(statusLabel)

        let save = NSButton(title: "Save Preset…", target: nil, action: nil)
        save.bezelStyle = .rounded
        save.contentTintColor = .white
        let saveTarget = ActionTarget { [weak self] in self?.savePresetPrompt() }
        save.target = saveTarget; save.action = #selector(ActionTarget.fire(_:))
        targets.append(saveTarget)

        let delete = NSButton(title: "Delete", target: nil, action: nil)
        delete.bezelStyle = .rounded
        let deleteTarget = ActionTarget { [weak self] in self?.deleteSelectedPreset() }
        delete.target = deleteTarget; delete.action = #selector(ActionTarget.fire(_:))
        targets.append(deleteTarget)

        let reset = NSButton(title: "Reset", target: nil, action: nil)
        reset.bezelStyle = .rounded
        let resetTarget = ActionTarget { [weak self] in self?.resetCurrent() }
        reset.target = resetTarget; reset.action = #selector(ActionTarget.fire(_:))
        targets.append(resetTarget)

        let play = NSButton(title: "Fortnite ↗", target: nil, action: nil)
        play.bezelStyle = .rounded
        play.contentTintColor = accent
        let playTarget = ActionTarget { [weak self] in self?.activateGame() }
        play.target = playTarget; play.action = #selector(ActionTarget.fire(_:))
        targets.append(playTarget)

        equipButton = NSButton(title: "Equip", target: nil, action: nil)
        equipButton.bezelStyle = .rounded
        equipButton.bezelColor = accent
        equipButton.contentTintColor = .black
        equipButton.font = NSFont.systemFont(ofSize: 13, weight: .semibold)
        let equipTarget = ActionTarget { [weak self] in self?.equipDraft() }
        equipButton.target = equipTarget
        equipButton.action = #selector(ActionTarget.fire(_:))
        targets.append(equipTarget)

        let buttons = NSStackView(views: [play, delete, reset, save, equipButton])
        buttons.orientation = .horizontal
        buttons.spacing = 8
        buttons.translatesAutoresizingMaskIntoConstraints = false
        h.addSubview(buttons)

        NSLayoutConstraint.activate([
            titleRow.leadingAnchor.constraint(equalTo: h.leadingAnchor, constant: 24),
            titleRow.topAnchor.constraint(equalTo: h.topAnchor, constant: 32),
            sub.leadingAnchor.constraint(equalTo: titleRow.leadingAnchor),
            sub.topAnchor.constraint(equalTo: titleRow.bottomAnchor, constant: 3),

            statusDot.leadingAnchor.constraint(equalTo: titleRow.trailingAnchor, constant: 18),
            statusDot.centerYAnchor.constraint(equalTo: titleRow.centerYAnchor),
            statusDot.widthAnchor.constraint(equalToConstant: 8),
            statusDot.heightAnchor.constraint(equalToConstant: 8),
            statusLabel.leadingAnchor.constraint(equalTo: statusDot.trailingAnchor, constant: 6),
            statusLabel.centerYAnchor.constraint(equalTo: statusDot.centerYAnchor),

            buttons.trailingAnchor.constraint(equalTo: h.trailingAnchor, constant: -20),
            buttons.centerYAnchor.constraint(equalTo: h.centerYAnchor)
        ])
        return h
    }

    private func buildBody() -> NSView {
        let body = NSStackView()
        body.orientation = .horizontal
        body.spacing = 1
        body.distribution = .fill
        body.wantsLayer = true
        body.layer?.backgroundColor = hairline.cgColor

        let sidebar = buildSidebar()
        let center = buildCenter()
        let inspector = buildInspector()
        sidebar.widthAnchor.constraint(equalToConstant: 272).isActive = true
        inspector.widthAnchor.constraint(equalToConstant: 342).isActive = true
        center.widthAnchor.constraint(greaterThanOrEqualToConstant: 360).isActive = true
        body.addArrangedSubview(sidebar)
        body.addArrangedSubview(center)
        body.addArrangedSubview(inspector)
        return body
    }

    private func buildSidebar() -> NSView {
        let side = NSView()
        side.wantsLayer = true
        side.layer?.backgroundColor = NSColor(calibratedRed: 0.055, green: 0.065, blue: 0.09, alpha: 1).cgColor

        let head = smallCaps("Library")
        head.translatesAutoresizingMaskIntoConstraints = false
        side.addSubview(head)

        searchField = NSSearchField()
        searchField.placeholderString = "Search crosshairs"
        searchField.sendsSearchStringImmediately = true
        searchField.sendsWholeSearchString = false
        searchField.translatesAutoresizingMaskIntoConstraints = false
        let searchTarget = ActionTarget { [weak self] in
            guard let self else { return }
            self.searchText = self.searchField.stringValue
            self.reloadPresets()
        }
        searchField.target = searchTarget
        searchField.action = #selector(ActionTarget.fire(_:))
        targets.append(searchTarget)
        side.addSubview(searchField)

        categoryPopup = NSPopUpButton(frame: .zero, pullsDown: false)
        categoryPopup.addItems(withTitles: ["All"] + BuiltinPresets.categories + ["Custom"])
        categoryPopup.translatesAutoresizingMaskIntoConstraints = false
        let catTarget = ActionTarget { [weak self] in
            guard let self else { return }
            self.categoryFilter = self.categoryPopup.titleOfSelectedItem ?? "All"
            self.reloadPresets()
        }
        categoryPopup.target = catTarget
        categoryPopup.action = #selector(ActionTarget.fire(_:))
        targets.append(catTarget)
        side.addSubview(categoryPopup)

        tableView = NSTableView()
        tableView.headerView = nil
        tableView.backgroundColor = .clear
        tableView.rowHeight = 56
        tableView.intercellSpacing = NSSize(width: 0, height: 6)
        tableView.selectionHighlightStyle = .regular
        tableView.style = .plain
        tableView.dataSource = self
        tableView.delegate = self
        let col = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("preset"))
        col.resizingMask = .autoresizingMask
        tableView.addTableColumn(col)

        presetScroll = NSScrollView()
        presetScroll.documentView = tableView
        presetScroll.hasVerticalScroller = true
        presetScroll.drawsBackground = false
        presetScroll.translatesAutoresizingMaskIntoConstraints = false
        side.addSubview(presetScroll)

        let save = NSButton(title: "Save current as preset…", target: nil, action: nil)
        save.bezelStyle = .rounded
        save.contentTintColor = accent
        save.translatesAutoresizingMaskIntoConstraints = false
        let saveTarget = ActionTarget { [weak self] in self?.savePresetPrompt() }
        save.target = saveTarget; save.action = #selector(ActionTarget.fire(_:))
        targets.append(saveTarget)
        side.addSubview(save)

        NSLayoutConstraint.activate([
            head.leadingAnchor.constraint(equalTo: side.leadingAnchor, constant: 18),
            head.topAnchor.constraint(equalTo: side.topAnchor, constant: 18),
            searchField.leadingAnchor.constraint(equalTo: side.leadingAnchor, constant: 14),
            searchField.trailingAnchor.constraint(equalTo: side.trailingAnchor, constant: -14),
            searchField.topAnchor.constraint(equalTo: head.bottomAnchor, constant: 12),
            categoryPopup.leadingAnchor.constraint(equalTo: searchField.leadingAnchor),
            categoryPopup.trailingAnchor.constraint(equalTo: searchField.trailingAnchor),
            categoryPopup.topAnchor.constraint(equalTo: searchField.bottomAnchor, constant: 8),
            presetScroll.leadingAnchor.constraint(equalTo: side.leadingAnchor, constant: 10),
            presetScroll.trailingAnchor.constraint(equalTo: side.trailingAnchor, constant: -10),
            presetScroll.topAnchor.constraint(equalTo: categoryPopup.bottomAnchor, constant: 10),
            presetScroll.bottomAnchor.constraint(equalTo: save.topAnchor, constant: -12),
            save.leadingAnchor.constraint(equalTo: searchField.leadingAnchor),
            save.trailingAnchor.constraint(equalTo: searchField.trailingAnchor),
            save.bottomAnchor.constraint(equalTo: side.bottomAnchor, constant: -16)
        ])
        return side
    }

    private func buildCenter() -> NSView {
        let center = NSView()
        center.wantsLayer = true
        center.layer?.backgroundColor = NSColor(calibratedRed: 0.032, green: 0.04, blue: 0.058, alpha: 1).cgColor

        previewCanvas = PreviewCanvas(frame: .zero)
        previewCanvas.translatesAutoresizingMaskIntoConstraints = false
        center.addSubview(previewCanvas)

        selectedLabel = label("Fortnite Classic", size: 12, weight: .medium, color: .secondaryLabelColor)
        selectedLabel.translatesAutoresizingMaskIntoConstraints = false
        center.addSubview(selectedLabel)

        let zoomControl = NSSegmentedControl(labels: ["1×", "2×", "3×", "4×"],
                                             trackingMode: .selectOne,
                                             target: nil, action: nil)
        zoomControl.selectedSegment = 2
        zoomControl.translatesAutoresizingMaskIntoConstraints = false
        let zoomTarget = ActionTarget { [weak self, weak zoomControl] in
            guard let self, let z = zoomControl else { return }
            self.zoom = [1, 2, 3, 4][max(0, min(3, z.selectedSegment))]
            self.preview.zoom = self.zoom
        }
        zoomControl.target = zoomTarget
        zoomControl.action = #selector(ActionTarget.fire(_:))
        targets.append(zoomTarget)
        center.addSubview(zoomControl)

        let aimControl = NSSegmentedControl(labels: ["Hip", "Aim"],
                                            trackingMode: .selectOne,
                                            target: nil, action: nil)
        aimControl.selectedSegment = 0
        aimControl.translatesAutoresizingMaskIntoConstraints = false
        let aimTarget = ActionTarget { [weak self, weak aimControl] in
            guard let self, let a = aimControl else { return }
            self.previewAim = a.selectedSegment == 1
            self.preview.ads = self.previewAim ? CGFloat(self.aimScale) : 1
            self.preview.needsDisplay = true
        }
        aimControl.target = aimTarget
        aimControl.action = #selector(ActionTarget.fire(_:))
        targets.append(aimTarget)
        center.addSubview(aimControl)

        let hint = label("Presets preview here. Click Equip to apply.  Aim size is global for every crosshair.",
                         size: 10, color: .tertiaryLabelColor)
        hint.translatesAutoresizingMaskIntoConstraints = false
        center.addSubview(hint)

        NSLayoutConstraint.activate([
            previewCanvas.leadingAnchor.constraint(equalTo: center.leadingAnchor, constant: 22),
            previewCanvas.trailingAnchor.constraint(equalTo: center.trailingAnchor, constant: -22),
            previewCanvas.topAnchor.constraint(equalTo: center.topAnchor, constant: 20),
            previewCanvas.bottomAnchor.constraint(equalTo: selectedLabel.topAnchor, constant: -14),
            previewCanvas.heightAnchor.constraint(greaterThanOrEqualToConstant: 320),

            selectedLabel.leadingAnchor.constraint(equalTo: previewCanvas.leadingAnchor, constant: 2),
            selectedLabel.bottomAnchor.constraint(equalTo: zoomControl.topAnchor, constant: -10),
            zoomControl.trailingAnchor.constraint(equalTo: previewCanvas.trailingAnchor),
            zoomControl.bottomAnchor.constraint(equalTo: hint.topAnchor, constant: -8),
            aimControl.leadingAnchor.constraint(equalTo: previewCanvas.leadingAnchor),
            aimControl.bottomAnchor.constraint(equalTo: zoomControl.bottomAnchor),
            aimControl.widthAnchor.constraint(equalToConstant: 120),
            hint.leadingAnchor.constraint(equalTo: previewCanvas.leadingAnchor, constant: 2),
            hint.bottomAnchor.constraint(equalTo: center.bottomAnchor, constant: -16)
        ])
        return center
    }

    private func buildInspector() -> NSView {
        let side = NSView()
        side.wantsLayer = true
        side.layer?.backgroundColor = NSColor(calibratedRed: 0.055, green: 0.065, blue: 0.09, alpha: 1).cgColor

        let head = smallCaps("Inspector")
        head.translatesAutoresizingMaskIntoConstraints = false
        side.addSubview(head)

        inspectorStack = NSStackView()
        inspectorStack.orientation = .vertical
        inspectorStack.alignment = .leading
        inspectorStack.spacing = 12
        inspectorStack.translatesAutoresizingMaskIntoConstraints = true

        let doc = FlippedView(frame: .zero)
        doc.addSubview(inspectorStack)
        inspectorDoc = doc

        let scroll = NSScrollView()
        scroll.drawsBackground = false
        scroll.hasVerticalScroller = true
        scroll.translatesAutoresizingMaskIntoConstraints = false
        scroll.documentView = doc
        inspectorScroll = scroll
        side.addSubview(scroll)

        NSLayoutConstraint.activate([
            head.leadingAnchor.constraint(equalTo: side.leadingAnchor, constant: 18),
            head.topAnchor.constraint(equalTo: side.topAnchor, constant: 18),
            scroll.leadingAnchor.constraint(equalTo: side.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: side.trailingAnchor),
            scroll.topAnchor.constraint(equalTo: head.bottomAnchor, constant: 10),
            scroll.bottomAnchor.constraint(equalTo: side.bottomAnchor)
        ])
        return side
    }

    // MARK: Presets

    private func reloadPresets() {
        let all = store.allPresets
        let cat = categoryFilter
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        visiblePresets = all.filter { p in
            (cat == "All" || p.displayCategory == cat) &&
            (q.isEmpty || p.name.lowercased().contains(q) || p.displayCategory.lowercased().contains(q))
        }
        tableView.reloadData()
        suppressSelection = true
        if let idx = visiblePresets.firstIndex(where: { $0.name == draftPresetName }) {
            tableView.selectRowIndexes(IndexSet(integer: idx), byExtendingSelection: false)
            tableView.scrollRowToVisible(idx)
        } else {
            tableView.deselectAll(nil)
        }
        suppressSelection = false
    }

    func numberOfRows(in tableView: NSTableView) -> Int { visiblePresets.count }

    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        guard row < visiblePresets.count else { return nil }
        let id = NSUserInterfaceItemIdentifier("presetCell")
        let cell = tableView.makeView(withIdentifier: id, owner: self) as? PresetCellView ?? {
            let c = PresetCellView(frame: .zero)
            c.identifier = id
            return c
        }()
        cell.configure(visiblePresets[row])
        return cell
    }

    func tableViewSelectionDidChange(_ notification: Notification) {
        guard !suppressSelection else { return }
        let row = tableView.selectedRow
        guard row >= 0, row < visiblePresets.count else { return }
        apply(visiblePresets[row])
    }

    private func apply(_ p: CrosshairPreset) {
        draftStyle = p.style
        draftPresetName = p.name
        refreshPreview()
        rebuildInspector()
    }

    private func refreshPreview() {
        preview.style = draftStyle
        preview.zoom = zoom
        preview.ads = previewAim ? CGFloat(aimScale) : 1
        preview.needsDisplay = true
        previewCanvas.needsDisplay = true
        selectedLabel.stringValue = "Preview: \(draftPresetName)  ·  Equipped: \(store.config.selectedPreset)"
        let dirty = draftStyle != store.config.style || draftPresetName != store.config.selectedPreset
        equipButton?.title = dirty ? "Equip" : "Equipped"
        equipButton?.isEnabled = dirty
    }

    private func equipDraft() {
        store.config.style = draftStyle
        store.config.selectedPreset = draftPresetName
        store.save()
        overlay.style = draftStyle
        NotificationCenter.default.post(name: .crosshairEquippedChanged, object: nil)
        refreshPreview()
    }

    private func syncDraftFromStore() {
        draftStyle = store.config.style
        draftPresetName = store.config.selectedPreset
        refreshPreview()
        rebuildInspector()
        reloadPresets()
    }

    private func savePresetPrompt() {
        let alert = NSAlert()
        alert.messageText = "Save crosshair preset"
        alert.informativeText = "Name this crosshair. It will be added to your library."
        alert.addButton(withTitle: "Save")
        alert.addButton(withTitle: "Cancel")

        let accessory = NSView(frame: NSRect(x: 0, y: 0, width: 280, height: 58))
        let field = NSTextField(frame: NSRect(x: 0, y: 32, width: 280, height: 24))
        field.placeholderString = "Preset name"
        field.stringValue = draftPresetName + " Copy"
        accessory.addSubview(field)
        let popup = NSPopUpButton(frame: NSRect(x: 0, y: 0, width: 280, height: 24), pullsDown: false)
        popup.addItems(withTitles: ["Fortnite", "Tactical", "Crosshair X", "Dots", "Circles", "Minimal", "Bold", "Sniper", "Pro", "Custom"])
        popup.selectItem(withTitle: "Custom")
        accessory.addSubview(popup)
        alert.accessoryView = accessory

        guard alert.runModal() == .alertFirstButtonReturn else { return }
        let name = field.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return }
        if store.allPresets.contains(where: { $0.name.caseInsensitiveCompare(name) == .orderedSame }) {
            let a = NSAlert()
            a.messageText = "Name already exists"
            a.informativeText = "Pick a different name."
            a.runModal()
            return
        }
        let p = CrosshairPreset(name: name, style: draftStyle, category: popup.titleOfSelectedItem ?? "Custom")
        store.config.presets.append(p)
        store.save()
        draftPresetName = name
        reloadPresets()
        refreshPreview()
    }

    private func deleteSelectedPreset() {
        let name = draftPresetName
        guard let idx = store.config.presets.firstIndex(where: { $0.name == name }) else {
            let a = NSAlert()
            a.messageText = "Built-in preset"
            a.informativeText = "Built-in presets cannot be deleted. Save your own copy first."
            a.runModal()
            return
        }
        store.config.presets.remove(at: idx)
        if store.config.selectedPreset == name {
            let fallback = BuiltinPresets.all.first!
            store.config.selectedPreset = fallback.name
            store.config.style = fallback.style
            overlay.style = fallback.style
            NotificationCenter.default.post(name: .crosshairEquippedChanged, object: nil)
        }
        store.save()
        syncDraftFromStore()
    }

    private func resetCurrent() {
        draftStyle = store.config.style
        draftPresetName = store.config.selectedPreset
        refreshPreview()
        rebuildInspector()
        reloadPresets()
    }

    private func activateGame() {
        if let app = FortniteApp.runningApplication() {
            app.activate(options: [.activateIgnoringOtherApps])
        } else {
            NSWorkspace.shared.open(URL(fileURLWithPath: "/Applications/Fortnite.app"))
        }
    }

    // MARK: Inspector

    private func rebuildInspector() {
        if inspectorTargetStart > 0, inspectorTargetStart <= targets.count {
            targets.removeSubrange(inspectorTargetStart..<targets.count)
        }
        inspectorTargetStart = targets.count
        for v in inspectorStack.arrangedSubviews {
            inspectorStack.removeArrangedSubview(v)
            v.removeFromSuperview()
        }
        // Keep header/search targets alive; only the inspector's controls are
        // replaced here. (NSControl targets are not retained.)

        inspectorStack.addArrangedSubview(card("Shape", [
            popupRow("Crosshair", items: CrosshairShape.allCases.map { $0.title },
                     selected: CrosshairShape.allCases.firstIndex(of: style.shape) ?? 0) { [weak self] idx in
                guard let self, idx >= 0, idx < CrosshairShape.allCases.count else { return }
                self.style.shape = CrosshairShape.allCases[idx]
                self.applyStyle(rebuild: true)
            },
            checkbox("Center dot", style.showDot) { [weak self] v in
                self?.style.showDot = v; self?.applyStyle(rebuild: true)
            },
            checkbox("Circle", style.showCircle) { [weak self] v in
                self?.style.showCircle = v; self?.applyStyle(rebuild: true)
            },
            checkbox("Outline", style.showOutline) { [weak self] v in
                self?.style.showOutline = v; self?.applyStyle(rebuild: true)
            },
            checkbox("Outer lines", style.showOuter) { [weak self] v in
                self?.style.showOuter = v; self?.applyStyle(rebuild: true)
            }
        ]))

        var geometry: [NSView] = [
            slider("Hip size", style.scale, 0.4...3.0) { [weak self] v in self?.style.scale = v },
            slider("Aim size (×)", aimScale, 0.30...1.2) { [weak self] v in self?.setAimScale(v) },
            slider("Gap", style.gap, 0...40) { [weak self] v in self?.style.gap = v },
            slider("Length", style.length, 0...40) { [weak self] v in self?.style.length = v },
            slider("Thickness", style.thickness, 0.5...10) { [weak self] v in self?.style.thickness = v },
            slider("Dot size", style.dotSize, 0...10) { [weak self] v in self?.style.dotSize = v },
            slider("Circle radius", style.circleRadius, 2...40) { [weak self] v in self?.style.circleRadius = v },
            slider("Rotation", style.rotation, -45...45) { [weak self] v in self?.style.rotation = v },
            slider("Opacity", style.opacity, 0.05...1) { [weak self] v in self?.style.opacity = v }
        ]
        if style.showOutline {
            geometry.append(slider("Outline width", style.outlineWidth, 0...6) { [weak self] v in self?.style.outlineWidth = v })
        }
        inspectorStack.addArrangedSubview(card("Geometry", geometry))

        inspectorStack.addArrangedSubview(card("Color", [
            colorRow("Crosshair", style.color) { [weak self] c in
                self?.style.color = c; self?.applyStyle()
            },
            colorRow("Outline", style.outlineColor) { [weak self] c in
                self?.style.outlineColor = c; self?.applyStyle()
            }
        ]))

        if style.showOuter {
            inspectorStack.addArrangedSubview(card("Outer lines", [
                slider("Outer gap", style.outerGap, 0...50) { [weak self] v in self?.style.outerGap = v },
                slider("Outer length", style.outerLength, 0...25) { [weak self] v in self?.style.outerLength = v },
                slider("Outer thickness", style.outerThickness, 0.5...5) { [weak self] v in self?.style.outerThickness = v }
            ]))
        }

        inspectorStack.addArrangedSubview(card("Dynamic bloom", [
            checkbox("Enable bloom (expands on fire/movement)", style.bloomEnabled ?? false) { [weak self] v in
                self?.style.bloomEnabled = v
                self?.applyStyle(rebuild: true)
            },
            slider("Firing bloom", style.bloom, 0...30) { [weak self] v in self?.style.bloom = v },
            slider("Bloom speed", style.bloomSpeed, 1...30) { [weak self] v in self?.style.bloomSpeed = v },
            slider("Movement bloom", style.movementBloom, 0...20) { [weak self] v in self?.style.movementBloom = v },
        ]))

        let sniperToggle = checkbox("Hide while scoped with a sniper", store.config.hideSniperADS ?? true) { [weak self] v in
            self?.store.config.hideSniperADS = v
            self?.store.save()
            NotificationCenter.default.post(name: .crosshairConfigChanged, object: nil)
        }
        let sniperNote = label("Uses Fortnite's local reticle log to recognise the equipped sniper. Experimental; the scope reticle itself is drawn by the game.",
                               size: 10, color: .secondaryLabelColor)
        sniperNote.lineBreakMode = .byWordWrapping
        sniperNote.maximumNumberOfLines = 0
        inspectorStack.addArrangedSubview(card("Sniper", [sniperToggle, sniperNote]))

        let recenter = NSButton(title: "Recenter crosshair", target: nil, action: nil)
        recenter.bezelStyle = .rounded
        recenter.contentTintColor = accent
        let recenterTarget = ActionTarget { [weak self] in
            guard let self else { return }
            self.style.offsetX = 0; self.style.offsetY = 0
            self.applyStyle(rebuild: true)
        }
        recenter.target = recenterTarget
        recenter.action = #selector(ActionTarget.fire(_:))
        targets.append(recenterTarget)
        inspectorStack.addArrangedSubview(card("Actions", [recenter]))

        let footer = label("Preview is staged. Click Equip to apply it to the overlay.", size: 10, color: .tertiaryLabelColor)
        footer.lineBreakMode = .byWordWrapping
        footer.maximumNumberOfLines = 0
        inspectorStack.addArrangedSubview(footer)
    }

    private func layoutInspector() {
        guard let scroll = inspectorScroll, let doc = inspectorDoc else { return }
        let contentWidth = max(300, scroll.contentView.bounds.width)
        let w = max(260, contentWidth - 28)
        inspectorStack.layoutSubtreeIfNeeded()
        let fitting = inspectorStack.fittingSize
        inspectorStack.frame = NSRect(x: 14, y: 14, width: w, height: max(100, fitting.height))
        doc.frame = NSRect(x: 0, y: 0, width: contentWidth,
                           height: inspectorStack.frame.maxY + 14)
    }

    override func viewDidLayout() {
        super.viewDidLayout()
        layoutInspector()
    }

    private func applyStyle(rebuild: Bool = false) {
        preview.style = draftStyle
        preview.zoom = zoom
        preview.ads = previewAim ? CGFloat(aimScale) : 1
        preview.needsDisplay = true
        selectedLabel.stringValue = "Preview: \(draftPresetName)  ·  Equipped: \(store.config.selectedPreset)"
        let dirty = draftStyle != store.config.style || draftPresetName != store.config.selectedPreset
        equipButton?.title = dirty ? "Equip" : "Equipped"
        equipButton?.isEnabled = dirty
        if rebuild {
            // Never tear down the inspector from inside a control's action;
            // the sender is one of the views being removed.
            DispatchQueue.main.async { [weak self] in self?.rebuildInspector() }
        }
    }

    // MARK: Controls

    private func card(_ title: String, _ views: [NSView]) -> NSView {
        let box = NSView()
        box.wantsLayer = true
        box.layer?.cornerRadius = 12
        box.layer?.backgroundColor = cardBG.cgColor
        box.layer?.borderWidth = 1
        box.layer?.borderColor = hairline.cgColor
        box.widthAnchor.constraint(equalToConstant: 300).isActive = true

        let stack = NSStackView()
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 9
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.addArrangedSubview(smallCaps(title))
        for v in views {
            stack.addArrangedSubview(v)
            v.widthAnchor.constraint(equalToConstant: 276).isActive = true
        }
        box.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: box.leadingAnchor, constant: 12),
            stack.trailingAnchor.constraint(equalTo: box.trailingAnchor, constant: -12),
            stack.topAnchor.constraint(equalTo: box.topAnchor, constant: 11),
            stack.bottomAnchor.constraint(equalTo: box.bottomAnchor, constant: -12)
        ])
        return box
    }

    private func slider(_ title: String, _ value: Double, _ range: ClosedRange<Double>,
                        onChange: @escaping (Double) -> Void) -> NSView {
        let row = NSStackView()
        row.orientation = .vertical
        row.alignment = .leading
        row.spacing = 2

        let top = NSStackView()
        top.orientation = .horizontal
        top.distribution = .fill
        let l = label(title, size: 11, color: .secondaryLabelColor)
        let readout = label(String(format: "%.1f", value), size: 11, weight: .medium)
        readout.alignment = .right
        readout.font = NSFont.monospacedDigitSystemFont(ofSize: 11, weight: .medium)
        top.addArrangedSubview(l)
        top.addArrangedSubview(readout)

        let s = NSSlider(value: value, minValue: range.lowerBound, maxValue: range.upperBound,
                         target: nil, action: nil)
        s.isContinuous = true
        s.controlSize = .small
        let target = ActionTarget { [weak self] in
            guard let self else { return }
            readout.stringValue = String(format: "%.1f", s.doubleValue)
            onChange(s.doubleValue)
            self.applyStyle()
        }
        s.target = target
        s.action = #selector(ActionTarget.fire(_:))
        targets.append(target)

        row.addArrangedSubview(top)
        row.addArrangedSubview(s)
        top.widthAnchor.constraint(equalTo: row.widthAnchor).isActive = true
        s.widthAnchor.constraint(equalTo: row.widthAnchor).isActive = true
        return row
    }

    private func checkbox(_ title: String, _ value: Bool, onChange: @escaping (Bool) -> Void) -> NSButton {
        let b = NSButton(checkboxWithTitle: title, target: nil, action: nil)
        b.state = value ? .on : .off
        b.font = NSFont.systemFont(ofSize: 11.5)
        let target = ActionTarget { [weak self] in
            guard let self else { return }
            onChange(b.state == .on)
            self.applyStyle()
        }
        b.target = target
        b.action = #selector(ActionTarget.fire(_:))
        targets.append(target)
        return b
    }

    private func colorRow(_ title: String, _ color: CodableColor,
                          onChange: @escaping (CodableColor) -> Void) -> NSView {
        let row = NSStackView()
        row.orientation = .horizontal
        row.spacing = 8
        let l = label(title, size: 11, color: .secondaryLabelColor)
        let well = NSColorWell()
        well.color = color.nsColor
        well.translatesAutoresizingMaskIntoConstraints = false
        well.widthAnchor.constraint(equalToConstant: 44).isActive = true
        well.heightAnchor.constraint(equalToConstant: 22).isActive = true
        let target = ActionTarget { [weak self] in
            guard let self else { return }
            onChange(CodableColor(well.color))
            self.applyStyle()
        }
        well.target = target
        well.action = #selector(ActionTarget.fire(_:))
        targets.append(target)
        row.addArrangedSubview(l)
        row.addArrangedSubview(well)
        return row
    }

    private func popupRow(_ title: String, items: [String], selected: Int,
                          onChange: @escaping (Int) -> Void) -> NSView {
        let row = NSStackView()
        row.orientation = .horizontal
        row.spacing = 8
        let l = label(title, size: 11, color: .secondaryLabelColor)
        l.widthAnchor.constraint(equalToConstant: 74).isActive = true
        let p = NSPopUpButton(frame: .zero, pullsDown: false)
        p.addItems(withTitles: items)
        if selected >= 0 && selected < items.count { p.selectItem(at: selected) }
        p.controlSize = .small
        p.font = NSFont.systemFont(ofSize: 11)
        let target = ActionTarget { [weak self] in
            guard let self else { return }
            onChange(p.indexOfSelectedItem)
            self.applyStyle()
        }
        p.target = target
        p.action = #selector(ActionTarget.fire(_:))
        targets.append(target)
        row.addArrangedSubview(l)
        row.addArrangedSubview(p)
        return row
    }

    // MARK: Status

    private func refreshStatus() {
        let running = FortniteApp.isRunning()
        statusDot.layer?.backgroundColor = (running ? NSColor.systemGreen : NSColor.systemOrange).cgColor
        statusLabel.stringValue = running ? "Fortnite running" : "Fortnite not running"
        if !running {
            statusLabel.textColor = .secondaryLabelColor
        } else {
            statusLabel.textColor = .labelColor
        }
    }
}
