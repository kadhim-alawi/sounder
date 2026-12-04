# How Sounder was built with Kiro

This file lists the Kiro features we used, with links to the files they produced. All facts come from `.kiro/` and the evidence log [`.kiro/evidence/LOG.md`](.kiro/evidence/LOG.md).

## Specs

Eight specs, in the order they were built. All seven use the requirements-first workflow (`.config.kiro`); none is design-first. Two are bugfix specs, which start from `bugfix.md` instead of `requirements.md`.

| Spec | Type | What it delivered |
|---|---|---|
| [morse-core](.kiro/specs/morse-core/) | Feature | The pure Dart engine: ITU-R M.1677-1 code table (43 characters), encoder and strict decoder, with property tests. |
| [morse-core-unique-codes-property](.kiro/specs/morse-core-unique-codes-property/) | Bugfix | Made the REQ-CODE-4 "codes are unique" property check each sampled character against the whole table. |
| [adaptive-timing](.kiro/specs/adaptive-timing/) | Feature | The timing engine: debounce, per-user calibration of press and gap lengths, batch and live decoders, 19 timing properties. |
| [key-screen](.kiro/specs/key-screen/) | Feature | The first usable screen: Space or on-screen key, live decoding, Spell mode with Undo and Clear, Speak with an on-screen fallback. |
| [shorthand-expansion](.kiro/specs/shorthand-expansion/) | Feature | Part A: the Worker's `POST /expand` with Workers AI and the TypeScript validator. Part B: the Expand flow, opt-in notice, candidate list and Dart validator in the app. |
| [expansion-backup-model](.kiro/specs/expansion-backup-model/) | Bugfix | Llama 3.3 70B as a backup when Llama 4 Scout is slow, fails or returns no valid candidate. |
| [first-run-guide](.kiro/specs/first-run-guide/) | Feature | The inline guide for `I W S W P`, the Letters panel, and a disabled Expand that looks and reads as disabled. |
| [visual-identity](.kiro/specs/visual-identity/) | Feature (design-first) | The 'spooky but kind' look: night palette with 7:1 contrast pairs tested, bundled Fraunces and Inter fonts (no font requests to Google), two-column layout, round glowing key that draws Morse as shapes, the ghost guide, Guide and Letters toggles, chosen-candidate state and keyboard focus group for candidates. |

Every acceptance criterion has an ID such as `REQ-TIMING-3`, and every spec records its open decisions with a letter and number (for example K10, E25, G13, Q2) so they can be reviewed. Each spec's `tasks.meta.json` records the property-test status of each task.

Other spec features we used:

- **Analyze Requirements** on morse-core (see "Decisions the specs caught").
- **Task execution by a sub-agent.** [`mcp-in-task.png`](.kiro/evidence/screenshots/mcp-in-task.png) shows a `spec-task-execution` sub-agent running a task and calling the dart MCP server.

## Steering

Three steering files, all with `inclusion: always`:

- [`product.md`](.kiro/steering/product.md): who Sounder is for, how it works, the five design principles, hackathon scope, privacy.
- [`structure.md`](.kiro/steering/structure.md): folders, naming, root files.
- [`tech.md`](.kiro/steering/tech.md): stack, layering rules, banned shortcuts, test commands, performance budgets.

Steering was changed when the facts changed, and the changes are logged:

- 2026-11-22: hosting moved from Netlify to Cloudflare after reading Netlify's pricing; `tech.md` updated.
- 2026-11-24: `tech.md` told Kiro to use the dart MCP server, then to register both `app/` and `packages/morse_core` as roots (commits `871eeac`, `24d6bd4`).
- shorthand-expansion REQ-STEER-1 to REQ-STEER-3 updated `tech.md` and `structure.md` for the Worker, `worker/`, `fixtures/`, `eval/` and the 3 s latency budget, instead of silently overriding them (decisions S1 to S3).
- 2026-11-29: expansion-backup-model task 4 added the backup model to the `tech.md` Backend line, one line changed.

## Hooks

[`engine-guard.json`](.kiro/hooks/engine-guard.json) runs on **Agent Stop**. After each agent turn, if anything under `packages/morse_core` differs from the last commit, it runs `dart test` there and writes the output plus `PASS` or `FAIL` to [`engine-guard.log`](.kiro/evidence/engine-guard.log). Its first run was 86 tests, PASS. The current log ends with 278 tests and PASS.

It replaced a File Save hook. From LOG.md, 2026-11-22: "A File Save hook never fired, including on agent edits in a new session; Kiro docs confirm file triggers ignore manual saves. Isolated it with a marker-file test: Agent Stop fires reliably."

## Slash command via manual steering

On 2026-11-22 we made /log-evidence, a manual-inclusion steering file used as a slash command, as the Kiro docs recommend (LOG.md 2026-11-22). The file was never committed and is no longer on disk, so the command stopped appearing in the / menu. From 2026-11-28 the evidence log was written by hand.

## Dart MCP server

[`.kiro/settings/mcp.json`](.kiro/settings/mcp.json) runs `dart mcp-server`. Kiro used it to:

- look up `flutter_tts` (4.2.5) and `flutter_riverpod` (3.5.0) on pub.dev and run the analyzer on `packages/morse_core` ([`mcp-dart.png`](.kiro/evidence/screenshots/mcp-dart.png), [`mcp-task1.png`](.kiro/evidence/screenshots/mcp-task1.png));
- search the `kiri_check` package source with `rip_grep_packages` during a task ([`mcp-in-task.png`](.kiro/evidence/screenshots/mcp-in-task.png));
- run `analyze_files` on `app/` in first-run-guide tasks 4.1, 4.2 and 6.

The server has no test runner, so `dart test`, `flutter test` and `npm test` were run in the shell, and the log says so each time.

## Decisions the specs caught

- **The REQ-CODE-4 property was too weak.** A sabotage test changed `E` to `..` in `code_table.dart`. Five tests failed, but the unique-codes property passed: it sampled 200 random pairs out of 903, so it rarely hit the one bad pair (E, I). The miss chance was about 80% ((902/903)^200). The bugfix spec made each sampled character be checked against the whole table. With the same mutation the new property fails at seed 1003: `codeFor(E) is "..", shared by 2 entries: E I`. Evidence: [`bugfix.md`](.kiro/specs/morse-core-unique-codes-property/bugfix.md), [`pbt-catches-bug.png`](.kiro/evidence/screenshots/pbt-catches-bug.png), [`bugfix-unique-codes.png`](.kiro/evidence/screenshots/bugfix-unique-codes.png), LOG.md 2026-11-20.
- **Requirement analysis findings.**
  - Analyze Requirements on morse-core found that the glossary counted lowercase letters inside the "43 supported characters". Kiro reworded the definition (LOG.md 2026-11-20).
  - The morse-core design chose kiri_check 1.4.0 over glados (last release Dec 2023), checked on pub.dev, and avoided `String.toUpperCase()` because it turns the Turkish ı into I (LOG.md 2026-11-20).
  - The adaptive-timing design read kiri_check's source, found that filters can loop forever, and built every generator to produce valid inputs directly. It found that REQ-LIVE-6, read literally, contradicts REQ-LIVE-11 (a held dah would split a letter) and proposed a wording fix (LOG.md 2026-11-22).
  - During adaptive-timing task 6.3, Kiro found that the 2^40 µs cap let a valid calibration measure a median above the cap, so `Calibration()` would throw and break REQ-CAL-31 ("never throws"). A new rejection reason, `durationTooLong`, was added with its own requirement and test (LOG.md 2026-11-23).
- **SURPRISE lines from LOG.md, word for word:**
  > 2026-11-24: SURPRISE: key-screen design. Kiro read the Flutter web engine source and proved key, pointer and frame timestamps share the browser's performance.now() clock, then found frame timestamps can lag the previous input event, which LiveDecoder would reject; fixed with a clamp costing at most one frame. Review found D8 would make the speech-failure screen impossible to close by keyboard; fixed with Escape.

  > 2026-11-24: SURPRISE: key-screen task 1. Kiro checked flutter_riverpod 3.5.0 and flutter_tts 4.2.5 on pub.dev through the dart MCP server, then reported its own deviation from steering: the server only had packages/morse_core as a root, so flutter pub get for app/ ran in the shell. Steering updated to register app/ as a root.
- **The spike that chose the model.** Spike 3 compared Workers AI models with real calls. Llama 4 Scout hit 5 of 6 test cases against 2 of 6 for Llama 3.3 70B, so Scout became the primary. 3 of 48 candidates broke the initials rule, so both sides validate. Scout's 2,813 ms median replaced the plan's 1.5 s target with a 3 s budget (shorthand-expansion S3). Evidence: [`spikes/RESULTS.md`](spikes/RESULTS.md), [`spike3-llama.png`](.kiro/evidence/screenshots/spike3-llama.png).
- **The latency measurement that led to the backup-model bugfix.** Latency run 1 on the hosted site had a median of 3,881 ms (200 replies plus one frame), over the 3,000 ms budget, and 4 of 24 requests returned 503 at the 5 s server timeout. Run 2, late at night, met the budget at 2,744 ms with no failures. The result was recorded as a failure, not adjusted. The bugfix spec [`expansion-backup-model`](.kiro/specs/expansion-backup-model/bugfix.md) then started Llama 3.3 70B when Scout has no valid answer after 2.5 s, or at once if Scout fails. Its task 1 ran the bug-condition property on the unfixed code and saw it fail as expected, confirming all three root causes. Evidence: [`eval/expansion_latency.md`](eval/expansion_latency.md), LOG.md 2026-11-28 and 2026-11-29.
- **The fake-timer oracle case.** In expansion-backup-model task 3.6, Property 1 (seed 701007) failed after 68 runs: expected settle time 0 ms, got 1 ms. Kiro traced it to Vitest's fake clock (`@sinonjs/fake-timers`), which moves a 0 ms timer created during a tick to 1 ms. That is a test-clock artifact, not a defect in `race.ts`. Kiro did not change the test on its own and left it for a user decision. The user approved an oracle change: the expected backup time uses 1 ms for a 0 ms delay. Generators, `src/` and every other test stayed unchanged, and both properties then passed (LOG.md 2026-11-29).
- **Approval before touching existing tests.** first-run-guide decisions G10 and G11 limited which existing tests could change. Each change was approved and logged with file, lines and reason (LOG.md 2026-11-29).

## What did not work

- **The pair-sampled uniqueness property** missed a real duplicate code (above).
- **The File Save hook** never fired; it was replaced by the Agent Stop hook (above).
- **Netlify hosting** was dropped after reading its pricing: 300 credits a month, 15 per deploy, all projects paused at the limit (LOG.md 2026-11-22).
- **The first Cloudflare upload** used `app/web` (the template) instead of `app/build/web` (LOG.md 2026-11-22).
- **The first GitHub Actions run** failed because Wrangler 3 needs a script entry point; fixed by pinning Wrangler 4.166.0 (LOG.md 2026-11-22).
- **adaptive-timing task 11.2** aborted mid-run and was "re-dispatched as four smaller runs, each verified before the next" (LOG.md 2026-11-23).
- **The dart MCP server** was not available for the key-screen design, which used the pub.dev API directly. Later it had only `packages/morse_core` as a root, so `flutter pub get` for `app/` ran in the shell. It has no test runner, so every test run went through the shell (LOG.md 2026-11-24, 2026-11-29).
- **Gemma 4 26B and GLM-4.7 Flash** looped in reasoning in the Workers AI playground and gave no answer ([`spike3-reasoning-loop.png`](.kiro/evidence/screenshots/spike3-reasoning-loop.png)).
- **Latency run 1** missed the 3 s budget (above).
- **Adding the guide broke 5 Key screen widget tests.** The real guide store read fails in tests, so the guide panel showed and pushed the key below the test viewport. The fix approved in advance (G11) overrides the store with a mock in the shared helper; no assertion changed (LOG.md 2026-11-29).
- **The "no system voice" check** could not be run in a real browser, because there was no way to remove the system voices on the test PC. That path is covered only by widget tests (LOG.md 2026-11-25).
- The /log-evidence steering file was never committed and was lost; later log entries were written by hand.
