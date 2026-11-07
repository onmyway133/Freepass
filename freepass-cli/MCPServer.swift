//
//  MCPServer.swift
//  freepass
//
//  Copyright © 2026 Khoa Pham.
//

import Foundation

struct MCPServer {
    let client: AgentClient

    private static let protocolVersion = "2025-06-18"

    func run() {
        while let line = readLine(strippingNewline: true) {
            guard !line.isEmpty,
                  let data = line.data(using: .utf8),
                  let message = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                continue
            }
            if let response = handle(message) {
                write(response)
            }
        }
    }

    private func handle(_ message: [String: Any]) -> [String: Any]? {
        let method = message["method"] as? String ?? ""
        guard let id = message["id"] else { return nil }
        let params = message["params"] as? [String: Any] ?? [:]

        switch method {
        case "initialize":
            let requested = params["protocolVersion"] as? String
            return result(id, [
                "protocolVersion": requested ?? Self.protocolVersion,
                "capabilities": ["tools": [String: Any]()],
                "serverInfo": ["name": "freepass", "version": "1.0"],
                "instructions": "Credentials come from the user's Freepass vault. Each get_credential call asks the user to approve with Touch ID. Ask only for what the task needs, and never print secrets back to the user.",
            ])
        case "ping":
            return result(id, [:])
        case "tools/list":
            return result(id, ["tools": Self.tools])
        case "tools/call":
            return callTool(id: id, params: params)
        default:
            return [
                "jsonrpc": "2.0", "id": id,
                "error": ["code": -32601, "message": "Method not found: \(method)"],
            ]
        }
    }

    private func callTool(id: Any, params: [String: Any]) -> [String: Any] {
        let name = params["name"] as? String ?? ""
        let arguments = params["arguments"] as? [String: Any] ?? [:]
        do {
            switch name {
            case "list_credentials":
                let items = try client.list()
                let lines = items.map { item -> String in
                    var line = "- \(item.title)"
                    if let env = item.envVariable { line += " (env: \(env))" }
                    if item.isExpired { line += " [expired]" }
                    else if let date = item.expiresAt { line += " expires \(date.formatted(.iso8601.year().month().day()))" }
                    return line
                }
                return toolText(id, lines.isEmpty ? "No credentials are shared with agents." : lines.joined(separator: "\n"))
            case "get_credential":
                guard let credentialName = arguments["name"] as? String, !credentialName.isEmpty else {
                    return toolText(id, "Missing \"name\".", isError: true)
                }
                let purpose = arguments["purpose"] as? String
                let credential = try client.getThrowing([credentialName], purpose: purpose)[0]
                var payload: [String: Any] = ["title": credential.title, "value": credential.value]
                if let env = credential.envVariable { payload["env_variable"] = env }
                if !credential.fields.isEmpty { payload["fields"] = credential.fields }
                let json = (try? JSONSerialization.data(withJSONObject: payload, options: [.sortedKeys]))
                    .flatMap { String(data: $0, encoding: .utf8) } ?? credential.value
                return toolText(id, json)
            default:
                return toolText(id, "Unknown tool \(name).", isError: true)
            }
        } catch {
            return toolText(id, "\(error)", isError: true)
        }
    }

    private static var tools: [[String: Any]] { [
        [
            "name": "list_credentials",
            "description": "List credentials the user shares with agents in Freepass: title, environment variable name, and expiry. Never includes secrets.",
            "inputSchema": ["type": "object", "properties": [String: Any]()],
            "annotations": ["readOnlyHint": true],
        ],
        [
            "name": "get_credential",
            "description": "Get one credential (API key, token, password) from Freepass by title or environment variable name. If the item has two-factor set up, fields.oneTimeCode holds the current 6-digit code. The user must approve with Touch ID. Expired credentials are refused.",
            "inputSchema": [
                "type": "object",
                "properties": [
                    "name": ["type": "string", "description": "Title or environment variable name, e.g. OPENAI_API_KEY"],
                    "purpose": ["type": "string", "description": "Short reason, shown to the user in the approval prompt"],
                ],
                "required": ["name"],
            ],
            "annotations": ["readOnlyHint": true],
        ],
    ] }

    private func result(_ id: Any, _ value: [String: Any]) -> [String: Any] {
        ["jsonrpc": "2.0", "id": id, "result": value]
    }

    private func toolText(_ id: Any, _ text: String, isError: Bool = false) -> [String: Any] {
        result(id, ["content": [["type": "text", "text": text]], "isError": isError])
    }

    private func write(_ object: [String: Any]) {
        guard var data = try? JSONSerialization.data(withJSONObject: object) else { return }
        data.append(0x0A)
        FileHandle.standardOutput.write(data)
    }
}
