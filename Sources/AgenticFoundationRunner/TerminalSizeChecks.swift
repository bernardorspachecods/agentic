import AgenticCore

/// `TerminalSize`: the default, both limits on both axes, and the stored-value rule.
func terminalSizeChecks() -> [Outcome] {
    func size(_ columns: Int, _ rows: Int) -> TerminalSize {
        TerminalSize.clamped(columns: columns, rows: rows)
    }
    return [
        expectEqual("terminal size: default is 140 x 40", TerminalSize.default, size(140, 40)),
        expectEqual("terminal size: default columns and rows", [TerminalSize.default.columns, TerminalSize.default.rows], [140, 40]),
        expectEqual("terminal size: column limits are 20...500", [TerminalSize.columnRange.lowerBound, TerminalSize.columnRange.upperBound], [20, 500]),
        expectEqual("terminal size: row limits are 5...200", [TerminalSize.rowRange.lowerBound, TerminalSize.rowRange.upperBound], [5, 200]),
        expectEqual("terminal size: a value inside the limits is kept", size(80, 24), TerminalSize.clamped(columns: 80, rows: 24)),
        expectEqual("terminal size: columns below the minimum go to 20", size(19, 40).columns, 20),
        expectEqual("terminal size: columns at the minimum stay", size(20, 40).columns, 20),
        expectEqual("terminal size: columns at the maximum stay", size(500, 40).columns, 500),
        expectEqual("terminal size: columns above the maximum go to 500", size(501, 40).columns, 500),
        expectEqual("terminal size: rows below the minimum go to 5", size(140, 4).rows, 5),
        expectEqual("terminal size: rows at the minimum stay", size(140, 5).rows, 5),
        expectEqual("terminal size: rows at the maximum stay", size(140, 200).rows, 200),
        expectEqual("terminal size: rows above the maximum go to 200", size(140, 201).rows, 200),
        expectEqual("terminal size: zero columns and rows go to the minimums", size(0, 0), size(20, 5)),
        expectEqual("terminal size: negative values go to the minimums", size(-140, -40), size(20, 5)),
        expectEqual("terminal size: huge values go to the maximums", size(Int.max, Int.max), size(500, 200)),
        expectEqual("terminal size: the most negative values go to the minimums", size(Int.min, Int.min), size(20, 5)),
        expectEqual("terminal size: resolved with nothing stored is the default",
                    TerminalSize.resolved(columns: nil, rows: nil), TerminalSize.default),
        expectEqual("terminal size: resolved fills only the missing axis",
                    TerminalSize.resolved(columns: 90, rows: nil), size(90, 40)),
        expectEqual("terminal size: resolved clamps stored values",
                    TerminalSize.resolved(columns: 0, rows: 9999), size(20, 200)),
    ]
}
