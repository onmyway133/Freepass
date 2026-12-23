//
//  FreepassMobileApp.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

@main
struct FreepassMobileApp: App {
    @UIApplicationDelegateAdaptor(MobileAppDelegate.self) private var appDelegate

    var body: some Scene {
        WindowGroup {
            MobileRootView()
                .environment(LockService.shared)
                .environment(VaultStore.shared)
                .environment(ClipboardService.shared)
                .environment(ReminderService.shared)
        }
    }
}
