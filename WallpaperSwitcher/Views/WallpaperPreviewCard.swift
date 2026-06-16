import AppKit

final class WallpaperPreviewView: NSView {
    private let imageView = NSImageView()
    private let placeholderView = NSView()
    private let progressIndicator = NSProgressIndicator()
    private let placeholderIcon = NSImageView()
    private let captionView = NSVisualEffectView()
    private let titleField = NSTextField(labelWithString: "")
    private let copyrightField = NSTextField(labelWithString: "")
    private let errorBanner = NSView()
    private let errorField = NSTextField(labelWithString: "")

    private var heightConstraint: NSLayoutConstraint!

    override init(frame: NSRect) {
        super.init(frame: frame)
        setup()
    }

    required init?(coder: NSCoder) { fatalError("no IB") }

    private func setup() {
        translatesAutoresizingMaskIntoConstraints = false
        wantsLayer = true
        layer?.masksToBounds = true

        heightConstraint = heightAnchor.constraint(equalToConstant: 180)
        heightConstraint.isActive = true

        setupImageView()
        setupPlaceholder()
        setupCaption()
        setupErrorBanner()
    }

    private func setupImageView() {
        imageView.translatesAutoresizingMaskIntoConstraints = false
        imageView.imageScaling = .scaleProportionallyUpOrDown
        imageView.imageAlignment = .alignCenter
        imageView.wantsLayer = true
        imageView.layer?.masksToBounds = true
        imageView.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        imageView.setContentHuggingPriority(.defaultLow, for: .horizontal)
        addSubview(imageView)
        NSLayoutConstraint.activate([
            imageView.topAnchor.constraint(equalTo: topAnchor),
            imageView.leadingAnchor.constraint(equalTo: leadingAnchor),
            imageView.trailingAnchor.constraint(equalTo: trailingAnchor),
            imageView.bottomAnchor.constraint(equalTo: bottomAnchor),
        ])
    }

    private func setupPlaceholder() {
        placeholderView.translatesAutoresizingMaskIntoConstraints = false
        placeholderView.wantsLayer = true
        placeholderView.layer?.backgroundColor = NSColor.secondaryLabelColor.withAlphaComponent(0.15).cgColor
        addSubview(placeholderView)
        NSLayoutConstraint.activate([
            placeholderView.topAnchor.constraint(equalTo: topAnchor),
            placeholderView.leadingAnchor.constraint(equalTo: leadingAnchor),
            placeholderView.trailingAnchor.constraint(equalTo: trailingAnchor),
            placeholderView.bottomAnchor.constraint(equalTo: bottomAnchor),
        ])

        progressIndicator.translatesAutoresizingMaskIntoConstraints = false
        progressIndicator.style = .spinning
        progressIndicator.controlSize = .large
        progressIndicator.isDisplayedWhenStopped = false
        placeholderView.addSubview(progressIndicator)

        let photoIcon = NSImage(systemSymbolName: "photo", accessibilityDescription: nil)
        placeholderIcon.translatesAutoresizingMaskIntoConstraints = false
        placeholderIcon.image = photoIcon
        placeholderIcon.contentTintColor = .secondaryLabelColor
        placeholderIcon.imageScaling = .scaleNone
        if let cell = placeholderIcon.cell as? NSImageCell {
            cell.imageAlignment = .alignCenter
        }
        placeholderView.addSubview(placeholderIcon)

        NSLayoutConstraint.activate([
            progressIndicator.centerXAnchor.constraint(equalTo: placeholderView.centerXAnchor),
            progressIndicator.centerYAnchor.constraint(equalTo: placeholderView.centerYAnchor),
            placeholderIcon.centerXAnchor.constraint(equalTo: placeholderView.centerXAnchor),
            placeholderIcon.centerYAnchor.constraint(equalTo: placeholderView.centerYAnchor),
            placeholderIcon.widthAnchor.constraint(equalToConstant: 48),
            placeholderIcon.heightAnchor.constraint(equalToConstant: 48),
        ])
    }

    private func setupCaption() {
        captionView.translatesAutoresizingMaskIntoConstraints = false
        captionView.material = .popover
        captionView.blendingMode = .withinWindow
        captionView.state = .active
        addSubview(captionView)

        let stack = NSStackView()
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 2
        captionView.addSubview(stack)

        titleField.font = NSFont.systemFont(ofSize: NSFont.systemFontSize(for: .small), weight: .semibold)
        titleField.lineBreakMode = .byTruncatingTail
        titleField.maximumNumberOfLines = 1
        titleField.cell?.truncatesLastVisibleLine = true
        titleField.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

        copyrightField.font = NSFont.systemFont(ofSize: NSFont.systemFontSize(for: .mini))
        copyrightField.textColor = .secondaryLabelColor
        copyrightField.lineBreakMode = .byTruncatingTail
        copyrightField.maximumNumberOfLines = 2
        copyrightField.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

        stack.addArrangedSubview(titleField)
        stack.addArrangedSubview(copyrightField)

        NSLayoutConstraint.activate([
            captionView.leadingAnchor.constraint(equalTo: leadingAnchor),
            captionView.trailingAnchor.constraint(equalTo: trailingAnchor),
            captionView.bottomAnchor.constraint(equalTo: bottomAnchor),
            stack.topAnchor.constraint(equalTo: captionView.topAnchor, constant: 8),
            stack.leadingAnchor.constraint(equalTo: captionView.leadingAnchor, constant: 8),
            stack.trailingAnchor.constraint(equalTo: captionView.trailingAnchor, constant: -8),
            stack.bottomAnchor.constraint(equalTo: captionView.bottomAnchor, constant: -8),
        ])
    }

    private func setupErrorBanner() {
        errorBanner.translatesAutoresizingMaskIntoConstraints = false
        errorBanner.wantsLayer = true
        errorBanner.layer?.backgroundColor = NSColor.systemRed.withAlphaComponent(0.85).cgColor
        addSubview(errorBanner)

        errorField.translatesAutoresizingMaskIntoConstraints = false
        errorField.font = NSFont.systemFont(ofSize: NSFont.systemFontSize(for: .small))
        errorField.textColor = .white
        errorField.lineBreakMode = .byTruncatingTail
        errorField.maximumNumberOfLines = 2
        errorField.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        errorBanner.addSubview(errorField)

        NSLayoutConstraint.activate([
            errorBanner.topAnchor.constraint(equalTo: topAnchor),
            errorBanner.leadingAnchor.constraint(equalTo: leadingAnchor),
            errorBanner.trailingAnchor.constraint(equalTo: trailingAnchor),
            errorField.topAnchor.constraint(equalTo: errorBanner.topAnchor, constant: 6),
            errorField.leadingAnchor.constraint(equalTo: errorBanner.leadingAnchor, constant: 8),
            errorField.trailingAnchor.constraint(equalTo: errorBanner.trailingAnchor, constant: -8),
            errorField.bottomAnchor.constraint(equalTo: errorBanner.bottomAnchor, constant: -6),
        ])
    }

    func configure(image: NSImage?, title: String, copyright: String, isLoading: Bool, errorMessage: String?) {
        if let image, image.size.width > 0 {
            let aspect = image.size.height / image.size.width
            heightConstraint.constant = 320 * aspect
            imageView.image = image
            imageView.isHidden = false
            placeholderView.isHidden = true
            progressIndicator.stopAnimation(nil)
        } else {
            heightConstraint.constant = 180
            imageView.image = nil
            imageView.isHidden = true
            placeholderView.isHidden = false
            if isLoading {
                progressIndicator.startAnimation(nil)
                placeholderIcon.isHidden = true
            } else {
                progressIndicator.stopAnimation(nil)
                placeholderIcon.isHidden = false
            }
        }

        let showCaption = image != nil && (!title.isEmpty || !copyright.isEmpty)
        captionView.isHidden = !showCaption
        titleField.stringValue = title
        titleField.isHidden = title.isEmpty
        copyrightField.stringValue = copyright
        copyrightField.isHidden = copyright.isEmpty

        errorBanner.isHidden = errorMessage == nil
        errorField.stringValue = errorMessage ?? ""

        invalidateIntrinsicContentSize()
    }

    override func updateLayer() {
        placeholderView.layer?.backgroundColor = NSColor.secondaryLabelColor.withAlphaComponent(0.15).cgColor
        errorBanner.layer?.backgroundColor = NSColor.systemRed.withAlphaComponent(0.85).cgColor
    }
}
