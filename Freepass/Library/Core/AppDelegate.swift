//
//  AppDelegate.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import AppKit
import Combine

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var cancellables: Set<AnyCancellable> = []

    func applicationDidFinishLaunching(_ notification: Notification) {
        LockMonitor.shared.start()
        #if STANDALONE
        AgentServer.shared.start()
        UpdaterService.shared.start()
        #endif
        _ = ReminderService.shared
        applyScreenCapturePolicy()
        Task.detached { SharedItemInbox.cleanUpTemporaryFiles() }

        NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)
            .sink { _ in MainActor.assumeIsolated { AppDelegate.applyScreenCapturePolicyToWindows() } }
            .store(in: &cancellables)
        Settings.shared.objectWillChange
            .receive(on: RunLoop.main)
            .sink { _ in MainActor.assumeIsolated { AppDelegate.applyScreenCapturePolicyToWindows() } }
            .store(in: &cancellables)

        NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)
            .sink { _ in Task { await VaultStore.shared.reloadFromKeychain() } }
            .store(in: &cancellables)
        Timer.publish(every: 60, on: .main, in: .common)
            .autoconnect()
            .sink { _ in Task { await VaultStore.shared.reloadFromKeychain() } }
            .store(in: &cancellables)
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        for url in urls where [ItemSharing.fileExtension, VaultBackup.fileExtension].contains(url.pathExtension.lowercased()) {
            SharedItemInbox.shared.receive(url)
        }
        NSApp.activate()
    }

    func applicationWillTerminate(_ notification: Notification) {
        ClipboardService.shared.clearIfOurs()
        LockService.shared.lock()
        #if STANDALONE
        AgentServer.shared.stop()
        #endif
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        LockService.shared.lock()
        return false
    }

    private func applyScreenCapturePolicy() {
        Self.applyScreenCapturePolicyToWindows()
    }

    static func applyScreenCapturePolicyToWindows() {
        let type: NSWindow.SharingType = Settings.shared.hidesFromScreenCapture ? .none : .readOnly
        for window in NSApp.windows where window.sharingType != type {
            window.sharingType = type
        }
    }
}
