import AppKit
import Foundation

@MainActor
final class RefreshScheduler {
    private var timer: Timer?
    private var wakeObserver: (any NSObjectProtocol)?
    private var spaceObserver: (any NSObjectProtocol)?
    private let wallpaperService: WallpaperService
    var onRefreshNeeded: (@Sendable () async -> Void)?
    var onSpaceChanged: (@Sendable () async -> Void)?

    init(wallpaperService: WallpaperService) {
        self.wallpaperService = wallpaperService
    }

    func start() {
        Task { await triggerIfStale() }

        timer = Timer.scheduledTimer(withTimeInterval: 3600, repeats: true) { [weak self] _ in
            guard let self else { return }
            Task { @MainActor in await self.triggerIfStale() }
        }
        timer?.tolerance = 300

        wakeObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            guard let self else { return }
            Task { @MainActor in await self.triggerIfStale() }
        }

        spaceObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.activeSpaceDidChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            guard let self else { return }
            Task { @MainActor in await self.onSpaceChanged?() }
        }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        if let observer = wakeObserver {
            NSWorkspace.shared.notificationCenter.removeObserver(observer)
            wakeObserver = nil
        }
        if let observer = spaceObserver {
            NSWorkspace.shared.notificationCenter.removeObserver(observer)
            spaceObserver = nil
        }
    }

    private func triggerIfStale() async {
        guard await wallpaperService.isStale() else { return }
        await onRefreshNeeded?()
    }
}
