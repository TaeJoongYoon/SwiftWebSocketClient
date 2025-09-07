//
//  WebSocketStatus.swift
//  SwiftWebSocketClient
//
//  Created by Tae joong Yoon on 8/29/25.
//

import Foundation

/// Represents the various states of a WebSocket connection lifecycle.
public enum WebSocketStatus: Sendable, Equatable {
    /// The initial state before any connection attempt.
    case idle
    /// The client is attempting to connect to the server.
    case connecting
    /// The client has successfully established a connection and is ready to send/receive messages.
    case connected
    /// The client is in the process of closing the connection.
    case disconnecting
    /// The connection is closed. This state includes the close code and a descriptive reason.
    case disconnected(closeCode: WebSocketCloseCode, reason: String)
}
