import Foundation

let claudeUsageSample = """
[{"provider":"claude","source":"claude","rateWindowLabels":{"primary":"Session","secondary":"Weekly"},
  "pace":{"primary":{"willLastToReset":true,"expectedUsedPercent":27,"stage":"farBehind","deltaPercent":-18,"summary":"invented"}},
  "usage":{"updatedAt":"2026-12-14T15:11:51Z","loginMethod":"Invented Plan","accountEmail":"someone@example.invalid",
    "identity":{"providerID":"claude","accountEmail":"someone@example.invalid","loginMethod":"Invented Plan"},
    "dataConfidence":"percentOnly",
    "primary":{"resetDescription":"invented","resetsAt":"2026-12-14T18:50:00Z","usedPercent":9,"windowMinutes":300},
    "secondary":{"resetDescription":"invented","resetsAt":"2026-12-19T15:00:00Z","usedPercent":15,"windowMinutes":10080},
    "tertiary":null,
    "extraRateWindows":[{"title":"Fable only","id":"claude-weekly-scoped-fable",
      "window":{"resetDescription":"invented","resetsAt":"2026-12-19T15:00:00Z","usedPercent":3,"windowMinutes":10080}}]}}]
"""

let antigravityUsageSample = """
[{"provider":"antigravity","source":"cli","rateWindowLabels":{"primary":"Gemini Models","secondary":"Claude and GPT"},
  "usage":{"updatedAt":"2026-12-14T15:12:11Z","identity":{"providerID":"antigravity"},"tertiary":null,
    "primary":{"resetDescription":"invented","resetsAt":"2026-12-14T17:19:46Z","usedPercent":99.72633665893227,"windowMinutes":10080},
    "secondary":{"usedPercent":0,"windowMinutes":300},
    "extraRateWindows":[
      {"title":"Claude/GPT 5-hour","id":"antigravity-quota-summary-3p-5h","window":{"windowMinutes":300,"usedPercent":0}},
      {"title":"Claude/GPT weekly","id":"antigravity-quota-summary-3p-weekly","window":{"windowMinutes":10080,"usedPercent":0}},
      {"title":"Gemini 5-hour","id":"antigravity-quota-summary-gemini-5h",
       "window":{"resetsAt":"2026-12-14T20:12:11Z","usedPercent":2,"windowMinutes":300}},
      {"title":"Gemini weekly","id":"antigravity-quota-summary-gemini-weekly",
       "window":{"resetDescription":"invented","resetsAt":"2026-12-14T17:19:46Z","usedPercent":99.72633665893227,"windowMinutes":10080}}]}}]
"""

let codexExpiredSample = """
[{"provider":"codex","source":"auto","error":{"code":1,"kind":"provider",
  "message":"Codex connection failed: 401 Unauthorized someone@example.invalid"}}]
"""

func claudeSample(primary: String, secondary: String) -> String {
    #"[{"provider":"claude","usage":{"primary":\#(primary),"secondary":\#(secondary)}}]"#
}
