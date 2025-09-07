//
//  NWWebSocketClient.swift
//  SwiftWebSocketClient
//
//  Created by Tae joong Yoon on 8/29/25.
//

import Foundation
import Network
import Combine

/// A `WebSocketClient` implementation using `Network.framework`.
final class NWWebSocketClient: WebSocketClient {
    
    // MARK: Properties
    
    private let url: URL
    private let queue: DispatchQueue
    private let subprotocols: [String]
    private let headers: [String: String]
    private var connection: NWConnection?
    private let statusManager: WebSocketStatus.Manager = .init()
    private var autoListen: Bool = false
    
    private let messageSubject: PassthroughSubject<WebSocketMessage, Never> = .init()
    
    private lazy var parameters: NWParameters = {
        let parameters: NWParameters = (url.scheme?.lowercased() == "wss") ? .tls : .tcp
        let options = NWProtocolWebSocket.Options()
        
        if !headers.isEmpty {
            let additionalHeaders = headers.map { (name: $0.key, value: $0.value) }
            options.setAdditionalHeaders(additionalHeaders)
        }
        
        if !subprotocols.isEmpty {
            options.setSubprotocols(subprotocols)
        }
        
        parameters.defaultProtocolStack.applicationProtocols.insert(options, at: 0)
        
        return parameters
    }()
    
    var status: AnyPublisher<WebSocketStatus, Never> { statusManager.publisher }
    var message: AnyPublisher<WebSocketMessage, Never> { messageSubject.eraseToAnyPublisher() }
    
    // MARK: Initializing
    
    /// Initializes the client with a URL and optional subprotocols.
    /// - Parameters:
    ///   - url: The WebSocket server URL.
    ///   - queue: The `DispatchQueue` on which to run the connection's event handler.
    ///   - headers: A dictionary of custom headers to use in the handshake.
    ///   - subprotocols: An array of subprotocol strings to negotiate with the server.
    init(url: URL, queue: DispatchQueue, headers: [String: String], subprotocols: [String]) {
        self.url = url
        self.queue = queue
        self.headers = headers
        self.subprotocols = subprotocols
    }
}

// MARK: - Private Methods
private extension NWWebSocketClient {
    
    /// Handles connection state updates from the `NWConnection`.
    /// - Parameter newState: The new state of the connection.
    func handleStateUpdate(_ newState: NWConnection.State) {
        Task { [weak self] in
            guard let self else { return }
            guard !Task.isCancelled else { return }
            
            switch newState {
            case .ready:
                await statusManager.update(.connected)
                if autoListen {
                    try await listen()
                }
            case let .failed(error):
                await statusManager.update(.disconnected(closeCode: .abnormalClosure, reason: error.localizedDescription))
                connection = nil
            case .cancelled:
                await statusManager.update(.disconnected(closeCode: .normalClosure, reason: "Connection cancelled."))
                connection = nil
            case .setup, .preparing, .waiting:
                break
            @unknown default:
                break
            }
        }
    }
    
    /// Creates an `AsyncThrowingStream` to bridge the callback-based `receive` method.
    /// - Parameter connection: The `NWConnection` to receive messages from.
    /// - Returns: An async stream of `WebSocketMessage`.
    func messageStream(from connection: NWConnection) -> AsyncThrowingStream<WebSocketMessage, Error> {
        AsyncThrowingStream { continuation in
            func receiveNext() {
                guard connection.state == .ready else {
                    continuation.finish()
                    return
                }
                
                connection.receiveMessage { (content, context, _, error) in
                    if let error = error {
                        continuation.finish(throwing: error)
                        return
                    }
                    
                    if let content, let metadata = context?.protocolMetadata.first as? NWProtocolWebSocket.Metadata {
                        switch metadata.opcode {
                        case .binary:
                            continuation.yield(.data(content))
                        case .text:
                            if let text = String(data: content, encoding: .utf8) {
                                continuation.yield(.string(text))
                            }
                        default: break
                        }
                    }
                    
                    receiveNext()
                }
            }
            receiveNext()
        }
    }
    
    func send(
        connection: NWConnection,
        content: Data?,
        context: NWConnection.ContentContext,
        completion: @escaping (NWError?) -> Void
    ) {
        connection.send(
            content: content,
            contentContext: context,
            isComplete: true,
            completion: .contentProcessed { error in
                completion(error)
            }
        )
    }
}

// MARK: - WebSocketClient Conformance
extension NWWebSocketClient {
    func connect(autoListen: Bool) {
        self.autoListen = autoListen
        
        Task { [weak self ] in
            guard let self else { return }
            guard !Task.isCancelled else { return }
            guard await statusManager.shouldConnect else { return }
            
            connection = NWConnection(to: .url(url), using: parameters)
            connection?.stateUpdateHandler = { [weak self] newState in
                guard let self else { return }
                handleStateUpdate(newState)
            }
            
            await statusManager.update(.connecting)
            connection?.start(queue: queue)
        }
    }
    
    func listen() async throws {
        guard let connection, await statusManager.isConnected else { throw WebSocketError.notConnected }
        
        do {
            for try await message in messageStream(from: connection) {
                messageSubject.send(message)
            }
        } catch {
            disconnect(closeCode: .abnormalClosure, reason: nil)
        }
    }
    
    func send(message: WebSocketMessage) async throws {
        guard let connection, await statusManager.isConnected else { throw WebSocketError.notConnected }
        
        let metadata: NWProtocolWebSocket.Metadata
        let content: Data
        
        switch message {
        case .data(let data):
            metadata = .init(opcode: .binary)
            content = data
        case .string(let string):
            metadata = .init(opcode: .text)
            content = Data(string.utf8)
        }
        
        let context = NWConnection.ContentContext(identifier: "context", metadata: [metadata])
        
        return try await withCheckedThrowingContinuation { continuation in
            send(connection: connection, content: content, context: context) { error in
                if let error = error {
                    continuation.resume(throwing: WebSocketError.sendFailed(error))
                } else {
                    continuation.resume()
                }
            }
        }
    }
    
    func ping() async throws {
        guard let connection, await statusManager.isConnected else { throw WebSocketError.notConnected }
        
        let content = "ping".data(using: .utf8)
        let metadata = NWProtocolWebSocket.Metadata(opcode: .ping)
        let context = NWConnection.ContentContext(identifier: "pingContext", metadata: [metadata])
        
        return try await withCheckedThrowingContinuation { continuation in
            send(connection: connection, content: content, context: context) { error in
                if let error = error {
                    continuation.resume(throwing: WebSocketError.pingFailed(error))
                } else {
                    continuation.resume()
                }
            }
        }
    }
    
    func disconnect(closeCode: WebSocketCloseCode, reason: Data?) {
        Task { [weak self] in
            guard let self else { return }
            guard !Task.isCancelled else { return }
            guard let connection, await statusManager.isConnected else { return }
            
            await statusManager.update(.disconnecting)
            
            let closeCode: NWProtocolWebSocket.CloseCode? = try? .init(rawValue: UInt16(closeCode.rawValue))
            
            let metadata = NWProtocolWebSocket.Metadata(opcode: .close)
            metadata.closeCode = closeCode ?? .protocolCode(.abnormalClosure)
            let context = NWConnection.ContentContext(identifier: "close", metadata: [metadata])
            
            send(connection: connection, content: reason, context: context) { [weak self] _ in
                guard let self else { return }
                
                self.connection?.cancel()
            }
        }
    }
}
