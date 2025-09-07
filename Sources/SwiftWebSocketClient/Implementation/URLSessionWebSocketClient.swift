//
//  URLSessionWebSocketClient.swift
//  SwiftWebSocketClient
//
//  Created by Tae joong Yoon on 8/29/25.
//

import Foundation
import Combine

/// A `WebSocketClient` implementation using `URLSessionWebSocketTask`.
final class URLSessionWebSocketClient: NSObject, WebSocketClient {
    
    // MARK: Properties
    
    private let request: URLRequest
    private let queue: DispatchQueue
    private var webSocketTask: URLSessionWebSocketTask?
    private let statusManager: WebSocketStatus.Manager = .init()
    private var autoListen: Bool = false
    
    private let messageSubject: PassthroughSubject<WebSocketMessage, Never> = .init()
    
    private lazy var session: URLSession = {
        let configuration = URLSessionConfiguration.default
        let delegateQueue = OperationQueue()
        delegateQueue.underlyingQueue = queue
        delegateQueue.maxConcurrentOperationCount = 1
        
        return URLSession(configuration: configuration, delegate: self, delegateQueue: delegateQueue)
    }()
    
    var status: AnyPublisher<WebSocketStatus, Never> { statusManager.publisher }
    var message: AnyPublisher<WebSocketMessage, Never> { messageSubject.eraseToAnyPublisher() }
    
    // MARK: Initializing
    
    /// Initializes the client with a `URLRequest`.
    /// - Parameter request: The `URLRequest` for the WebSocket handshake.
    init(request: URLRequest, queue: DispatchQueue) {
        self.request = request
        self.queue = queue
        super.init()
    }
}

// MARK: - Private Methods
private extension URLSessionWebSocketClient {
    /// Creates an `AsyncThrowingStream` to bridge the callback-based `receive` method from `URLSessionWebSocketTask`.
    /// - Parameter task: The `URLSessionWebSocketTask` to receive messages from.
    /// - Returns: An async stream of `WebSocketMessage`.
    func messageStream(from task: URLSessionWebSocketTask) -> AsyncThrowingStream<WebSocketMessage, Error> {
        AsyncThrowingStream { continuation in
            func receiveNext() {
                guard task.state == .running else {
                    continuation.finish()
                    return
                }
                
                task.receive { result in
                    switch result {
                    case .success(let message):
                        switch message {
                        case .data(let data):
                            continuation.yield(.data(data))
                        case .string(let text):
                            continuation.yield(.string(text))
                        @unknown default:
                            break
                        }
                        
                        receiveNext()
                        
                    case .failure(let error):
                        continuation.finish(throwing: error)
                    }
                }
            }
            
            receiveNext()
        }
    }
}

// MARK: - WebSocketClient Conformance
extension URLSessionWebSocketClient {
    func connect(autoListen: Bool) {
        self.autoListen = autoListen
        
        Task { [weak self] in
            guard let self else { return }
            guard !Task.isCancelled else { return }
            guard await statusManager.shouldConnect else { return }
            
            await statusManager.update(.connecting)
            webSocketTask = session.webSocketTask(with: request)
            webSocketTask?.resume()
        }
    }
    
    func listen() async throws {
        guard let webSocketTask, await statusManager.isConnected else { throw WebSocketError.notConnected }
        
        do {
            for try await message in messageStream(from: webSocketTask) {
                messageSubject.send(message)
            }
        } catch {
            disconnect(closeCode: .abnormalClosure, reason: nil)
        }
    }
    
    func send(message: WebSocketMessage) async throws {
        guard let webSocketTask, await statusManager.isConnected else { throw WebSocketError.notConnected }
        
        let taskMessage: URLSessionWebSocketTask.Message = switch message {
        case .data(let data): .data(data)
        case .string(let string): .string(string)
        }
        
        do {
            try await webSocketTask.send(taskMessage)
        } catch {
            throw WebSocketError.sendFailed(error)
        }
    }
    
    func ping() async throws {
        guard let webSocketTask, await statusManager.isConnected else { throw WebSocketError.notConnected }
        
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            webSocketTask.sendPing { error in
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
            guard await statusManager.isConnected else { return }
            
            await statusManager.update(.disconnecting)
            let sessionCloseCode = URLSessionWebSocketTask.CloseCode(rawValue: closeCode.rawValue) ?? .abnormalClosure
            webSocketTask?.cancel(with: sessionCloseCode, reason: reason)
        }
    }
}

// MARK: - URLSessionWebSocketDelegate
extension URLSessionWebSocketClient: URLSessionWebSocketDelegate {
    func urlSession(_ session: URLSession, webSocketTask: URLSessionWebSocketTask, didOpenWithProtocol protocol: String?) {
        Task { [weak self] in
            guard let self else { return }
            guard !Task.isCancelled else { return }
            
            await statusManager.update(.connected)
            
            if autoListen {
                try await self.listen()
            }
        }
    }
    
    func urlSession(_ session: URLSession, webSocketTask: URLSessionWebSocketTask, didCloseWith closeCode: URLSessionWebSocketTask.CloseCode, reason: Data?) {
        Task { [weak self] in
            guard let self else { return }
            guard !Task.isCancelled else { return }
            
            let reasonString = reason.flatMap { String(data: $0, encoding: .utf8) } ?? "No reason provided"
            let webSocketCloseCode = WebSocketCloseCode(rawValue: closeCode.rawValue) ?? .abnormalClosure
            await statusManager.update(.disconnected(closeCode: webSocketCloseCode, reason: reasonString))
            self.webSocketTask = nil
        }
    }
    
    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        Task { [weak self] in
            guard let self else { return }
            guard !Task.isCancelled else { return }
            
            await statusManager.update(.disconnected(closeCode: .abnormalClosure, reason: error?.localizedDescription ?? "Connection failed with error."))
            self.webSocketTask = nil
        }
    }
}
