import Cocoa
import Foundation

// ── Constants ──
let PORT: UInt16 = 19876
let LIGHT_RADIUS: CGFloat = 22
let LIGHT_GAP: CGFloat = 12
let PADDING: CGFloat = 12
let PANEL_WIDTH: CGFloat = PADDING * 2 + LIGHT_RADIUS * 2 * 3 + LIGHT_GAP * 2  // ~172
let PANEL_HEIGHT: CGFloat = PADDING * 2 + LIGHT_RADIUS * 2                     // ~68

// ── Colors ──
let colorOff: [String: NSColor] = [
    "red":    NSColor(red: 0.20, green: 0.00, blue: 0.00, alpha: 1.0),
    "yellow": NSColor(red: 0.20, green: 0.16, blue: 0.00, alpha: 1.0),
    "green":  NSColor(red: 0.00, green: 0.20, blue: 0.00, alpha: 1.0),
]
let colorOn: [String: NSColor] = [
    "red":    NSColor(red: 1.0, green: 0.13, blue: 0.13, alpha: 1.0),
    "yellow": NSColor(red: 1.0, green: 0.80, blue: 0.00, alpha: 1.0),
    "green":  NSColor(red: 0.13, green: 0.87, blue: 0.27, alpha: 1.0),
]
let colorGlow: [String: NSColor] = [
    "red":    NSColor(red: 0.40, green: 0.07, blue: 0.07, alpha: 1.0),
    "yellow": NSColor(red: 0.40, green: 0.33, blue: 0.00, alpha: 1.0),
    "green":  NSColor(red: 0.07, green: 0.40, blue: 0.13, alpha: 1.0),
]

// ── Traffic Light View ──
class TrafficLightView: NSView {
    var state: String = "green" {
        didSet { needsDisplay = true }
    }
    private var pulsePhase: CGFloat = 1.0
    private var timer: Timer?

    let colors = ["red", "yellow", "green"]

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        layer?.cornerRadius = 12
        layer?.backgroundColor = NSColor(white: 0.10, alpha: 1.0).cgColor
        layer?.borderColor = NSColor(white: 0.22, alpha: 1.0).cgColor
        layer?.borderWidth = 1.0
    }

    required init?(coder: NSCoder) { fatalError() }

    func setState(_ newState: String) {
        state = newState
        if newState == "thinking" {
            startPulse()
        } else {
            stopPulse()
            pulsePhase = 1.0
            needsDisplay = true
        }
    }

    private func startPulse() {
        guard timer == nil else { return }
        timer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            self.pulsePhase = (sin(CACurrentMediaTime() * 5) + 1) / 2
            self.needsDisplay = true
        }
    }

    private func stopPulse() {
        timer?.invalidate()
        timer = nil
    }

    func position(for color: String) -> CGPoint {
        let idx = CGFloat(colors.firstIndex(of: color)!)
        let cx = PADDING + LIGHT_RADIUS + idx * (LIGHT_RADIUS * 2 + LIGHT_GAP)
        let cy = PADDING + LIGHT_RADIUS
        return CGPoint(x: cx, y: cy)
    }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)

        for color in colors {
            let center = position(for: color)
            let rect = NSRect(
                x: center.x - LIGHT_RADIUS,
                y: center.y - LIGHT_RADIUS,
                width: LIGHT_RADIUS * 2,
                height: LIGHT_RADIUS * 2
            )
            let glowRect = rect.insetBy(dx: -5, dy: -5)

            let (fillColor, showGlow): (NSColor, Bool) = {
                switch state {
                case "off":
                    return (colorOff[color]!, false)
                case "thinking":
                    if color == "yellow" {
                        let t = 0.3 + 0.7 * pulsePhase
                        return (lerpColor(from: colorOff["yellow"]!, to: colorOn["yellow"]!, t: t), true)
                    }
                    return (colorOff[color]!, false)
                case color:
                    return (colorOn[color]!, true)
                default:
                    return (colorOff[color]!, false)
                }
            }()

            // Glow ring
            if showGlow {
                let glowPath = NSBezierPath(ovalIn: glowRect)
                let glowColor: NSColor
                if state == "thinking" && color == "yellow" {
                    let t = 0.3 + 0.7 * pulsePhase
                    glowColor = lerpColor(from: NSColor(red: 0.15, green: 0.05, blue: 0.0, alpha: 1.0),
                                          to: colorGlow["yellow"]!, t: t)
                } else {
                    glowColor = colorGlow[color]!
                }
                glowColor.setFill()
                glowPath.fill()
            }

            // Main light circle
            let lightPath = NSBezierPath(ovalIn: rect)
            fillColor.setFill()
            lightPath.fill()

            // Subtle border
            NSColor(white: 0.25, alpha: 1.0).setStroke()
            lightPath.lineWidth = 0.8
            lightPath.stroke()
        }
    }
}

func lerpColor(from c1: NSColor, to c2: NSColor, t: CGFloat) -> NSColor {
    let t = max(0, min(1, t))
    return NSColor(
        red:   c1.redComponent   + (c2.redComponent   - c1.redComponent)   * t,
        green: c1.greenComponent + (c2.greenComponent - c1.greenComponent) * t,
        blue:  c1.blueComponent  + (c2.blueComponent  - c1.blueComponent)  * t,
        alpha: 1.0
    )
}

// ── Floating Panel ──
class TrafficLightPanel: NSPanel {
    var lightView: TrafficLightView!

    init() {
        let size = NSSize(width: PANEL_WIDTH, height: PANEL_HEIGHT)
        let screen = NSScreen.main ?? NSScreen.screens[0]
        let screenFrame = screen.visibleFrame
        let origin = NSPoint(
            x: screenFrame.maxX - size.width - 20,
            y: screenFrame.maxY - size.height - 80
        )

        super.init(
            contentRect: NSRect(origin: origin, size: size),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )

        isFloatingPanel = true
        level = .floating
        collectionBehavior = [.canJoinAllSpaces, .stationary]
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        isMovableByWindowBackground = true
        isReleasedWhenClosed = false

        lightView = TrafficLightView(frame: NSRect(origin: .zero, size: size))
        contentView = lightView

        // Right click to close
        lightView.addGestureRecognizer(
            NSClickGestureRecognizer(target: self, action: #selector(rightClick(_:)))
        )
    }

    @objc func rightClick(_ gesture: NSClickGestureRecognizer) {
        if gesture.buttonMask == 0x2 { // right click
            NSApp.terminate(nil)
        }
    }

    func setState(_ s: String) {
        DispatchQueue.main.async {
            self.lightView.setState(s)
        }
    }
}

// ── HTTP Server ──
class TrafficLightServer {
    var panel: TrafficLightPanel?
    var listener: FileHandle?

    func start(panel: TrafficLightPanel) {
        self.panel = panel

        DispatchQueue.global(qos: .background).async {
            self.runServer()
        }
    }

    private func runServer() {
        let sock = socket(AF_INET, SOCK_STREAM, 0)
        guard sock >= 0 else { return }

        var reuse = 1
        setsockopt(sock, SOL_SOCKET, SO_REUSEADDR, &reuse, socklen_t(MemoryLayout<Int32>.size))

        var addr = sockaddr_in()
        addr.sin_family = sa_family_t(AF_INET)
        addr.sin_port = CFSwapInt16HostToBig(PORT)
        addr.sin_addr.s_addr = INADDR_ANY

        let bindResult = withUnsafePointer(to: &addr) {
            $0.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                bind(sock, $0, socklen_t(MemoryLayout<sockaddr_in>.size))
            }
        }
        guard bindResult >= 0 else { close(sock); return }

        listen(sock, 5)

        while true {
            let client = accept(sock, nil, nil)
            guard client >= 0 else { continue }

            DispatchQueue.global(qos: .background).async {
                self.handleClient(client)
            }
        }
    }

    private func handleClient(_ client: Int32) {
        defer { close(client) }

        var buf = [UInt8](repeating: 0, count: 4096)
        let n = recv(client, &buf, buf.count, 0)
        guard n > 0 else { return }

        let request = String(bytes: buf[0..<Int(n)], encoding: .utf8) ?? ""
        let lines = request.components(separatedBy: "\r\n")
        guard let firstLine = lines.first else { return }
        let parts = firstLine.components(separatedBy: " ")
        guard parts.count >= 2 else { return }

        var path = parts[1]
        if path.hasPrefix("/") { path = String(path.dropFirst()) }

        let validStates = ["off", "red", "yellow", "green", "thinking"]
        var responseBody = ""
        var newState: String? = nil

        if path == "status" || path == "ping" {
            responseBody = "{\"state\":\"\(panel?.lightView.state ?? "unknown")\"}"
        } else if path == "quit" {
            responseBody = "{\"status\":\"bye\"}"
            DispatchQueue.main.async { NSApp.terminate(nil) }
        } else if validStates.contains(path) {
            newState = path
            responseBody = "{\"status\":\"ok\",\"state\":\"\(path)\"}"
        } else {
            responseBody = "{\"error\":\"unknown command\"}"
        }

        let stateHeader = newState ?? (panel?.lightView.state ?? "unknown")
        let httpResponse = """
        HTTP/1.1 200 OK\r
        Content-Type: application/json\r
        Content-Length: \(responseBody.utf8.count)\r
        X-Claude-Status: \(stateHeader)\r
        Access-Control-Allow-Origin: *\r
        Connection: close\r
        \r
        \(responseBody)
        """

        _ = httpResponse.withCString { ptr in
            send(client, ptr, strlen(ptr), 0)
        }

        if let state = newState {
            panel?.setState(state)
        }
    }
}

// ── Main ──
let app = NSApplication.shared
app.setActivationPolicy(.accessory)

let panel = TrafficLightPanel()
panel.makeKeyAndOrderFront(nil)

let server = TrafficLightServer()
server.start(panel: panel)

print("🚦 Traffic light widget started on port \(PORT)")
print("   Control: curl http://127.0.0.1:\(PORT)/green|yellow|red|thinking|off")

app.run()
