import AppKit

@MainActor
final class PopoverViewController: NSViewController, WallpaperViewModelDelegate {
    private let viewModel: WallpaperViewModel
    private let previewView = WallpaperPreviewView()
    private let launchAtLoginSwitch = NSSwitch()
    private let refreshButton = NSButton()

    init(viewModel: WallpaperViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
        viewModel.delegate = self
    }

    required init?(coder: NSCoder) { fatalError("no IB") }

    override func loadView() {
        let root = NSView()
        root.translatesAutoresizingMaskIntoConstraints = false

        let rows: [NSView] = [
            previewView,
            makeSeparator(),
            makeControlsView(),
            makeSeparator(),
            makeQuitButton(),
        ]

        let stack = NSStackView(views: rows)
        stack.orientation = .vertical
        stack.spacing = 0
        stack.alignment = .leading
        stack.translatesAutoresizingMaskIntoConstraints = false

        root.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: root.topAnchor),
            stack.leadingAnchor.constraint(equalTo: root.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: root.trailingAnchor),
            stack.bottomAnchor.constraint(equalTo: root.bottomAnchor),
            root.widthAnchor.constraint(equalToConstant: 320),
        ])

        // Vertical NSStackView centers subviews by default; stretch every row
        // to the full stack width so the image fills 320pt.
        for row in rows {
            row.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true
        }

        self.view = root
    }

    override func viewWillAppear() {
        super.viewWillAppear()
        viewModel.checkLaunchAtLoginStatus()
        updateAllViews()
    }

    func viewModelDidUpdate(_ viewModel: WallpaperViewModel) {
        updateAllViews()
    }

    private func updateAllViews() {
        previewView.configure(
            image: viewModel.previewImage,
            title: viewModel.title,
            copyright: viewModel.copyright,
            isLoading: viewModel.isLoading,
            errorMessage: viewModel.errorMessage
        )
        launchAtLoginSwitch.state = viewModel.isLaunchAtLoginEnabled ? .on : .off
        refreshButton.isEnabled = !viewModel.isLoading
        refreshButton.title = viewModel.isLoading ? "Refreshing\u{2026}" : "Refresh Now"
        view.layoutSubtreeIfNeeded()
        preferredContentSize = NSSize(width: 320, height: ceil(view.fittingSize.height))
    }

    private func makeSeparator() -> NSBox {
        let box = NSBox()
        box.boxType = .separator
        box.translatesAutoresizingMaskIntoConstraints = false
        return box
    }

    private func makeControlsView() -> NSView {
        let container = NSView()
        container.translatesAutoresizingMaskIntoConstraints = false

        // Launch at Login row
        let launchLabel = NSTextField(labelWithString: "Launch at Login")
        launchLabel.font = NSFont.systemFont(ofSize: NSFont.systemFontSize)
        launchLabel.translatesAutoresizingMaskIntoConstraints = false

        launchAtLoginSwitch.translatesAutoresizingMaskIntoConstraints = false
        launchAtLoginSwitch.target = self
        launchAtLoginSwitch.action = #selector(toggleLaunchAtLogin)

        let toggleRow = NSStackView(views: [launchLabel, launchAtLoginSwitch])
        toggleRow.orientation = .horizontal
        toggleRow.distribution = .equalSpacing
        toggleRow.translatesAutoresizingMaskIntoConstraints = false

        // Refresh button
        refreshButton.translatesAutoresizingMaskIntoConstraints = false
        refreshButton.bezelStyle = .rounded
        refreshButton.isBordered = false
        refreshButton.imagePosition = .imageLeading
        refreshButton.image = NSImage(systemSymbolName: "arrow.clockwise", accessibilityDescription: nil)
        refreshButton.title = "Refresh Now"
        refreshButton.alignment = .left
        refreshButton.target = self
        refreshButton.action = #selector(refresh)

        let controlStack = NSStackView(views: [toggleRow, refreshButton])
        controlStack.orientation = .vertical
        controlStack.alignment = .leading
        controlStack.spacing = 2
        controlStack.translatesAutoresizingMaskIntoConstraints = false

        container.addSubview(controlStack)
        NSLayoutConstraint.activate([
            controlStack.topAnchor.constraint(equalTo: container.topAnchor, constant: 10),
            controlStack.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 12),
            controlStack.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -12),
            controlStack.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -10),
            toggleRow.widthAnchor.constraint(equalTo: controlStack.widthAnchor),
        ])

        return container
    }

    private func makeQuitButton() -> NSView {
        let container = NSView()
        container.translatesAutoresizingMaskIntoConstraints = false

        let button = NSButton()
        button.translatesAutoresizingMaskIntoConstraints = false
        button.bezelStyle = .rounded
        button.isBordered = false
        button.title = "Quit Wallpaper Switcher"
        button.contentTintColor = .secondaryLabelColor
        button.alignment = .left
        button.target = self
        button.action = #selector(quit)

        container.addSubview(button)
        NSLayoutConstraint.activate([
            button.topAnchor.constraint(equalTo: container.topAnchor, constant: 8),
            button.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 12),
            button.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -12),
            button.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -8),
        ])

        return container
    }

    @objc private func toggleLaunchAtLogin() {
        viewModel.toggleLaunchAtLogin()
    }

    @objc private func refresh() {
        Task { await viewModel.refresh() }
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }
}
