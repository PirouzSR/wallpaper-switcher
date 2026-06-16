import SwiftUI

@main
struct WallpaperSwitcherApp: App {
    @State private var viewModel = WallpaperViewModel()

    var body: some Scene {
        MenuBarExtra {
            PopoverView()
                .environment(viewModel)
        } label: {
            Image(systemName: "photo.fill")
        }
        .menuBarExtraStyle(.window)
    }
}
