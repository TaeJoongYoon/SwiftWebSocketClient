# SwiftWebSocketClient

[![Swift Version](https://img.shields.io/badge/Swift-5.9-orange.svg)]()
[![Platform](https://img.shields.io/badge/Platform-iOS%20|%20macOS%20|%20watchOS%20|%20tvOS-blue.svg)]()
[![License](https://img.shields.io/badge/License-MIT-lightgrey.svg)](https://opensource.org/licenses/MIT)

A modern, easy-to-use WebSocket client for Swift, powered by Combine and async/await.

## ✨ Features

- [x] Modern Concurrency: Built with `async/await` and exposes streams via Combine `Publisher`.
- [x] Protocol-Oriented: Easy to test and extend.
- [x] Fluent Builder API: Intuitive and chainable configuration.
- [x] Extensible with Decorators: Add custom functionalities like auto-reconnection with ease.
- [x] Dual Backend Support: Choose between `URLSession` and `Network.framework`.

## 📋 Requirements

- iOS 15.0+ / macOS 12.0+ / watchOS 8.0+ / tvOS 15.0+
- Swift 5.9+

## 📦 Installation

### Swift Package Manager

You can add SwiftWebSocketClient to your project by adding it as a package dependency.

1. In Xcode, open your project and navigate to **File > Add Packages...**
2. Paste the repository URL: `https://github.com/TaeJoongYoon/SwiftWebSocketClient.git`
3. Follow the prompts to add the package to your target.

## 🚀 Quick Start

Here's a basic example of how to connect and listen for messages:

```swift
import SwiftWebSocketClient
import Combine

let url = URL(string: "wss://yourwebsocketserver.com")!
let client = WebSocketBuilder(url: url).build(implementation: .urlSession)

var cancellables = Set<AnyCancellable>()

// Subscribe to status updates
client.status
    .sink { status in
        print("Connection Status: \(status)")
        
        // When connected, send a message.
        if case .connected = status {
            Task {
                print("Sending 'Hello' to the server.")
                try? await client.send(message: .string("Hello from Swift!"))
            }
        }
    }
    .store(in: &cancellables)

// Subscribe to incoming messages
client.message
    .sink { message in
        switch message {
        case .string(let text):
            print("Received message: \(text)")
        case .data(let data):
            print("Received data: \(data.count) bytes")
        }
    }
    .store(in: &cancellables)

// Connect to the server
client.connect(autoListen: true)
```

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.
