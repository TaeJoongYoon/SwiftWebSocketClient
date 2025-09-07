//
//  WebSocketError.swift
//  SwiftWebSocketClient
//
//  Created by Tae joong Yoon on 8/29/25.
//

import Foundation

/// Defines the errors that can be thrown by the `WebSocketClient`.
public enum WebSocketError: Error, LocalizedError {
    /// Thrown when an operation (like `send` or `listen`) is attempted before the connection is established and ready.
    case notConnected
    /// Thrown when a `ping` message fails to be sent. Contains the underlying system error.
    case pingFailed(Error)
    /// Thrown when a data or string message fails to be sent. Contains the underlying system error.
    case sendFailed(Error)
    
    /// A localized description for each error case.
    public var errorDescription: String? {
        switch self {
        case .notConnected: "WebSocket is not connected or not ready for this operation."
        case let .pingFailed(error): "Failed to ping: \(error.localizedDescription)."
        case let .sendFailed(error): "Failed to send message: \(error.localizedDescription)."
        }
    }
}
