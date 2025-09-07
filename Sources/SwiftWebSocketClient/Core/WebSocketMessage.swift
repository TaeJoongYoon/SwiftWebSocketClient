//
//  WebSocketMessage.swift
//  SwiftWebSocketClient
//
//  Created by Tae joong Yoon on 8/29/25.
//

import Foundation

/// Represents a message that can be sent or received through a WebSocket connection.
public enum WebSocketMessage {
    /// A message containing binary data.
    case data(Data)
    /// A message containing a UTF-8 encoded string.
    case string(String)
}
