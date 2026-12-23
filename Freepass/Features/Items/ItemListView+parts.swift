//
//  ItemListView+parts.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SFSafeSymbols
import SwiftUI

extension ItemListView {
    struct SummaryHeader: View {
        @Bindable var vm: MainViewModel
        let count: Int
        @Environment(VaultStore.self) private var store

        var body: some View {
            if expiredCount > 0, vm.sidebar != .expiry(.expired) {
                expiredBanner
                    .padding(.top, 8)
                    .padding(.bottom, 2)
            }
        }

        private var expiredCount: Int {
            store.items(in: vm.vaultID).filter { $0.expiryStatus() == .expired }.count
        }

        private var expiredBanner: some View {
            Button {
                vm.sidebar = .expiry(.expired)
            } label: {
                HStack(spacing: 10) {
                    Image(systemSymbol: .exclamationmarkTriangleFill)
                        .foregroundStyle(.red)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(expiredCount == 1 ? "1 item has expired" : "\(expiredCount) items have expired")
                            .font(.callout.weight(.semibold))
                        Text(Edition.supportsAgents ? "Renew or update them. Agents can't use expired credentials." : "Renew or update them.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Image(systemSymbol: .chevronRight)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.tertiary)
                }
                .padding(10)
                .background(.red.opacity(0.1), in: .rect(cornerRadius: 10, style: .continuous))
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
        }
    }

    struct SectionHeader: View {
        let title: String
        let count: Int

        var body: some View {
            HStack {
                Text(title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)
                Spacer()
                Text(count, format: .number)
                    .font(.caption)
                    .foregroundStyle(.tertiary)
                    .monospacedDigit()
            }
            .padding(.horizontal, 8)
            .padding(.top, 10)
            .padding(.bottom, 4)
            .frame(maxWidth: .infinity)
            .background(.bar.opacity(0.0001))
            .accessibilityAddTraits(.isHeader)
        }
    }

    struct EmptyListView: View {
        @Bindable var vm: MainViewModel

        var body: some View {
            VStack(spacing: 16) {
                Image(systemSymbol: .lockRectangleStack)
                    .font(.system(size: 40, weight: .light))
                    .foregroundStyle(.tint)
                VStack(spacing: 4) {
                    Text("Nothing here yet")
                        .font(.title3.bold())
                    Text("Add a login, card, note, or API key.")
                        .foregroundStyle(.secondary)
                }
                GlassEffectContainer(spacing: 8) {
                    FlowLayout(spacing: 8, lineSpacing: 8, centersRows: true) {
                        ForEach([VaultItem.Kind.login, .apiCredential, .card]) { kind in
                            Button {
                                vm.startNew(kind: kind)
                            } label: {
                                Label(kind.title, systemSymbol: kind.symbol)
                                    .lineLimit(1)
                            }
                            .fixedSize()
                        }
                        Button {
                            vm.startImport()
                        } label: {
                            Label("Import", systemSymbol: .squareAndArrowDown)
                                .lineLimit(1)
                        }
                        .fixedSize()
                    }
                    .buttonStyle(.glass)
                    .buttonBorderShape(.capsule)
                }
            }
            .padding(24)
        }
    }
}

struct ItemDragPayload: Codable, Transferable {
    let id: UUID

    static var transferRepresentation: some TransferRepresentation {
        CodableRepresentation(contentType: .data)
    }
}
