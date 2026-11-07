//
//  AgentServer.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import Foundation
import Observation

@Observable
final class AgentServer {
    struct LogEntry: Identifiable, Codable, Hashable {
        var id = UUID()
        var date = Date()
        var client: String
        var operation: String
        var items: [String]
        var granted: Bool
        var reason: String?
    }

    static let shared = AgentServer()

    private(set) var isRunning = false
    private(set) var log: [LogEntry] = []
    private(set) var lastError: String?

    private var socket: AgentSocket?
    private let keychain = KeychainService.shared
    private static let maxLogEntries = 200
    private static let logKey = "agent.log"

    init() {
        if let data = UserDefaults.standard.data(forKey: Self.logKey),
           let saved = try? JSONDecoder().decode([LogEntry].self, from: data) {
            log = saved
        }
    }

    static var socketURL: URL? {
        FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: AgentProtocol.appGroup)?
            .appending(path: AgentProtocol.socketName)
    }

    static var toolURL: URL {
        Bundle.main.bundleURL.appending(path: "Contents/Helpers/freepass")
    }

    func start() {
        guard socket == nil, Settings.shared.agentAccessEnabled else { return }
        guard let url = Self.socketURL else {
            lastError = "The app group container is not available in this build."
            return
        }
        do {
            try FileManager.default.createDirectory(
                at: url.deletingLastPathComponent(), withIntermediateDirectories: true
            )
        } catch {
            lastError = "Agent access needs a build signed with the Freepass team (app group unavailable)."
            return
        }
        let socket = AgentSocket(path: url.path(percentEncoded: false)) { request, peer in
            await AgentServer.shared.handle(request, peer: peer)
        }
        do {
            try socket.start()
            self.socket = socket
            isRunning = true
            lastError = nil
        } catch {
            lastError = "Could not start agent access: \(error.localizedDescription)"
        }
    }

    func stop() {
        socket?.stop()
        socket = nil
        isRunning = false
    }

    func clearLog() {
        log = []
        persistLog()
    }

    func handle(_ request: AgentProtocol.Request, peer: AgentSocket.Peer) async -> AgentProtocol.Response {
        let client = Self.clientName(request: request, peer: peer)
        guard Settings.shared.agentAccessEnabled else {
            record(client, request, items: request.names, granted: false, reason: "Agent access is off")
            return .failure("Agent access is turned off in Freepass Settings.")
        }

        switch request.operation {
        case .ping:
            return AgentProtocol.Response(ok: true)
        case .list:
            return await list(request, client: client)
        case .get:
            return await get(request, client: client)
        }
    }

    private func list(_ request: AgentProtocol.Request, client: String) async -> AgentProtocol.Response {
        let reason = "list credentials shared with \(client)"
        guard let items = await sharedItems(authReason: reason) else {
            record(client, request, items: [], granted: false, reason: "Not approved")
            return .failure("Request was not approved.")
        }
        record(client, request, items: [], granted: true, reason: nil)
        let summaries = items.map { item in
            AgentProtocol.Summary(
                title: item.title,
                kind: item.kind.rawValue,
                envVariable: item[.envVariable].isEmpty ? nil : item[.envVariable],
                expiresAt: item.expiresAt,
                isExpired: item.expiryStatus() == .expired
            )
        }
        return AgentProtocol.Response(ok: true, items: summaries)
    }

    private func get(_ request: AgentProtocol.Request, client: String) async -> AgentProtocol.Response {
        let names = request.names.filter { !$0.isEmpty }
        guard !names.isEmpty, names.count <= 20 else {
            return .failure("Ask for between 1 and 20 credentials.")
        }

        var reason = "give \(client) access to \(names.joined(separator: ", "))"
        if let purpose = request.purpose?.prefix(120), !purpose.isEmpty {
            reason += " (\(purpose))"
        }
        do {
            try await LockService.authenticate(reason: reason)
        } catch {
            record(client, request, items: names, granted: false, reason: "Not approved")
            return .failure("Request was not approved.")
        }
        guard let items = await sharedItems(authReason: nil) else {
            record(client, request, items: names, granted: false, reason: "Vault unavailable")
            return .failure("Could not read the vault.")
        }

        var credentials: [AgentProtocol.Credential] = []
        for name in names {
            guard let item = Self.find(name, in: items) else {
                record(client, request, items: names, granted: false, reason: "Not found: \(name)")
                return .failure("No credential named \"\(name)\" is shared with agents.")
            }
            if item.expiryStatus() == .expired {
                record(client, request, items: names, granted: false, reason: "Expired: \(item.title)")
                return .failure("\"\(item.title)\" has expired. Renew it in Freepass first.")
            }
            guard let secret = item.primarySecret else {
                record(client, request, items: names, granted: false, reason: "No secret: \(item.title)")
                return .failure("\"\(item.title)\" has no secret to share.")
            }
            credentials.append(Self.credential(from: item, secret: secret.value))
        }
        record(client, request, items: credentials.map(\.title), granted: true, reason: nil)
        return AgentProtocol.Response(ok: true, credentials: credentials)
    }

    private func sharedItems(authReason: String?) async -> [VaultItem]? {
        let store = VaultStore.shared
        if store.isLoaded, !store.isDemo {
            return store.items.filter(\.allowsAgentAccess)
        }
        if let authReason {
            do {
                try await LockService.authenticate(reason: authReason)
            } catch {
                return nil
            }
        }
        guard let records = try? await keychain.loadAll(.item) else { return nil }
        return records
            .compactMap { try? VaultCoding.decoder.decode(VaultItem.self, from: $0) }
            .filter(\.allowsAgentAccess)
    }

    static func find(_ name: String, in items: [VaultItem]) -> VaultItem? {
        items.first { $0[.envVariable].caseInsensitiveCompare(name) == .orderedSame }
            ?? items.first { $0.title.caseInsensitiveCompare(name) == .orderedSame }
    }

    static func credential(from item: VaultItem, secret: String) -> AgentProtocol.Credential {
        var fields: [String: String] = [:]
        for spec in item.kind.fieldSpecs where spec.key != item.kind.primarySecretKey {
            if spec.key == .oneTimeCode {
                if let otp = item.oneTimePassword { fields[spec.key.rawValue] = otp.code() }
                continue
            }
            let value = item[spec.key]
            if !value.isEmpty { fields[spec.key.rawValue] = value }
        }
        for field in item.customFields where !field.label.isEmpty {
            fields[field.label] = field.value
        }
        return AgentProtocol.Credential(
            title: item.title,
            envVariable: item[.envVariable].isEmpty ? nil : item[.envVariable],
            value: secret,
            fields: fields
        )
    }

    private static func clientName(request: AgentProtocol.Request, peer: AgentSocket.Peer) -> String {
        let reported = String((request.client ?? "").prefix(60).filter { !$0.isNewline })
        let name = reported.isEmpty ? "an agent" : reported
        if let path = peer.path, !path.hasSuffix("/freepass") {
            return "\(name) via \((path as NSString).lastPathComponent)"
        }
        return name
    }

    private func record(
        _ client: String, _ request: AgentProtocol.Request, items: [String], granted: Bool, reason: String?
    ) {
        log.insert(LogEntry(
            client: client, operation: request.operation.rawValue, items: items, granted: granted, reason: reason
        ), at: 0)
        if log.count > Self.maxLogEntries { log.removeLast(log.count - Self.maxLogEntries) }
        persistLog()
    }

    private func persistLog() {
        if let data = try? JSONEncoder().encode(log) {
            UserDefaults.standard.set(data, forKey: Self.logKey)
        }
    }
}
