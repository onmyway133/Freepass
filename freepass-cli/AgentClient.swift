//
//  AgentClient.swift
//  freepass
//
//  Copyright © 2026 Khoa Pham.
//

import Darwin
import Foundation

struct AgentClient {
    var purpose: String?

    enum Failure: Error, CustomStringConvertible {
        case notRunning
        case denied(String)
        case broken
        case untrusted

        var description: String {
            switch self {
            case .notRunning: "Freepass is not running. Open Freepass and turn on agent access in Settings."
            case .denied(let message): message
            case .broken: "Freepass sent an unreadable reply. Update Freepass, then restart your agent."
            case .untrusted: "The app answering isn't a genuine copy of Freepass, so nothing was sent."
            }
        }
    }

    func ping() -> Bool {
        (try? send(.init(operation: .ping)))?.ok == true
    }

    func list() throws -> [AgentProtocol.Summary] {
        try send(.init(operation: .list, client: Self.clientName, purpose: purpose)).items ?? []
    }

    func allowsReading() -> Bool {
        (try? send(.init(operation: .ping)))?.allowsReading == true
    }

    func read(
        _ name: String, field: String? = nil, purpose: String? = nil, to destination: AgentProtocol.Request.Destination
    ) throws -> AgentProtocol.Credential {
        try credentials(.init(
            operation: .get, names: [name], client: Self.clientName, purpose: purpose ?? self.purpose,
            field: field, destination: destination
        ))[0]
    }

    func code(_ name: String) throws -> String {
        try credentials(.init(operation: .code, names: [name], client: Self.clientName, purpose: purpose))[0].value
    }

    func secrets(
        for names: [String], toRun command: [String], masksOutput: Bool, purpose: String? = nil
    ) throws -> [String: String] {
        let credentials = try credentials(.init(
            operation: .run, names: names, client: Self.clientName, purpose: purpose ?? self.purpose,
            command: command, masksOutput: masksOutput
        ))
        var secrets: [String: String] = [:]
        for (name, credential) in zip(names, credentials) {
            let variable = credential.envVariable ?? name
            guard variable.range(of: #"^[A-Za-z_][A-Za-z0-9_]*$"#, options: .regularExpression) != nil else {
                throw Failure.denied("\"\(variable)\" is not a valid environment variable name")
            }
            secrets[variable] = credential.value
        }
        return secrets
    }

    private func credentials(_ request: AgentProtocol.Request) throws -> [AgentProtocol.Credential] {
        guard let credentials = try send(request).credentials, credentials.count == request.names.count else {
            throw Failure.broken
        }
        return credentials
    }

    func send(_ request: AgentProtocol.Request) throws -> AgentProtocol.Response {
        let fd = socket(AF_UNIX, SOCK_STREAM, 0)
        guard fd >= 0 else { throw Failure.notRunning }
        defer { close(fd) }

        var address = sockaddr_un()
        address.sun_family = sa_family_t(AF_UNIX)
        let path = Array(AgentProtocol.socketPathForTool.utf8)
        guard path.count < MemoryLayout.size(ofValue: address.sun_path) else { throw Failure.notRunning }
        withUnsafeMutableBytes(of: &address.sun_path) { $0.copyBytes(from: path) }
        let connected = withUnsafePointer(to: &address) {
            $0.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                connect(fd, $0, socklen_t(MemoryLayout<sockaddr_un>.size))
            }
        }
        guard connected == 0 else { throw Failure.notRunning }
        guard PeerTrust.isTrusted(fd, identifier: AgentProtocol.appIdentifier) else { throw Failure.untrusted }

        var payload = try AgentProtocol.encoder.encode(request)
        payload.append(0x0A)
        let written = payload.withUnsafeBytes { write(fd, $0.baseAddress, $0.count) }
        guard written == payload.count else { throw Failure.notRunning }

        var data = Data()
        var buffer = [UInt8](repeating: 0, count: 4096)
        while data.count < AgentProtocol.maxMessageBytes {
            let count = Darwin.read(fd, &buffer, buffer.count)
            guard count > 0 else { break }
            data.append(contentsOf: buffer[0..<count])
            if buffer[0..<count].contains(0x0A) { break }
        }
        guard let response = try? AgentProtocol.decoder.decode(AgentProtocol.Response.self, from: data) else {
            throw Failure.broken
        }
        if !response.ok {
            throw Failure.denied(response.error ?? "Request failed.")
        }
        return response
    }

    static let clientName: String = {
        var buffer = [UInt8](repeating: 0, count: Int(MAXPATHLEN) * 4)
        let length = proc_pidpath(getppid(), &buffer, UInt32(buffer.count))
        guard length > 0 else { return "freepass" }
        let path = String(decoding: buffer.prefix(Int(length)), as: UTF8.self)
        return (path as NSString).lastPathComponent
    }()
}
