//
//  StorageStatusView.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SFSafeSymbols
import SwiftUI

struct StorageStatusView: View {
    @Environment(VaultStore.self) private var store
    @Environment(LockService.self) private var lock

    var body: some View {
        HStack(spacing: 8) {
            Image(systemSymbol: symbol)
                .foregroundStyle(color)
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.caption.weight(.semibold))
                Text(detail)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
            Spacer(minLength: 0)
            if store.isDemo {
                Button { lock.lock() } label: {
                    Image(systemSymbol: .xmark)
                }
                .buttonStyle(.glass)
                .buttonBorderShape(.circle)
                .controlSize(.small)
                .help("Exit the demo and go back to the lock screen")
                .accessibilityLabel("Exit Demo")
            }
        }
        .padding(10)
        .background(store.isDemo ? Color.purple.opacity(0.12) : .clear, in: .rect(cornerRadius: 12))
        .glassEffect(.regular, in: .rect(cornerRadius: 12))
        .padding(10)
        .help(detail)
        .accessibilityElement(children: .combine)
    }

    private var symbol: SFSymbol {
        switch store.storageMode {
        case .iCloud: .icloudFill
        case .thisMac: .laptopcomputer
        case .loginKeychain: .exclamationmarkIcloud
        case .demo: .theatermasks
        }
    }

    private var color: Color {
        switch store.storageMode {
        case .iCloud: .blue
        case .thisMac: .secondary
        case .loginKeychain: .orange
        case .demo: .purple
        }
    }

    private var title: String {
        switch store.storageMode {
        case .iCloud: "iCloud Keychain"
        case .thisMac: "This Mac only"
        case .loginKeychain: "Not syncing"
        case .demo: "Demo vault"
        }
    }

    private var detail: String {
        switch store.storageMode {
        case .iCloud: "Synced end to end encrypted"
        case .thisMac: "iCloud sync is off in Settings"
        case .loginKeychain: "This build isn't signed for iCloud Keychain"
        case .demo: "Sample data, not saved"
        }
    }
}
