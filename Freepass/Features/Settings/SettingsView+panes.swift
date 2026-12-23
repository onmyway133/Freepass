//
//  SettingsView+panes.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SFSafeSymbols
import SwiftUI

extension SettingsView {
    struct SecurityPane: View {
        @ObservedObject private var settings: Settings = .shared

        var body: some View {
            Form {
                Section("Auto-Lock") {
                    Picker("Lock after inactivity", selection: $settings.autoLockMinutes) {
                        Text("1 minute").tag(1)
                        Text("5 minutes").tag(5)
                        Text("15 minutes").tag(15)
                        Text("1 hour").tag(60)
                        Text("Never").tag(0)
                    }
                    Toggle("Lock when the Mac sleeps or the screen locks", isOn: $settings.locksOnSleep)
                    Toggle("Lock when Freepass is hidden", isOn: $settings.locksOnHide)
                }
                Section {
                    Toggle(isOn: $settings.hidesFromScreenCapture) {
                        Text("Hide windows from screen capture")
                        Text("Leaves Freepass out of screenshots, recordings, and screen sharing.")
                    }
                    Toggle("Play vault opening animation", isOn: $settings.playsUnlockAnimation)
                } header: {
                    Text("Privacy")
                }
                Section {
                    Toggle(isOn: $settings.syncsWithICloud) {
                        Text("Sync with iCloud Keychain")
                        Text("Takes effect for each item the next time you save it. iCloud Keychain encrypts items end to end.")
                    }
                } header: {
                    Text("Storage")
                }
            }
        }
    }

    struct RemindersPane: View {
        @ObservedObject private var settings: Settings = .shared
        @Environment(VaultStore.self) private var store

        var body: some View {
            Form {
                Section {
                    Toggle("Remind me before items expire", isOn: $settings.remindsBeforeExpiry)
                    Picker("First reminder", selection: $settings.reminderLeadDays) {
                        Text("1 day before").tag(1)
                        Text("3 days before").tag(3)
                        Text("1 week before").tag(7)
                        Text("2 weeks before").tag(14)
                        Text("1 month before").tag(30)
                    }
                    .disabled(!settings.remindsBeforeExpiry)
                } footer: {
                    Text("A second reminder comes at 9:00 on the day it expires. Reminders show the item name and kind, never its secrets. Only items with an expiry date get reminders. A card's MM/YY sets its expiry date for you.")
                }
            }
            .onChange(of: settings.remindsBeforeExpiry) { store.scheduleReminders() }
            .onChange(of: settings.reminderLeadDays) { store.scheduleReminders() }
        }
    }

    struct ClipboardPane: View {
        @ObservedObject private var settings: Settings = .shared

        var body: some View {
            Form {
                Section {
                    Picker("Clear copied secrets after", selection: $settings.clipboardClearSeconds) {
                        Text("10 seconds").tag(10)
                        Text("30 seconds").tag(30)
                        Text("1 minute").tag(60)
                        Text("2 minutes").tag(120)
                        Text("Never").tag(0)
                    }
                } footer: {
                    Text("Secrets are marked as concealed and transient so clipboard history apps skip them, and they never go to your other devices through Universal Clipboard. Freepass clears the clipboard only if it still holds the secret it copied.")
                }
            }
        }
    }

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

    struct AboutPane: View {
        @State private var checksAutomatically = UpdaterService.shared.automaticallyChecksForUpdates.wrappedValue

        var body: some View {
            Form {
                Section {
                    LabeledContent("Version", value: Bundle.main.versionString)
                    LabeledContent("Author", value: "Khoa Pham")
                    Link("Source code on GitHub", destination: URL(string: "https://github.com/onmyway133/Freepass")!)
                }
                Section {
                    Toggle("Check for updates automatically", isOn: $checksAutomatically)
                        .onChange(of: checksAutomatically) { _, isOn in
                            UpdaterService.shared.automaticallyChecksForUpdates.wrappedValue = isOn
                        }
                    LabeledContent("New version") {
                        Button("Check Now") { UpdaterService.shared.checkForUpdates() }
                            .buttonStyle(.glass)
                            .buttonBorderShape(.capsule)
                    }
                } header: {
                    Text("Updates")
                } footer: {
                    Text("Update checks ask GitHub for the latest version. They never include anything from your vault.")
                }
            }
        }
    }
}

extension Bundle {
    var versionString: String {
        let version = infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(version) (\(build))"
    }
}
