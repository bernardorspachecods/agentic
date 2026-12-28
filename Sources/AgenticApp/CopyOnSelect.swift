import AgenticCore
import AppKit

@MainActor
enum CopyOnSelect {
    private typealias Contents = [[NSPasteboard.PasteboardType: Data]]

    private static var memory = SelectionCopy<Contents>()
    private static weak var pressedView: NSView?

    static func armAtLaunch() {
        NSEvent.addLocalMonitorForEvents(matching: .leftMouseDown) { event in
            MainActor.assumeIsolated {
                pressedView = event.window?.contentView?.superview?.hitTest(event.locationInWindow)
            }
            return event
        }
        let center = NotificationCenter.default
        center.addObserver(forName: NSTextView.didChangeSelectionNotification, object: nil, queue: nil) { note in
            guard let textView = note.object as? NSTextView else { return }
            MainActor.assumeIsolated { selectionChanged(in: textView) }
        }
        center.addObserver(forName: NSMenu.willSendActionNotification, object: nil, queue: nil) { note in
            let action = (note.userInfo?["MenuItem"] as? NSMenuItem)?.action
            MainActor.assumeIsolated {
                guard action == #selector(NSText.paste(_:)) || action == #selector(NSTextView.pasteAsPlainText(_:)),
                      let textView = NSApp.keyWindow?.firstResponder as? NSTextView else { return }
                willPaste(into: textView)
            }
        }
    }

    static func willPaste(into textView: NSTextView) {
        let pasteboard = NSPasteboard.general
        guard let selection = selection(in: textView),
              let replaced = memory.restoreForPaste(over: selection, changeCount: pasteboard.changeCount)
        else { return }
        pasteboard.clearContents()
        pasteboard.writeObjects(replaced.map { types in
            let item = NSPasteboardItem()
            for (type, data) in types {
                item.setData(data, forType: type)
            }
            return item
        })
    }

    private static func selectionChanged(in textView: NSTextView) {
        guard NSApp.currentEvent?.type == .leftMouseUp,
              pressedView?.isDescendant(of: textView) == true,
              let selection = selection(in: textView),
              SelectionCopy<Contents>.copies(selection.text) else { return }
        let pasteboard = NSPasteboard.general
        let replaced = contents(of: pasteboard)
        let before = pasteboard.changeCount
        textView.copy(nil)
        guard pasteboard.changeCount != before else { return }
        memory.record(selection, replaced: replaced, changeCountBefore: before,
                      changeCountAfter: pasteboard.changeCount)
    }

    private static func selection(in textView: NSTextView) -> SelectionCopy<Contents>.Selection? {
        let range = textView.selectedRange()
        let text = textView.string as NSString
        guard range.length > 0, NSMaxRange(range) <= text.length else { return nil }
        return .init(field: ObjectIdentifier(textView), range: range, text: text.substring(with: range))
    }

    private static func contents(of pasteboard: NSPasteboard) -> Contents {
        (pasteboard.pasteboardItems ?? []).map { item in
            var types: [NSPasteboard.PasteboardType: Data] = [:]
            for type in item.types {
                types[type] = item.data(forType: type)
            }
            return types
        }
    }
}
