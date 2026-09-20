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
                        Text("Applies to items as they are saved. Items are end-to-end encrypted by iCloud Keychain.")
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
                    Text("A second reminder comes on the day it expires, at 9:00. Reminders show the item name and kind, never its secrets. Set an expiry date on licenses, cards, documents, and keys to get reminded. A card's MM/YY fills it in for you.")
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
                    LabeledContent("Status") {
                        Text(server.isRunning ? "Listening" : (server.lastError ?? "Off"))
                            .foregroundStyle(server.isRunning ? .green : .secondary)
                    }
                }
                Section("Command Line") {
                    CommandRow(title: "Install", command: "ln -sf '\(AgentServer.toolURL.path(percentEncoded: false))' /usr/local/bin/freepass")
                    CommandRow(title: "Run with a key", command: "freepass run OPENAI_API_KEY -- your-command")
                    CommandRow(title: "MCP server", command: "claude mcp add freepass -- freepass mcp")
                }
                AccessLogSection()
            }
        }
    }

    struct AboutPane: View {
        var body: some View {
            Form {
                Section {
                    LabeledContent("Version", value: Bundle.main.versionString)
                    LabeledContent("Author", value: "Khoa Pham")
                    Link("Source code on GitHub", destination: URL(string: "https://github.com/onmyway133/Freepass")!)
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
