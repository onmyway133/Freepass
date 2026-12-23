//
//  AgentProtocol.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import Foundation

nonisolated enum AgentProtocol {
    static let appGroup = "T78DK947F2.com.onmyway133.Freepass"
    static let socketName = "agent.sock"
    static let maxMessageBytes = 1 << 20
    static let maxCommandLength = 20_000
    static let teamID = "T78DK947F2"
    static let appIdentifier = "com.onmyway133.Freepass"
    static let toolIdentifier = "freepass"

    static var socketPathForTool: String {
        FileManager.default.homeDirectoryForCurrentUser
            .appending(path: "Library/Group Containers/\(appGroup)/\(socketName)")
            .path(percentEncoded: false)
    }

    struct Request: Codable, Sendable {
        enum Operation: String, Codable, Sendable {
            case list
            case get
            case code
            case run
            case ping
        }

        enum Destination: String, Codable, Sendable {
            case terminal
            case program
            case agent
        }

        var operation: Operation
        var names: [String] = []
        var client: String?
        var purpose: String?
        var field: String?
        var command: [String]?
        var masksOutput: Bool?
        var destination: Destination?
    }

    struct Response: Codable, Sendable {
        var ok: Bool
        var error: String?
        var items: [Summary]?
        var credentials: [Credential]?
        var allowsReading: Bool?

        static func failure(_ message: String) -> Response {
            Response(ok: false, error: message)
        }
    }

    struct Summary: Codable, Sendable {
        var title: String
        var kind: String
        var envVariable: String?
        var expiresAt: Date?
        var isExpired: Bool
    }

    struct Credential: Codable, Sendable {
        var title: String
        var envVariable: String?
        var value: String
        var availableFields: [String]?
    }

    static var encoder: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys]
        return encoder
    }

    static var decoder: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}
