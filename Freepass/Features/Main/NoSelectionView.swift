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
            HStack(spacing: 10) {
                stat("\(items.count)", "Items", .squareStack3dUpFill, .blue)
                stat("\(items.filter(\.allowsAgentAccess).count)", "For agents", .cpu, .purple)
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
        VStack(spacing: 6) {
            IconBadge(symbol: symbol, color: color, size: 26)
            Text(value)
                .font(.title2.bold())
                .monospacedDigit()
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(width: 96)
        .padding(.vertical, 14)
        .glassEffect(.regular, in: .rect(cornerRadius: 16))
        .accessibilityElement(children: .combine)
    }
}
