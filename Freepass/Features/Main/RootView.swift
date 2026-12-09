//
//  RootView.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

struct RootView: View {
    @Environment(LockService.self) private var lock
    @Environment(VaultStore.self) private var store

    var body: some View {
        ZStack {
            if lock.isUnlocked {
                MainView()
                    .scaleEffect(lock.phase == .opening ? 0.97 : 1)
                    .blur(radius: lock.phase == .opening ? 6 : 0)
                    .animation(.smooth(duration: 0.6), value: lock.phase)
                    .transition(.opacity)
            }
            if lock.phase != .unlocked {
                LockView()
                    .ignoresSafeArea()
            }
        }
        .frame(minWidth: 780, minHeight: 480)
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
