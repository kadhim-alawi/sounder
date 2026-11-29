# Implementation Plan: expansion-backup-model

## Overview

This bugfix adds the Backup_Model `@cf/meta/llama-3.3-70b-instruct-fp8-fast` to `POST /expand` behind the Primary_Model `@cf/meta/llama-4-scout-17b-16e-instruct`, as described in `design.md`. The order follows the bug condition methodology:

1. Task 1 writes the Property 1 bug condition test and runs it on the unfixed code, where it must fail.
2. Task 2 writes the Property 2 preservation test and runs it on the unfixed code, where it must pass.
3. Task 3 applies the fix, adds the example tests and Property 3, and re-runs Properties 1 and 2.
4. Task 4 updates the steering line. Task 5 is the checkpoint. Task 6 records Run 3 after the user deploys and measures.

Conventions for every task:

- Every test description begins with its requirement IDs and a colon, for example `REQ-BACKUP-14, REQ-BACKUP-4: ...` (REQ-BACKUP-16, REQ-WORKERTEST-6). Every new public declaration has a doc comment citing at least one requirement ID.
- Every model in a test is a `MockModelCaller` or `MockAi`. No test calls the real AI_Binding or the network (REQ-BACKUP-13, REQ-WORKERTEST-2).
- Nothing logs a Token, a Candidate, a request body, a Model reply, a header value or an IP address. In the Worker only `log.ts` calls `console` (REQ-LOG-3).
- The three fast-check properties use `fc.assert(fc.asyncProperty(...), { seed, numRuns: 100 })` with seeds `701007`, `702007` and `703007`, the tag comment `// Feature: expansion-backup-model, Property N: <title>`, and generators that meet their preconditions by construction, with no `fc.pre` and no `.filter` (REQ-BACKUP-15).
- Fake timers are `vi.useFakeTimers({ toFake: ["setTimeout", "clearTimeout", "Date"], now: 0 })`, restored with `vi.useRealTimers()` in `afterEach` or a `finally`.
- REQ-BACKUP-17: existing tests change only as listed in the design's "Existing tests that change" table (task 3.6). If any other existing test fails, stop, do not edit that test, and report the failure. Every changed test is recorded with its reason in `.kiro/evidence/LOG.md`.
- Files that must not change: `wrangler.jsonc`, `.github/workflows/deploy.yml`, `worker/src/env.ts`, `worker/src/reply.ts`, `worker/src/validator.ts`, `worker/src/request.ts`, `fixtures/`, `worker/package.json`, and everything under `app/` (3.5, 3.7, 3.8, 3.9).
- A task is done only when its cited tests pass with `cd worker && npm test` (`tsc --noEmit && vitest run`), except tasks 1 and 2, which run on unfixed code as stated.

## Tasks

- [x] 1. Write the bug condition exploration test
  - **Property 1: Bug Condition** - Backup race for slow, failing or empty primary
  - **CRITICAL**: This test MUST FAIL on unfixed code. The failure confirms the bug exists
  - **DO NOT attempt to fix the test or the code when it fails**
  - **NOTE**: This test encodes the expected behavior. It validates the fix when it passes after task 3
  - **GOAL**: Surface counterexamples that show the backup is never tried
  - Test support first, additive only, in `worker/test/support/mocks.ts`: add `MockModelBehaviour` kinds `{ kind: "after"; ms: number; reply: unknown }` and `{ kind: "afterReject"; ms: number }` (both through `setTimeout`, both ignoring the abort signal), and `MockModelCall.at` set from `Date.now()` when the call is made. Existing tests do not read `at`
  - Create `worker/test/backup_race.test.ts` with the design's shared setup: `raceHarness(primary, backup)` (a `MockRateLimiter(20)`, both mocks, a `now` that counts 1 ms per read, a captured `log` array), `startExpand(h)` with the five-Token request `I W S W P` that records `settledAt` and advances by 0 ms up to 100 times until `primary.calls.length === 1`, and the fixtures `PRIMARY_WIN`, `BACKUP_WIN` and `ZERO_VALID`
  - Write the Oracle `expectedRace(schedule)` exactly as the design's Fix Checking pseudocode, including `backupStart`, the `counts(at) := at < 5000` rule (Q1), the primary tie rule (Q5) and `settleAt` (REQ-BACKUP-9, REQ-BACKUP-10)
  - Write the generators `msArb`, `ALL_MS`, `anyOutcomeArb` and `bugPrimaryArb` exactly as in the design
  - Write Property 1 with seed `701007`: `fc.record({ primary: bugPrimaryArb, backup: anyOutcomeArb })`. Bug condition: `isBugCondition(X) = NOT (X.primary.kind = valid AND X.primary.t < 2500)`. Expected behavior: the result equals `expectedRace(schedule)`; `backup.calls.length` is 1 when `backupStart ≤ settleAt`, with `backup.calls[0].at = backupStartTime(X)`; `primary.calls.length = 1` at fake time 0; both calls got `buildMessages(["I","W","S","W","P"])`; after advancing to 6,001 ms there is exactly one log line with the expected `status`, `candidateCount`, `tokenCount = 5` and `model`; a started call's signal is aborted exactly when it had not Finished at the decision; `vi.getTimerCount()` is 0; headers match REQ-EXPAND-11
  - On unfixed code `ExpandDeps` has no `backupModelCaller`, so pass it with a cast (as the design's exploratory test plan says) and run only this file: `cd worker && npx vitest run test/backup_race.test.ts`. The full `npm test` is not expected to pass at this step
  - Also run the design's four exploratory cases once in a scratch test (never-answering primary, primary throwing at 300 ms, primary 0-valid at 800 ms, primary valid at 4,200 ms with backup valid after 500 ms) and delete the scratch test afterwards. Do not commit it
  - **EXPECTED OUTCOME**: Property 1 FAILS. Expected counterexamples: the backup mock records 0 calls, 503 at 5,000 ms for a never-answering primary, 503 at 300 ms for a throwing primary, 200 `[]` at 800 ms for a 0-valid primary
  - Record the shrunk counterexample and the four scratch results in `.kiro/evidence/LOG.md`, and say which root causes (1 to 3 in the design) they confirm or refute. If a result refutes a cause, stop and report before task 3
  - Mark the task complete when the test is written, run, and the failure is recorded
  - _Requirements: 1.1, 1.2, 1.3, 1.4, 2.1, 2.2, 2.3, 2.4, 2.5, 2.6, 2.7, 2.8, 2.9, 2.10, 2.11, 2.12, 2.15 (REQ-BACKUP-1 to REQ-BACKUP-12, REQ-BACKUP-15)_

- [x] 2. Write the preservation property test (BEFORE implementing the fix)
  - **Property 2: Preservation** - Fast primary and pre-model rejections unchanged
  - **IMPORTANT**: Follow the observation-first methodology
  - Observe on unfixed code: a primary that resolves to a Winning_Reply at `t < 2500` gives 200 with `processReply(reply, tokens)` at fake time `t`, one Model call, and a log of `{ status: 200, tokenCount: 5, candidateCount: 1 }`. Record the observation in `.kiro/evidence/LOG.md`
  - Add `fastPrimaryArb` exactly as in the design (`valid`, `ms` from `msArb(0, 2499, [0, 1, 2498, 2499])`) to `backup_race.test.ts`
  - Write Property 2 with seed `702007`: `fc.record({ primary: fastPrimaryArb, backup: anyOutcomeArb })`. Non-bug condition: `isBugCondition(X)` is false. Assert 200 with the primary's Candidates at `primary.ms`, exactly one Model call, `backup.calls.length = 0` after advancing to 6,001 ms, one log line matching `{ status: 200, tokenCount: 5, candidateCount: 1 }`, and headers as REQ-EXPAND-11
  - The `model: "primary"` log assertion cannot pass on unfixed code because the field does not exist yet. It is added to this same property in task 3.10, and that is the only edit allowed to it
  - Run on unfixed code: `cd worker && npx vitest run test/backup_race.test.ts -t "Property 2"` (or the description prefix), and run the existing suite `cd worker && npm test` with `backup_race.test.ts` excluded or Property 1 noted as the expected failure
  - **EXPECTED OUTCOME**: Property 2 PASSES, and every existing test in `expand.test.ts`, `log.test.ts`, `index.test.ts`, `config.test.ts`, `reply.test.ts`, `request.test.ts`, `validator.test.ts` and `fixture_coverage.test.ts` passes, including the 405, 429, 415, 413 and 400 rejection tests and the "21st request returns 429" test
  - Mark the task complete when the test is written, run, and passing on unfixed code
  - _Requirements: 3.1, 3.2, 3.3, 3.4, 3.5, 3.6 (REQ-EXPAND-1 to REQ-EXPAND-7, REQ-EXPAND-11, REQ-REPLY-1 to REQ-REPLY-4, REQ-LOG-3)_

- [x] 3. Fix: add the Backup_Model race to `POST /expand`

  - [x] 3.1 Add the Backup_Model id and the model parameter
    - `worker/src/prompt.ts`: add `export const BACKUP_MODEL_ID = "@cf/meta/llama-3.3-70b-instruct-fp8-fast";` with a doc comment citing REQ-BACKUP-2. Keep `MODEL_ID`, its value and name, and document it as the Primary_Model (REQ-BACKUP-1). `TEMPERATURE`, `MAX_TOKENS`, `SYSTEM_PROMPT` and `buildMessages` do not change
    - `worker/src/model.ts`: change the signature to `workersAiModelCaller(ai: Ai, model: string = MODEL_ID): ModelCaller` and call `loose.run(model, { messages, temperature: TEMPERATURE, max_tokens: MAX_TOKENS }, { signal })`, still with no `response_format` and no `tags`
    - Remove `callModelWithTimeout` and `ModelOutcome` from `model.ts` (D2; R5 found no other users)
    - _Bug_Condition: isBugCondition(X) = NOT (X.primary.kind = valid AND X.primary.t < 2500)_
    - _Expected_Behavior: both calls use the same messages, temperature 0.2 and max_tokens 200_
    - _Preservation: `workersAiModelCaller(ai)` still defaults to `MODEL_ID`, so the existing REQ-EXPAND-8 caller test is unchanged_
    - _Requirements: 2.1, 2.2 (REQ-BACKUP-1, REQ-BACKUP-2)_

  - [x] 3.2 Implement `raceModels` in `worker/src/race.ts`
    - New file exporting `ModelSource`, `RaceOutcome`, `RaceTiming` and `raceModels(primary, backup, tokens, timing)` with the types in the design
    - Follow the design's algorithm: create the deadline timer first, then the backup timer, then start the Primary_Call (D3); wrap each call as `(async () => caller(messages, signal))()` with both a fulfilment and a rejection handler (D5); pass each Reply through `processReply(reply, tokens)` once (D4); `afterNoWin` starts the backup for a primary Failure or 0-valid Reply, otherwise decides when both have Finished; `startBackup` runs at most once and never after decision; `decide` sets `decided`, clears both timers and aborts every started, unfinished call
    - Uses only `setTimeout`, `clearTimeout`, `AbortController`, `buildMessages` and `processReply`. No clock, no I/O, no logging, and it keeps no reply, Candidate or error after it resolves
    - Doc comments cite REQ-BACKUP-3 to REQ-BACKUP-11
    - _Bug_Condition: isBugCondition(X) from design; backupStartTime(X) = X.primary.t when the primary fails or is 0-valid before 2,500 ms, else 2,500_
    - _Expected_Behavior: expectedRace(schedule) from the design's Fix Checking pseudocode_
    - _Preservation: a primary Winning_Reply before 2,500 ms decides at once, clears the backup timer and makes no Backup_Call_
    - _Requirements: 2.3, 2.4, 2.5, 2.6, 2.7, 2.8, 2.9, 2.10, 2.11 (REQ-BACKUP-3 to REQ-BACKUP-11)_

  - [x] 3.3 Add the `model` log field in `worker/src/log.ts`
    - Add `export type LogModel = "primary" | "backup" | "none";` and `model: LogModel` to `ExpandLogEntry`
    - `consoleLog` writes `{ event, status, latencyMs, tokenCount, candidateCount, model: e.model }`, built from named fields and never by spreading `e`
    - Update the file header and doc comments from "four numbers" to "four numbers and the `model` field"
    - _Expected_Behavior: exactly six log keys; `model` is a closed union, not user content (D7)_
    - _Preservation: REQ-LOG-3 unchanged; only `log.ts` calls `console`_
    - _Requirements: 2.12, 3.6 (REQ-BACKUP-12, REQ-LOG-3)_

  - [x] 3.4 Use the race in `handleExpand` (`worker/src/expand.ts`)
    - `ExpandDeps` gains the required `backupModelCaller: ModelCaller`; document `modelCaller` as the Primary_Model (REQ-BACKUP-13)
    - Keep `MODEL_TIMEOUT_MS = 5000`, documented as the shared deadline from t0 (REQ-BACKUP-9); add `BACKUP_START_MS = 2500` (REQ-BACKUP-3)
    - Replace step 6 with the design's `raceModels` call: `unavailable` → 503 `model_unavailable`; `empty` → 200 `{"candidates":[]}` with `model: "none"`; `winner` → 200 with its Candidates and `model` set to its source
    - `finish` gains a `model: LogModel` argument; `fail` always passes `"none"` (Q4)
    - Steps 1 to 5 (the E9 checks and the single Rate_Limiter call before the body is read) do not change
    - Doc comments cite REQ-BACKUP-1, REQ-BACKUP-7, REQ-BACKUP-9, REQ-BACKUP-10 and REQ-BACKUP-12
    - _Bug_Condition: isBugCondition(X) from design_
    - _Expected_Behavior: expectedRace(schedule) mapped to status, body and `model`_
    - _Preservation: 3.1 to 3.4; same E9 order, headers and error bodies_
    - _Requirements: 2.7, 2.9, 2.10, 2.12, 2.13, 3.2, 3.3, 3.4 (REQ-BACKUP-7, REQ-BACKUP-9, REQ-BACKUP-10, REQ-BACKUP-12, REQ-BACKUP-13)_

  - [x] 3.5 Wire both callers in `worker/src/index.ts`
    - Pass `modelCaller: workersAiModelCaller(env.AI)` and `backupModelCaller: workersAiModelCaller(env.AI, BACKUP_MODEL_ID)`, both from the one `AI` binding
    - `env.ts` and `wrangler.jsonc` do not change; routing for other paths does not change
    - _Preservation: 3.7 (REQ-ROUTE-1 to REQ-ROUTE-5, `wrangler.jsonc` byte for byte)_
    - _Requirements: 2.13, 3.7 (REQ-BACKUP-13)_

  - [x] 3.6 Make the listed existing-test changes only (REQ-BACKUP-17)
    - `worker/test/expand.test.ts`, `Harness` and `harness()`: add `backup: MockModelCaller` built as `new MockModelCaller({ kind: "reject" })` and `backupModelCaller: backup.caller` in `deps`. No test body changes. Reason: `ExpandDeps.backupModelCaller` is required, so `tsc --noEmit` fails without it (Q7)
    - `worker/test/log.test.ts`, test body: build `const backup = new MockModelCaller({ kind: "reject" })` and set `backupModelCaller: backup.caller`. Reason: same (Q7)
    - `worker/test/log.test.ts`, `LOG_KEYS`: becomes `["candidateCount", "event", "latencyMs", "model", "status", "tokenCount"]`. Reason: REQ-LOG-2's exact key list is amended by REQ-BACKUP-12
    - `worker/test/support/mocks.ts`: the additive changes from task 1 only
    - Record each changed test and its reason in `.kiro/evidence/LOG.md`
    - Run `cd worker && npm test`. If any existing test other than these fails, stop, do not edit it, and report it with its failure message
    - _Preservation: every other existing assertion is kept, including "REQ-EXPAND-8: one Model call…", the REQ-EXPAND-9 503 tests and the REQ-EXPAND-10 empty-list test, for the reasons in the design_
    - _Requirements: 2.16, 2.17, 3.10 (REQ-BACKUP-16, REQ-BACKUP-17, REQ-WORKERTEST-1 to REQ-WORKERTEST-6)_

  - [x] 3.7 Write the example tests in `worker/test/backup_race.test.ts`
    - The 14 examples in the design's Unit Tests list, each with its exact schedule, times and `model` log check:
      1. fast primary, 200 at 400 ms, no Backup_Call by 6,000 ms, `model: "primary"`
      2. primary never, backup after 600 ms: 0 backup calls at 2,499 ms, 1 at 2,500 ms with `at = 2500`, 200 from the backup at 3,100 ms, primary signal aborted, `model: "backup"`
      3. primary rejects at 300 ms: backup `at = 300`, 200 from the backup at 800 ms
      4. primary 0-valid at 700 ms, backup never: backup `at = 700` (not 2,500), nothing settled at 4,999 ms, 200 `[]` at 5,000 ms, backup signal aborted, `model: "none"`
      5. primary 0-valid at 700 ms, backup wins after 900 ms: 200 from the backup at 1,600 ms
      6. both 0-valid: 200 `[]` at 1,600 ms, `candidateCount: 0`, `model: "none"`
      7. both fail (200 ms, then 100 ms): 503 at 300 ms, before 5,000 ms (Q10)
      8. both never: nothing at 4,999 ms, 503 at 5,000 ms, both signals aborted, `vi.getTimerCount()` 0
      9. primary valid at exactly 5,000 ms, backup never: 503 at 5,000 ms, one log line (Q1)
      10. tie at 3,000 ms: the primary's Candidates, `model: "primary"` (Q5)
      11. primary rejects at 3,000 ms after the backup started: one Backup_Call, 200 from the backup at 3,500 ms (Q3)
      12. late primary result at 4,500 ms after a backup win at 3,500 ms: one log line and the same body at 6,000 ms
      13. `workersAiModelCaller(mockAi.asAi(), BACKUP_MODEL_ID)`: one `run` with the Backup_Model id, inputs exactly `{ messages, temperature: 0.2, max_tokens: 200 }`, options exactly `{ signal }`
      14. `consoleLog` writes exactly the six keys, and a 400 from the E9 checks calls neither mock and logs `model: "none"`
    - The entry-point wiring test: `worker.fetch` from `src/index.ts` with an `Env` whose `AI` is a `MockAi` giving a 0-valid reply; `MockAi.runs` holds the Primary_Model first and then the Backup_Model with the same inputs
    - Description prefixes as in the design, for example `REQ-BACKUP-14, REQ-BACKUP-4:`
    - _Requirements: 2.2, 2.12, 2.13, 2.14, 2.16, 3.7 (REQ-BACKUP-2, REQ-BACKUP-12, REQ-BACKUP-13, REQ-BACKUP-14, REQ-BACKUP-16)_

  - [x] 3.8 Write Property 3, the full-schedule race oracle
    - **Property 3: Full-schedule race oracle**
    - Seed `703007`, `numRuns: 100`, `fc.record({ primary: anyOutcomeArb, backup: anyOutcomeArb })` over the whole outcome space
    - Assert: the result equals `expectedRace(schedule)`; status is 503 exactly when no call produced a Reply before 5,000 ms; a 200 with Candidates holds the earliest Winning_Reply's output, primary on a tie; `backup.calls.length ≤ 1`; if `backup.calls[0].at < 2500` then the primary had Finished without a Winning_Reply at exactly that time; `settledAt ≤ 5000`
    - **Validates: Requirements 2.5, 2.7, 2.9, 2.10, 2.15** (REQ-BACKUP-5, REQ-BACKUP-7, REQ-BACKUP-9, REQ-BACKUP-10, REQ-BACKUP-15)

  - [x] 3.9 Verify the bug condition exploration test now passes
    - **Property 1: Expected Behavior** - Backup race for slow, failing or empty primary
    - **IMPORTANT**: Re-run the SAME test from task 1. Do NOT write a new test
    - Remove the cast on `backupModelCaller` now that `ExpandDeps` declares it; make no other change to the test
    - Run `cd worker && npm test`
    - **EXPECTED OUTCOME**: Property 1 PASSES (confirms the bug is fixed)
    - _Requirements: 2.1 to 2.12, 2.15 (Expected Behavior Properties from design)_

  - [x] 3.10 Verify the preservation test still passes
    - **Property 2: Preservation** - Fast primary and pre-model rejections unchanged
    - **IMPORTANT**: Re-run the SAME test from task 2. Do NOT write a new test. The only allowed edit is adding `model: "primary"` to its log assertion, which task 2 deferred because the field did not exist
    - Run `cd worker && npm test`
    - **EXPECTED OUTCOME**: Property 2 PASSES and every existing test still passes (confirms no regressions)
    - _Requirements: 3.1, 3.2, 3.3, 3.4, 3.5, 3.6_

- [x] 4. Update the steering line in `.kiro/steering/tech.md`
  - Replace the Backend line with the exact text in the design: "Backend: One Cloudflare Worker, `sounder`, with code in `worker/`. It serves the web build as static assets and handles `POST /expand`, which calls Workers AI (`@cf/meta/llama-4-scout-17b-16e-instruct`, with `@cf/meta/llama-3.3-70b-instruct-fp8-fast` as a backup when Scout is slow or fails). Config is the root `wrangler.jsonc`."
  - Change no other line of `tech.md`
  - _Requirements: 2.19 (REQ-BACKUP-19, Q8)_

- [x] 5. Checkpoint - Ensure all tests pass
  - Run `cd worker && npm test` once (`tsc --noEmit && vitest run`, no watch mode). All tests pass, including `config.test.ts` (only `log.ts` calls `console`, every description has its ID prefix, `wrangler.jsonc` unchanged) and the existing properties with their fixed seeds
  - Run `git diff --stat` and confirm that `wrangler.jsonc`, `.github/workflows/deploy.yml`, `worker/src/env.ts`, `reply.ts`, `validator.ts`, `request.ts`, `fixtures/`, `worker/package.json` and every file under `app/` are unchanged
  - Confirm `.kiro/evidence/LOG.md` lists every changed existing test with its reason (REQ-BACKUP-17)
  - Ask the user if questions arise
  - _Requirements: 2.16, 2.17, 3.7, 3.8, 3.9, 3.10 (REQ-BACKUP-16, REQ-BACKUP-17)_

- [~] 6. Record Run 3 in `eval/expansion_latency.md` after deploy
  - This task waits for the user. After the fix is deployed, the user runs `eval/expansion_latency.js` on the hosted site at a busy hour, about 18:00 Asia/Riyadh, and gives the agent the output
  - The agent sends no requests to the hosted site or to Workers AI, and records only the numbers the user provides
  - Add `## Run 3` with the same subsections as Run 2 (Method, Raw results, Medians, Observations, Limits). Recompute the all-requests and 200-only medians plus one frame from the raw numbers, and compare them with runs 1 and 2
  - Observations state the expected effect from the design: a slow-primary request now ends at about 2,500 ms plus the Backup_Model's time, so most busy-hour 503s should become 200s at roughly 3,600 to 4,200 ms. Whether the median is under 3,000 ms (REQ-LATENCY-1) is reported as measured, not promised
  - Limits: the script sees only status, time and candidate count, so Run 3 cannot say which model answered. Record `model` counts from Workers Logs only if the user provides them; otherwise say this was not measured
  - _Requirements: 2.18 (REQ-BACKUP-18)_
