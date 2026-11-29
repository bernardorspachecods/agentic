import AppKit
import SwiftUI

/// A row of thumbnails of the images a to-do's prompt will show, under a board sheet's text. Only the files that
/// exist are shown; with none, the strip shows nothing. Pressing a thumbnail opens its image larger in a popover.
/// The thumbnails are lazy: an image is read when its thumbnail appears, so a large file does not hold up the sheet.
struct PromptImageStrip: View {
    let paths: [String]

    var body: some View {
        let existing = paths.filter { FileManager.default.fileExists(atPath: $0) }
        if !existing.isEmpty {
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: DesignSystem.promptImageSpacing) {
                    ForEach(existing, id: \.self) { path in
                        PromptImageThumbnail(path: path)
                    }
                }
            }
            .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// One image of the strip: a button with the image at the strip's height. It opens the image at its larger size.
private struct PromptImageThumbnail: View {
    let path: String
    @State private var image: NSImage?
    @State private var isLarger = false

    var body: some View {
        Button {
            isLarger = true
        } label: {
            thumbnail
        }
        .buttonStyle(.plain)
        .accessibilityLabel(URL(fileURLWithPath: path).lastPathComponent)
        .task(id: path) {
            image = NSImage(contentsOfFile: path)
        }
        .popover(isPresented: $isLarger) {
            if let image {
                Image(nsImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(width: min(DesignSystem.promptImagePopoverWidth, image.size.width))
                    .padding(DesignSystem.Space.sm)
            }
        }
    }

    @ViewBuilder
    private var thumbnail: some View {
        if let image {
            Image(nsImage: image)
                .resizable()
                .scaledToFit()
                .frame(height: DesignSystem.promptImageThumbnailHeight)
                .clipShape(RoundedRectangle(cornerRadius: DesignSystem.promptImageCornerRadius))
        } else {
            ProgressView()
                .controlSize(.small)
                .frame(height: DesignSystem.promptImageThumbnailHeight)
        }
    }
}
