//
//  TabRootView.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

struct TabRootView: View {
    @Bindable var nav: MobileNavigation

    var body: some View {
        @Bindable var vm = nav.vm
        TabView(selection: $nav.section) {
            Tab("Vault", image: "Tab/locked_with_key", value: MobileNavigation.Section.vault) {
                stack(.vault) { HomeView(nav: nav) }
            }
            Tab("Codes", image: "Tab/stopwatch", value: MobileNavigation.Section.codes) {
                stack(.codes) { CodesView(nav: nav) }
            }
            Tab("Generator", image: "Tab/game_die", value: MobileNavigation.Section.generator) {
                stack(.generator) { GeneratorScreen() }
            }
            Tab("Settings", image: "Tab/gear", value: MobileNavigation.Section.settings) {
                stack(.settings) { MobileSettingsView(vm: nav.vm) }
            }
            Tab(value: MobileNavigation.Section.search, role: .search) {
                stack(.search) { SearchScreen(nav: nav) }
            }
        }
        .tabBarMinimizeBehavior(.onScrollDown)
    }

    private func stack(_ section: MobileNavigation.Section, @ViewBuilder root: () -> some View) -> some View {
        NavigationStack(path: Binding(
            get: { nav.paths[section] ?? [] },
            set: { nav.paths[section] = $0 }
        )) {
            root()
                .navigationDestination(for: MobileNavigation.Route.self) { route in
                    switch route {
                    case .list(let selection): ItemsScreen(nav: nav, selection: selection)
                    case .item(let id): ItemScreen(nav: nav, id: id)
                    }
                }
        }
    }
}
