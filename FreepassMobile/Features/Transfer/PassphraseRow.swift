//
//  PassphraseRow.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

struct PassphraseRow: View {
    @Binding var passphrase: String
    @Environment(ClipboardService.self) private var clipboard

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            TextField("Passphrase", text: $passphrase, axis: .vertical)
                .font(.body.monospaced())
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            GlassEffectContainer(spacing: 8) {
                HStack(spacing: 8) {
                    Button("Copy", systemImage: "document.on.document") {
                        clipboard.copy(passphrase, label: "Passphrase", kind: .secret)
                    }
                    Button("New One", systemImage: "arrow.clockwise") { passphrase = PassphraseSeal.suggestedPassphrase() }
                }
            }
            .buttonStyle(.glass)
            .buttonBorderShape(.capsule)
        }
    }
}
