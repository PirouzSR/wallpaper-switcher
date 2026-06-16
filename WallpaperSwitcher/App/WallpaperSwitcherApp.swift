import AppKit
import SwiftUI

@main
struct WallpaperSwitcherApp: App {
    @State private var viewModel = WallpaperViewModel()

    var body: some Scene {
        MenuBarExtra {
            PopoverView()
                .environment(viewModel)
                .onAppear {
                    NSApp.setActivationPolicy(.regular)
                    NSApp.activate(ignoringOtherApps: true)
                }
                .onDisappear {
                    NSApp.setActivationPolicy(.accessory)
                }
        } label: {
            Image(systemName: "photo.fill")
        }
        .menuBarExtraStyle(.window)
        .commands {
            CommandGroup(replacing: .newItem) { }
            CommandGroup(replacing: .saveItem) { }
            CommandGroup(replacing: .printItem) { }
            CommandGroup(replacing: .help) { }
        }
    }
}
