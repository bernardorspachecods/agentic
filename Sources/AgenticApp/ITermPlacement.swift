import AgenticCore
import AppKit

@MainActor
enum ITermPlacement {
    private nonisolated static let smallestWindow = CGSize(width: 200, height: 100)

    static func currentScreenArea() -> ScreenArea? {
        let pointer = NSEvent.mouseLocation
        return (NSScreen.screens.first(where: { $0.frame.contains(pointer) }) ?? NSScreen.main).flatMap(area(of:))
    }

    static func screenReading() -> ScreenReading {
        ScreenReading(areas: NSScreen.screens.compactMap(area(of:)), pointer: currentScreenArea())
    }

    static func pointerTopLeft() -> (x: Int, y: Int)? {
        guard let height = NSScreen.screens.first?.frame.height else { return nil }
        let pointer = NSEvent.mouseLocation
        return (Int(pointer.x.rounded()), Int((height - pointer.y).rounded()))
    }

    nonisolated static func iTermWindowBounds() -> [Int: WindowBounds]? {
        guard let iTerm = NSRunningApplication.runningApplications(withBundleIdentifier: ITermFocus.iTermBundleID).first,
              let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID)
                as? [[String: Any]] else { return nil }
        var windows: [Int: WindowBounds] = [:]
        for info in list {
            guard info[kCGWindowOwnerPID as String] as? pid_t == iTerm.processIdentifier,
                  info[kCGWindowLayer as String] as? Int == 0,
                  let number = info[kCGWindowNumber as String] as? Int,
                  let dictionary = info[kCGWindowBounds as String] as? NSDictionary,
                  let rect = CGRect(dictionaryRepresentation: dictionary),
                  rect.width >= smallestWindow.width, rect.height >= smallestWindow.height else { continue }
            windows[number] = WindowBounds(
                left: Int(rect.minX), top: Int(rect.minY), right: Int(rect.maxX), bottom: Int(rect.maxY)
            )
        }
        return windows
    }

    private static func area(of screen: NSScreen) -> ScreenArea? {
        guard let primary = NSScreen.screens.first else { return nil }
        let frame = screen.visibleFrame
        return ScreenArea.fromAppKit(
            visibleFrame: (frame.minX, frame.minY, frame.width, frame.height),
            primaryScreenHeight: primary.frame.height
        )
    }
}
