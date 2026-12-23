//
//  SplitRootView.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

struct SplitRootView: View {
    @Bindable var nav: MobileNavigation

    var body: some View {
        if showsItem {
            NavigationSplitView {
                sidebar
            } content: {
                content
                    .navigationSplitViewColumnWidth(min: 320, ideal: 380, max: 440)
            } detail: {
                detail
            }
            .navigationSplitViewStyle(.balanced)
        } else {
            NavigationSplitView {
                sidebar
            } detail: {
                NavigationStack { tool }
            }
            .navigationSplitViewStyle(.balanced)
        }
    }

    private var showsItem: Bool {
        nav.section != .generator && nav.section != .settings
    }

    private var sidebar: some View {
        MobileSidebar(nav: nav)
            .navigationSplitViewColumnWidth(min: 280, ideal: 300, max: 340)
    }

    @ViewBuilder
    private var content: some View {
        if nav.section == .codes {
            CodesView(nav: nav)
        } else {
            ItemsScreen(nav: nav, selection: nav.vm.sidebar ?? .all)
        }
    }

    @ViewBuilder
    private var tool: some View {
        if nav.section == .generator {
            GeneratorScreen()
        } else {
            MobileSettingsView(vm: nav.vm)
        }
    }

    private var detail: some View {
        NavigationStack {
            if let id = nav.vm.selectedItemID {
                ItemScreen(nav: nav, id: id)
                    .id(id)
            } else {
                EmptyState(emoji: "sparkles", title: "Select an item", message: "Or add a new one with the plus button.")
                    .frame(maxHeight: .infinity)
                    .background(Color(.systemGroupedBackground))
            }
        }
    }
}
