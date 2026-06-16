import AppKit
import Observation
import ServiceManagement

@Observable
@MainActor
final class WallpaperViewModel {
    var previewImage: NSImage?
    var title: String = ""
    var copyright: String = ""
    var isLoading: Bool = false
    var errorMessage: String?
    var isLaunchAtLoginEnabled: Bool = false

    private let bingService = BingService()
    private let wallpaperService: WallpaperService
    private let scheduler: RefreshScheduler

    init() {
        let ws = WallpaperService()
        wallpaperService = ws
        scheduler = RefreshScheduler(wallpaperService: ws)

        let cached = WallpaperService.todayCacheURL()
        if FileManager.default.fileExists(atPath: cached.path) {
            previewImage = NSImage(contentsOf: cached)
        }

        checkLaunchAtLoginStatus()
        scheduler.onRefreshNeeded = { [weak self] in await self?.refresh() }
        scheduler.onSpaceChanged = { [weak self] in await self?.reapplyCached() }
        scheduler.start()
    }

    func refresh() async {
        guard !isLoading else { return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        do {
            let image = try await bingService.fetchLatestImage()
            let data = try await bingService.downloadImageData(for: image)
            let fileURL = try await wallpaperService.save(data: data)
            try await wallpaperService.apply(imageURL: fileURL)
            previewImage = NSImage(data: data)
            title = image.title ?? ""
            copyright = image.copyright ?? ""
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func checkLaunchAtLoginStatus() {
        isLaunchAtLoginEnabled = SMAppService.mainApp.status == .enabled
    }

    func toggleLaunchAtLogin() {
        do {
            if isLaunchAtLoginEnabled {
                try SMAppService.mainApp.unregister()
            } else {
                try SMAppService.mainApp.register()
            }
        } catch {
            SMAppService.openSystemSettingsLoginItems()
        }
        checkLaunchAtLoginStatus()
    }

    private func reapplyCached() async {
        guard let url = await wallpaperService.cachedImageURL() else { return }
        try? await wallpaperService.apply(imageURL: url)
    }
}
