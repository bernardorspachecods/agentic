---
bkf: document
description: "What the usage footer shows: the Claude and Codex session and weekly usage from the CodexBar command line, the pace captions, each failure state, the refresh rules, and the known gaps."
tags: [behavior, usage, codexbar]
---

# Usage footer

The sidebar ends with a footer that shows how much of the Claude and Codex usage is spent. It is the same in both modes, Notas and Repos. The numbers are CodexBar's, read through its command line; Agentic computes nothing from the provider itself.

## What it shows

- Two rows, Claude then Codex. Each row has its name and two bars, "Sessão" (the 5 h session window) and "Semana" (the weekly window), with the spent percentage as a whole number. A bar is clamped to 0 to 100; the number is not.
- Under a bar with a pace, one caption in European Portuguese, written by the app from the numbers:
  - "31% acima do esperado" when more is spent than expected by now;
  - "16% abaixo do esperado" when less is spent;
  - "no esperado" when the difference rounds to 0.
  All captions speak of what is spent, never of what is left.
- When the pace will not last to the reset, the caption gets "· esgota em 1 d 8 h", and that gauge and its caption turn to the warning color. A pace that is above expectation but will last to the reset stays in the secondary color.
- A window without a pace (the session of Claude, for example) shows no caption.
- Colors are system colors only.

## Details

Clicking a provider's name opens a popover with, for each window:

- the spent percentage and the expected one ("gasto 53% · esperado 22%");
- the pace as a sentence ("gastaste 31% acima do esperado; ao ritmo atual esgota em 1 d 8 h, antes do reset");
- the reset, relative and absolute, in the user's locale;
- the extra windows CodexBar reports (for example a model-scoped weekly limit), with their percentage and reset;
- "Estimativa" when CodexBar does not report the data as exact;
- an "Atualizar" button.

## States

Each state is visible; none is silent.

- **CodexBar not installed**: the footer shows "CodexBar não instalado" and a button that opens https://codexbar.app/ in the browser.
- **Command failed, timed out, unrecognized output or no known provider**: the footer shows "Uso indisponível". Its popover gives the reason: the exit code for a failed command, "O comando do CodexBar não respondeu a tempo." for a timeout, and a message for the other two. The last good values stay above the line when there are any.
- **No data yet**: a progress indicator with "A ler o uso…".
- **Provider missing from the result** (not set up in CodexBar): that row shows "Não configurado no CodexBar".

The text CodexBar writes to explain a failure is never shown, because it may contain account text.

## When it refreshes

- Once when the window appears, and again when the app becomes active, if the last refresh is at least 5 minutes old.
- Every 5 minutes while the app is active. When the app resigns active, the timer stops; nothing polls while the app is inactive.
- "Atualizar" in a popover, if the last refresh started more than 30 seconds ago.
- One fetch at a time. While a fetch runs, the previous values stay on screen.

The fetch runs off the main thread. The refresh rules are `UsageThrottle` in Core, and every path asks it first.

## Where the numbers come from and what they are

- The command is `codexbar usage --provider both --json`, run by the app with the CodexBar executable found in the usual install locations. Agentic does not read CodexBar's configuration, credentials, cookies or keychain. Account identity, plan and credit fields in the output are not decoded and never reach the screen, storage or logs.
- The percentages, reset times and pace figures are CodexBar's. The pace captions are Agentic's words for those numbers.

## Known gaps

- Depends on CodexBar being installed and configured with Claude and Codex. Without it the footer shows only the states above.
- The output format is not a contract. It was verified against CodexBar 0.84.0; a different version may change the fields, and then the footer shows "Uso indisponível" or a missing provider rather than a guess.
- Each refresh is a network call made by CodexBar.
- The numbers can be a few minutes old, because CodexBar reports its own last fetch.
- The popover's reset times use the system's relative-date words, so their language follows the system locale.
- The footer has no automated test; see [verification](/docs/technical/verification.md).
