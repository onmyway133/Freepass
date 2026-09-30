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
    @Environment(VaultStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ObservedObject private var settings: Settings = .shared

    @State private var dialRotation = Angle.zero
    @State private var boltsRetraction: CGFloat = 0
    @State private var glow: CGFloat = 0
    @State private var doorSwing: Double = 0
    @State private var doorScale: CGFloat = 1
    @State private var doorOpacity: Double = 1
    @State private var backdropOpacity: Double = 1
    @State private var showsVaults = false

    var body: some View {
        ZStack {
            LockBackdrop()
                .opacity(backdropOpacity)
            VStack(spacing: 26) {
                door
                ZStack {
                    controls
                        .opacity(lock.phase == .opening ? 0 : 1)
                    vaultsInside
                }
                .frame(height: 150)
            }
            .padding(40)
        }
        .task { await autoPrompt() }
        .onChange(of: lock.phase) { _, phase in
            if phase == .opening { playOpening() }
            if phase == .locked { reset() }
        }
    }

    private var door: some View {
        VaultDoorView(
            dialRotation: dialRotation,
            boltsRetraction: boltsRetraction,
            glow: glow,
            isBusy: lock.phase == .authenticating
        )
        .frame(maxWidth: 240, maxHeight: 240)
        .rotation3DEffect(.degrees(doorSwing), axis: (x: 0, y: 1, z: 0), anchor: .leading, perspective: 0.5)
        .scaleEffect(doorScale)
        .opacity(doorOpacity)
    }

    private var controls: some View {
        VStack(spacing: 14) {
            VStack(spacing: 4) {
                Text(Self.greeting())
                    .font(.largeTitle.bold())
                Text("Freepass is locked")
                    .foregroundStyle(.secondary)
            }
            Button {
                Task { await lock.unlock() }
            } label: {
                Label(lock.phase == .authenticating ? "Waiting for Touch ID…" : "Unlock", systemSymbol: .touchid)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 5)
                    .contentTransition(.opacity)
            }
            .buttonStyle(.glassProminent)
            .buttonBorderShape(.capsule)
            .controlSize(.large)
            .keyboardShortcut(.defaultAction)
            .disabled(lock.phase == .authenticating)

            Button("Try the Demo Vault", systemSymbol: .theatermasks) {
                lock.unlockDemo()
            }
            .buttonStyle(.glass)
            .buttonBorderShape(.capsule)
            .disabled(lock.phase == .authenticating)
            .help("Opens made-up sample data. No Touch ID, nothing is saved.")

            if let message = lock.errorMessage {
                Text(message)
                    .font(.callout)
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
            }
        }
    }

    private var vaultsInside: some View {
        HStack(spacing: 14) {
            ForEach(Array(store.vaults.prefix(6).enumerated()), id: \.element.id) { index, vault in
                VStack(spacing: 6) {
                    Image(systemSymbol: vault.icon.symbol)
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 48, height: 48)
                        .background(vault.tint.color.gradient, in: .rect(cornerRadius: 14, style: .continuous))
                        .shadow(color: vault.tint.color.opacity(0.4), radius: 8, y: 4)
                    Text(vault.name)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                .frame(width: 64)
                .scaleEffect(showsVaults ? 1 : 0.4)
                .offset(y: showsVaults ? 0 : 24)
                .opacity(showsVaults ? 1 : 0)
                .animation(.spring(duration: 0.45, bounce: 0.4).delay(Double(index) * 0.06), value: showsVaults)
            }
        }
        .accessibilityHidden(true)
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

        showsVaults = true
        withAnimation(.spring(duration: 0.6, bounce: 0.3)) {
            dialRotation = .degrees(-300)
        } completion: {
            withAnimation(.spring(duration: 0.3, bounce: 0.15)) {
                boltsRetraction = 1
            } completion: {
                withAnimation(.easeOut(duration: 0.25)) {
                    glow = 1
                }
                withAnimation(.easeIn(duration: 0.5).delay(0.15)) {
                    doorSwing = -105
                    doorScale = 1.15
                    doorOpacity = 0
                    showsVaults = false
                }
                withAnimation(.easeInOut(duration: 0.55).delay(0.3)) {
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
        glow = 0
        doorSwing = 0
        doorScale = 1
        doorOpacity = 1
        backdropOpacity = 1
        showsVaults = false
    }

    private static func greeting(now: Date = .now) -> String {
        switch Calendar.current.component(.hour, from: now) {
        case 5..<12: "Good morning"
        case 12..<18: "Good afternoon"
        default: "Good evening"
        }
    }
}

private struct LockBackdrop: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let spacing: CGFloat = 22

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: reduceMotion)) { context in
            let t = reduceMotion ? 0 : context.date.timeIntervalSinceReferenceDate
            Canvas { canvas, size in
                canvas.fill(Path(CGRect(origin: .zero, size: size)), with: .color(base))
                drawGlow(in: &canvas, size: size)
                drawDots(in: &canvas, size: size, time: t)
            }
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }

    private var base: Color {
        colorScheme == .dark ? Color(white: 0.09) : Color(white: 0.965)
    }

    private func drawGlow(in canvas: inout GraphicsContext, size: CGSize) {
        let center = CGPoint(x: size.width / 2, y: size.height * 0.4)
        let radius = max(size.width, size.height) * 0.45
        canvas.fill(
            Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)),
            with: .radialGradient(
                Gradient(colors: [Color.accentColor.opacity(colorScheme == .dark ? 0.16 : 0.12), .clear]),
                center: center, startRadius: 0, endRadius: radius
            )
        )
    }

    private func drawDots(in canvas: inout GraphicsContext, size: CGSize, time: TimeInterval) {
        let shift = CGFloat(time.truncatingRemainder(dividingBy: 60) * 6).truncatingRemainder(dividingBy: spacing)
        let center = CGPoint(x: size.width / 2, y: size.height * 0.4)
        let maxDistance = hypot(size.width, size.height) / 2
        let ink: Color = colorScheme == .dark ? .white : .black
        var y = -spacing + shift
        while y < size.height + spacing {
            var x = -spacing + shift
            while x < size.width + spacing {
                let distance = hypot(x - center.x, y - center.y)
                let ripple = (sin(Double(distance) / 38 - time * 1.6) + 1) / 2
                let fade = 1 - min(distance / maxDistance, 1) * 0.7
                let radius = 1 + 0.9 * CGFloat(ripple)
                canvas.fill(
                    Path(ellipseIn: CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2)),
                    with: .color(ink.opacity((0.05 + 0.07 * ripple) * fade))
                )
                x += spacing
            }
            y += spacing
        }
    }
}
