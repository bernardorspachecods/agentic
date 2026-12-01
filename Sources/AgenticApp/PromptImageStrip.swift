import AppKit
import SwiftUI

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
