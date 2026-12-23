//
//  TagsEditor.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

struct TagsEditor: View {
    @Binding var tags: [String]
    @Environment(VaultStore.self) private var store
    @State private var newTag = ""

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                HStack {
                    TextField("New tag", text: $newTag)
                        .textInputAutocapitalization(.never)
                        .onSubmit(add)
                    Button("Add", action: add)
                        .buttonStyle(.glassProminent)
                        .buttonBorderShape(.capsule)
                        .disabled(trimmed.isEmpty)
                }
                .padding(12)
                .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 20, style: .continuous))
                VStack(spacing: 4) {
                    ForEach(choices, id: \.self) { tag in
                        OptionRow(title: tag, color: store.color(forTag: tag), isSelected: isOn(tag)) { toggle(tag) }
                    }
                }
            }
            .padding(16)
        }
        .background(Color(.systemGroupedBackground))
        .overlay {
            if choices.isEmpty {
                EmptyState(emoji: "label", title: "No tags yet", message: "Type a name above to make your first one.")
            }
        }
        .navigationTitle("Tags")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var trimmed: String { newTag.trimmingCharacters(in: .whitespacesAndNewlines) }

    private var choices: [String] { VaultStore.normalizedTags(store.allTagNames + tags) }

    private func isOn(_ tag: String) -> Bool {
        tags.contains { $0.caseInsensitiveCompare(tag) == .orderedSame }
    }

    private func toggle(_ tag: String) {
        if isOn(tag) {
            tags.removeAll { $0.caseInsensitiveCompare(tag) == .orderedSame }
        } else {
            tags.append(tag)
        }
    }

    private func add() {
        guard !trimmed.isEmpty else { return }
        if !isOn(trimmed) { tags.append(trimmed) }
        newTag = ""
    }
}
