//
//  LockView.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SFSafeSymbols
import SwiftUI

struct LockView: View {
    @Environment(LockService.self) private var lock
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ObservedObject private var settings: Settings = .shared

    @State private var dialRotation = Angle.zero
    @State private var boltsRetraction: CGFloat = 0
    @State private var doorSwing: Double = 0
    @State private var doorOpacity: Double = 1
    @State private var backdropOpacity: Double = 1

    var body: some View {
        ZStack {
            backdrop
            VStack(spacing: 28) {
                door
                controls
                    .opacity(lock.phase == .opening ? 0 : 1)
            }
            .padding(40)
        }
        .task { await autoPrompt() }
        .onChange(of: lock.phase) { _, phase in
            if phase == .opening { playOpening() }
            if phase == .locked { reset() }
        }
    }

    private var backdrop: some View {
        Rectangle()
            .fill(.background)
            .opacity(backdropOpacity)
            .ignoresSafeArea()
    }

    private var door: some View {
        VaultDoorView(
            dialRotation: dialRotation,
            boltsRetraction: boltsRetraction,
            isBusy: lock.phase == .authenticating
        )
        .frame(maxWidth: 260, maxHeight: 260)
        .rotation3DEffect(.degrees(doorSwing), axis: (x: 0, y: 1, z: 0), anchor: .leading, perspective: 0.6)
        .opacity(doorOpacity)
    }

    private var controls: some View {
        VStack(spacing: 14) {
            VStack(spacing: 4) {
                Text("Freepass")
                    .font(.largeTitle.bold())
                Text("Your vault is locked")
                    .foregroundStyle(.secondary)
            }
            Button {
                Task { await lock.unlock() }
            } label: {
                Label("Unlock", systemSymbol: .touchid)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 4)
            }
            .buttonStyle(.glassProminent)
            .buttonBorderShape(.capsule)
            .controlSize(.large)
            .keyboardShortcut(.defaultAction)
            .disabled(lock.phase == .authenticating)

            if let message = lock.errorMessage {
                Text(message)
                    .font(.callout)
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
            }
        }
    }

    private func autoPrompt() async {
        guard lock.consumeLaunchPrompt() else { return }
        try? await Task.sleep(for: .milliseconds(300))
        #if DEBUG
        if LockService.isDemoLaunch {
            lock.unlockDemo()
            return
        }
        #endif
        await lock.unlock()
    }

    private func playOpening() {
        guard settings.playsUnlockAnimation, !reduceMotion else {
            withAnimation(.easeOut(duration: 0.25)) {
                doorOpacity = 0
                backdropOpacity = 0
            } completion: {
                lock.finishOpening()
            }
            return
        }

        withAnimation(.spring(duration: 0.55, bounce: 0.25)) {
            dialRotation = .degrees(-270)
        } completion: {
            withAnimation(.spring(duration: 0.35, bounce: 0.1)) {
                boltsRetraction = 1
            } completion: {
                withAnimation(.easeIn(duration: 0.55)) {
                    doorSwing = -100
                    doorOpacity = 0
                }
                withAnimation(.easeInOut(duration: 0.6).delay(0.1)) {
                    backdropOpacity = 0
                } completion: {
                    lock.finishOpening()
                }
            }
        }
    }

    private func reset() {
        dialRotation = .zero
        boltsRetraction = 0
        doorSwing = 0
        doorOpacity = 1
        backdropOpacity = 1
    }
}
