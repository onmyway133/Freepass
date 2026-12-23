//
//  TransferSheet.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

struct TransferSheet<Content: View, Action: View>: View {
    var isBusy = false
    var isFinished = false
    @ViewBuilder var content: Content
    @ViewBuilder var action: Action
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form { content }
                .safeAreaInset(edge: .bottom) { action }
                .toolbar {
                    if !isFinished {
                        ToolbarItem(placement: .cancellationAction) {
                            Button(role: .cancel) { dismiss() }
                                .disabled(isBusy)
                        }
                    }
                }
        }
        .overlay(alignment: .top) { CopyToast() }
        .interactiveDismissDisabled(isBusy)
    }
}

struct ErrorSection: View {
    let message: String?

    var body: some View {
        if let message {
            Section { InfoRow(emoji: "warning", color: .red, title: message) }
        }
    }
}
