//
//  EmptyState.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

struct EmptyState<Actions: View>: View {
    let emoji: String
    let title: String
    let message: String
    @ViewBuilder var actions: Actions

    var body: some View {
        VStack(spacing: 16) {
            FluentEmoji(emoji, size: 96)
            VStack(spacing: 6) {
                Text(title)
                    .font(.title2.bold())
                Text(message)
                    .foregroundStyle(.secondary)
            }
            .multilineTextAlignment(.center)
            actions
                .buttonBorderShape(.capsule)
                .controlSize(.large)
                .padding(.top, 4)
        }
        .padding(32)
        .frame(maxWidth: .infinity)
    }
}

extension EmptyState where Actions == EmptyView {
    init(emoji: String, title: String, message: String) {
        self.init(emoji: emoji, title: title, message: message) { EmptyView() }
    }
}
