//
//  FreepassApp.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

@main
struct FreepassApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        Window("Freepass", id: "main") {
            RootView()
                .environment(LockService.shared)
                .environment(VaultStore.shared)
                .environment(ClipboardService.shared)
                #if STANDALONE
                .environment(AgentServer.shared)
                #endif
                .environment(ReminderService.shared)
        }
        .defaultSize(width: 1000, height: 640)
        .windowToolbarStyle(.unified)
        .commands { AppCommands() }

        SwiftUI.Settings {
            SettingsView()
                .environment(LockService.shared)
                .environment(VaultStore.shared)
                .environment(ClipboardService.shared)
                #if STANDALONE
                .environment(AgentServer.shared)
                #endif
        }
    }
}
