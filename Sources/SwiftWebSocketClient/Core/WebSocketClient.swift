//
//  WebSocketClient.swift
//  SwiftWebSocketClient
//
//  Created by Tae joong Yoon on 8/29/25.
//

import Foundation
import Combine

/// A protocol that defines the core functionalities of a WebSocket client.
///
/// This protocol provides an interface for connecting, sending, and receiving messages,
/// as well as for monitoring the connection status.
public protocol WebSocketClient {
    /// A publisher that emits the current status of the WebSocket connection.
    ///
    /// Subscribe to this publisher to receive real-time updates on the connection state,
    /// such as `.connecting`, `.connected`, or `.disconnected`.
    var status: AnyPublisher<WebSocketStatus, Never> { get }

    /// A publisher that emits messages received from the server.
    ///
    /// Subscribe to this publisher to process incoming data or text messages from the
    /// WebSocket server.
    var message: AnyPublisher<WebSocketMessage, Never> { get }

    /// Establishes a connection to the WebSocket server.
    ///
    /// This method initiates the connection and handshake process. After a successful connection,
    /// the `status` publisher will emit `.connected`.
    /// - Parameter autoListen: If `true`, the client will automatically start listening for messages
    ///   upon connection. If `false`, you must call `listen()` manually to start receiving messages.
    func connect(autoListen: Bool)

    /// Sends a ping frame to the server to check for a response.
    ///
    /// This can be used to keep the connection alive or to verify that the server is responsive.
    /// - Throws: `WebSocketError.notConnected` if the client is not in a connected state.
    ///           `WebSocketError.pingFailed` if the ping message could not be sent.
    func ping() async throws

    /// Sends a message to the server.
    ///
    /// - Parameter message: The `WebSocketMessage` to send, which can be either `.string` or `.data`.
    /// - Throws: `WebSocketError.notConnected` if the client is not in a connected state.
    ///           `WebSocketError.sendFailed` if the message could not be sent.
    func send(message: WebSocketMessage) async throws

    /// Starts listening for incoming messages from the server.
    ///
    /// If you connected with `connect(autoListen: false)`, you must call this method
    /// for the `message` publisher to begin emitting messages.
    /// - Throws: `WebSocketError.notConnected` if the connection is not in a ready state.
    func listen() async throws

    /// Disconnects from the WebSocket server.
    ///
    /// - Parameters:
    ///   - closeCode: A `WebSocketCloseCode` indicating the reason for the disconnection.
    ///   - reason: Optional `Data` providing a more detailed explanation for the disconnection
    ///             (often encoded as a UTF-8 string).
    func disconnect(closeCode: WebSocketCloseCode, reason: Data?)
}
