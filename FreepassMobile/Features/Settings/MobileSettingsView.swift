//
//  MobileSettingsView.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

struct MobileSettingsView: View {
    let vm: MainViewModel
    @ObservedObject private var settings: Settings = .shared
    @Environment(VaultStore.self) private var store
    @Environment(LockService.self) private var lock
    @Environment(\.scenePhase) private var scenePhase
    @State private var choosesSharedItem = false
    @State private var autoFill = AutoFillStatus()

    var body: some View {
        Form {
            security
            passkeys
            reminders
            data
            about
        }
        .frame(maxWidth: 720)
        .frame(maxWidth: .infinity)
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Settings")
        .onChange(of: settings.syncsWithICloud) { Task { await store.applySyncChoice() } }
        .fileImporter(isPresented: $choosesSharedItem, allowedContentTypes: [.freepassItem]) { result in
            if case .success(let url) = result { SharedItemInbox.shared.receive(url) }
        }
    }

    private var security: some View {
        Section {
            option("locked", .blue, "Lock after leaving", AutoLock.options, AutoLock.binding(settings))
            option("clipboard", .orange, "Clear copied secrets", Self.clipboardOptions, $settings.clipboardClearSeconds)
            Toggle(isOn: $settings.syncsWithICloud) {
                InfoRow(emoji: "cloud", color: .cyan, title: "Sync with iCloud Keychain", detail: "Applies to each item the next time you save it.")
            }
            Toggle(isOn: $settings.playsUnlockAnimation) {
                InfoRow(emoji: "party_popper", color: .pink, title: "Unlock animation")
            }
        } header: {
            Text("Security")
        } footer: {
            Text("Copied secrets stay on this device and never reach Universal Clipboard. Freepass hides its content in the app switcher.")
        }
    }

    private var passkeys: some View {
        Section {
            if autoFill.isEnabled {
                LabeledContent {
                    Text("On")
                } label: {
                    InfoRow(emoji: "locked_with_key", color: .blue, title: "Passkeys")
                }
            } else {
                row("locked_with_key", .blue, "Turn on passkeys") { Task { await autoFill.turnOn() } }
            }
        } header: {
            Text("AutoFill")
        } footer: {
            Text("Save passkeys in Freepass and use them to sign in to apps and websites.")
        }
        .task(id: scenePhase) { await autoFill.refresh() }
    }

    private var reminders: some View {
        Section {
            Toggle(isOn: $settings.remindsBeforeExpiry) {
                InfoRow(emoji: "bell", color: .yellow, title: "Remind me before items expire")
            }
            if settings.remindsBeforeExpiry {
                option("alarm_clock", .red, "First reminder", Self.reminderOptions, $settings.reminderLeadDays)
            }
        } header: {
            Text("Reminders")
        } footer: {
            Text("Reminders show the item name and kind, never its secrets.")
        }
        .onChange(of: settings.remindsBeforeExpiry) { store.scheduleReminders() }
        .onChange(of: settings.reminderLeadDays) { store.scheduleReminders() }
    }

    private var data: some View {
        Section("Your Data") {
            row("inbox_tray", .green, "Import from another app") { vm.startImport() }
            row("outbox_tray", .blue, "Export all data") { vm.startExport() }
                .disabled(store.isDemo)
            row("counterclockwise_arrows_button", .teal, "Restore from a backup") { vm.startRestore() }
                .disabled(store.isDemo)
            row("wrapped_gift", .pink, "Open a shared item") { choosesSharedItem = true }
            row("performing_arts", .orange, store.isDemo ? "Leave Sandbox mode" : "Try Sandbox mode", "Sample data to look around with.") {
                vm.vaultID = nil
                Task {
                    if store.isDemo { await lock.leaveSandbox() } else { await store.enterDemo() }
                }
            }
        }
    }

    private var about: some View {
        Section("About") {
            LabeledContent {
                Text(Bundle.main.versionString)
            } label: {
                InfoRow(emoji: "information", color: .gray, title: "Version")
            }
            Link(destination: URL(string: "https://github.com/onmyway133/Freepass")!) {
                InfoRow(emoji: "link", color: .indigo, title: "Source code", detail: "Freepass is open source.")
            }
            .buttonStyle(.plain)
            Link(destination: URL(string: "https://github.com/onmyway133/Freepass/blob/main/docs/privacy.md")!) {
                InfoRow(emoji: "shield", color: .blue, title: "Privacy policy")
            }
            .buttonStyle(.plain)
            NavigationLink {
                AcknowledgementsView()
            } label: {
                InfoRow(emoji: "red_heart", color: .red, title: "Acknowledgements")
            }
        }
    }

    private func option<Value: Hashable>(
        _ emoji: String, _ color: Color, _ title: String,
        _ options: [OptionButton<Value>.Option], _ selection: Binding<Value>
    ) -> some View {
        LabeledContent {
            OptionButton(label: title, options: options, selection: selection)
        } label: {
            InfoRow(emoji: emoji, color: color, title: title)
        }
    }

    private func row(
        _ emoji: String, _ color: Color, _ title: String, _ detail: String? = nil, action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            InfoRow(emoji: emoji, color: color, title: title, detail: detail)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }

    private static let clipboardOptions: [OptionButton<Int>.Option] = [
        .init(value: 10, title: "10 seconds"), .init(value: 30, title: "30 seconds"),
        .init(value: 60, title: "1 minute"), .init(value: 120, title: "2 minutes"), .init(value: 0, title: "Never"),
    ]

    private static let reminderOptions: [OptionButton<Int>.Option] = [
        .init(value: 1, title: "1 day before"), .init(value: 3, title: "3 days before"),
        .init(value: 7, title: "1 week before"), .init(value: 14, title: "2 weeks before"),
        .init(value: 30, title: "1 month before"),
    ]
}
