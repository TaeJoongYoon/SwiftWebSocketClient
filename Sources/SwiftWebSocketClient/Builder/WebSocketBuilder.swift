//
//  WebSocketBuilder.swift
//  SwiftWebSocketClient
//
//  Created by Tae joong Yoon on 9/5/25.
//

import Foundation

/// A builder that provides a fluent interface for constructing and configuring a `WebSocketClient`.
///
/// Use this builder to specify connection details such as the URL, headers, and subprotocols
/// before creating a final client instance.
public struct WebSocketBuilder {
    
    // MARK: - Private Properties
    
    /// The URL of the WebSocket server.
    private let url: URL
    
    /// Custom headers to be sent with the initial handshake request.
    private var headers: [String: String] = [:]
    
    /// The dispatch queue on which the WebSocket client will operate.
    private var queue = DispatchQueue(label: "com.SwiftWebSocketClient.processing.queue", qos: .background)
    
    /// The timeout interval for the initial connection handshake.
    private var timeout: TimeInterval = 60.0
    
    /// The subprotocols to be negotiated with the server.
    private var subprotocols: [String] = []
    
    /// A collection of configurations to be applied to the client, enabling features like decorators.
    private var configurations: [any Configuration] = []

    // MARK: - Initializer
    
    /// Initializes the builder with the WebSocket server URL.
    /// - Parameter url: The `URL` of the WebSocket server (e.g., "wss://example.com/socket").
    public init(url: URL) {
        self.url = url
    }

    // MARK: - Public Configuration Methods
    
    /// Returns a new builder with the specified HTTP headers for the initial handshake.
    /// - Warning: This option is only supported by the `.urlSession` implementation.
    /// - Parameter headers: A dictionary of header fields and values.
    /// - Returns: A new `WebSocketBuilder` instance with the headers applied.
    public func withHeaders(_ headers: [String: String]) -> WebSocketBuilder {
        var newBuilder = self
        newBuilder.headers = headers
        
        return newBuilder
    }
    
    /// Returns a new builder configured to use the specified dispatch queue.
    /// - Parameter queue: The `DispatchQueue` on which the client's network events will be processed.
    /// - Returns: A new `WebSocketBuilder` instance with the queue applied.
    public func withQueue(_ queue: DispatchQueue) -> WebSocketBuilder {
        var newBuilder = self
        newBuilder.queue = queue
        
        return newBuilder
    }
    
    /// Returns a new builder with the specified connection timeout.
    /// - Warning: This option is only supported by the `.urlSession` implementation.
    /// - Parameter timeout: The timeout interval in seconds for the initial connection.
    /// - Returns: A new `WebSocketBuilder` instance with the timeout applied.
    public func withTimeout(_ timeout: TimeInterval) -> WebSocketBuilder {
        var newBuilder = self
        newBuilder.timeout = timeout
        
        return newBuilder
    }

    /// Returns a new builder with the specified WebSocket subprotocols.
    /// - Parameter protocols: An array of subprotocol name strings to negotiate with the server.
    /// - Returns: A new `WebSocketBuilder` instance with the subprotocols applied.
    public func withSubprotocols(_ protocols: [String]) -> WebSocketBuilder {
        var newBuilder = self
        newBuilder.subprotocols = protocols
        
        return newBuilder
    }

    /// Returns a new builder with an added configuration object.
    ///
    /// Configurations are applied in order and can wrap the client to add functionality
    /// using the Decorator pattern (e.g., for automatic reconnection or logging).
    /// - Parameter configuration: A type that conforms to the `Configuration` protocol.
    /// - Returns: A new `WebSocketBuilder` instance with the configuration added.
    public func with(_ configuration: any Configuration) -> WebSocketBuilder {
        var newBuilder = self
        newBuilder.configurations.append(configuration)
        
        return newBuilder
    }

    /// An enum to specify the underlying networking framework for the WebSocket client.
    public enum Implementation {
        /// Uses `URLSession`'s `URLSessionWebSocketTask`. Recommended for general use on Apple platforms.
        case urlSession
        /// Uses the `Network.framework`'s `NWConnection`. Provides lower-level control over the connection.
        case networkFramework
    }
    
    /// Constructs the final `WebSocketClient` with the specified configurations and implementation.
    /// - Parameter implementation: The underlying framework to use for the connection.
    /// - Returns: A fully configured object conforming to the `WebSocketClient` protocol.
    public func build(implementation: Implementation) -> WebSocketClient {
        let baseClient: WebSocketClient
        switch implementation {
        case .urlSession:
            var request = URLRequest(url: url)
            request.timeoutInterval = timeout
            headers.forEach { request.addValue($1, forHTTPHeaderField: $0) }
            
            if !subprotocols.isEmpty {
                request.addValue(subprotocols.joined(separator: ", "), forHTTPHeaderField: "Sec-WebSocket-Protocol")
            }
            
            baseClient = URLSessionWebSocketClient(request: request, queue: queue)
            
        case .networkFramework:
            baseClient = NWWebSocketClient(url: url, queue: queue, headers: headers, subprotocols: subprotocols)
        }
        
        let finalClient = configurations.reduce(baseClient) { currentClient, config in
            config.apply(to: currentClient)
        }
        
        return finalClient
    }
}
