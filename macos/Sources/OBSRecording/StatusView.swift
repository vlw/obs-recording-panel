import AppKit

@MainActor
final class StatusView: NSView {
    let client: OBSClient
    var showMenu: (() -> Void)?
    private let pauseButton = NSButton()
    private let micButton = NSButton()
    private let clocks = ClockView()
    private let dot = DotView()
    private var blinker: Timer?

    init(client: OBSClient, frame: NSRect) {
        self.client = client
        super.init(frame: frame)
        autoresizingMask = [.width, .height]
        clocks.client = client
        clocks.clicked = { [weak self] in self?.showMenu?() }
        let contextClick = NSClickGestureRecognizer(target: self, action: #selector(menuClick))
        contextClick.buttonMask = 0x2
        addGestureRecognizer(contextClick)
        addSubview(clocks)
        for button in [pauseButton, micButton] {
            button.isBordered = false
            button.imagePosition = .imageOnly
            button.bezelStyle = .regularSquare
            button.target = self
            addSubview(button)
        }
        pauseButton.action = #selector(pause)
        micButton.action = #selector(mute)
        // The indicator ignores hit testing, so the whole button remains clickable.
        micButton.addSubview(dot)
        blinker = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.updateDot() }
        }
        if let blinker { RunLoop.main.add(blinker, forMode: .common) }
        update()
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) unsupported") }
    func shutdown() { blinker?.invalidate(); blinker = nil }
    override func layout() {
        super.layout()
        clocks.frame = NSRect(x: 0, y: 0, width: bounds.width - 52, height: bounds.height)
        pauseButton.frame = NSRect(x: bounds.width - 52, y: 0, width: 26, height: bounds.height)
        micButton.frame = NSRect(x: bounds.width - 26, y: 0, width: 26, height: bounds.height)
        dot.frame = NSRect(x: 19, y: max(0, bounds.height - 8), width: 5, height: 5)
    }
    func update() {
        let pauseTitle = client.paused ? "Продолжить запись" : "Приостановить запись"
        pauseButton.image = NSImage(systemSymbolName: client.paused ? "play.fill" : "pause.fill", accessibilityDescription: pauseTitle)
        pauseButton.toolTip = pauseTitle
        pauseButton.setAccessibilityLabel(pauseTitle)
        pauseButton.isEnabled = client.canPause
        let micTitle = !client.micKnown ? "Микрофон недоступен" : client.muted ? "Включить микрофон" : "Выключить микрофон"
        micButton.image = NSImage(systemSymbolName: client.micKnown && !client.muted ? "mic.fill" : "mic.slash.fill", accessibilityDescription: micTitle)
        micButton.toolTip = "\(micTitle) · \(client.settings.microphone)"
        micButton.setAccessibilityLabel(micTitle)
        micButton.isEnabled = client.canMute
        clocks.toolTip = client.details
        clocks.setAccessibilityLabel(client.details + ". Нажмите для настроек.")
        clocks.needsDisplay = true
        updateDot()
    }
    private func updateDot() {
        dot.isHidden = !(client.connected && client.micKnown && !client.muted && Date().timeIntervalSince1970.truncatingRemainder(dividingBy: 1) < 0.5)
    }
    @objc private func pause() { client.pauseOrResume() }
    @objc private func mute() { client.toggleMicrophone() }
    @objc private func menuClick() { showMenu?() }
}

@MainActor
private final class DotView: NSView {
    override func hitTest(_ point: NSPoint) -> NSView? { nil }
    override func draw(_ dirtyRect: NSRect) {
        NSColor.systemRed.setFill()
        NSBezierPath(ovalIn: bounds).fill()
    }
}

@MainActor
private final class ClockView: NSButton {
    weak var client: OBSClient?
    var clicked: (() -> Void)?
    override var isFlipped: Bool { true }
    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        isBordered = false
        target = self; action = #selector(invoke)
        setAccessibilityLabel("Время записи и настройки OBS")
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) unsupported") }
    @objc private func invoke() { clicked?() }
    override func draw(_ dirtyRect: NSRect) {
        guard let client else { return }
        let gap: CGFloat = 1
        let rowHeight = (bounds.height - gap) / 2
        // The physical menu-bar height limits two-row typography.
        let size = min(CGFloat(client.settings.fontSize), max(8, rowHeight - 1))
        let font = NSFont.monospacedDigitSystemFont(ofSize: size, weight: .medium)
        let known = client.connected && client.recordKnown
        let upper = known ? ClockText.compact(client.duration) : "--:--"
        let lower = known ? ClockText.compact(client.remaining) : "--:--"
        let topY: CGFloat = 0
        let bottomY = rowHeight + gap
        func text(_ value: String, y: CGFloat, color: NSColor) {
            let attr: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color]
            let string = value as NSString
            let height = string.size(withAttributes: attr).height
            string.draw(at: NSPoint(x: 15, y: y + (rowHeight - height) / 2), withAttributes: attr)
        }
        text(upper, y: topY, color: client.paused ? .secondaryLabelColor : .labelColor)
        text(lower, y: bottomY, color: client.remaining == 0 ? .systemRed : client.remaining <= Double(client.settings.warningMinutes * 60) ? .systemOrange : .secondaryLabelColor)
        NSColor.separatorColor.setFill()
        NSRect(x: 3, y: rowHeight, width: bounds.width - 6, height: 0.5).fill()
        let center = rowHeight / 2
        if known && client.recording && client.paused {
            NSColor.systemOrange.setFill()
            NSRect(x: 4, y: center - 3.5, width: 2, height: 7).fill()
            NSRect(x: 8, y: center - 3.5, width: 2, height: 7).fill()
        } else {
            (known && client.recording ? NSColor.systemRed : NSColor.disabledControlTextColor).setFill()
            NSBezierPath(ovalIn: NSRect(x: 4, y: center - 3, width: 6, height: 6)).fill()
        }
        NSColor.secondaryLabelColor.setStroke()
        let clock = NSBezierPath(ovalIn: NSRect(x: 3.5, y: bottomY + center - 3.5, width: 7, height: 7))
        clock.lineWidth = 0.8; clock.stroke()
        let hands = NSBezierPath()
        hands.move(to: NSPoint(x: 7, y: bottomY + center - 2.5))
        hands.line(to: NSPoint(x: 7, y: bottomY + center))
        hands.line(to: NSPoint(x: 9, y: bottomY + center))
        hands.lineWidth = 0.8; hands.stroke()
    }
}
