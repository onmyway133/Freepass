//
//  TagPicker.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SFSafeSymbols
import SwiftUI

struct TagPicker: View {
    @Binding var tags: [String]
    let suggestions: [String]
    @State private var isPresented = false

    var body: some View {
        Button {
            isPresented.toggle()
        } label: {
            Label("Add Tag", systemSymbol: .plus)
                .labelStyle(CompactLabelStyle())
        }
        .formButton()
        .help("Choose or create tags")
        .popover(isPresented: $isPresented, arrowEdge: .bottom) {
            TagPickerList(tags: $tags, suggestions: suggestions)
        }
    }
}

private struct TagPickerList: View {
    @Binding var tags: [String]
    @State private var query = ""
    @State private var choices: [String]
    @Environment(VaultStore.self) private var store
    @FocusState private var isSearching: Bool

    init(tags: Binding<[String]>, suggestions: [String]) {
        _tags = tags
        _choices = State(initialValue: VaultStore.normalizedTags(suggestions + tags.wrappedValue))
    }

    var body: some View {
        VStack(spacing: 6) {
            searchField
            ScrollView {
                LazyVStack(spacing: 2) {
                    if let newTag {
                        TagRow(title: "Create “\(newTag)”", symbol: .plus, color: .accentColor, isSelected: false) {
                            create(newTag)
                        }
                    }
                    ForEach(matches, id: \.self) { tag in
                        TagRow(title: tag, symbol: .circleFill, color: store.color(forTag: tag), isSelected: isOn(tag)) {
                            toggle(tag)
                        }
                    }
                }
            }
            .scrollIndicators(.never)
            .frame(height: listHeight)
            .overlay {
                if rowCount == 0 {
                    Text("Type a name to create your first tag.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
            }
        }
        .padding(10)
        .frame(width: 240)
        .animation(.snappy(duration: 0.2), value: rowCount)
        .onAppear { isSearching = true }
    }

    private var searchField: some View {
        HStack(spacing: 6) {
            Image(systemSymbol: .magnifyingglass)
                .foregroundStyle(.secondary)
            TextField("Find or create a tag", text: $query)
                .labelsHidden()
                .textFieldStyle(.plain)
                .focused($isSearching)
                .onSubmit(submit)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(.quaternary.opacity(0.6), in: .capsule)
    }

    private var rowCount: Int { matches.count + (newTag == nil ? 0 : 1) }

    private var listHeight: CGFloat {
        CGFloat(min(max(rowCount, 1), 7)) * (TagRow.height + 2)
    }

    private var trimmed: String { query.trimmingCharacters(in: .whitespacesAndNewlines) }

    private var matches: [String] {
        trimmed.isEmpty ? choices : choices.filter { $0.localizedStandardContains(trimmed) }
    }

    private var newTag: String? {
        guard !trimmed.isEmpty, !choices.contains(where: { Self.isSame($0, trimmed) }) else { return nil }
        return trimmed
    }

    private func isOn(_ tag: String) -> Bool {
        tags.contains { Self.isSame($0, tag) }
    }

    private func toggle(_ tag: String) {
        withAnimation(.snappy(duration: 0.25)) {
            if isOn(tag) {
                tags.removeAll { Self.isSame($0, tag) }
            } else {
                tags.append(tag)
            }
        }
    }

    private func create(_ tag: String) {
        choices.append(tag)
        toggle(tag)
        query = ""
    }

    private func submit() {
        if let newTag {
            create(newTag)
        } else if let tag = choices.first(where: { Self.isSame($0, trimmed) }) {
            toggle(tag)
            query = ""
        }
        isSearching = true
    }

    private static func isSame(_ a: String, _ b: String) -> Bool {
        a.caseInsensitiveCompare(b) == .orderedSame
    }
}

struct TagRow: View {
    let title: String
    let symbol: SFSymbol
    let color: Color
    let isSelected: Bool
    let action: () -> Void
    @State private var isHovered = false

    static let height: CGFloat = 32

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemSymbol: symbol)
                    .foregroundStyle(color)
                    .frame(width: 18)
                Text(title)
                    .lineLimit(1)
                Spacer(minLength: 0)
                Image(systemSymbol: .checkmark)
                    .font(.callout.bold())
                    .foregroundStyle(.tint)
                    .opacity(isSelected ? 1 : 0)
                    .scaleEffect(isSelected ? 1 : 0.5)
            }
            .padding(.horizontal, 8)
            .frame(height: Self.height)
            .background(background, in: .rect(cornerRadius: 8, style: .continuous))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var background: Color {
        if isSelected { return .accentColor.opacity(0.16) }
        return isHovered ? .primary.opacity(0.06) : .clear
    }
}
