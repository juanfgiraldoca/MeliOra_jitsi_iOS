#if DEBUG
import Foundation
import Network
import UIKit

// Temporary, app-only diagnostics. No Jitsi connection is routed through these probes.
private nonisolated enum LabProbeRoute: String, CaseIterable, Sendable {
    case standard = "default"
    case cellular

    var title: String { self == .standard ? "Default HTTPS" : "Cellular-constrained HTTPS" }
}

private nonisolated enum LabProbeTarget: String, CaseIterable, Sendable {
    case connectivity
    case jitsiConfig

    var title: String { self == .connectivity ? "Connectivity" : "Jitsi config" }
    var host: String { self == .connectivity ? "www.google.com" : "meet.jit.si" }
    var path: String { self == .connectivity ? "/generate_204" : "/config.js?room=melioratest2026" }
    var logEndpoint: String { self == .connectivity ? "www.google.com/generate_204" : "meet.jit.si/config.js" }
    var expectedStatus: Int { self == .connectivity ? 204 : 200 }
    var timeoutSeconds: Int { self == .connectivity ? 40 : 12 }
}

private nonisolated enum LabPathKind: String, CaseIterable, Sendable {
    case standard = "Default"
    case wifi = "Wi-Fi"
    case cellular = "Cellular"
}

private nonisolated struct LabPathSnapshot: Equatable, Sendable {
    let status: String
    let interfaces: [String]
    let available: [String]
    let expensive: Bool
    let constrained: Bool
    let reason: String?

    init(_ path: NWPath) {
        status = String(describing: path.status)
        let types: [(NWInterface.InterfaceType, String)] = [
            (.wifi, "Wi-Fi"), (.cellular, "Cellular"), (.wiredEthernet, "Ethernet"),
            (.loopback, "Loopback"), (.other, "Other/virtual")
        ]
        interfaces = types.filter { path.usesInterfaceType($0.0) }.map(\.1)
        available = types.filter { type, _ in
            path.availableInterfaces.contains { $0.type == type }
        }.map(\.1)
        expensive = path.isExpensive
        constrained = path.isConstrained
        reason = path.status == .satisfied ? nil : String(describing: path.unsatisfiedReason)
    }

    var interfaceText: String { interfaces.isEmpty ? "not reported" : interfaces.joined(separator: ",") }
    var exclusivelyCellular: Bool { interfaces == ["Cellular"] }
    var fields: String {
        "status=\(status) path=\(interfaceText) available=\(available.joined(separator: ",")) expensive=\(expensive) constrained=\(constrained) reason=\(reason ?? "none")"
    }
}

private nonisolated struct LabProbeResult: Sendable {
    enum Outcome: String, Sendable {
        case httpResponse, failed, timedOut, cancelled, backgroundInterrupted
    }

    let id: UUID
    let route: LabProbeRoute
    let target: LabProbeTarget
    let testedAt: Date
    let outcome: Outcome
    let readyMilliseconds: Double?
    let totalMilliseconds: Double
    let statusCode: Int?
    let responseBytes: Int
    let readyPath: LabPathSnapshot?
    let responsePath: LabPathSnapshot?
    let reason: String?

    var succeeded: Bool {
        outcome == .httpResponse && statusCode == target.expectedStatus &&
        (target == .connectivity || responseBytes > 0)
    }
    var cellularConfirmed: Bool {
        route == .cellular && succeeded && readyPath?.exclusivelyCellular == true &&
        responsePath?.exclusivelyCellular == true
    }
}

@MainActor
final class LabNetworkDiagnostics {
    private let queue = DispatchQueue(label: "org.jitsi.meet.lab-network-diagnostics", qos: .utility)
    private var observers: LabPathObservers?
    private var activeProbe: LabHTTPSProbe?
    private var paths: [LabPathKind: LabPathSnapshot] = [:]
    private var results: [LabProbeRoute: LabProbeResult] = [:]
    private var jitsiResults: [LabProbeRoute: LabProbeResult] = [:]
    private var events: [String] = []
    private let eventLimit = 400
    private var lastBFLRecent: Bool?
    private var lastBFLSummaryUptime: TimeInterval = 0
    private(set) var runningRoute: String?
    var contextProvider: (() -> String)?
    var onChange: (() -> Void)?

    deinit { activeProbe?.cancel() }

    func start() {
        guard observers == nil else { return }
        record("SESSION_STARTED pid=\(ProcessInfo.processInfo.processIdentifier) run=\(UUID().uuidString)")
        observers = LabPathObservers(queue: queue) { [weak self] kind, snapshot in
            Task { @MainActor [weak self] in
                guard let self, self.paths[kind] != snapshot else { return }
                self.paths[kind] = snapshot
                self.record("NET_PATH_CHANGED monitor=\(kind.rawValue) \(snapshot.fields)")
            }
        }
    }

    func stop() {
        activeProbe?.cancel()
        observers = nil
        onChange = nil
    }

    func cancelForBackground() { activeProbe?.cancel(backgrounded: true) }
    func cancelProbe() { activeProbe?.cancel() }

    func run(_ routeName: String) { run(routeName, target: .connectivity) }
    func runJitsiConfig(_ routeName: String) { run(routeName, target: .jitsiConfig) }

    private func run(_ routeName: String, target: LabProbeTarget) {
        guard let route = LabProbeRoute(rawValue: routeName), activeProbe == nil else { return }
        let probe = LabHTTPSProbe(route: route, target: target, queue: queue,
            onEvent: { [weak self] event in
                Task { @MainActor [weak self] in self?.record(event) }
            }, completion: { [weak self] result in
                Task { @MainActor [weak self] in self?.complete(result) }
            })
        activeProbe = probe
        runningRoute = "\(target.rawValue):\(route.rawValue)"
        record("NET_PROBE_STARTED id=\(probe.id) target=\(target.rawValue) route=\(route.rawValue) endpoint=\(target.logEndpoint) timeout_s=\(target.timeoutSeconds) \(contextProvider?() ?? "")")
        probe.start()
    }

    func observeBFL(_ metrics: [String: NSNumber]) {
        let count = metrics["frames"]?.uintValue ?? 0
        let recent = metrics["recent"]?.boolValue ?? false
        let now = ProcessInfo.processInfo.systemUptime
        if lastBFLRecent != recent || (count > 0 && now - lastBFLSummaryUptime >= 10) {
            lastBFLRecent = recent
            lastBFLSummaryUptime = now
            record("BFL_FRAMES \(bflFields(metrics))")
        }
    }

    func bflFields(_ metrics: [String: NSNumber]) -> String {
        let frames = metrics["frames"]?.uintValue ?? 0
        let width = metrics["width"]?.uintValue ?? 0
        let height = metrics["height"]?.uintValue ?? 0
        let age = metrics["ageSeconds"]?.doubleValue ?? -1
        let ageText = age < 0 ? "none" : String(format: "%.0f", age)
        let recent = metrics["recent"]?.boolValue ?? false
        let error = metrics["errorPresent"]?.boolValue ?? false
        return "frames=\(frames) dimensions=\(width)x\(height) age_s=\(ageText) recent=\(recent) sdk_error_present=\(error)"
    }

    func record(_ event: String) {
        // Callers provide only fixed event names and privacy-safe scalar fields.
        let line = "\(Date().formatted(date: .numeric, time: .standard)) \(event)"
        events.append(line)
        if events.count > eventLimit { events.removeFirst(events.count - eventLimit) }
        NSLog("JitsiNetDiag %@", line)
        onChange?()
    }

    func report() -> String {
        var lines = [
            "Path availability does not prove Internet access.",
            "HTTPS results describe separate tests at their listed times, not continuous monitoring.",
            "A cellular probe does not establish which path Jitsi/WebRTC uses.",
            "Current: \(contextProvider?() ?? "context unavailable")", ""
        ]
        for kind in LabPathKind.allCases {
            if let path = paths[kind] {
                lines.append("\(kind.rawValue): \(path.fields)")
            } else {
                lines.append("\(kind.rawValue): awaiting path observation")
            }
        }
        lines.append("")
        for target in LabProbeTarget.allCases {
            for route in LabProbeRoute.allCases {
                guard let result = (target == .connectivity ? results : jitsiResults)[route] else { continue }
                let status = result.statusCode.map(String.init) ?? "none"
                let ready = result.readyMilliseconds.map { String(format: "%.0f", $0) } ?? "not reached"
                lines.append("\(target.title) · \(route.title) at \(result.testedAt.formatted(date: .abbreviated, time: .standard))")
                lines.append("  outcome=\(result.outcome.rawValue) HTTP=\(status) response_bytes=\(result.responseBytes) ready_ms=\(ready) total_ms=\(String(format: "%.0f", result.totalMilliseconds))")
                lines.append("  path at ready=\(result.readyPath?.interfaceText ?? "not reported"); at response=\(result.responsePath?.interfaceText ?? "not reported")")
                lines.append("  HTTPS success=\(result.succeeded); cellular path confirmed=\(result.cellularConfirmed); reason=\(result.reason ?? "none")")
            }
        }
        if let runningRoute { lines.append("\nProbe running: \(runningRoute)") }
        lines.append("\nRecent JitsiNetDiag events (latest \(eventLimit)):")
        lines.append(contentsOf: events.reversed())
        return lines.joined(separator: "\n")
    }

    private func complete(_ result: LabProbeResult) {
        guard activeProbe?.id == result.id else { return }
        if result.target == .connectivity { results[result.route] = result }
        else { jitsiResults[result.route] = result }
        activeProbe = nil
        runningRoute = nil
        record("NET_PROBE_RESULT id=\(result.id) target=\(result.target.rawValue) route=\(result.route.rawValue) outcome=\(result.outcome.rawValue) http=\(result.statusCode.map(String.init) ?? "none") response_bytes=\(result.responseBytes) ready_ms=\(result.readyMilliseconds.map { String(format: "%.0f", $0) } ?? "none") total_ms=\(String(format: "%.0f", result.totalMilliseconds)) ready_path=\(result.readyPath?.interfaceText ?? "not_reported") response_path=\(result.responsePath?.interfaceText ?? "not_reported") cellular_confirmed=\(result.cellularConfirmed) reason=\(result.reason ?? "none") \(contextProvider?() ?? "")")
    }
}

@MainActor
final class LabNetworkDiagnosticsViewController: UIViewController {
    private let diagnostics: LabNetworkDiagnostics
    private let textView = UITextView()
    private let defaultButton = UIButton(type: .system)
    private let cellularButton = UIButton(type: .system)
    private let jitsiDefaultButton = UIButton(type: .system)
    private let jitsiCellularButton = UIButton(type: .system)
    private let cancelButton = UIButton(type: .system)

    init(diagnostics: LabNetworkDiagnostics) {
        self.diagnostics = diagnostics
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("Use init(diagnostics:)") }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Network diagnostics"
        view.backgroundColor = .systemBackground
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            barButtonSystemItem: .done, target: self, action: #selector(close))
        defaultButton.setTitle("Test default HTTPS", for: .normal)
        defaultButton.addTarget(self, action: #selector(testDefault), for: .touchUpInside)
        cellularButton.setTitle("Test cellular HTTPS", for: .normal)
        cellularButton.addTarget(self, action: #selector(testCellular), for: .touchUpInside)
        jitsiDefaultButton.setTitle("Test Jitsi config · default (12s)", for: .normal)
        jitsiDefaultButton.addTarget(self, action: #selector(testJitsiDefault), for: .touchUpInside)
        jitsiCellularButton.setTitle("Test Jitsi config · cellular (12s)", for: .normal)
        jitsiCellularButton.addTarget(self, action: #selector(testJitsiCellular), for: .touchUpInside)
        cancelButton.setTitle("Cancel probe", for: .normal)
        cancelButton.addTarget(self, action: #selector(cancelProbe), for: .touchUpInside)
        let controls = UIStackView(arrangedSubviews: [defaultButton, cellularButton,
                                                     jitsiDefaultButton, jitsiCellularButton, cancelButton])
        controls.axis = .vertical
        controls.spacing = 4
        controls.translatesAutoresizingMaskIntoConstraints = false
        textView.isEditable = false
        textView.font = .monospacedSystemFont(ofSize: 12, weight: .regular)
        textView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(controls)
        view.addSubview(textView)
        NSLayoutConstraint.activate([
            controls.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 8),
            controls.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 12),
            controls.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -12),
            textView.topAnchor.constraint(equalTo: controls.bottomAnchor, constant: 8),
            textView.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 8),
            textView.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -8),
            textView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor)
        ])
        render()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        diagnostics.onChange = { [weak self] in self?.render() }
        render()
    }

    override func viewWillDisappear(_ animated: Bool) {
        diagnostics.onChange = nil
        super.viewWillDisappear(animated)
    }

    @objc private func close() { dismiss(animated: true) }
    @objc private func testDefault() { diagnostics.run("default") }
    @objc private func testCellular() { diagnostics.run("cellular") }
    @objc private func testJitsiDefault() { diagnostics.runJitsiConfig("default") }
    @objc private func testJitsiCellular() { diagnostics.runJitsiConfig("cellular") }
    @objc private func cancelProbe() { diagnostics.cancelProbe() }

    private func render() {
        let running = diagnostics.runningRoute != nil
        defaultButton.isEnabled = !running
        cellularButton.isEnabled = !running
        jitsiDefaultButton.isEnabled = !running
        jitsiCellularButton.isEnabled = !running
        cancelButton.isEnabled = running
        let offset = textView.contentOffset
        textView.text = diagnostics.report()
        textView.setContentOffset(offset, animated: false)
    }
}

private nonisolated final class LabPathObservers: @unchecked Sendable {
    private let monitors: [NWPathMonitor]

    init(queue: DispatchQueue, onChange: @escaping @Sendable (LabPathKind, LabPathSnapshot) -> Void) {
        monitors = LabPathKind.allCases.map { kind in
            let monitor: NWPathMonitor
            switch kind {
            case .standard: monitor = NWPathMonitor()
            case .wifi: monitor = NWPathMonitor(requiredInterfaceType: .wifi)
            case .cellular: monitor = NWPathMonitor(requiredInterfaceType: .cellular)
            }
            monitor.pathUpdateHandler = { onChange(kind, LabPathSnapshot($0)) }
            monitor.start(queue: queue)
            return monitor
        }
    }

    deinit { monitors.forEach { $0.cancel() } }
}

private nonisolated struct LabHTTPHeaders {
    private var buffer = Data()
    private var receivedBytes = 0
    private(set) var trailingBodyBytes = 0
    var remainingCapacity: Int { 8192 - receivedBytes }

    mutating func receive(_ data: Data) throws -> Int? {
        guard data.count <= remainingCapacity else { throw Failure.tooLarge }
        receivedBytes += data.count
        buffer.append(data)
        while let end = buffer.range(of: Data("\r\n\r\n".utf8)) {
            guard let text = String(data: buffer.prefix(upTo: end.upperBound), encoding: .isoLatin1),
                  let line = text.components(separatedBy: "\r\n").first else {
                throw Failure.invalidResponse
            }
            let parts = line.split(separator: " ", omittingEmptySubsequences: true)
            guard parts.count >= 2, ["HTTP/1.0", "HTTP/1.1"].contains(String(parts[0])),
                  parts[1].count == 3, let code = Int(parts[1]), (100...599).contains(code) else {
                throw Failure.invalidResponse
            }
            buffer.removeSubrange(..<end.upperBound)
            if (100...199).contains(code) && code != 101 { continue }
            trailingBodyBytes = buffer.count
            buffer.removeAll()
            return code
        }
        return nil
    }

    enum Failure: Error {
        case tooLarge, invalidResponse
        var reason: String {
            self == .tooLarge ? "HTTP headers exceeded 8 KiB" : "Invalid HTTP response headers"
        }
    }
}

// All connection state, deadline and parsing are confined to the serial utility queue.
private nonisolated final class LabHTTPSProbe: @unchecked Sendable {
    let id = UUID()
    private let route: LabProbeRoute
    private let target: LabProbeTarget
    private let queue: DispatchQueue
    private let connection: NWConnection
    private let onEvent: @Sendable (String) -> Void
    private let completion: @Sendable (LabProbeResult) -> Void
    private var startedAtUptime: TimeInterval?
    private var readyMilliseconds: Double?
    private var readyPath: LabPathSnapshot?
    private var lastPath: LabPathSnapshot?
    private var lastState: String?
    private var lastReason: String?
    private var deadline: DispatchSourceTimer?
    private var requestSent = false
    private var finished = false
    private var headers = LabHTTPHeaders()
    private var responseStatus: Int?
    private var responseBytes = 0 // Body bytes only; the body is never retained or logged.
    private let responseByteLimit = 1_048_576

    init(route: LabProbeRoute, target: LabProbeTarget, queue: DispatchQueue,
         onEvent: @escaping @Sendable (String) -> Void,
         completion: @escaping @Sendable (LabProbeResult) -> Void) {
        self.route = route
        self.target = target
        self.queue = queue
        self.onEvent = onEvent
        self.completion = completion
        let parameters = NWParameters.tls
        if route == .cellular { parameters.requiredInterfaceType = .cellular }
        connection = NWConnection(host: NWEndpoint.Host(target.host), port: 443, using: parameters)
    }

    deinit {
        deadline?.cancel()
        connection.cancel()
    }

    func start() { queue.async { [weak self] in self?.begin() } }

    func cancel(backgrounded: Bool = false) {
        queue.async { [weak self] in
            self?.finish(backgrounded ? .backgroundInterrupted : .cancelled,
                         reason: backgrounded ? "App entered background" : "Cancelled by user")
        }
    }

    private func begin() {
        guard !finished else { return }
        startedAtUptime = ProcessInfo.processInfo.systemUptime
        connection.stateUpdateHandler = { [weak self] state in self?.handle(state) }
        connection.pathUpdateHandler = { [weak self] path in
            guard let self, !self.finished else { return }
            let snapshot = LabPathSnapshot(path)
            if self.lastPath != snapshot {
                self.lastPath = snapshot
                self.onEvent("NET_PROBE_PATH_CHANGED id=\(self.id) target=\(self.target.rawValue) route=\(self.route.rawValue) \(snapshot.fields)")
            }
        }
        let timer = DispatchSource.makeTimerSource(queue: queue)
        timer.schedule(deadline: .now() + Double(target.timeoutSeconds))
        timer.setEventHandler { [weak self] in
            self?.finish(.timedOut, reason: self?.lastReason ?? "No complete HTTPS response before deadline")
        }
        deadline = timer
        timer.resume()
        connection.start(queue: queue)
    }

    private func handle(_ state: NWConnection.State) {
        guard !finished else { return }
        let description: String
        switch state {
        case .setup: description = "setup"
        case .preparing: description = "preparing"
        case .waiting(let error):
            lastReason = Self.safeError(error)
            description = "waiting reason=\(lastReason!)"
        case .ready: description = "ready"
        case .failed(let error):
            finish(.failed, reason: Self.safeError(error))
            return
        case .cancelled:
            finish(.cancelled, reason: "Connection cancelled")
            return
        @unknown default: description = "unknown"
        }
        if description != lastState {
            lastState = description
            onEvent("NET_PROBE_STATE id=\(id) state=\(description)")
        }
        if case .ready = state, !requestSent {
            requestSent = true
            readyMilliseconds = elapsedMilliseconds()
            readyPath = connection.currentPath.map(LabPathSnapshot.init)
            let request = Data("GET \(target.path) HTTP/1.1\r\nHost: \(target.host)\r\nConnection: close\r\n\r\n".utf8)
            connection.send(content: request, completion: .contentProcessed { [weak self] error in
                guard let self, !self.finished else { return }
                if let error { self.finish(.failed, reason: Self.safeError(error)) }
                else { self.receiveHeaders() }
            })
        }
    }

    private func receiveHeaders() {
        guard !finished else { return }
        let remaining = headers.remainingCapacity
        guard remaining > 0 else { finish(.failed, reason: "HTTP headers exceeded 8 KiB"); return }
        connection.receive(minimumIncompleteLength: 1, maximumLength: min(1024, remaining)) {
            [weak self] data, _, complete, error in
            guard let self, !self.finished else { return }
            do {
                if let status = try self.headers.receive(data ?? Data()) {
                    self.responseStatus = status
                    self.responseBytes = self.headers.trailingBodyBytes
                    if self.target == .jitsiConfig && status == 200 && !complete {
                        self.receiveBody()
                    } else {
                        self.finish(.httpResponse, status: status)
                    }
                    return
                }
            } catch let failure as LabHTTPHeaders.Failure {
                self.finish(.failed, reason: failure.reason)
                return
            } catch {
                self.finish(.failed, reason: "HTTP response parsing failed")
                return
            }
            if let error { self.finish(.failed, reason: Self.safeError(error)) }
            else if complete { self.finish(.failed, reason: "Connection closed before complete HTTP headers") }
            else { self.receiveHeaders() }
        }
    }

    private func receiveBody() {
        guard !finished else { return }
        connection.receive(minimumIncompleteLength: 1, maximumLength: 8192) { [weak self] data, _, complete, error in
            guard let self, !self.finished else { return }
            self.responseBytes += data?.count ?? 0
            if self.responseBytes > self.responseByteLimit {
                self.finish(.failed, reason: "Response exceeded 1 MiB diagnostic limit")
            } else if let error {
                self.finish(.failed, reason: Self.safeError(error))
            } else if complete {
                self.finish(.httpResponse, status: self.responseStatus)
            } else {
                self.receiveBody()
            }
        }
    }

    private func finish(_ outcome: LabProbeResult.Outcome, status: Int? = nil, reason: String? = nil) {
        guard !finished else { return }
        finished = true
        let result = LabProbeResult(
            id: id, route: route, target: target, testedAt: Date(), outcome: outcome,
            readyMilliseconds: readyMilliseconds, totalMilliseconds: elapsedMilliseconds(),
            statusCode: status ?? responseStatus, responseBytes: responseBytes, readyPath: readyPath,
            responsePath: connection.currentPath.map(LabPathSnapshot.init), reason: reason ?? lastReason)
        deadline?.cancel()
        deadline = nil
        connection.stateUpdateHandler = nil
        connection.pathUpdateHandler = nil
        connection.cancel()
        completion(result)
    }

    private func elapsedMilliseconds() -> Double {
        guard let startedAtUptime else { return 0 }
        return max(0, ProcessInfo.processInfo.systemUptime - startedAtUptime) * 1000
    }

    private static func safeError(_ error: NWError) -> String {
        // Do not log raw errors, addresses, DNS answers or certificates.
        switch error {
        case .posix(let code): return "POSIX(\(code.rawValue))"
        case .dns(let code): return "DNS(\(code))"
        case .tls(let code): return "TLS(\(code))"
        default: return "Network error (unrecognized domain)"
        }
    }
}
#endif
