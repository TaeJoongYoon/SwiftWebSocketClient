//
//  WebSocketStatus+Manager.swift
//  SwiftWebSocketClient
//
//  Created by Tae joong Yoon on 9/6/25.
//

import Combine

extension WebSocketStatus {
    /// An actor that safely manages and broadcasts the connection state of a WebSocket client.
    ///
    /// This class ensures that all state transitions are thread-safe by using an actor,
    /// preventing data races when the connection status is updated from different queues or tasks.
    actor Manager {
        /// The current connection status, isolated to the actor.
        private var status: WebSocketStatus
        
        /// A subject that holds and publishes the current connection status.
        private nonisolated let subject: CurrentValueSubject<WebSocketStatus, Never>
        
        /// A publisher that emits connection status updates.
        ///
        /// This property is `nonisolated` so that subscribers can access it without needing `await`,
        /// allowing for seamless integration with Combine-based UI updates.
        nonisolated var publisher: AnyPublisher<WebSocketStatus, Never> { subject.eraseToAnyPublisher() }
        
        /// A Boolean value indicating whether a new connection attempt is appropriate.
        ///
        /// Returns `true` if the status is `.idle` or `.disconnected`, as these are the states
        /// from which a new connection can be initiated.
        var shouldConnect: Bool {
            switch status {
            case .idle, .disconnected: true
            case .connected, .connecting, .disconnecting: false
            }
        }
        
        /// A Boolean value indicating whether the client is in a fully connected state.
        ///
        /// Returns `true` only if the status is exactly `.connected`.
        var isConnected: Bool { status == .connected }
        
        /// Initializes the manager with an initial status of `.idle`.
        init() {
            let initialStatus: WebSocketStatus = .idle
            self.status = initialStatus
            self.subject = .init(initialStatus)
        }
        
        /// Updates the connection status and notifies all subscribers.
        /// - Parameter status: The new `WebSocketStatus` to set.
        func update(_ status: WebSocketStatus) {
            self.status = status
            self.subject.send(status)
        }
    }
}
