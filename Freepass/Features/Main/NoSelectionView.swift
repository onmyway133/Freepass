//
//  NoSelectionView.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SFSafeSymbols
import SwiftUI

struct NoSelectionView: View {
    @Environment(VaultStore.self) private var store
    var vaultID: Vault.ID?

    private var items: [VaultItem] { store.items(in: vaultID) }

    var body: some View {
        VStack(spacing: 22) {
            Image(systemSymbol: .lockShieldFill)
                .font(.system(size: 44, weight: .light))
                .foregroundStyle(.tint)
            VStack(spacing: 4) {
                Text("Select an item")
                    .font(.title3.bold())
                Text("Or press ⌘N to add one.")
                    .foregroundStyle(.secondary)
            }
            FlowLayout(spacing: 10, lineSpacing: 10, centersRows: true) {
                stat("\(items.count)", "Items", .squareStack3dUpFill, .blue)
                if Edition.supportsAgents {
                    stat("\(items.filter(\.allowsAgentAccess).count)", "For agents", .cpu, .cyan)
                } else {
                    stat("\(items.filter { $0.oneTimePassword != nil }.count)", "Two-factor", .clockBadgeCheckmark, .green)
                }
                stat("\(expiringCount)", "Expiring", .hourglass, expiringCount > 0 ? .red : .gray)
            }
        }
        .padding(30)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var expiringCount: Int {
        items.filter {
            switch $0.expiryStatus() {
            case .expired, .expiringSoon: true
            case .none, .valid: false
            }
        }.count
    }

    private func stat(_ value: String, _ title: String, _ symbol: SFSymbol, _ color: Color) -> some View {
        StatCard(value: value, title: title, symbol: symbol, color: color)
    }
}

private struct StatCard: View {
    let value: String
    let title: String
    let symbol: SFSymbol
    let color: Color

    private static let shape = RoundedRectangle(cornerRadius: 16, style: .continuous)

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(.title.bold())
                .monospacedDigit()
            Text(title)
                .font(.subheadline.weight(.medium))
                .opacity(0.9)
        }
        .foregroundStyle(.white)
        .shadow(color: .black.opacity(0.2), radius: 2, y: 1)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.leading, 14)
        .padding(.trailing, 44)
        .frame(width: 128, height: 80)
        .background(alignment: .trailing) {
            Image(systemSymbol: symbol)
                .font(.system(size: 54, weight: .semibold))
                .foregroundStyle(.white.opacity(0.85))
                .shadow(color: .black.opacity(0.15), radius: 4, y: 2)
                .rotationEffect(.degrees(-14))
                .offset(x: 16, y: 12)
        }
        .background(color.gradient)
        .clipShape(Self.shape)
        .shadow(color: color.opacity(0.3), radius: 8, y: 3)
        .accessibilityElement(children: .combine)
    }
}
