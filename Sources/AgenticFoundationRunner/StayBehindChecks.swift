import AgenticCore

/// `StayBehind`: which windows stay behind for a build channel and its launch arguments, when the owner's app
/// holds them, and which window levels the agent test copy's observer lowers.
func stayBehindChecks() -> [Outcome] {
    let test = BuildChannel(infoValue: "agenttest")
    let owner = BuildChannel(infoValue: "dev")
    let installed = BuildChannel(infoValue: "release")
    let behind = StayBehind.launchArgument
    return [
        expectEqual("stay behind: the agent test copy always stays behind",
                    StayBehind(channel: test, arguments: []), .always),
        expectEqual("stay behind: the agent test copy ignores the argument",
                    StayBehind(channel: test, arguments: [behind]), .always),
        expectEqual("stay behind: the owner's app with the argument stays behind until active",
                    StayBehind(channel: owner, arguments: [behind]), .untilActive),
        expectEqual("stay behind: the installed app with the argument among others stays behind until active",
                    StayBehind(channel: installed, arguments: ["--new-task", behind]), .untilActive),
        expectEqual("stay behind: the owner's app without the argument never stays behind",
                    StayBehind(channel: owner, arguments: []), .never),
        expectEqual("stay behind: a missing channel key without the argument never stays behind",
                    StayBehind(channel: BuildChannel(infoValue: nil), arguments: ["--new-task"]), .never),
        expectEqual("stay behind: the argument must match exactly",
                    StayBehind(channel: owner, arguments: ["--behind=1"]), .never),
        expect("stay behind: always stays behind, before and after activation",
               StayBehind.always.staysBehind(hasBeenActive: false) && StayBehind.always.staysBehind(hasBeenActive: true)),
        expect("stay behind: until active stays behind only before the first activation",
               StayBehind.untilActive.staysBehind(hasBeenActive: false)
                   && !StayBehind.untilActive.staysBehind(hasBeenActive: true)),
        expect("stay behind: never stays behind, before or after activation",
               !StayBehind.never.staysBehind(hasBeenActive: false) && !StayBehind.never.staysBehind(hasBeenActive: true)),
        expectEqual("stay behind: the normal level is 0", StayBehind.normalLevel, 0),
        expectEqual("stay behind: the behind level is one below normal", StayBehind.behindLevel, -1),
        expectEqual("stay behind: the status bar level is 25", StayBehind.statusBarLevel, 25),
        expectEqual("stay behind: the launch argument", StayBehind.launchArgument, "--behind"),
        expect("stay behind: the observer lowers normal and floating windows",
               StayBehind.lowers(level: 0) && StayBehind.lowers(level: 3)),
        expect("stay behind: the observer lowers the behind level itself and the menus' level below the status bar",
               StayBehind.lowers(level: -1) && StayBehind.lowers(level: 24)),
        expect("stay behind: the observer keeps the status bar and the menus above it",
               !StayBehind.lowers(level: 25) && !StayBehind.lowers(level: 101)),
        expect("stay behind: the observer keeps levels below the behind level",
               !StayBehind.lowers(level: -2) && !StayBehind.lowers(level: -20)),
    ]
}
