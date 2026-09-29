//
//  ExpiryBadge.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SFSafeSymbols
import SwiftUI

struct ExpiryBadge: View {
    let status: VaultItem.ExpiryStatus

    var body: some View {
        switch status {
        case .expired:
            badge("Expired", symbol: .exclamationmarkTriangleFill, color: .red)
        case .expiringSoon(let days):
            badge(days == 0 ? "Today" : "\(days)d", symbol: .clock, color: .orange)
        case .none, .valid:
            EmptyView()
        }
    }

    private func badge(_ text: String, symbol: SFSymbol, color: Color) -> some View {
        Label(text, systemSymbol: symbol)
            .font(.caption2.weight(.semibold))
            .lineLimit(1)
            .fixedSize()
            .foregroundStyle(color)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(color.opacity(0.15), in: .capsule)
            .accessibilityLabel(text == "Expired" ? "Expired" : "Expires in \(text)")
    }
}
