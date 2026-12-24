//
//  ItemDetail.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

struct ItemDetail: View {
    let item: VaultItem
    let nav: MobileNavigation
    @Environment(VaultStore.self) private var store

    var body: some View {
        Form {
            Section {
                ItemHeader(item: item)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
            }
            if item.expiresAt != nil {
                Section { ExpiryRow(item: item) }
            }
            fields
            PasskeyRows(item: item)
            notes
            customFields
            Section {
            } footer: {
                Text("Modified \(item.updatedAt.formatted(.relative(presentation: .named))). Created \(item.createdAt.formatted(date: .abbreviated, time: .omitted)).")
                    .frame(maxWidth: .infinity)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: 720)
        .frame(maxWidth: .infinity)
        .background(Color(.systemGroupedBackground))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { toolbar }
    }

    @ViewBuilder
    private var fields: some View {
        let sections = item.kind.fieldSections
            .map { (title: $0.title, specs: $0.specs.filter { !item[$0.key].isEmpty }) }
            .filter { !$0.specs.isEmpty }
        ForEach(sections, id: \.title) { section in
            Section(sections.count > 1 ? section.title ?? "" : "") {
                ForEach(section.specs) { spec in
                    if spec.style == .oneTimeCode, let otp = item.oneTimePassword {
                        CodeRow(label: spec.label, otp: otp)
                    } else {
                        MobileFieldRow(label: spec.label, value: item[spec.key], style: spec.style)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var notes: some View {
        if !item.notes.isEmpty {
            Section(item.kind == .note ? "" : "Secure Note") {
                if item.kind == .note {
                    Text(item.notes)
                        .textSelection(.enabled)
                } else {
                    MobileFieldRow(label: "Note", value: item.notes, style: .secretMultiline)
                }
            }
        }
    }

    @ViewBuilder
    private var customFields: some View {
        if !item.customFields.isEmpty {
            Section("More Fields") {
                ForEach(item.customFields) { field in
                    MobileFieldRow(label: field.label, value: field.value, style: field.isSecret ? .password : .text)
                }
            }
        }
    }

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        ToolbarItemGroup(placement: .topBarTrailing) {
            Button("Favorite", systemImage: item.isFavorite ? "star.fill" : "star") {
                Task { await store.toggleFavorite(item) }
            }
            .tint(item.isFavorite ? .yellow : nil)
            .accessibilityAddTraits(item.isFavorite ? .isSelected : [])
            Menu("More", systemImage: "ellipsis") {
                MobileItemMenu(item: item, nav: nav)
            }
        }
        ToolbarSpacer(.fixed, placement: .topBarTrailing)
        ToolbarItem(placement: .topBarTrailing) {
            Button("Edit") { nav.vm.startEdit(item) }
        }
    }
}
