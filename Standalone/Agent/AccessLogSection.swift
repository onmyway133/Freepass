//
//  AccessLogSection.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SFSafeSymbols
import SwiftUI

struct AccessLogSection: View {
    @Environment(AgentServer.self) private var server

    var body: some View {
        Section {
            if server.log.isEmpty {
                Text("No requests yet.")
                    .foregroundStyle(.secondary)
            } else {
                ForEach(server.log.prefix(50)) { entry in
                    AccessLogRow(entry: entry)
                }
            }
        } header: {
            HStack {
                Text("Access Log")
                Spacer()
                if !server.log.isEmpty {
                    Button("Clear") { server.clearLog() }
                        .buttonStyle(.glass)
                        .buttonBorderShape(.capsule)
                        .controlSize(.small)
                }
            }
        }
    }
}

struct AccessLogRow: View {
    let entry: AgentServer.LogEntry

    var body: some View {
        HStack(spacing: 10) {
            Image(systemSymbol: entry.granted ? .checkmarkShieldFill : .xmarkShieldFill)
                .foregroundStyle(entry.granted ? .green : .red)
                .accessibilityLabel(entry.granted ? "Granted" : "Denied")
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .lineLimit(1)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .help(entry.command ?? "")
            }
            Spacer()
            Text(entry.date, format: .relative(presentation: .named))
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
    }

    private var title: String {
        entry.items.isEmpty ? "\(entry.client) · \(entry.operation)" : entry.items.joined(separator: ", ")
    }

    private var subtitle: String {
        [entry.items.isEmpty ? nil : entry.client, entry.command, entry.reason].compactMap { $0 }.joined(separator: " · ")
    }
}

struct CommandRow: View {
    let title: String
    let command: String
    @Environment(ClipboardService.self) private var clipboard

    var body: some View {
        LabeledContent(title) {
            HStack {
                Text(command)
                    .font(.callout.monospaced())
                    .textSelection(.enabled)
                    .lineLimit(2)
                    .truncationMode(.middle)
                Button {
                    clipboard.copy(command, label: "Command", kind: .plain)
                } label: {
                    Image(systemSymbol: .documentOnDocument)
                }
                .buttonStyle(.glass)
                .buttonBorderShape(.circle)
                .controlSize(.small)
                .accessibilityLabel("Copy command")
            }
        }
    }
}
