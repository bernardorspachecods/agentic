import AgenticCore
import Foundation
import SwiftUI

/// The details of one window, in secondary style: when it resets. Used by the expanded rows and by
/// the popover's extra windows, so this wording exists once.
struct UsageWindowDetails: View {
    let window: UsageWindow

    var body: some View {
        Text(Self.resetText(window.resetsAt))
            .font(.caption)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// The reset line. The choice of form and the duration are pure (`ResetForm`, `UsageFormat`);
    /// only the absolute time is formatted here, in the user's locale and time zone.
    static func resetText(_ date: Date, now: Date = Date()) -> String {
        let seconds = date.timeIntervalSince(now)
        let isSameDay = Calendar.current.isDate(date, inSameDayAs: now)
        switch ResetForm(secondsUntilReset: seconds, isSameDay: isSameDay) {
        case .now:
            return Strings.resetNow
        case .sameDay:
            return Strings.resetLine(
                in: UsageFormat.duration(seconds: seconds),
                absolute: date.formatted(date: .omitted, time: .shortened)
            )
        case .otherDay:
            return Strings.resetLine(
                in: UsageFormat.duration(seconds: seconds),
                absolute: date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day().hour().minute())
            )
        }
    }
}
