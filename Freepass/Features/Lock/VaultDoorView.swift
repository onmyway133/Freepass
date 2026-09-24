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
    var glow: CGFloat = 0
    var isBusy: Bool

    private let boltCount = 10
    private let rivetCount = 24

    var body: some View {
        GeometryReader { proxy in
            let size = min(proxy.size.width, proxy.size.height)
            ZStack {
                frame(size: size)
                bolts(size: size)
                door(size: size)
                handle(size: size)
            }
            .frame(width: size, height: size)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }

    private func frame(size: CGFloat) -> some View {
        ZStack {
            Circle()
                .fill(
                    AngularGradient(
                        colors: [Self.steelDark, Self.steelLight, Self.steelDark, Self.steelLight, Self.steelDark],
                        center: .center
                    )
                )
                .shadow(color: .black.opacity(0.35), radius: size * 0.08, y: size * 0.05)
            Circle()
                .fill(Color.accentColor.opacity(0.9 * glow))
                .padding(size * 0.035)
                .blur(radius: size * 0.04 * glow)
        }
    }

    private func door(size: CGFloat) -> some View {
        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [Self.steelLight, Self.steelMid, Self.steelDark],
                        center: UnitPoint(x: 0.35, y: 0.3),
                        startRadius: 0,
                        endRadius: size * 0.55
                    )
                )
                .shadow(color: .black.opacity(0.3), radius: size * 0.03, y: size * 0.015)
            Circle()
                .strokeBorder(
                    LinearGradient(colors: [.white.opacity(0.7), .black.opacity(0.35)], startPoint: .top, endPoint: .bottom),
                    lineWidth: size * 0.012
                )
            Circle()
                .strokeBorder(.black.opacity(0.18), lineWidth: size * 0.006)
                .padding(size * 0.07)
            Circle()
                .strokeBorder(Color.accentColor.opacity(0.85), lineWidth: size * 0.018)
                .padding(size * 0.1)
            ForEach(0..<rivetCount, id: \.self) { index in
                Circle()
                    .fill(
                        RadialGradient(colors: [.white, Self.steelDark], center: UnitPoint(x: 0.35, y: 0.3),
                                       startRadius: 0, endRadius: size * 0.012)
                    )
                    .frame(width: size * 0.022, height: size * 0.022)
                    .offset(y: -size * 0.385)
                    .rotationEffect(.degrees(Double(index) / Double(rivetCount) * 360))
            }
        }
        .frame(width: size * 0.84, height: size * 0.84)
    }

    private func bolts(size: CGFloat) -> some View {
        ForEach(0..<boltCount, id: \.self) { index in
            RoundedRectangle(cornerRadius: size * 0.012, style: .continuous)
                .fill(LinearGradient(colors: [Self.steelLight, Self.steelDark], startPoint: .leading, endPoint: .trailing))
                .overlay(
                    RoundedRectangle(cornerRadius: size * 0.012, style: .continuous)
                        .strokeBorder(.black.opacity(0.25), lineWidth: 0.5)
                )
                .frame(width: size * 0.05, height: size * 0.11)
                .offset(y: -size * (0.445 - 0.08 * boltsRetraction))
                .rotationEffect(.degrees(Double(index) / Double(boltCount) * 360))
        }
    }

    private func handle(size: CGFloat) -> some View {
        ZStack {
            Circle()
                .strokeBorder(
                    LinearGradient(colors: [Self.steelLight, Self.steelDark], startPoint: .topLeading, endPoint: .bottomTrailing),
                    lineWidth: size * 0.025
                )
                .frame(width: size * 0.36, height: size * 0.36)
            ForEach(0..<3) { index in
                Capsule()
                    .fill(LinearGradient(colors: [Self.steelLight, Self.steelDark], startPoint: .leading, endPoint: .trailing))
                    .frame(width: size * 0.032, height: size * 0.17)
                    .offset(y: -size * 0.085)
                    .rotationEffect(.degrees(Double(index) * 120))
                Circle()
                    .fill(Self.steelLight)
                    .frame(width: size * 0.05, height: size * 0.05)
                    .offset(y: -size * 0.18)
                    .rotationEffect(.degrees(Double(index) * 120))
            }
            Circle()
                .fill(
                    RadialGradient(colors: [Color.accentColor.opacity(0.75), Color.accentColor],
                                   center: UnitPoint(x: 0.35, y: 0.3), startRadius: 0, endRadius: size * 0.06)
                )
                .frame(width: size * 0.1, height: size * 0.1)
                .overlay(Circle().strokeBorder(.white.opacity(0.5), lineWidth: 1))
                .shadow(color: .black.opacity(0.25), radius: 3, y: 1)
                .phaseAnimator([1.0, 0.8], trigger: isBusy) { view, value in
                    view.opacity(isBusy ? value : 1)
                }
        }
        .rotationEffect(dialRotation)
    }

    private static let steelLight = Color(red: 0.93, green: 0.94, blue: 0.96)
    private static let steelMid = Color(red: 0.76, green: 0.78, blue: 0.82)
    private static let steelDark = Color(red: 0.52, green: 0.55, blue: 0.6)
}

#Preview {
    VaultDoorView(dialRotation: .zero, boltsRetraction: 0, isBusy: false)
        .padding(40)
        .frame(width: 400, height: 400)
}
