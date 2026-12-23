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
        var command: String?
    }

    static let shared = AgentServer()

    private(set) var isRunning = false
    private(set) var log: [LogEntry] = []
    private(set) var lastError: String?

    private var socket: AgentSocket?
    private var lastRequest: Task<Void, Never>?
    private static let approvalTimeout = Duration.seconds(120)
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
        guard peer.isTrusted else {
            let name = peer.path.map { ($0 as NSString).lastPathComponent } ?? "Unknown app"
            record(name, request, items: [], granted: false, reason: "Not the Freepass command line tool")
            return .failure("Freepass only answers its own command line tool. If you just updated Freepass, restart your agent.")
        }
        let client = Self.clientName(request)
        guard Settings.shared.agentAccessEnabled else {
            record(client, request, items: request.names, granted: false, reason: "Agent access is off")
            return .failure("Agent access is turned off in Freepass Settings.")
        }

        switch request.operation {
        case .ping:
            return AgentProtocol.Response(ok: true, allowsReading: Settings.shared.agentsCanReadValues)
        case .list:
            return await list(request, client: client)
        case .get, .code, .run:
            let previous = lastRequest
            let task = Task {
                await previous?.value
                return await release(request, client: client)
            }
            lastRequest = Task { _ = await task.value }
            return await task.value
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

    private func release(_ request: AgentProtocol.Request, client: String) async -> AgentProtocol.Response {
        let names = request.names.filter { !$0.isEmpty }
        func deny(_ message: String, _ reason: String) -> AgentProtocol.Response {
            record(client, request, items: names, granted: false, reason: reason)
            return .failure(message)
        }

        if let message = Self.refusal(of: request, names: names, allowsReading: Settings.shared.agentsCanReadValues) {
            return deny(message, "Refused")
        }

        var expected: [VaultItem]?
        do {
            if VaultStore.shared.isLoaded, !VaultStore.shared.isDemo, let items = await sharedItems(authReason: nil) {
                expected = try Self.resolve(names, in: items)
            }
        } catch {
            return deny(error.message, error.reason)
        }

        let approval = AgentApproval(client: client, items: expected?.map(\.title) ?? names, request: request)
        if approval.needsReview {
            guard await CommandReviewPanel.review(approval, timeout: Self.approvalTimeout) else {
                return deny("Request was not approved.", "Not approved")
            }
        }
        do {
            try await LockService.authenticate(reason: approval.reason, timeout: Self.approvalTimeout)
        } catch {
            return deny("Request was not approved.", "Not approved")
        }

        guard Settings.shared.agentAccessEnabled, let items = await sharedItems(authReason: nil) else {
            return deny("Could not read the vault.", "Vault unavailable")
        }
        do {
            let resolved = try Self.resolve(names, in: items)
            if let expected, expected.map(\.id) != resolved.map(\.id) {
                return deny("The items changed while you were asked. Try again.", "Items changed")
            }
            var credentials: [AgentProtocol.Credential] = []
            for item in resolved { credentials.append(try Self.credential(from: item, for: request)) }
            record(client, request, items: resolved.map(\.title), granted: true, reason: nil, command: approval.command)
            return AgentProtocol.Response(ok: true, credentials: credentials)
        } catch {
            return deny(error.message, error.reason)
        }
    }

    struct Refusal: Error {
        var message: String
        var reason: String
    }

    static func refusal(of request: AgentProtocol.Request, names: [String], allowsReading: Bool) -> String? {
        guard !names.isEmpty, names.count <= 20, names.allSatisfy({ $0.count <= 200 }) else {
            return "Ask for between 1 and 20 credentials."
        }
        switch request.operation {
        case .run:
            guard let command = request.command, let program = command.first, !program.isEmpty else {
                return "There is no command to run."
            }
            if command.reduce(0, { $0 + $1.count }) > AgentProtocol.maxCommandLength {
                return "The command is too long to review. Put it in a script file and run that."
            }
        case .get where request.destination != .terminal && !allowsReading:
            return """
                Freepass doesn't hand secret values to agents or other programs. Use run_with_credentials, or \
                freepass run <name> -- <command>, which keeps the value out of the conversation. To allow this \
                anyway, turn on “Let agents read secret values” in Freepass Settings > Agents.
                """
        default:
            break
        }
        return nil
    }

    static func resolve(_ names: [String], in items: [VaultItem]) throws(Refusal) -> [VaultItem] {
        var resolved: [VaultItem] = []
        for name in names {
            guard let item = find(name, in: items) else {
                throw Refusal(message: "No credential named \"\(name)\" is shared with agents.", reason: "Not found: \(name)")
            }
            if item.expiryStatus() == .expired {
                throw Refusal(message: "\"\(item.title)\" has expired. Renew it in Freepass first.", reason: "Expired: \(item.title)")
            }
            resolved.append(item)
        }
        return resolved
    }

    private func sharedItems(authReason: String?) async -> [VaultItem]? {
        let store = VaultStore.shared
        if store.isLoaded, !store.isDemo {
            return store.items.filter(\.allowsAgentAccess)
        }
        if let authReason {
            do {
                try await LockService.authenticate(reason: authReason, timeout: Self.approvalTimeout)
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

    static func credential(
        from item: VaultItem, for request: AgentProtocol.Request
    ) throws(Refusal) -> AgentProtocol.Credential {
        let fields = fields(of: item)
        let value: String
        if request.operation == .code {
            guard let code = item.oneTimePassword?.code() else {
                throw Refusal(message: "\"\(item.title)\" has no two-factor code set up.", reason: "No code: \(item.title)")
            }
            value = code
        } else if request.operation == .get, let name = request.field {
            guard let field = fields.first(where: { $0.name.caseInsensitiveCompare(name) == .orderedSame }) else {
                throw Refusal(message: "\"\(item.title)\" has no field \"\(name)\".", reason: "No field: \(name)")
            }
            value = field.value
        } else {
            guard let secret = item.primarySecret else {
                throw Refusal(message: "\"\(item.title)\" has no secret to share.", reason: "No secret: \(item.title)")
            }
            value = secret.value
        }
        return AgentProtocol.Credential(
            title: item.title,
            envVariable: item[.envVariable].isEmpty ? nil : item[.envVariable],
            value: value,
            availableFields: request.operation == .get ? fields.map(\.name) : nil
        )
    }

    static func fields(of item: VaultItem) -> [(name: String, value: String)] {
        var fields: [(name: String, value: String)] = []
        for spec in item.kind.fieldSpecs {
            let value = spec.key == .oneTimeCode ? item.oneTimePassword?.code() ?? "" : item[spec.key]
            if !value.isEmpty { fields.append((spec.key.rawValue, value)) }
        }
        for field in item.customFields where !field.label.isEmpty {
            fields.append((field.label, field.value))
        }
        return fields
    }

    private static func clientName(_ request: AgentProtocol.Request) -> String {
        let reported = AgentApproval.visible(String((request.client ?? "").prefix(60)), keepsNewlines: false)
        return reported.isEmpty ? "an agent" : reported
    }

    private func record(
        _ client: String, _ request: AgentProtocol.Request, items: [String], granted: Bool, reason: String?,
        command: String? = nil
    ) {
        log.insert(LogEntry(
            client: client, operation: request.operation.rawValue, items: items, granted: granted, reason: reason,
            command: command.map { AgentApproval.visible(String($0.prefix(300)), keepsNewlines: false) }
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
