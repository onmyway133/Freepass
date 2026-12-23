//
//  MobileMainView.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

struct MobileMainView: View {
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(VaultStore.self) private var store
    @Environment(ReminderService.self) private var reminders
    @State private var nav = MobileNavigation()
    @State private var inbox = SharedItemInbox.shared

    var body: some View {
        Group {
            if nav.isSplit {
                SplitRootView(nav: nav)
            } else {
                TabRootView(nav: nav)
            }
        }
        .overlay(alignment: .top) { CopyToast() }
        .modifier(MainSheets(nav: nav, inbox: inbox))
        .onChange(of: sizeClass, initial: true) {
            nav.adapt(isSplit: sizeClass == .regular)
        }
        .onChange(of: inbox.pendingBackup?.id, initial: true) { openBackup() }
        .onChange(of: reminders.pendingItemID, initial: true) { openReminder() }
        #if DEBUG
        .task { DemoScene.apply(to: nav, store: store) }
        #endif
    }

    private func openBackup() {
        guard let file = inbox.pendingBackup else { return }
        inbox.pendingBackup = nil
        if store.isDemo {
            store.errorMessage = "Leave Sandbox mode to restore a backup."
        } else {
            nav.vm.startRestore(file)
        }
    }

    private func openReminder() {
        guard let id = reminders.pendingItemID, let item = store.item(id: id) else { return }
        reminders.pendingItemID = nil
        nav.reveal(item)
    }
}
