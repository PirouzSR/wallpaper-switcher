import AppKit
import ImageIO
import ServiceManagement

@MainActor
protocol WallpaperViewModelDelegate: AnyObject {
    func viewModelDidUpdate(_ viewModel: WallpaperViewModel)
}

@MainActor
final class WallpaperViewModel {
    var previewImage: NSImage?
    var title: String = ""
    var copyright: String = ""
    var isLoading: Bool = false
    var errorMessage: String?
    var isLaunchAtLoginEnabled: Bool = false
    weak var delegate: WallpaperViewModelDelegate?

    private var previewImageURL: URL?
    private let bingService = BingService()
    private let wallpaperService: WallpaperService
    private let scheduler: RefreshScheduler

    init() {
        let ws = WallpaperService()
        wallpaperService = ws
        scheduler = RefreshScheduler(wallpaperService: ws)

        let cached = WallpaperService.todayCacheURL()
        if FileManager.default.fileExists(atPath: cached.path) {
            previewImageURL = cached
        }

        checkLaunchAtLoginStatus()
        scheduler.onRefreshNeeded = { [weak self] in await self?.refresh() }
        scheduler.onSpaceChanged = { [weak self] in await self?.reapplyCached() }
        scheduler.start()
    }

    func loadThumbnail() {
        guard previewImage == nil, let url = previewImageURL else { return }
        previewImage = Self.makeThumbnail(url: url, maxDimension: 640)
        delegate?.viewModelDidUpdate(self)
    }

    func unloadThumbnail() {
        previewImage = nil
        delegate?.viewModelDidUpdate(self)
    }

    private static func makeThumbnail(url: URL, maxDimension: Int) -> NSImage? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        let opts: [CFString: Any] = [
            kCGImageSourceThumbnailMaxPixelSize: maxDimension,
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
        ]
        guard let cg = CGImageSourceCreateThumbnailAtIndex(source, 0, opts as CFDictionary) else { return nil }
        return NSImage(cgImage: cg, size: .zero)
    }

    func refresh() async {
        guard !isLoading else { return }
        isLoading = true
        errorMessage = nil
        delegate?.viewModelDidUpdate(self)
        defer {
            isLoading = false
            delegate?.viewModelDidUpdate(self)
        }
        do {
            let image = try await bingService.fetchLatestImage()
            let data = try await bingService.downloadImageData(for: image)
            let fileURL = try await wallpaperService.save(data: data)
            try await wallpaperService.apply(imageURL: fileURL)
            previewImageURL = fileURL
            previewImage = Self.makeThumbnail(url: fileURL, maxDimension: 640)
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
        delegate?.viewModelDidUpdate(self)
    }

    private func reapplyCached() async {
        guard let url = await wallpaperService.cachedImageURL() else { return }
        await wallpaperService.applyToCurrentSpaceIfNeeded(imageURL: url)
    }
}
