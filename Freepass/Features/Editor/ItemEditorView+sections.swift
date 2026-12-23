//
//  ItemEditorView+sections.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SFSafeSymbols
import SwiftUI

extension ItemEditorView {
    struct SecuritySection: View {
        @Binding var draft: VaultItem

        var body: some View {
            Section {
                Toggle("Expires", isOn: hasExpiry)
                if let expiresAt = draft.expiresAt {
                    DatePicker(
                        "Expiry Date",
                        selection: Binding(get: { expiresAt }, set: { draft.expiresAt = $0 }),
                        displayedComponents: [.date]
                    )
                }
                if Edition.supportsAgents {
                    Toggle(isOn: $draft.allowsAgentAccess) {
                        Text("Allow agent access")
                        Text("Command line and MCP clients can request this item. Each request still needs your Touch ID.")
                    }
                }
            } header: {
                Text("Security")
            } footer: {
                if Edition.supportsAgents, draft.allowsAgentAccess {
                    VStack(alignment: .leading, spacing: 4) {
                        if draft.expiresAt == nil {
                            Text("Tip: set an expiry date on credentials you share with agents.")
                        }
                        Text("Agents use it with `freepass run \(agentName) -- <command>`.")
                    }
                }
            }
        }

        private var agentName: String {
            let env = draft[.envVariable]
            if !env.isEmpty { return env }
            return draft.title.contains(" ") ? "\"\(draft.title)\"" : (draft.title.isEmpty ? "<title>" : draft.title)
        }

        private var hasExpiry: Binding<Bool> {
            Binding(
                get: { draft.expiresAt != nil },
                set: { isOn in
                    draft.expiresAt = isOn
                        ? Calendar.current.date(byAdding: .day, value: 90, to: .now)
                        : nil
                }
            )
        }
    }

    struct CustomFieldsSection: View {
        @Binding var fields: [VaultItem.CustomField]

        var body: some View {
            Section {
                ForEach($fields) { $field in
                    HStack {
                        TextField("Label", text: $field.label)
                            .frame(maxWidth: 140)
                        Group {
                            if field.isSecret {
                                SecureField("Value", text: $field.value)
                            } else {
                                TextField("Value", text: $field.value)
                            }
                        }
                        Toggle(isOn: $field.isSecret) {
                            Image(systemSymbol: .lock)
                        }
                        .toggleStyle(.button)
                        .formIconButton()
                        .help("Secret")
                        .accessibilityLabel("Secret")
                        Button {
                            fields.removeAll { $0.id == field.id }
                        } label: {
                            Image(systemSymbol: .minus)
                        }
                        .formIconButton()
                        .accessibilityLabel("Remove field")
                    }
                    .labelsHidden()
                }
                Button {
                    fields.append(.init(label: "", value: "", isSecret: false))
                } label: {
                    Label("Add Field", systemSymbol: .plus)
                }
                .formButton()
            } header: {
                Text("More Fields")
            }
        }
    }
}
