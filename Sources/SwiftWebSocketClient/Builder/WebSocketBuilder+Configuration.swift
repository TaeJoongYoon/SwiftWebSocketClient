//
//  WebSocketBuilder+Configuration.swift
//  SwiftWebSocketClient
//
//  Created by Tae joong Yoon on 9/5/25.
//

import Foundation

public extension WebSocketBuilder {
    /// A protocol for configurations that can be applied to a `WebSocketClient`.
    ///
    /// Each configuration is responsible for wrapping the client with a `Decorator`
    /// to add new functionality, such as automatic reconnection or logging.
    protocol Configuration {
        /// Applies the configuration to a given `WebSocketClient` instance.
        ///
        /// - Parameter client: The client to be configured or wrapped.
        /// - Returns: A new `Decorator` instance that wraps the client.
        func apply(to client: WebSocketClient) -> any Decorator
    }
}
