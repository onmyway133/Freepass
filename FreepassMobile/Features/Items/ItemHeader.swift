//
//  ItemHeader.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

struct ItemHeader: View {
    let item: VaultItem
    @Environment(VaultStore.self) private var store
    @Environment(ClipboardService.self) private var clipboard

    var body: some View {
        VStack(spacing: 14) {
            ItemTile(item: item, size: 88)
            VStack(spacing: 2) {
                Text(item.title.isEmpty ? "Untitled" : item.title)
                    .font(.title.bold())
                    .multilineTextAlignment(.center)
                Text(item.kind.title)
                    .foregroundStyle(.secondary)
            }
            FlowLayout(spacing: 8, lineSpacing: 8, centersRows: true) {
                if let vault = store.vault(id: item.vaultID) {
                    chip(vault.name, vault.icon.emoji, vault.tint.color)
                }
                if let folder = store.folder(id: item.folderID) {
                    chip(folder.name, "file_folder", folder.color)
                }
                ForEach(item.tags, id: \.self) { tag in
                    chip(tag, "label", store.color(forTag: tag))
                }
            }
            actions
        }
        .frame(maxWidth: .infinity)
        .padding(.bottom, 8)
    }

    @ViewBuilder
    private var actions: some View {
        HStack(spacing: 10) {
            if let secret = item.primarySecret {
                let label = item.label(for: secret.key)
                Button("Copy \(label)") {
                    clipboard.copy(secret.value, label: label, kind: .secret)
                }
                .buttonStyle(.glassProminent)
            }
            if let url = item.websiteURL {
                Link("Open", destination: url)
                    .buttonStyle(.glass)
            }
        }
        .buttonBorderShape(.capsule)
        .controlSize(.large)
    }

    private func chip(_ text: String, _ emoji: String, _ color: Color) -> some View {
        HStack(spacing: 5) {
            FluentEmoji(emoji, size: 16)
            Text(text)
                .font(.subheadline.weight(.medium))
                .lineLimit(1)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(color.opacity(0.16), in: .capsule)
        .fixedSize()
        .accessibilityElement(children: .combine)
    }
}
