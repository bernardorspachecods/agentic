import Foundation

/// Sanitized samples in the shape CodexBar prints. Every number, date and label is invented; no
/// real output is copied here.
let sanitizedUsageSample = """
[
  { "provider": "codex",
    "rateWindowLabels": { "primary": "Session", "secondary": "Weekly" },
    "pace": { "primary":   { "deltaPercent": -12, "expectedUsedPercent": 40, "stage": "invented", "summary": "invented", "willLastToReset": true },
              "secondary": { "deltaPercent": 25, "etaSeconds": 90000, "expectedUsedPercent": 30, "stage": "invented", "summary": "invented", "willLastToReset": false } },
    "usage": { "dataConfidence": "exact",
               "primary":   { "usedPercent": 28, "resetsAt": "2026-12-01T05:00:00Z", "windowMinutes": 300, "resetDescription": "invented" },
               "secondary": { "usedPercent": 55, "resetsAt": "2026-12-05T12:30:00Z", "windowMinutes": 10080, "resetDescription": "invented" },
               "tertiary": null,
               "updatedAt": "2026-11-30T04:00:00Z" },
    "someFutureKey": { "anything": [1, 2, 3] } },
  { "provider": "claude",
    "pace": { "secondary": { "deltaPercent": -16, "expectedUsedPercent": 64, "stage": "invented", "summary": "invented", "willLastToReset": true } },
    "usage": { "dataConfidence": "percentOnly",
               "extraRateWindows": [ { "id": "invented-window-id", "title": "Invented only",
                                       "window": { "usedPercent": 2, "resetsAt": "2026-12-03T14:00:00Z", "windowMinutes": 10080 } } ],
               "primary":   { "usedPercent": 0, "resetsAt": "2026-11-30T06:00:00Z", "windowMinutes": 300 },
               "secondary": { "usedPercent": 48, "resetsAt": "2026-12-03T14:00:00Z", "windowMinutes": 10080 },
               "tertiary": null,
               "updatedAt": "2026-11-30T04:00:00Z" } }
]
"""

/// A sample that carries personal fields, as the real output does. The parser must ignore them.
let sampleWithPersonalFields = """
[
  { "provider": "codex",
    "account": { "accountEmail": "someone@example.invalid", "plan": "Invented Plan", "accountId": "invented-account" },
    "credits": { "remaining": 12345, "grants": [ { "id": "invented-grant", "amount": 99 } ] },
    "version": "0.0.0-invented",
    "usage": { "dataConfidence": "exact",
               "primary": { "usedPercent": 7, "resetsAt": "2026-12-01T05:00:00Z", "windowMinutes": 300, "resetDescription": "invented" },
               "secondary": { "usedPercent": 9, "resetsAt": "2026-12-05T12:30:00Z", "windowMinutes": 10080, "resetDescription": "invented" },
               "updatedAt": "2026-11-30T04:00:00Z" },
    "pace": { "secondary": { "deltaPercent": -3, "expectedUsedPercent": 11, "willLastToReset": true } } }
]
"""

/// Bad elements mixed with good ones: each bad element is skipped or loses only its own field.
let messyUsageSample = """
[
  { "usage": { "primary": { "usedPercent": 1, "resetsAt": "2026-12-01T05:00:00Z", "windowMinutes": 300 } } },
  "not an object",
  { "provider": "codex" },
  { "provider": "invented-tool",
    "usage": { "primary": { "usedPercent": 3, "resetsAt": "2026-12-01T05:00:00Z", "windowMinutes": 300 } } },
  { "provider": "claude",
    "usage": { "dataConfidence": "exact",
               "primary": { "usedPercent": 150, "resetsAt": "2026-12-01T05:00:00Z", "windowMinutes": 300 },
               "secondary": { "usedPercent": 10, "resetsAt": "not a date", "windowMinutes": 10080 } },
    "pace": { "secondary": { "expectedUsedPercent": 10, "willLastToReset": true } } },
  { "provider": "codex",
    "usage": { "primary": { "usedPercent": 4, "resetsAt": "2026-12-01T05:00:00Z", "windowMinutes": 300 } },
    "pace": { "primary": { "deltaPercent": 5, "expectedUsedPercent": 10 } } }
]
"""

/// A provider that failed, in the shape CodexBar prints it. The message is invented.
let codexErrorElement = """
[ { "provider": "codex", "source": "invented",
    "error": { "kind": "provider", "code": 1, "message": "invented failure" } } ]
"""

/// What CodexBar prints, with exit status 1, when Codex fails and Claude succeeds.
let partialUsageSample = """
[
  { "provider": "codex", "source": "invented",
    "error": { "kind": "provider", "code": 1, "message": "invented failure" } },
  { "provider": "claude",
    "usage": { "primary":   { "usedPercent": 10, "resetsAt": "2026-11-30T06:00:00Z", "windowMinutes": 300 },
               "secondary": { "usedPercent": 20, "resetsAt": "2026-12-03T14:00:00Z", "windowMinutes": 10080 } } }
]
"""
