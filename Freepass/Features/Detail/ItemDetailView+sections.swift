//
//  ItemDetailView+sections.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SFSafeSymbols
import SwiftUI

extension ItemDetailView {
    struct HeaderSection: View {
        let item: VaultItem
        let folderName: String?

        var body: some View {
            Section {
                HStack(spacing: 14) {
                    IconBadge(symbol: item.kind.symbol, color: item.kind.color, size: 48)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(item.title.isEmpty ? "Untitled" : item.title)
                            .font(.title2.bold())
                            .textSelection(.enabled)
                        HStack(spacing: 6) {
                            Text(item.kind.title)
                            if let folderName {
                                Text("·")
                                Label(folderName, systemSymbol: .folder)
                            }
                        }
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        if !item.tags.isEmpty {
                            TagChips(tags: item.tags)
                        }
                    }
                    Spacer()
                    ExpiryBadge(status: item.expiryStatus())
                }
                .padding(.vertical, 4)
            }
        }
    }

    struct DetailsSection: View {
        let item: VaultItem

        var body: some View {
            Section {
                if let expiresAt = item.expiresAt {
                    LabeledContent("Expires") {
                        Text(expiresAt, format: .dateTime.day().month().year())
                            .foregroundStyle(item.expiryStatus() == .expired ? .red : .primary)
                    }
                }
                LabeledContent("Agent Access") {
                    Text(item.allowsAgentAccess ? "Allowed, with Touch ID" : "Off")
                }
                LabeledContent("Modified") {
                    Text(item.updatedAt, format: .relative(presentation: .named))
                }
                LabeledContent("Created") {
                    Text(item.createdAt, format: .dateTime.day().month().year())
                }
            }
            .foregroundStyle(.secondary)
        }
    }
}

struct TagChips: View {
    let tags: [String]

    var body: some View {
        HStack(spacing: 4) {
            ForEach(tags, id: \.self) { tag in
                Text("#\(tag)")
                    .font(.caption)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(.tint.opacity(0.15), in: .capsule)
            }
        }
    }
}
