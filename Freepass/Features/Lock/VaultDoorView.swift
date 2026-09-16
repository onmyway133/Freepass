//
//  VaultDoorView.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

struct VaultDoorView: View {
    var dialRotation: Angle
    var boltsRetraction: CGFloat
    var isBusy: Bool

    private let boltCount = 8

    var body: some View {
        GeometryReader { proxy in
            let size = min(proxy.size.width, proxy.size.height)
            ZStack {
                bolts(size: size)
                door(size: size)
                dial(size: size)
            }
            .frame(width: size, height: size)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }

    private func door(size: CGFloat) -> some View {
        ZStack {
            Circle()
                .fill(.background.secondary)
                .shadow(color: .black.opacity(0.25), radius: size * 0.06, y: size * 0.03)
            Circle()
                .strokeBorder(.tint.opacity(0.9), lineWidth: size * 0.025)
            Circle()
                .strokeBorder(.separator, lineWidth: 1)
                .padding(size * 0.08)
            ForEach(0..<4) { index in
                Capsule()
                    .fill(.quaternary)
                    .frame(width: size * 0.02, height: size * 0.18)
                    .offset(y: -size * 0.32)
                    .rotationEffect(.degrees(Double(index) * 90 + 45))
            }
        }
        .frame(width: size * 0.84, height: size * 0.84)
    }

    private func bolts(size: CGFloat) -> some View {
        ForEach(0..<boltCount, id: \.self) { index in
            Capsule()
                .fill(.tint)
                .frame(width: size * 0.05, height: size * 0.12)
                .offset(y: -size * (0.44 - 0.07 * boltsRetraction))
                .rotationEffect(.degrees(Double(index) / Double(boltCount) * 360))
        }
    }

    private func dial(size: CGFloat) -> some View {
        ZStack {
            Circle()
                .fill(.background)
                .shadow(color: .black.opacity(0.15), radius: size * 0.02)
            ForEach(0..<24) { index in
                Capsule()
                    .fill(index % 6 == 0 ? AnyShapeStyle(.tint) : AnyShapeStyle(.tertiary))
                    .frame(width: 2, height: index % 6 == 0 ? size * 0.035 : size * 0.02)
                    .offset(y: -size * 0.13)
                    .rotationEffect(.degrees(Double(index) * 15))
            }
            ForEach(0..<3) { index in
                Capsule()
                    .fill(.tint)
                    .frame(width: size * 0.03, height: size * 0.11)
                    .offset(y: -size * 0.055)
                    .rotationEffect(.degrees(Double(index) * 120))
            }
            Circle()
                .fill(.tint)
                .frame(width: size * 0.06)
        }
        .frame(width: size * 0.32, height: size * 0.32)
        .rotationEffect(dialRotation)
        .symbolEffect(.pulse, isActive: isBusy)
    }
}

#Preview {
    VaultDoorView(dialRotation: .zero, boltsRetraction: 0, isBusy: false)
        .padding(40)
        .frame(width: 400, height: 400)
}
