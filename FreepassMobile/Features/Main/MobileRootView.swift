//
//  MobileRootView.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

struct MobileRootView: View {
    @Environment(LockService.self) private var lock
    @Environment(VaultStore.self) private var store

    var body: some View {
        ZStack {
            if lock.isUnlocked {
                MobileMainView()
            }
            if lock.phase != .unlocked {
                MobileLockView()
            }
        }
        .onOpenURL { SharedItemInbox.shared.receive($0) }
        .alert("Something went wrong", isPresented: errorBinding) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(store.errorMessage ?? "")
        }
    }

    private var errorBinding: Binding<Bool> {
        Binding(
            get: { store.errorMessage != nil },
            set: { if !$0 { store.errorMessage = nil } }
        )
    }
}
