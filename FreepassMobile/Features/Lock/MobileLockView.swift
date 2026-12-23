//
//  MobileLockView.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

struct MobileLockView: View {
    @Environment(LockService.self) private var lock
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var wasInBackground = false
    @State private var isOpen = false

    var body: some View {
        VStack(spacing: 28) {
            Spacer()
            emoji
            VStack(spacing: 8) {
                Text(isOpen ? "Welcome back" : "Freepass is locked")
                    .font(.largeTitle.bold())
                    .contentTransition(.opacity)
                message
            }
            .multilineTextAlignment(.center)
            Spacer()
            actions
                .opacity(isOpen ? 0 : 1)
        }
        .padding(28)
        .frame(maxWidth: 480)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemBackground).ignoresSafeArea())
        .task { await promptAtLaunch() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .background { wasInBackground = true }
            if phase == .active, wasInBackground {
                wasInBackground = false
                Task { await lock.unlock() }
            }
        }
        .onChange(of: lock.phase) { _, phase in
            if phase == .opening { open() }
        }
    }

    private var emoji: some View {
        ZStack {
            FluentEmoji("locked_with_key", size: 150)
                .opacity(isOpen ? 0 : 1)
                .rotationEffect(.degrees(isOpen ? -18 : 0))
            FluentEmoji("party_popper", size: 150)
                .opacity(isOpen ? 1 : 0)
                .scaleEffect(isOpen ? 1 : 0.4)
        }
        .phaseAnimator([1.0, 0.94], trigger: lock.phase == .authenticating) { view, scale in
            view.scaleEffect(reduceMotion ? 1 : scale)
        }
    }

    @ViewBuilder
    private var message: some View {
        if lock.needsPasscode {
            Text("Freepass uses your passcode to protect the vault. Set one in the Settings app, then come back.")
                .foregroundStyle(.secondary)
        } else if let error = lock.errorMessage {
            Text(error)
                .foregroundStyle(.red)
        } else if !isOpen {
            Text("Your passwords, keys and cards are safe inside.")
                .foregroundStyle(.secondary)
        }
    }

    private var actions: some View {
        VStack(spacing: 12) {
            Button {
                Task { await lock.unlock() }
            } label: {
                Text("Unlock")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .buttonStyle(.glassProminent)
            .disabled(lock.phase == .authenticating)
            if lock.needsPasscode {
                Button {
                    lock.openSandbox()
                } label: {
                    Text("Look around with sample data")
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                }
                .buttonStyle(.glass)
            }
        }
        .buttonBorderShape(.capsule)
        .controlSize(.large)
    }

    private func promptAtLaunch() async {
        guard lock.consumeLaunchPrompt() else { return }
        #if DEBUG
        if LockService.isDemoLaunch {
            lock.openSandbox()
            return
        }
        #endif
        await lock.unlock()
    }

    private func open() {
        guard Settings.shared.playsUnlockAnimation, !reduceMotion else {
            lock.finishOpening()
            return
        }
        withAnimation(.spring(duration: 0.45, bounce: 0.35)) {
            isOpen = true
        } completion: {
            withAnimation(.easeOut(duration: 0.25)) { lock.finishOpening() }
        }
    }
}
