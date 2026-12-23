//
//  AgentsPane.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

extension SettingsView {
    struct AgentsPane: View {
        @ObservedObject private var settings: Settings = .shared
        @Environment(AgentServer.self) private var server

        var body: some View {
            Form {
                Section {
                    Toggle(isOn: $settings.agentAccessEnabled) {
                        Text("Allow agent access")
                        Text("Coding agents can ask for credentials you mark with “Allow agent access”. Every request needs Touch ID.")
                    }
                    .onChange(of: settings.agentAccessEnabled) { _, isOn in
                        isOn ? server.start() : server.stop()
                    }
                    Toggle(isOn: $settings.agentsCanReadValues) {
                        Text("Let agents read secret values")
                        Text("Off is safer. A value an agent reads is sent to its model provider, and may be saved in its session files. With this off, agents can still run commands that use the secret.")
                    }
                    .disabled(!settings.agentAccessEnabled)
                    LabeledContent("Status") {
                        Text(server.isRunning ? "Listening" : (server.lastError ?? "Off"))
                            .foregroundStyle(server.isRunning ? .green : .secondary)
                    }
                }
                Section {
                    CommandRow(title: "Claude Code", command: "claude mcp add freepass -- '\(AgentServer.toolURL.path(percentEncoded: false))' mcp")
                    CommandRow(title: "Other MCP clients", command: "'\(AgentServer.toolURL.path(percentEncoded: false))' mcp")
                } header: {
                    Text("MCP")
                } footer: {
                    Text("Agents call list_credentials and run_with_credentials. You see each command in the Touch ID prompt, and secrets are hidden from its output. Reconnect your agent after you change what it can read.")
                }
                AccessLogSection()
            }
        }
    }
}
