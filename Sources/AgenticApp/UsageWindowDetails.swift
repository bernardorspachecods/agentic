import AgenticCore
import Foundation
import SwiftUI

struct UsageWindowDetails: View {
    let window: UsageWindow

    var body: some View {
        Text(Self.resetText(window.resetsAt))
            .textRole(.captionSecondary)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    static func resetText(_ date: Date?, now: Date = Date()) -> String {
        guard let date else { return Strings.resetUnknown }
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
