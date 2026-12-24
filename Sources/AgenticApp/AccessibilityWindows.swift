import AgenticCore
import ApplicationServices
import AppKit

@_silgen_name("_AXUIElementGetWindow")
private func axWindowNumber(_ element: AXUIElement, _ number: UnsafeMutablePointer<CGWindowID>) -> AXError

enum WindowMoveFailure: Error, Equatable {
    case iTermNotRunning
    case notListed
    case refused(Int32)
}

enum AccessibilityWindows {
    private static let readTimeout: Float = 1

    static var isTrusted: Bool {
        AXIsProcessTrusted()
    }

    @MainActor
    static func requestAccess() {
        let options = ["AXTrustedCheckOptionPrompt": true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)
    }

    static func move(_ assignments: [WindowAssignment]) throws {
        guard let pid = ITermProcess.pid else { throw WindowMoveFailure.iTermNotRunning }
        let elements = try windowElements(of: pid)
        for assignment in assignments {
            guard let element = elements[assignment.windowID] else { throw WindowMoveFailure.notListed }
            try setFrame(element, assignment.bounds)
        }
        for assignment in ITermWindowScripts.raiseOrder(assignments) {
            guard let element = elements[assignment.windowID] else { throw WindowMoveFailure.notListed }
            try check(AXUIElementPerformAction(element, kAXRaiseAction as CFString))
        }
    }

    static func bounds(of pid: pid_t) throws -> [Int: WindowBounds] {
        try windowElements(of: pid, timeout: readTimeout).compactMapValues(visibleBounds)
    }

    private static func visibleBounds(_ element: AXUIElement) throws -> WindowBounds? {
        guard let minimized = try answer(element, kAXMinimizedAttribute) as? Bool, !minimized,
              let position = try answer(element, kAXPositionAttribute),
              let size = try answer(element, kAXSizeAttribute) else { return nil }
        var frame = CGRect.zero
        guard CFGetTypeID(position) == AXValueGetTypeID(), CFGetTypeID(size) == AXValueGetTypeID(),
              AXValueGetValue(position as! AXValue, .cgPoint, &frame.origin),
              AXValueGetValue(size as! AXValue, .cgSize, &frame.size) else { return nil }
        return WindowBounds(
            left: Int(frame.minX), top: Int(frame.minY), right: Int(frame.maxX), bottom: Int(frame.maxY)
        )
    }

    private static func answer(_ element: AXUIElement, _ attribute: String) throws -> CFTypeRef? {
        var value: CFTypeRef?
        let status = AXUIElementCopyAttributeValue(element, attribute as CFString, &value)
        return try answered(status) ? value : nil
    }

    private static func answered(_ status: AXError) throws -> Bool {
        guard status != .cannotComplete else { throw WindowMoveFailure.refused(status.rawValue) }
        return status == .success
    }

    private static func windowElements(of pid: pid_t, timeout: Float? = nil) throws -> [Int: AXUIElement] {
        let application = AXUIElementCreateApplication(pid)
        if let timeout { try check(AXUIElementSetMessagingTimeout(application, timeout)) }
        var value: CFTypeRef?
        let status = AXUIElementCopyAttributeValue(application, kAXWindowsAttribute as CFString, &value)
        try check(status)
        guard let windows = value as? [AXUIElement] else {
            throw WindowMoveFailure.refused(AXError.failure.rawValue)
        }
        var elements: [Int: AXUIElement] = [:]
        for window in windows {
            if let timeout, try !answered(AXUIElementSetMessagingTimeout(window, timeout)) { continue }
            var number: CGWindowID = 0
            if try answered(axWindowNumber(window, &number)) {
                elements[Int(number)] = window
            }
        }
        return elements
    }

    private static func setFrame(_ element: AXUIElement, _ bounds: WindowBounds) throws {
        try setSize(element, bounds)
        try setPosition(element, bounds)
        try setSize(element, bounds)
    }

    private static func setPosition(_ element: AXUIElement, _ bounds: WindowBounds) throws {
        var point = CGPoint(x: bounds.left, y: bounds.top)
        try setValue(element, kAXPositionAttribute, AXValueCreate(.cgPoint, &point))
    }

    private static func setSize(_ element: AXUIElement, _ bounds: WindowBounds) throws {
        var size = CGSize(width: bounds.width, height: bounds.height)
        try setValue(element, kAXSizeAttribute, AXValueCreate(.cgSize, &size))
    }

    private static func setValue(_ element: AXUIElement, _ attribute: String, _ value: AXValue?) throws {
        guard let value else { throw WindowMoveFailure.refused(AXError.failure.rawValue) }
        try check(AXUIElementSetAttributeValue(element, attribute as CFString, value))
    }

    private static func check(_ error: AXError) throws {
        guard error == .success else { throw WindowMoveFailure.refused(error.rawValue) }
    }
}
