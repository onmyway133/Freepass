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
                "instructions": "Credentials come from the user's Freepass vault. Use run_with_credentials to run a command that needs a secret: the user sees the command and approves it with Touch ID, the secret is set as an environment variable, and it is hidden from the output. Ask only for what the task needs, and never try to print, encode, or save a secret.",
            ])
        case "ping":
            return result(id, [:])
        case "tools/list":
            return result(id, ["tools": client.allowsReading() ? Self.tools + [Self.readingTool] : Self.tools])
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
            case "run_with_credentials":
                return try runCommand(id: id, arguments: arguments)
            case "get_credential":
                guard let credentialName = arguments["name"] as? String, !credentialName.isEmpty else {
                    return toolText(id, "Missing \"name\".", isError: true)
                }
                let credential = try client.read(
                    credentialName,
                    field: arguments["field"] as? String,
                    purpose: arguments["purpose"] as? String,
                    to: .agent
                )
                var payload: [String: Any] = ["title": credential.title, "value": credential.value]
                if let env = credential.envVariable { payload["env_variable"] = env }
                if let fields = credential.availableFields { payload["available_fields"] = fields }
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

    private func runCommand(id: Any, arguments: [String: Any]) throws -> [String: Any] {
        guard let names = arguments["names"] as? [String], !names.isEmpty, !names.contains("") else {
            return toolText(id, "\"names\" must be a list of credential names.", isError: true)
        }
        guard let command = arguments["command"] as? [String], command.first?.isEmpty == false else {
            return toolText(id, "\"command\" must be a list: the program, then its arguments.", isError: true)
        }
        let timeout = min(max((arguments["timeout_seconds"] as? NSNumber)?.doubleValue ?? 120, 1), 600)
        let secrets = try client.secrets(
            for: names, toRun: command, masksOutput: true, purpose: arguments["purpose"] as? String
        )
        let runner = CommandRunner(
            command: command, secrets: secrets, directory: arguments["working_directory"] as? String
        )
        let outcome = try runner.run(.capture(timeout: timeout))
        var sections = [outcome.timedOut ? "Stopped after \(Int(timeout)) seconds" : "Exit code: \(outcome.status)"]
        if !outcome.output.isEmpty { sections.append("stdout:\n\(outcome.output)") }
        if !outcome.errorOutput.isEmpty { sections.append("stderr:\n\(outcome.errorOutput)") }
        return toolText(id, sections.joined(separator: "\n\n"), isError: outcome.timedOut || outcome.status != 0)
    }

    private static var tools: [[String: Any]] { [
        [
            "name": "list_credentials",
            "description": "List credentials the user shares with agents in Freepass: title, environment variable name, and expiry. Never includes secrets.",
            "inputSchema": ["type": "object", "properties": [String: Any]()],
            "annotations": ["readOnlyHint": true],
        ],
        [
            "name": "run_with_credentials",
            "description": "Run a command with Freepass credentials set as environment variables, and get its exit code and output. Secrets are hidden from the output. The user sees the command and must approve it with Touch ID, so keep it short and readable. The command runs without a shell. To use a variable in an argument, run [\"sh\", \"-c\", \"curl -H \\\"Authorization: Bearer $API_TOKEN\\\" https://api.example.com\"].",
            "inputSchema": [
                "type": "object",
                "properties": [
                    "names": ["type": "array", "items": ["type": "string"], "minItems": 1, "maxItems": 20, "description": "Environment variable names or titles, e.g. [\"OPENAI_API_KEY\"]. Each secret is set in the item's environment variable."],
                    "command": ["type": "array", "items": ["type": "string"], "minItems": 1, "description": "The program and its arguments, e.g. [\"npm\", \"run\", \"eval\"]"],
                    "working_directory": ["type": "string", "description": "Folder to run in. Defaults to the folder the agent started in."],
                    "purpose": ["type": "string", "description": "Short reason, shown to the user in the approval prompt"],
                    "timeout_seconds": ["type": "number", "description": "Stop the command after this long. Default 120, at most 600."],
                ],
                "required": ["names", "command"],
            ],
            "annotations": ["readOnlyHint": false, "destructiveHint": true, "openWorldHint": true],
        ],
    ] }

    private static var readingTool: [String: Any] { [
        "name": "get_credential",
        "description": "Get the value of one credential from Freepass. The value becomes part of this conversation, so use run_with_credentials instead whenever a command can use the secret. The user must approve with Touch ID.",
        "inputSchema": [
            "type": "object",
            "properties": [
                "name": ["type": "string", "description": "Title or environment variable name, e.g. OPENAI_API_KEY"],
                "field": ["type": "string", "description": "A field other than the main secret, e.g. username or oneTimeCode"],
                "purpose": ["type": "string", "description": "Short reason, shown to the user in the approval prompt"],
            ],
            "required": ["name"],
        ],
        "annotations": ["readOnlyHint": false, "openWorldHint": true],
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
