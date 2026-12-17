#if DEBUG
import CFNetwork
import Foundation
import Network

// Temporary app-only experiment. The PAC rule affects React Native HTTP requests
// for meet.jit.si; it does not configure WebRTC or any system-wide proxy.
final class LabCellularSignalingProxy: @unchecked Sendable {
    private static let port = NWEndpoint.Port(rawValue: 49158)!
    private let queue = DispatchQueue(label: "org.jitsi.meet.lab-cellular-proxy")
    private var listener: NWListener?
    private var startupResolved = false
    private var tunnels: [UUID: LabCellularTunnel] = [:]

    static func installReactNativeSessionProvider() {
        RCTSetCustomNSURLSessionConfigurationProvider {
            let configuration = URLSessionConfiguration.default
            configuration.httpShouldSetCookies = true
            configuration.httpCookieAcceptPolicy = .always
            configuration.httpCookieStorage = HTTPCookieStorage.shared
            // No DIRECT alternative for meet.jit.si: failure must be observable.
            let pac = "function FindProxyForURL(url, host) { "
                + "return host.toLowerCase() === 'meet.jit.si' "
                + "? 'PROXY 127.0.0.1:49158' : 'DIRECT'; }"
            configuration.connectionProxyDictionary = [
                kCFNetworkProxiesProxyAutoConfigEnable as String: 1,
                kCFNetworkProxiesProxyAutoConfigJavaScript as String: pac
            ]
            return configuration
        }
        NSLog("JitsiNetDiag SIGNAL_PROXY_CONFIGURED host=meet.jit.si port=49158 mode=PAC failover=none_for_target")
    }

    func start(completion: @escaping @Sendable (Bool) -> Void) {
        let parameters = NWParameters.tcp
        parameters.requiredInterfaceType = .loopback
        parameters.acceptLocalOnly = true
        do {
            let listener = try NWListener(using: parameters, on: Self.port)
            self.listener = listener
            listener.stateUpdateHandler = { [weak self] state in
                guard let self else { return }
                switch state {
                case .ready:
                    guard !self.startupResolved else { return }
                    self.startupResolved = true
                    NSLog("JitsiNetDiag SIGNAL_PROXY_READY loopback_only=true")
                    completion(true)
                case .failed(let error):
                    NSLog("JitsiNetDiag SIGNAL_PROXY_FAILED reason=%@", String(describing: error))
                    if !self.startupResolved {
                        self.startupResolved = true
                        completion(false)
                    }
                default:
                    break
                }
            }
            listener.newConnectionHandler = { [weak self] client in
                self?.accept(client)
            }
            listener.start(queue: queue)
            queue.asyncAfter(deadline: .now() + 8) { [weak self] in
                guard let self, !self.startupResolved else { return }
                self.startupResolved = true
                NSLog("JitsiNetDiag SIGNAL_PROXY_FAILED reason=readiness_timeout")
                self.listener?.cancel()
                completion(false)
            }
        } catch {
            NSLog("JitsiNetDiag SIGNAL_PROXY_FAILED reason=%@", String(describing: error))
            completion(false)
        }
    }

    private func accept(_ client: NWConnection) {
        let id = UUID()
        guard tunnels.count < 8 else {
            client.cancel()
            NSLog("JitsiNetDiag SIGNAL_PROXY_REJECTED reason=capacity")
            return
        }
        let tunnel = LabCellularTunnel(client: client, queue: queue) { [weak self] in
            self?.tunnels.removeValue(forKey: id)
        }
        tunnels[id] = tunnel
        tunnel.start()
    }

    deinit {
        listener?.cancel()
        for tunnel in Array(tunnels.values) { tunnel.close() }
    }
}

// All mutable tunnel state and NWConnection callbacks run on the proxy queue.
private final class LabCellularTunnel: @unchecked Sendable {
    private let client: NWConnection
    private let queue: DispatchQueue
    private let onClose: () -> Void
    private var upstream: NWConnection?
    private var header = Data()
    private var closed = false
    private var tunnelReady = false

    init(client: NWConnection, queue: DispatchQueue, onClose: @escaping () -> Void) {
        self.client = client
        self.queue = queue
        self.onClose = onClose
    }

    func start() {
        client.stateUpdateHandler = { [weak self] state in
            if case .ready = state { self?.receiveConnectHeader() }
            if case .failed = state { self?.close() }
        }
        client.start(queue: queue)
        queue.asyncAfter(deadline: .now() + 12) { [weak self] in
            guard let self, !self.tunnelReady else { return }
            self.close()
        }
    }

    private func receiveConnectHeader() {
        client.receive(minimumIncompleteLength: 1, maximumLength: 8192) { [weak self] data, _, complete, error in
            guard let self, !self.closed else { return }
            if let data { self.header.append(data) }
            guard self.header.count <= 8192, error == nil, !complete else {
                self.close()
                return
            }
            let separator = Data("\r\n\r\n".utf8)
            guard let range = self.header.range(of: separator) else {
                self.receiveConnectHeader()
                return
            }
            let request = String(data: self.header[..<range.lowerBound], encoding: .ascii) ?? ""
            let firstLine = request.components(separatedBy: "\r\n").first ?? ""
            guard firstLine == "CONNECT meet.jit.si:443 HTTP/1.1" ||
                    firstLine == "CONNECT meet.jit.si:443 HTTP/1.0" else {
                NSLog("JitsiNetDiag SIGNAL_PROXY_REJECTED reason=destination")
                self.close()
                return
            }
            let trailing = Data(self.header[range.upperBound...])
            self.header.removeAll()
            self.openCellularUpstream(initialBytes: trailing)
        }
    }

    private func openCellularUpstream(initialBytes: Data) {
        let parameters = NWParameters.tcp
        parameters.requiredInterfaceType = .cellular
        let upstream = NWConnection(host: "meet.jit.si", port: 443, using: parameters)
        self.upstream = upstream
        upstream.stateUpdateHandler = { [weak self, weak upstream] state in
            guard let self, let upstream, !self.closed else { return }
            switch state {
            case .ready:
                guard !self.tunnelReady else { return }
                guard upstream.currentPath?.usesInterfaceType(.cellular) == true else {
                    NSLog("JitsiNetDiag SIGNAL_PROXY_REJECTED reason=non_cellular_path")
                    self.close()
                    return
                }
                self.tunnelReady = true
                NSLog("JitsiNetDiag SIGNAL_PROXY_TUNNEL_READY destination=meet.jit.si:443 upstream=cellular")
                self.client.send(content: Data("HTTP/1.1 200 Connection Established\r\n\r\n".utf8),
                                 completion: .contentProcessed { [weak self] error in
                    guard let self, !self.closed else { return }
                    if error != nil { self.close(); return }
                    self.forward(initialBytes, to: upstream) { [weak self, weak upstream] in
                        guard let self, let upstream, !self.closed else { return }
                        self.pump(from: self.client, to: upstream)
                        self.pump(from: upstream, to: self.client)
                    }
                })
            case .failed(let error):
                NSLog("JitsiNetDiag SIGNAL_PROXY_UPSTREAM_FAILED reason=%@", String(describing: error))
                self.close()
            default:
                break
            }
        }
        upstream.start(queue: queue)
    }

    private func pump(from source: NWConnection, to destination: NWConnection) {
        guard !closed else { return }
        source.receive(minimumIncompleteLength: 1, maximumLength: 32_768) { [weak self] data, _, complete, error in
            guard let self, !self.closed else { return }
            guard error == nil, !complete else { self.close(); return }
            self.forward(data ?? Data(), to: destination) { [weak self, weak source, weak destination] in
                guard let self, let source, let destination, !self.closed else { return }
                self.pump(from: source, to: destination)
            }
        }
    }

    private func forward(_ data: Data, to destination: NWConnection, then next: @escaping @Sendable () -> Void) {
        guard !closed else { return }
        guard !data.isEmpty else { next(); return }
        destination.send(content: data, completion: .contentProcessed { [weak self] error in
            guard let self, !self.closed else { return }
            if error == nil { next() } else { self.close() }
        })
    }

    func close() {
        guard !closed else { return }
        closed = true
        client.cancel()
        upstream?.cancel()
        onClose()
    }
}
#endif
