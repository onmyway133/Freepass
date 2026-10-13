//
//  TagEditor.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SFSafeSymbols
import SwiftUI

struct TagEditor: View {
    @Binding var tags: [String]
    let suggestions: [String]
    @State private var input = ""

    var body: some View {
        LabeledContent("Tags") {
            VStack(alignment: .trailing, spacing: 6) {
                if !tags.isEmpty {
                    chips
                }
                TextField("Tags", text: $input, prompt: Text("Add tag"))
                    .labelsHidden()
                    .onSubmit(commit)
                    .onChange(of: input) { _, newValue in
                        if newValue.contains(",") { commit() }
                    }
                    .textInputSuggestions {
                        ForEach(filteredSuggestions, id: \.self) { tag in
                            Text(tag).textInputCompletion(tag)
                        }
                    }
            }
        }
    }

    private var chips: some View {
        HStack(spacing: 4) {
            ForEach(tags, id: \.self) { tag in
                Button {
                    tags.removeAll { $0 == tag }
                } label: {
                    HStack(spacing: 3) {
                        Text("#\(tag)")
                        Image(systemSymbol: .xmark).font(.caption2)
                    }
                    .font(.caption)
                }
                .buttonStyle(.borderless)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(.quaternary, in: .capsule)
                .accessibilityLabel("Remove tag \(tag)")
            }
        }
    }

    private var filteredSuggestions: [String] {
        let query = input.trimmingCharacters(in: .whitespaces)
        return suggestions
            .filter { tag in !tags.contains { $0.caseInsensitiveCompare(tag) == .orderedSame } }
            .filter { query.isEmpty || $0.localizedStandardContains(query) }
            .prefix(8)
            .map { $0 }
    }

    private func commit() {
        let new = input.split(separator: ",").map { String($0) }
        tags = VaultStore.normalizedTags(tags + new)
        input = ""
    }
}
