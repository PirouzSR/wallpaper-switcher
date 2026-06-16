import SwiftUI

struct PopoverView: View {
    @Environment(WallpaperViewModel.self) private var vm

    var body: some View {
        VStack(spacing: 0) {
            WallpaperPreviewCard(
                image: vm.previewImage,
                title: vm.title,
                copyright: vm.copyright,
                isLoading: vm.isLoading,
                errorMessage: vm.errorMessage
            )

            Divider()

            VStack(spacing: 2) {
                Toggle(
                    "Launch at Login",
                    isOn: Binding(
                        get: { vm.isLaunchAtLoginEnabled },
                        set: { _ in vm.toggleLaunchAtLogin() }
                    )
                )
                .toggleStyle(.switch)
                .padding(.horizontal, 12)
                .padding(.top, 10)

                Button {
                    Task { await vm.refresh() }
                } label: {
                    Label(vm.isLoading ? "Refreshing…" : "Refresh Now", systemImage: "arrow.clockwise")
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(.borderless)
                .disabled(vm.isLoading)
                .padding(.horizontal, 12)
                .padding(.bottom, 10)
            }

            Divider()

            Button("Quit Wallpaper Switcher") {
                NSApp.terminate(nil)
            }
            .buttonStyle(.borderless)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
        }
        .frame(width: 320)
        .onAppear { vm.checkLaunchAtLoginStatus() }
    }
}
