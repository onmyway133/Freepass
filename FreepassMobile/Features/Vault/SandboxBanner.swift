//
//  SandboxBanner.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

struct SandboxBanner: View {
    @Environment(VaultStore.self) private var store
    @Environment(LockService.self) private var lock

    var body: some View {
        if store.isDemo, !Self.isHidden {
            HStack(spacing: 12) {
                FluentEmoji("performing_arts", size: 34)
                VStack(alignment: .leading, spacing: 1) {
                    Text("Sandbox mode")
                        .font(.subheadline.weight(.semibold))
                    Text("Sample data, not saved")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 8)
                Button("Leave") {
                    Task { await lock.leaveSandbox() }
                }
                .buttonStyle(.glass)
                .buttonBorderShape(.capsule)
            }
            .padding(12)
            .background(.orange.opacity(0.16), in: .rect(cornerRadius: 20, style: .continuous))
        }
    }

    private static var isHidden: Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: "FreepassHidesSandbox")
        #else
        false
        #endif
    }
}
