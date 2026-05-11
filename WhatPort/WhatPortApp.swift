import SwiftUI

@main
struct WhatPortApp: App {
    @StateObject private var viewModel = PortViewModel()

    var body: some Scene {
        MenuBarExtra {
            PortListView()
                .environmentObject(viewModel)
        } label: {
            Image(systemName: "network")
        }
        .menuBarExtraStyle(.window)
    }
}
