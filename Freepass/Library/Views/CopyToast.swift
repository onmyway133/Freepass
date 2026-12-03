//
//  CopyToast.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SFSafeSymbols
import SwiftUI

struct CopyToast: View {
    @Environment(ClipboardService.self) private var clipboard
    @State private var isVisible = false
    @State private var hideTask: Task<Void, Never>?

    var body: some View {
        ZStack {
            if isVisible, let label = clipboard.lastCopiedLabel {
                toast(label: label)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.spring(duration: 0.3), value: isVisible)
        .padding(.bottom, 18)
        .onChange(of: clipboard.lastCopiedAt) {
            isVisible = true
            hideTask?.cancel()
            hideTask = Task {
                try? await Task.sleep(for: .seconds(1.5))
                guard !Task.isCancelled else { return }
                isVisible = false
            }
        }
    }

    private func toast(label: String) -> some View {
        Label("\(label) copied", systemSymbol: .checkmarkCircleFill)
            .symbolRenderingMode(.multicolor)
            .font(.callout.weight(.medium))
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .glassEffect(.regular, in: .capsule)
            .accessibilityElement(children: .combine)
    }
}
