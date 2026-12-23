//
//  EmptyVaultView.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

struct EmptyVaultView: View {
    let nav: MobileNavigation

    var body: some View {
        EmptyState(
            emoji: "locked_with_key",
            title: "Your vault is empty",
            message: "Add your first login, card or note, or bring everything over from another app."
        ) {
            VStack(spacing: 10) {
                Button("Add an Item") { nav.sheet = .newItem }
                    .buttonStyle(.glassProminent)
                Button("Import from Another App") { nav.vm.startImport() }
                    .buttonStyle(.glass)
            }
        }
    }
}
