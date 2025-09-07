//
//  WebSocketBuilder+Decorator.swift
//  SwiftWebSocketClient
//
//  Created by Tae joong Yoon on 9/5/25.
//

import Foundation
import Combine

public extension WebSocketBuilder {
    /// A protocol that enables the Decorator pattern for `WebSocketClient`.
    ///
    /// Conforming to this protocol provides default implementations for all `WebSocketClient` methods,
    /// forwarding calls to the underlying `client`. This allows you to create decorators
    /// by only overriding the methods you need to customize.
    protocol Decorator: WebSocketClient {
        /// The underlying `WebSocketClient` instance that this decorator enhances.
        var client: WebSocketClient { get }
    }
}

/// Default implementations that forward calls to the wrapped client.
public extension WebSocketBuilder.Decorator {
    var status: AnyPublisher<WebSocketStatus, Never> { client.status }
    var message: AnyPublisher<WebSocketMessage, Never> { client.message }

    func connect(autoListen: Bool) {
        client.connect(autoListen: autoListen)
    }
    
    func ping() async throws {
        try await client.ping()
    }
    
    func send(message: WebSocketMessage) async throws {
        try await client.send(message: message)
    }
    
    func listen() async throws {
        try await client.listen()
    }
    
    func disconnect(closeCode: WebSocketCloseCode, reason: Data?) {
        client.disconnect(closeCode: closeCode, reason: reason)
    }
}
