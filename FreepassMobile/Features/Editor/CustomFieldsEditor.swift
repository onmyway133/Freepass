//
//  CustomFieldsEditor.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

struct CustomFieldsEditor: View {
    @Binding var fields: [VaultItem.CustomField]

    var body: some View {
        Section("More Fields") {
            ForEach($fields) { $field in
                VStack(alignment: .leading, spacing: 6) {
                    TextField("Label", text: $field.label)
                        .font(.caption)
                    HStack {
                        if field.isSecret {
                            SecureField("Value", text: $field.value)
                        } else {
                            TextField("Value", text: $field.value)
                        }
                        Button(field.isSecret ? "Make Visible" : "Make Secret", systemImage: field.isSecret ? "lock.fill" : "lock.open") {
                            field.isSecret.toggle()
                        }
                        .labelStyle(.iconOnly)
                        .buttonStyle(.glass)
                        .buttonBorderShape(.circle)
                    }
                }
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            }
            .onDelete { fields.remove(atOffsets: $0) }
            Button("Add Field", systemImage: "plus") {
                fields.append(.init(label: "", value: "", isSecret: false))
            }
            .buttonStyle(.glass)
            .buttonBorderShape(.capsule)
        }
    }
}
