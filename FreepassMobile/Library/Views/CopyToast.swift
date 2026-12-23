//
//  CopyToast.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

struct CopyToast: View {
    @Environment(ClipboardService.self) private var clipboard
    @State private var isVisible = false

    var body: some View {
        ZStack {
            if isVisible, let label = clipboard.lastCopiedLabel {
                HStack(spacing: 8) {
                    FluentEmoji("clipboard", size: 22)
                    Text("\(label) copied")
                        .font(.callout.weight(.medium))
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .glassEffect(.regular, in: .capsule)
                .accessibilityElement(children: .combine)
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .animation(.spring(duration: 0.3), value: isVisible)
        .allowsHitTesting(false)
        .sensoryFeedback(.success, trigger: clipboard.lastCopiedAt)
        .task(id: clipboard.lastCopiedAt) {
            guard clipboard.lastCopiedAt != nil else { return }
            isVisible = true
            try? await Task.sleep(for: .seconds(1.5))
            if !Task.isCancelled { isVisible = false }
        }
    }
}
