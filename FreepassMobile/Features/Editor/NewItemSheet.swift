//
//  NewItemSheet.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

struct NewItemSheet: View {
    let nav: MobileNavigation
    @Environment(\.dismiss) private var dismiss
    @State private var path: [VaultItem.Kind] = []

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 100), spacing: 12)], spacing: 12) {
                    ForEach(VaultItem.Kind.allCases) { kind in
                        NavigationLink(value: kind) { tile(kind) }
                            .buttonStyle(.plain)
                    }
                }
                .padding(16)
                GlassEffectContainer(spacing: 10) {
                    HStack(spacing: 10) {
                        Button("New Folder") { openGroup(.newFolder) }
                        Button("New Tag") { openGroup(.newTag) }
                    }
                }
                .buttonStyle(.glass)
                .buttonBorderShape(.capsule)
                .padding(.bottom, 24)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("What are you adding?")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .cancel) { dismiss() }
                }
            }
            .navigationDestination(for: VaultItem.Kind.self) { kind in
                ItemForm(item: nav.vm.newItem(kind: kind), isNew: true) { saved in
                    nav.sheet = nil
                    nav.open(saved.id)
                }
            }
        }
    }

    private func tile(_ kind: VaultItem.Kind) -> some View {
        VStack(spacing: 10) {
            FluentEmoji(kind.emoji, size: 48)
            Text(kind.title)
                .font(.footnote.weight(.semibold))
                .multilineTextAlignment(.center)
                .lineLimit(2, reservesSpace: true)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .padding(.horizontal, 6)
        .background(kind.color.opacity(0.14), in: .rect(cornerRadius: 22, style: .continuous))
        .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 22, style: .continuous))
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }

    private func openGroup(_ request: GroupRequest) {
        nav.sheet = nil
        nav.vm.groupEditor = request
    }
}
