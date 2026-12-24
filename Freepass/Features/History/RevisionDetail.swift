//
//  RevisionDetail.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

struct RevisionDetail: View {
    let revision: ItemRevision
    let current: VaultItem

    var body: some View {
        let differences = revision.item.differences(from: current)
        Form {
            Section {
                ForEach(differences) { difference in
                    if difference.value.isEmpty {
                        LabeledContent(difference.label) {
                            Text("Empty").foregroundStyle(.secondary)
                        }
                    } else {
                        FieldRow(label: difference.label, value: difference.value, style: difference.style)
                    }
                }
            } header: {
                Text("What It Was")
            } footer: {
                Text(differences.isEmpty
                     ? "This version is the same as the current one."
                     : "Only what differs from now is shown. Restoring keeps the current version in the history, and leaves the folder, vault, tags, and favorite alone.")
            }
        }
        .formStyle(.grouped)
        .scrollContentBackground(.hidden)
    }
}
