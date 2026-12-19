import AgenticCore
import Foundation
import IOKit
import IOKit.ps

enum LidClosedSystem {
    static func sleepState() -> SleepState? {
        let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("IOPMrootDomain"))
        guard service != IO_OBJECT_NULL else { return nil }
        defer { IOObjectRelease(service) }
        func flag(_ key: String) -> Bool {
            let value = IORegistryEntryCreateCFProperty(service, key as CFString, kCFAllocatorDefault, 0)
            return (value?.takeRetainedValue() as? Bool) ?? false
        }
        return SleepState(
            sleepDisabled: flag("SleepDisabled"),
            lidClosed: flag("AppleClamshellState"),
            lidCausesSleep: flag("AppleClamshellCausesSleep")
        )
    }

    static func powerSource() -> PowerSource {
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue() else { return .charger }
        let providing = IOPSGetProvidingPowerSourceType(info).takeUnretainedValue() as String
        guard providing == kIOPSBatteryPowerValue else { return .charger }
        return .battery(percent: batteryPercent(info))
    }

    private static func batteryPercent(_ info: CFTypeRef) -> Int? {
        guard let sources = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef],
              let source = sources.first,
              let description = IOPSGetPowerSourceDescription(info, source)?.takeUnretainedValue() as? [String: Any],
              let current = description[kIOPSCurrentCapacityKey] as? Int,
              let maximum = description[kIOPSMaxCapacityKey] as? Int, maximum > 0
        else { return nil }
        return current * 100 / maximum
    }
}
