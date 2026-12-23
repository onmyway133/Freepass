//
//  SettingsView.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SFSafeSymbols
import SwiftUI

struct SettingsView: View {
    @State private var pane: Pane?

    init(initialPane: Pane = .security) {
        _pane = State(initialValue: initialPane)
    }

    enum Pane: String, CaseIterable, Identifiable {
        case security, reminders, clipboard
        #if STANDALONE
        case agents
        #endif
        case about

        var id: Self { self }

        var title: String {
            switch self {
            case .security: "Security"
            case .reminders: "Reminders"
            case .clipboard: "Clipboard"
            #if STANDALONE
            case .agents: "Agents"
            #endif
            case .about: "About"
            }
        }

        var symbol: SFSymbol {
            switch self {
            case .security: .lockShieldFill
            case .reminders: .bellBadgeFill
            case .clipboard: .documentOnClipboardFill
            #if STANDALONE
            case .agents: .cpu
            #endif
            case .about: .infoCircleFill
            }
        }

        var color: Color {
            switch self {
            case .security: .blue
            case .reminders: .red
            case .clipboard: .orange
            #if STANDALONE
            case .agents: .cyan
            #endif
            case .about: .gray
            }
        }
    }

    var body: some View {
        NavigationSplitView {
            List(Pane.allCases, selection: $pane) { pane in
                Label {
                    Text(pane.title)
                } icon: {
                    IconBadge(symbol: pane.symbol, color: pane.color)
                }
                .tag(pane)
            }
            .navigationSplitViewColumnWidth(170)
            .toolbar(removing: .sidebarToggle)
        } detail: {
            Group {
                switch pane ?? .security {
                case .security: SecurityPane()
                case .reminders: RemindersPane()
                case .clipboard: ClipboardPane()
                #if STANDALONE
                case .agents: AgentsPane()
                #endif
                case .about: AboutPane()
                }
            }
            .formStyle(.grouped)
            .navigationTitle(pane?.title ?? "Settings")
        }
        .frame(width: 680, height: 480)
    }
}
