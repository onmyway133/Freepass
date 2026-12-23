//
//  TransferHero.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

struct TransferHero: View {
    let emoji: String
    let title: String
    let detail: String

    var body: some View {
        Section {
            VStack(spacing: 10) {
                FluentEmoji(emoji, size: 88)
                Text(title)
                    .font(.title2.bold())
                Text(detail)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .listRowBackground(Color.clear)
        }
    }
}
