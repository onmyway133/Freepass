//
//  PasskeyChoice.swift
//  FreepassAutoFill
//
//  Copyright © 2026 Khoa Pham.
//

import SFSafeSymbols
import SwiftUI

struct PasskeyChoice: View {
    let passkey: Passkey
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemSymbol: .personBadgeKeyFill)
                    .foregroundStyle(.blue)
                    .frame(width: 32)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(passkey.userName.isEmpty ? passkey.relyingParty : passkey.userName)
                        .fontWeight(.medium)
                    Text("Created \(passkey.createdAt.formatted(date: .abbreviated, time: .omitted))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
            }
            .padding(12)
            .background(.fill.tertiary, in: .rect(cornerRadius: 16, style: .continuous))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}
