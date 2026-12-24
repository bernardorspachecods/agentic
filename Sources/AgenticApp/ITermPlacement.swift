import AgenticCore
import AppKit

@MainActor
enum ITermPlacement {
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

    nonisolated static func onScreenWindowIDs(of pid: pid_t) -> Set<Int>? {
        guard let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID)
            as? [[String: Any]] else { return nil }
        return Set(list.compactMap { info in
            guard info[kCGWindowOwnerPID as String] as? pid_t == pid,
                  info[kCGWindowLayer as String] as? Int == 0 else { return nil }
            return info[kCGWindowNumber as String] as? Int
        })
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
