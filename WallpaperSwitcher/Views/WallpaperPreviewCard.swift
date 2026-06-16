import AppKit
import SwiftUI

struct WallpaperPreviewCard: View {
    let image: NSImage?
    let title: String
    let copyright: String
    let isLoading: Bool
    let errorMessage: String?

    var body: some View {
        let height: CGFloat = {
            guard let img = image, img.size.width > 0 else { return 180 }
            return 320 * img.size.height / img.size.width
        }()

        ZStack(alignment: .bottom) {
            imageContent
                .frame(maxWidth: .infinity)
                .frame(height: height)

            if image != nil && (!title.isEmpty || !copyright.isEmpty) {
                captionOverlay
            }
        }
        .overlay(alignment: .top) {
            if let errorMessage {
                errorBanner(errorMessage)
            }
        }
    }

    @ViewBuilder
    private var imageContent: some View {
        if let image {
            Image(nsImage: image)
                .resizable()
                .aspectRatio(contentMode: .fill)
        } else {
            Rectangle()
                .fill(.secondary.opacity(0.15))
                .overlay {
                    if isLoading {
                        ProgressView()
                            .controlSize(.large)
                    } else {
                        Image(systemName: "photo")
                            .font(.system(size: 36))
                            .foregroundStyle(.secondary)
                    }
                }
        }
    }

    private var captionOverlay: some View {
        VStack(alignment: .leading, spacing: 2) {
            if !title.isEmpty {
                Text(title)
                    .font(.caption)
                    .fontWeight(.semibold)
                    .lineLimit(1)
            }
            if !copyright.isEmpty {
                Text(copyright)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(8)
        .background(.ultraThinMaterial)
    }

    private func errorBanner(_ message: String) -> some View {
        Text(message)
            .font(.caption)
            .foregroundStyle(.white)
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .frame(maxWidth: .infinity)
            .background(.red.opacity(0.85))
    }
}
