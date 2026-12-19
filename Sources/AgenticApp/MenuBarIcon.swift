import AppKit
import SwiftUI

enum MenuBarIcon {
    private static let svgURL = Bundle.main.url(forResource: "MenuBarIcon", withExtension: "svg")
    private static let svgText: String? = svgURL.flatMap { try? String(contentsOf: $0, encoding: .utf8) }
    private static let outerStrokeText = "stroke=\"#000000\""
    private static let middleTagText = "<path id=\"middle\""

    static let image: NSImage? = {
        guard let svgURL, let image = NSImage(contentsOf: svgURL) else { return nil }
        image.size = NSSize(width: DesignSystem.menuBarIconSize, height: DesignSystem.menuBarIconSize)
        image.isTemplate = true
        return image
    }()

    private static let heldImage = tinted(DesignSystem.menuBarHoldColor)
    private static let lidClosedImage = tinted(DesignSystem.menuBarLidColor)

    private static func tinted(_ middle: NSColor) -> NSImage? {
        guard coloredImage(outer: DesignSystem.menuBarOuterLightHex, middle: DesignSystem.menuBarOuterLightHex) != nil
        else { return nil }
        let size = NSSize(width: DesignSystem.menuBarIconSize, height: DesignSystem.menuBarIconSize)
        let result = NSImage(size: size, flipped: false) { rect in
            let isDark = NSAppearance.currentDrawing().bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            let outer = isDark ? DesignSystem.menuBarOuterDarkHex : DesignSystem.menuBarOuterLightHex
            coloredImage(outer: outer, middle: hex(middle) ?? outer)?.draw(in: rect)
            return true
        }
        result.isTemplate = false
        return result
    }

    private static func hex(_ color: NSColor) -> String? {
        guard let rgb = color.usingColorSpace(.sRGB) else { return nil }
        let channels = [rgb.redComponent, rgb.greenComponent, rgb.blueComponent]
            .map { min(max(Int(($0 * 255).rounded()), 0), 255) }
        return "#" + channels.map { String(format: "%02X", $0) }.joined()
    }

    static func glyph(holding: Bool, lidClosed: Bool) -> Image {
        if let image = (lidClosed ? lidClosedImage : nil) ?? (holding ? heldImage : nil) ?? image {
            return Image(nsImage: image)
        }
        return Image(systemName: "gauge.with.dots.needle.50percent")
    }

    private static func coloredImage(outer: String, middle: String) -> NSImage? {
        guard let svgText, svgText.contains(outerStrokeText), svgText.contains(middleTagText) else { return nil }
        let text = svgText
            .replacingOccurrences(of: outerStrokeText, with: "stroke=\"\(outer)\"")
            .replacingOccurrences(of: middleTagText, with: "\(middleTagText) stroke=\"\(middle)\"")
        return NSImage(data: Data(text.utf8))
    }
}
