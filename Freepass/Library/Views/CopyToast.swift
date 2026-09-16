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
    @State private var visibleUntil: Date?

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            if let label = clipboard.lastCopiedLabel, let until = visibleUntil, until > context.date {
                toast(label: label, now: context.date)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.spring(duration: 0.3), value: visibleUntil)
        .padding(.bottom, 18)
        .onChange(of: clipboard.lastCopiedAt) {
            visibleUntil = clipboard.clearsAt ?? Date.now.addingTimeInterval(2)
        }
    }

    private func toast(label: String, now: Date) -> some View {
        HStack(spacing: 8) {
            Image(systemSymbol: .checkmarkCircleFill)
                .foregroundStyle(.green)
            if let clearsAt = clipboard.clearsAt, clearsAt > now {
                Text("\(label) copied · clears in \(Int(clearsAt.timeIntervalSince(now).rounded()))s")
                    .monospacedDigit()
            } else {
                Text("\(label) copied")
            }
        }
        .font(.callout.weight(.medium))
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .glassEffect(.regular, in: .capsule)
        .accessibilityElement(children: .combine)
    }
}
