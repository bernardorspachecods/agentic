import AppKit
import SwiftUI

/// The app's glyph: `Resources/Icons/MenuBarIcon.svg`, copied into the app bundle by `scripts/build-app.sh`.
/// The SVG is the only description of its strokes; its middle stroke has the id `middle`. Two forms are
/// shown, in the menu bar item and at the toolbar: the template image, which the system tints for light,
/// dark and highlighted states, and, while Keep Awake holds the Mac, a colored image whose middle stroke is
/// blue. A colored image cannot be a template, so its outer strokes take their light or dark variant at
/// draw time, following the appearance the glyph is drawn in. `nil` when the file is not in the bundle
/// (the app was not built by the script); the glyph then falls back to an SF Symbol.
enum MenuBarIcon {
    private static let svgURL = Bundle.main.url(forResource: "MenuBarIcon", withExtension: "svg")
    private static let svgText: String? = svgURL.flatMap { try? String(contentsOf: $0, encoding: .utf8) }
    /// The file's own text for the outer strokes and the middle stroke's opening tag.
    private static let outerStrokeText = "stroke=\"#000000\""
    private static let middleTagText = "<path id=\"middle\""

    static let image: NSImage? = {
        guard let svgURL, let image = NSImage(contentsOf: svgURL) else { return nil }
        image.size = NSSize(width: DesignSystem.menuBarIconSize, height: DesignSystem.menuBarIconSize)
        image.isTemplate = true
        return image
    }()

    /// The colored form while Keep Awake holds the Mac. At draw time it takes the outer strokes' light or
    /// dark variant and the accent color, both as the current appearance resolves them, so a change of
    /// appearance or accent shows the next time the glyph is drawn. `nil` when the file lacks the parts
    /// that are recolored.
    private static let held: NSImage? = {
        guard coloredImage(outer: DesignSystem.menuBarOuterLightHex, middle: DesignSystem.menuBarOuterLightHex) != nil
        else { return nil }
        let size = NSSize(width: DesignSystem.menuBarIconSize, height: DesignSystem.menuBarIconSize)
        let result = NSImage(size: size, flipped: false) { rect in
            let isDark = NSAppearance.currentDrawing().bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            let outer = isDark ? DesignSystem.menuBarOuterDarkHex : DesignSystem.menuBarOuterLightHex
            coloredImage(outer: outer, middle: hex(DesignSystem.menuBarHoldColor) ?? outer)?.draw(in: rect)
            return true
        }
        result.isTemplate = false
        return result
    }()

    /// `color` as SVG hex text, resolved in the current drawing appearance; `nil` if it has no sRGB form.
    private static func hex(_ color: NSColor) -> String? {
        guard let rgb = color.usingColorSpace(.sRGB) else { return nil }
        let channels = [rgb.redComponent, rgb.greenComponent, rgb.blueComponent]
            .map { min(max(Int(($0 * 255).rounded()), 0), 255) }
        return "#" + channels.map { String(format: "%02X", $0) }.joined()
    }

    /// The glyph as a SwiftUI image: the colored form while `holding`, otherwise the template, with the
    /// same SF Symbol fallback when the file is missing.
    static func glyph(holding: Bool) -> Image {
        if let image = (holding ? held : nil) ?? image {
            return Image(nsImage: image)
        }
        return Image(systemName: "gauge.with.dots.needle.50percent")
    }

    /// The SVG with its outer strokes set to `outer` and its middle stroke set to `middle` (hex text).
    /// `nil` when the file lacks the parts that are recolored.
    private static func coloredImage(outer: String, middle: String) -> NSImage? {
        guard let svgText, svgText.contains(outerStrokeText), svgText.contains(middleTagText) else { return nil }
        let text = svgText
            .replacingOccurrences(of: outerStrokeText, with: "stroke=\"\(outer)\"")
            .replacingOccurrences(of: middleTagText, with: "\(middleTagText) stroke=\"\(middle)\"")
        return NSImage(data: Data(text.utf8))
    }
}
