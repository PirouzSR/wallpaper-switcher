import AppKit
import Foundation

actor WallpaperService {
    private let cacheURL: URL

    init() {
        let caches = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        let dir = caches.appendingPathComponent("WallpaperSwitcher", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        cacheURL = dir.appendingPathComponent("wallpaper.jpg")
    }

    func save(data: Data) throws -> URL {
        guard NSImage(data: data) != nil else {
            throw URLError(.cannotDecodeContentData)
        }
        try data.write(to: cacheURL, options: .atomic)
        return cacheURL
    }

    func apply(imageURL: URL) async throws {
        try await MainActor.run {
            var lastError: Error?
            for screen in NSScreen.screens {
                do {
                    try NSWorkspace.shared.setDesktopImageURL(imageURL, for: screen, options: [:])
                } catch {
                    lastError = error
                }
            }
            if let error = lastError { throw error }
        }
    }

    func isStale() -> Bool {
        guard let date = try? cacheURL.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate
        else { return true }
        return !Calendar.current.isDateInToday(date)
    }

    func cachedImageURL() -> URL? {
        FileManager.default.fileExists(atPath: cacheURL.path) ? cacheURL : nil
    }
}
