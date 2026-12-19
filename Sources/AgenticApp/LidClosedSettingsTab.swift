import AgenticCore
import SwiftUI

struct LidClosedSettingsTab: View {
    @Environment(LidClosedModel.self) private var lidClosed

    var body: some View {
        let model = Bindable(lidClosed)
        Form {
            Section {
                Toggle(Strings.lidClosedToggle, isOn: Binding(get: { lidClosed.isOn }, set: { lidClosed.setOn($0) }))
                    .disabled(lidClosed.isSettingUp)
            } footer: {
                VStack(alignment: .leading) {
                    Text(Strings.lidClosedFooter)
                    if lidClosed.failed || lidClosed.setupFailed {
                        Text(Strings.lidClosedFailed)
                    } else if case .paused(let pause) = lidClosed.decision {
                        Text(Self.pauseText(pause))
                    }
                }
            }
            Section {
                Toggle(Strings.lidClosedWorksOnBattery, isOn: model.worksOnBattery)
                Picker(Strings.lidClosedLimitLabel, selection: model.batteryLimit) {
                    ForEach(LidClosedBatteryLimit.allCases, id: \.self) { limit in
                        Text(Self.limitText(limit)).tag(limit)
                    }
                }
            }
            Section {
                Picker(Strings.lidClosedWakeLabel, selection: model.wake) {
                    Text(Strings.lidClosedWakeUntilOff).tag(LidClosedWake.untilOff)
                    Text(Strings.lidClosedWakeWhileWorking).tag(LidClosedWake.whileWorking)
                }
                .pickerStyle(.radioGroup)
            } footer: {
                Text(Strings.lidClosedWakeCaption(seconds: Int(LidClosed.idleGrace)))
            }
        }
        .formStyle(.grouped)
        .scrollDisabled(true)
        .fixedSize(horizontal: false, vertical: true)
        .navigationTitle(SettingsTab.lidClosed.title)
    }

    private static func limitText(_ limit: LidClosedBatteryLimit) -> String {
        limit == .never ? Strings.lidClosedLimitNever : Strings.lidClosedLimitPercent(limit.rawValue)
    }

    private static func pauseText(_ pause: LidClosedPause) -> String {
        switch pause {
        case .onBattery: Strings.lidClosedPausedOnBattery
        case .lowBattery: Strings.lidClosedPausedLowBattery
        case .notWorking: Strings.lidClosedPausedNotWorking
        }
    }
}
