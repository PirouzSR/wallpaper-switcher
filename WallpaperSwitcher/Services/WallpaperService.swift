import AppKit
import Foundation
import ImageIO

actor WallpaperService {
    private let cacheDir: URL

    init() {
        let caches = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        let dir = caches.appendingPathComponent("WallpaperSwitcher", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        cacheDir = dir
    }

    static func todayCacheURL() -> URL {
        let caches = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        let dir = caches.appendingPathComponent("WallpaperSwitcher", isDirectory: true)
        return dir.appendingPathComponent(todayFilename())
    }

    private static func todayFilename() -> String {
        let fmt = DateFormatter()
        fmt.dateFormat = "yyyy-MM-dd"
        return "wallpaper-\(fmt.string(from: Date())).jpg"
    }

    private var todayURL: URL {
        cacheDir.appendingPathComponent(Self.todayFilename())
    }

    func save(data: Data) throws -> URL {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              CGImageSourceGetType(source) != nil else {
            throw URLError(.cannotDecodeContentData)
        }
        let target = todayURL
        try data.write(to: target, options: .atomic)
        pruneOldFiles(keeping: target)
        return target
    }

    private func pruneOldFiles(keeping current: URL) {
        guard let files = try? FileManager.default.contentsOfDirectory(at: cacheDir, includingPropertiesForKeys: nil) else { return }
        for file in files where file.lastPathComponent != current.lastPathComponent {
            try? FileManager.default.removeItem(at: file)
        }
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
        !FileManager.default.fileExists(atPath: todayURL.path)
    }

    func cachedImageURL() -> URL? {
        FileManager.default.fileExists(atPath: todayURL.path) ? todayURL : nil
    }
}
