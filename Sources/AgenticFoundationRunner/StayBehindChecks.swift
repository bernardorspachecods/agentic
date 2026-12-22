import AgenticCore

func stayBehindChecks() -> [Outcome] {
    let test = BuildChannel(infoValue: "agenttest")
    let owner = BuildChannel(infoValue: "dev")
    let installed = BuildChannel(infoValue: "release")
    return [
        expectEqual("stay behind: the agent test copy always stays behind",
                    StayBehind(channel: test), .always),
        expectEqual("stay behind: the owner's app never stays behind",
                    StayBehind(channel: owner), .never),
        expectEqual("stay behind: the installed app never stays behind",
                    StayBehind(channel: installed), .never),
        expectEqual("stay behind: a missing channel key never stays behind",
                    StayBehind(channel: BuildChannel(infoValue: nil)), .never),
        expectEqual("stay behind: the normal level is 0", StayBehind.normalLevel, 0),
        expectEqual("stay behind: the behind level is one below normal", StayBehind.behindLevel, -1),
        expectEqual("stay behind: the status bar level is 25", StayBehind.statusBarLevel, 25),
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
