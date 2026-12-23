//
//  CodesView.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

struct CodesView: View {
    let nav: MobileNavigation
    @Environment(VaultStore.self) private var store

    var body: some View {
        let items = store.items
            .filter { $0.oneTimePassword != nil }
            .sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
        ScrollView {
            LazyVStack(spacing: 10) {
                ForEach(items) { item in
                    if let otp = item.oneTimePassword {
                        CodeCard(item: item, otp: otp)
                            .contextMenu {
                                Button("Show Item", systemImage: "info.circle") { nav.open(item.id) }
                            }
                    }
                }
            }
            .padding(16)
        }
        .background(Color(.systemGroupedBackground))
        .overlay {
            if items.isEmpty {
                EmptyState(
                    emoji: "stopwatch", title: "No codes yet",
                    message: "Edit a login and scan its two-factor QR code. The live code shows up here."
                )
            }
        }
        .navigationTitle("Codes")
    }
}

private struct CodeCard: View {
    let item: VaultItem
    let otp: OneTimePassword
    @Environment(ClipboardService.self) private var clipboard

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let code = otp.code(at: context.date)
            let remaining = otp.secondsRemaining(at: context.date)
            Button {
                clipboard.copy(code, label: "Code", kind: .secret)
            } label: {
                HStack(spacing: 14) {
                    ItemTile(item: item)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.title)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                        Text(OneTimePassword.formatted(code))
                            .font(.title.weight(.semibold))
                            .monospacedDigit()
                            .foregroundStyle(remaining <= 5 ? .red : .primary)
                            .contentTransition(.numericText())
                            .animation(.snappy, value: code)
                    }
                    Spacer(minLength: 8)
                    CountdownRing(remaining: remaining, period: otp.period, size: 34)
                }
                .padding(14)
                .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 22, style: .continuous))
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(item.title), \(code.map(String.init).joined(separator: " ")), \(remaining) seconds left")
            .accessibilityHint("Copies the code")
            .accessibilityAddTraits(.isButton)
        }
    }
}
