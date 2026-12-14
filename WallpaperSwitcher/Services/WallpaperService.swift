import AppKit
import Foundation
import ImageIO
import os

private let logger = Logger(subsystem: "com.pirouzsaadatruppert.WallpaperSwitcher", category: "WallpaperService")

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

    /// Sets the wallpaper on the current Space and then on every other Space.
    func apply(imageURL: URL) async throws {
        try await applyToCurrentSpace(imageURL: imageURL)

        // Give WallpaperAgent a moment to save the current-Space change before we rewrite the store.
        try? await Task.sleep(for: .seconds(1))
        do {
            if try Self.pointAllSpaces(to: imageURL) {
                Self.restartWallpaperAgent()
            }
        } catch {
            logger.error("Failed to update wallpaper on all Spaces: \(error.localizedDescription, privacy: .public)")
        }
    }

    /// Fallback for Spaces the store update missed (e.g. Spaces created after the last update).
    /// Doesn't touch screens that already show the image.
    func applyToCurrentSpaceIfNeeded(imageURL: URL) async {
        await MainActor.run {
            for screen in NSScreen.screens
            where NSWorkspace.shared.desktopImageURL(for: screen)?.standardizedFileURL != imageURL.standardizedFileURL {
                try? NSWorkspace.shared.setDesktopImageURL(imageURL, for: screen, options: [:])
            }
        }
    }

    private func applyToCurrentSpace(imageURL: URL) async throws {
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

    // MARK: - All-Spaces support
    //
    // NSWorkspace.setDesktopImageURL only changes the *current* Space. Since macOS 14 the
    // wallpaper for each Space is kept in WallpaperAgent's store, Index.plist. We point every
    // Desktop entry in it at the new image and restart the agent so it reloads the store.
    // Every Space then changes at once instead of when you next switch to it.

    private static let storeURL = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent("Library/Application Support/com.apple.wallpaper/Store/Index.plist")

    private static let imageProvider = "com.apple.wallpaper.choice.image"

    /// Rewrites every Desktop entry in the store to use `imageURL`.
    /// Returns `true` if the store changed. If every entry already uses the image, nothing is
    /// written and the agent doesn't need a restart.
    private static func pointAllSpaces(to imageURL: URL) throws -> Bool {
        let data = try Data(contentsOf: storeURL)
        var format = PropertyListSerialization.PropertyListFormat.binary
        guard let root = try PropertyListSerialization.propertyList(from: data, format: &format) as? [String: Any] else {
            throw CocoaError(.propertyListReadCorrupt)
        }

        let configuration = try PropertyListSerialization.data(
            fromPropertyList: ["type": "imageFile", "url": ["relative": imageURL.absoluteString]],
            format: .binary,
            options: 0
        )
        let choice: [String: Any] = ["Configuration": configuration, "Files": [Any](), "Provider": imageProvider]

        var changed = false
        let updated = rewriteDesktops(in: root, imageURL: imageURL, choice: choice, changed: &changed)
        guard changed else { return false }

        let output = try PropertyListSerialization.data(fromPropertyList: updated, format: format, options: 0)
        try output.write(to: storeURL, options: .atomic)
        return true
    }

    /// Recursively walks the store (AllSpacesAndDisplays / Displays / Spaces / Default …) and
    /// replaces the content choice of every `Desktop` entry. Display options such as
    /// placement and fill colour (EncodedOptionValues) are kept.
    private static func rewriteDesktops(
        in dict: [String: Any],
        imageURL: URL,
        choice: [String: Any],
        changed: inout Bool
    ) -> [String: Any] {
        var result = dict
        for (key, value) in dict {
            guard var child = value as? [String: Any] else { continue }
            if key == "Desktop", var content = child["Content"] as? [String: Any] {
                let choices = content["Choices"] as? [[String: Any]] ?? []
                if !(choices.count == 1 && choiceUses(choices[0], imageURL: imageURL)) {
                    content["Choices"] = [choice]
                    content["Shuffle"] = "$null"
                    child["Content"] = content
                    child["LastSet"] = Date()
                    changed = true
                }
            } else {
                child = rewriteDesktops(in: child, imageURL: imageURL, choice: choice, changed: &changed)
            }
            result[key] = child
        }
        return result
    }

    private static func choiceUses(_ choice: [String: Any], imageURL: URL) -> Bool {
        guard choice["Provider"] as? String == imageProvider,
              let data = choice["Configuration"] as? Data,
              let config = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
              let url = config["url"] as? [String: Any],
              let relative = url["relative"] as? String else { return false }
        return URL(string: relative)?.standardizedFileURL == imageURL.standardizedFileURL
    }

    /// WallpaperAgent keeps the store in memory, so it has to restart to pick up our edit.
    /// launchd brings it back right away (KeepAlive); the desktop may flicker once.
    private static func restartWallpaperAgent() {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/killall")
        process.arguments = ["WallpaperAgent"]
        do {
            try process.run()
            process.waitUntilExit()
        } catch {
            logger.error("Failed to restart WallpaperAgent: \(error.localizedDescription, privacy: .public)")
        }
    }

    func isStale() -> Bool {
        !FileManager.default.fileExists(atPath: todayURL.path)
    }

    func cachedImageURL() -> URL? {
        FileManager.default.fileExists(atPath: todayURL.path) ? todayURL : nil
    }
}
