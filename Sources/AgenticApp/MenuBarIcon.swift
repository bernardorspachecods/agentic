import AppKit
import SwiftUI

/// The menu bar item's glyph: `Resources/Icons/MenuBarIcon.svg`, copied into the app bundle by
/// `scripts/build-app.sh`. It is a template image, so the menu bar tints it for light, dark and
/// highlighted states. `nil` when the file is not in the bundle (the app was not built by the script).
enum MenuBarIcon {
    static let image: NSImage? = {
        guard let url = Bundle.main.url(forResource: "MenuBarIcon", withExtension: "svg"),
              let image = NSImage(contentsOf: url)
        else { return nil }
        image.size = NSSize(width: DesignSystem.menuBarIconSize, height: DesignSystem.menuBarIconSize)
        image.isTemplate = true
        return image
    }()

    /// The glyph as a SwiftUI image, with the same fallback everywhere it is shown when the file is missing.
    static var glyph: Image {
        if let image {
            return Image(nsImage: image)
        }
        return Image(systemName: "gauge.with.dots.needle.50percent")
    }
}
