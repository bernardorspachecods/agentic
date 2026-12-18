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
    static var isTrusted: Bool {
        AXIsProcessTrusted()
    }

    @MainActor
    static func requestAccess() {
        let options = ["AXTrustedCheckOptionPrompt": true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)
    }

    static func move(_ assignments: [WindowAssignment]) throws {
        let elements = try iTermWindowElements()
        for assignment in assignments {
            guard let element = elements[assignment.windowID] else { throw WindowMoveFailure.notListed }
            try setFrame(element, assignment.bounds)
        }
        for assignment in ITermWindowScripts.raiseOrder(assignments) {
            guard let element = elements[assignment.windowID] else { throw WindowMoveFailure.notListed }
            try check(AXUIElementPerformAction(element, kAXRaiseAction as CFString))
        }
    }

    private static func iTermWindowElements() throws -> [Int: AXUIElement] {
        guard let iTerm = NSRunningApplication.runningApplications(withBundleIdentifier: ITermFocus.iTermBundleID).first else {
            throw WindowMoveFailure.iTermNotRunning
        }
        let application = AXUIElementCreateApplication(iTerm.processIdentifier)
        var value: CFTypeRef?
        let status = AXUIElementCopyAttributeValue(application, kAXWindowsAttribute as CFString, &value)
        guard status == .success else { throw WindowMoveFailure.refused(status.rawValue) }
        var elements: [Int: AXUIElement] = [:]
        for window in (value as? [AXUIElement]) ?? [] {
            var number: CGWindowID = 0
            if axWindowNumber(window, &number) == .success {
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
