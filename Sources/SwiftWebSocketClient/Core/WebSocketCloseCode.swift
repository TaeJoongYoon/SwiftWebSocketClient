//
//  WebSocketCloseCode.swift
//  SwiftWebSocketClient
//
//  Created by Tae joong Yoon on 8/29/25.
//


import Foundation

/// Defines standard WebSocket close codes, conforming to RFC 6455.
///
/// Each case represents a specific reason for a WebSocket connection's termination.
/// SeeAlso: [RFC 6455 Section 7.4.1](https://datatracker.ietf.org/doc/html/rfc6455#section-7.4.1)
public enum WebSocketCloseCode: Int, Sendable {
    /// Indicates a normal closure, meaning that the purpose for which the connection was established has been fulfilled. (1000)
    case normalClosure = 1000
    /// Indicates that an endpoint is "going away", such as a server going down or a browser having navigated away from a page. (1001)
    case goingAway = 1001
    /// Indicates that an endpoint is terminating the connection due to a protocol error. (1002)
    case protocolError = 1002
    /// Indicates that an endpoint is terminating the connection because it has received a type of data it cannot accept. (1003)
    case unsupportedData = 1003
    /// A reserved value that MUST NOT be set as a status code in a Close control frame by an endpoint. (1005)
    case noStatusReceived = 1005
    /// A reserved value that indicates the connection was closed abnormally. (1006)
    case abnormalClosure = 1006
    /// Indicates that an endpoint is terminating the connection because it has received data within a message that was not consistent with the type of the message. (1007)
    case invalidFramePayloadData = 1007
    /// Indicates that an endpoint is terminating the connection because it has received a message that violates its policy. (1008)
    case policyViolation = 1008
    /// Indicates that an endpoint is terminating the connection because it has received a message that is too big for it to process. (1009)
    case messageTooBig = 1009
    /// Indicates that an endpoint (client) is terminating the connection because it has expected the server to negotiate one or more extension, but the server didn't return them in the WebSocket handshake response. (1010)
    case mandatoryExtension = 1010
    /// Indicates that a server is terminating the connection because it encountered an unexpected condition that prevented it from fulfilling the request. (1011)
    case internalServerError = 1011
    /// A reserved value that indicates that the connection was closed due to a failure to perform a TLS handshake. (1015)
    case tlsHandshake = 1015
}
