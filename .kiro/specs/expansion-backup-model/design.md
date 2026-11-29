# Expansion Backup Model Bugfix Design

## Overview

`POST /expand` makes one call to one Model, `@cf/meta/llama-4-scout-17b-16e-instruct`, and returns 503 `model_unavailable` when that call throws or has not answered within 5,000 ms (REQ-EXPAND-9). A Scout reply with 0 valid Candidates ends as 200 with an empty list (REQ-EXPAND-10). At busy hours this produced 4 failures in 24 requests (run 1 of `eval/expansion_latency.md`), and each one shows the Failure_Message in the app.

The fix keeps Scout as the Primary_Model and adds the Backup_Model `@cf/meta/llama-3.3-70b-instruct-fp8-fast`. A new pure scheduling function, `raceModels` in `worker/src/race.ts`, replaces `callModelWithTimeout`. It starts the Primary_Call at once, starts the Backup_Call at most once at the earliest of 2,500 ms, a primary Failure or a primary Reply with 0 valid Candidates, and returns the first Winning_Reply. Both calls share one 5,000 ms deadline measured from t0. `handleExpand` gets a second injected Model_Caller, maps the race outcome to 200 or 503, and logs a new `model` field. Everything before the Model (the E9 checks), the Reply_Processor, the validator, the routing, `wrangler.jsonc`, the deploy workflow and the whole app stay as they are.

### Research findings

Checked on 2026-11-29 against the installed packages in `worker/node_modules` and the current Cloudflare documentation. Content was rephrased for compliance with licensing restrictions.

**R1. What `env.AI.run()` accepts as options.**

- The installed `@cloudflare/workers-types` 5.20261127.1 declares `type AiOptions` (`index.d.ts`, around line 12190) with `queueRequest`, `websocket`, `tags`, `gateway`, `returnRawResponse`, `prefix`, `extraHeaders` and `signal?: AbortSignal`. The model map in the same file lists both `"@cf/meta/llama-4-scout-17b-16e-instruct"` and `"@cf/meta/llama-3.3-70b-instruct-fp8-fast"`.
- The [Workers AI bindings page](https://developers.cloudflare.com/workers-ai/configuration/bindings/) (modified 2026-11-19) describes `env.AI.run(model, inputs)` and the `stream` input only. It does not document `signal` or say whether aborting it stops a pending non-streaming call.
- [cloudflare/ai issue #640](https://github.com/cloudflare/ai/issues/640) reports that a stream returned by the binding keeps a pending read after the signal fires. We do not stream, but this is a second reason not to rely on the signal.
- Consequence: `workersAiModelCaller` keeps passing `{ signal }` as the third argument (it already does), the race aborts it on decision as a best-effort cancel (REQ-BACKUP-11), and the race never waits for the signal to take effect. Every deadline is enforced by the race's own timers.

**R2. Backup_Model call shape.** The bugfix requirements recorded the [Backup_Model page](https://developers.cloudflare.com/workers-ai/models/llama-3.3-70b-instruct-fp8-fast/) facts on 2026-11-29: `messages`, `max_tokens` and `temperature` are accepted and the output has a `response` string. So `workersAiModelCaller` can call it with the same inputs object, and the existing Reply_Processor applies unchanged (REQ-BACKUP-2, REQ-BACKUP-6).

**R3. Vitest 5.1.2 fake timers** (read from `node_modules/vitest/dist/index.d.ts` and the bundled `@sinonjs/fake-timers` code in `dist/chunks/index.D5jWOaqm.js`).

- `vi.useFakeTimers(config?)`, where config accepts `now?: number | Date`, `toFake?: FakeMethod[]` and others. `FakeMethod` includes `"setTimeout"`, `"clearTimeout"` and `"Date"`.
- `vi.advanceTimersByTimeAsync(ms): Promise<VitestUtils>`, `vi.getTimerCount(): number`, `vi.useRealTimers()`.
- Timer order: `compareTimers` sorts by `callAt`, then by creation order. In the async tick (`runTimersInRange` with `isAsync`), after each timer fires the clock yields to a native `setTimeout` before choosing the next timer, so every promise callback queued by one timer runs before the next timer fires. Two timers due at the same fake time therefore fire in the order they were created, with all microtasks in between. The race design depends on this order (D3), and the HTML timer rules give the same order for equal delays on the real runtime.

**R4. fast-check 4.11.0** (read from `node_modules/fast-check/lib/fast-check.d.ts`): `fc.asyncProperty(...arbs, predicate)`, `fc.assert(property, params): Promise<void>` for async properties, `Parameters.seed?: number`, `Parameters.numRuns?: number`, `fc.record`, `fc.oneof`, `fc.constant`, `fc.constantFrom`, `fc.integer({ min, max })`, `fc.tuple`, `.map`, `.chain`. The existing Worker properties use `{ seed: 60x007, numRuns: 200 }`; the new ones use seeds `701007`, `702007` and `703007`.

**R5. Existing code read.** `handleExpand` (`worker/src/expand.ts`) runs the E9 checks and then calls `callModelWithTimeout(deps.modelCaller, tokens, 5000)`. `callModelWithTimeout` and `ModelOutcome` (`worker/src/model.ts`) are used nowhere else in `src/` or `test/`. `consoleLog` builds its JSON object from named fields only. `config.test.ts` checks that only `log.ts` calls `console`, that every test description matches `^REQ-[A-Z]+-\d+(?:, REQ-[A-Z]+-\d+)*: ` (so `REQ-BACKUP-14:` is accepted), and that `wrangler.jsonc` is unchanged. `npm test` runs `tsc --noEmit` before `vitest run`, so any new required field in `ExpandDeps` must be set in every test that builds one.

### Decisions

- **D1. Two injected Model_Callers.** `ExpandDeps` keeps `modelCaller` (now the Primary_Model) and gains a required `backupModelCaller`. `index.ts` builds both from the one `env.AI` binding: `workersAiModelCaller(env.AI)` and `workersAiModelCaller(env.AI, BACKUP_MODEL_ID)`. Tests pass `MockModelCaller` instances, so no test reaches the real AI_Binding (REQ-BACKUP-13). Keeping the name `modelCaller` keeps every existing test that sets it valid.
- **D2. The race lives in its own pure module.** `worker/src/race.ts` exports `raceModels`. It uses only `setTimeout`, `clearTimeout`, `AbortController`, `buildMessages` and `processReply`. It has no clock, no I/O and no logging, and returns a small outcome that `handleExpand` maps to a response. `callModelWithTimeout` and `ModelOutcome` are removed from `model.ts`, because the race replaces them and nothing else uses them.
- **D3. Timer creation order encodes the boundary rules.** `raceModels` creates the 5,000 ms deadline timer first, then the 2,500 ms backup timer, then starts the Primary_Call. With R3's ordering this gives the exact boundaries of the requirements:
  - A reply settling at exactly 5,000 ms loses to the deadline, because the deadline timer was created before any mock or model timer (Q1, REQ-BACKUP-9).
  - At exactly 2,500 ms the backup timer fires before a primary result due at the same time, so `backupStartTime` is 2,500 for every bug-condition request whose primary has not Finished before 2,500 ms, as in the requirements' pseudocode.
  - Two Winning_Replies due at the same time are processed in creation order. The Primary_Call is always started before the Backup_Call, so the Primary_Model wins the tie (Q5, REQ-BACKUP-7).
- **D4. Winning is decided by the Reply_Processor.** Each Reply goes through `processReply(reply, tokens)` once. One or more Candidates make it a Winning_Reply, and that output is what the 200 returns (REQ-BACKUP-6, REQ-BACKUP-7). Zero Candidates make it a Reply that does not win (REQ-BACKUP-8).
- **D5. Late results are dropped by a `decided` flag.** Every callback checks `decided` first. After decision, a late reply is never processed, never changes the response and never reaches the log (REQ-BACKUP-11). Every call has both a fulfilment and a rejection handler, so a late rejection is never an unhandled rejection.
- **D6. The Backup_Model mock in shared harnesses fails by default.** In `expand.test.ts` and `log.test.ts` the backup mock defaults to `{ kind: "reject" }`. A failing backup leaves the existing results unchanged (see the test-change table), so no existing assertion needs to change except the log key list (Q7, REQ-BACKUP-17).
- **D7. `model` is a closed string union.** `ModelSource = "primary" | "backup" | "none"` is set by `handleExpand` from the race outcome. It is not derived from user content, so REQ-LOG-3 still holds.

## Glossary

- **Bug_Condition (C)**: a POST `/expand` that passes REQ-EXPAND-1 to REQ-EXPAND-7 and whose Primary_Call has not produced a Winning_Reply before 2,500 ms after t0. This includes a primary that throws, never answers, answers at 2,500 ms or later, or answers with 0 valid Candidates.
- **Property (P)**: the race result for a request in C. It is the earliest Winning_Reply before 5,000 ms (primary on a tie), otherwise 200 with an empty list if any Reply arrived, otherwise 503. The Backup_Call starts at most once, at `backupStartTime`.
- **Preservation**: every request outside C (all rejections before the Model, and every primary Winning_Reply before 2,500 ms) gets the same status, body and headers as today, makes no Backup_Call, and logs the same four numbers plus the new `model` field.
- **Primary_Model, Backup_Model, Primary_Call, Backup_Call, t0, Reply, Winning_Reply, Finished, Model_Log_Field**: as defined in `bugfix.md`.
- **F**: `handleExpand` before the fix, with `callModelWithTimeout`.
- **F'**: `handleExpand` after the fix, with `raceModels`.
- **`raceModels`**: the new function in `worker/src/race.ts` that schedules both calls and decides the outcome.
- **`RaceOutcome`**: `{ kind: "winner"; source: "primary" | "backup"; candidates: string[] }`, `{ kind: "empty" }` (no Winning_Reply, at least one Reply) or `{ kind: "unavailable" }` (no Reply at all).
- **Slot**: the race's state for one call: its caller, `AbortController`, and the flags `started`, `finished` and `replied`.
- **Schedule**: in tests, the planned outcome of each model call: kind `valid`, `zeroValid`, `fail` or `never`, and for the first three a delay in ms from that call's own start.
- **Oracle**: `expectedRace(schedule)`, the test-side function that computes the expected status, body, `model`, Backup_Call start time and settle time from a Schedule.

## Bug Details

### Bug Condition

The bug manifests when a request reaches the Model and Scout is slow, fails or replies with nothing usable. `handleExpand` has a single dependency on one Model: `callModelWithTimeout` races one call against 5,000 ms, maps a throw or a timeout to 503, and passes any reply, even an empty one, straight to the response. No second model is tried and nothing happens before the 5,000 ms limit.

**Formal Specification:**
```
FUNCTION isBugCondition(X)
  INPUT: X = a POST /expand that passes REQ-EXPAND-1 to REQ-EXPAND-7,
         with X.primary = (kind IN {valid, zeroValid, fail, never}, t = ms after t0)
  OUTPUT: boolean

  RETURN NOT (X.primary.kind = valid AND X.primary.t < 2500)
END FUNCTION

FUNCTION backupStartTime(X)
  INPUT: X with isBugCondition(X) = true
  OUTPUT: ms after t0
  IF X.primary.kind IN {fail, zeroValid} AND X.primary.t < 2500 THEN
    RETURN X.primary.t
  END IF
  RETURN 2500
END FUNCTION
```

### Examples

All times are after t0. "Today" is F; "expected" is F'.

- Primary never answers, backup gives a Winning_Reply after 1,100 ms. Today: 503 at 5,000 ms. Expected: Backup_Call starts at 2,500 ms, 200 with the backup's Candidates at 3,600 ms, `model: "backup"`.
- Primary throws at 300 ms, backup wins after 1,000 ms. Today: 503 at 300 ms. Expected: Backup_Call starts at 300 ms, 200 from the backup at 1,300 ms.
- Primary replies with 0 valid Candidates at 800 ms, backup wins after 1,200 ms. Today: 200 `{"candidates":[]}` at 800 ms, so the app shows the Failure_Message. Expected: Backup_Call starts at 800 ms, 200 from the backup at 2,000 ms.
- Primary wins at 4,200 ms, backup (started at 2,500 ms) would win at 4,400 ms. Today: 200 at 4,200 ms. Expected: 200 from the primary at 4,200 ms; the backup's signal is aborted and its later reply ignored.
- Both 0-valid: primary at 1,000 ms, backup at 1,000 + 900 ms. Expected: 200 `{"candidates":[]}` at 1,900 ms, `model: "none"`.
- Both fail: primary at 200 ms, backup at 200 + 50 ms. Expected: 503 at 250 ms, before the deadline (Q10).
- Edge: primary wins at exactly 5,000 ms. Expected: it does not count (Q1). The result depends on the backup; with no backup Reply, 503 at 5,000 ms.
- Edge: primary wins at exactly 2,500 ms. This is in C: the Backup_Call starts at 2,500 ms (D3), then the primary Reply is processed at the same fake time and wins. 200 from the primary at 2,500 ms, backup aborted.

## Expected Behavior

### Preservation Requirements

**Unchanged Behaviors:**
- A primary Winning_Reply before 2,500 ms: the same status 200, body, headers and response time as today, with no Backup_Call. The log has the same four numbers plus `model: "primary"` (3.1).
- Rejections before the Model (405, 429, 415, 413, 400): the same E9 order, status, body and headers, no Model call of either kind, and the same four logged numbers plus `model: "none"` (3.2).
- `jsonResponse` and every error body, including `{"error":"model_unavailable"}` for 503 (3.3).
- One Rate_Limiter call per POST, before the body is read, however many Model calls follow (3.4).
- `processReply`, `isValidCandidate` and the Validator_Fixture, with no change (3.5).
- No stored request data, and no Token, Candidate, body, reply text, header value or IP in the log (3.6).
- Routing in `index.ts` for paths other than `/expand`, and `wrangler.jsonc` byte for byte (3.7).
- `.github/workflows/deploy.yml` byte for byte (3.8).
- Every file under `app/` (3.9).
- `cd worker && npm test`, with no real binding or network, and the existing properties with their seeds (3.10).

**Scope:**
All inputs that do NOT satisfy the bug condition should be completely unaffected by this fix. This includes:
- Every request rejected before the Model, whatever its method, headers or body.
- Every request whose Primary_Call produces a Winning_Reply before 2,500 ms, whatever the Backup_Model would have done (it is never called).
- Every request to a path other than `/expand`.

## Hypothesized Root Cause

1. **Single-model dependency in `handleExpand`**: step 6 calls `callModelWithTimeout(deps.modelCaller, tokens, MODEL_TIMEOUT_MS)` with one caller. `ExpandDeps` has no second caller, so there is nothing to fall back to.
   - `outcome.kind !== "ok"` returns 503 at once for a throw (1.2) and at 5,000 ms for no answer (1.1).
2. **Empty replies treated as final**: after `kind: "ok"`, `processReply` may return `[]`, and `handleExpand` returns it as 200 with no further attempt (1.3).
3. **The deadline is the only timer**: `callModelWithTimeout` has one 5,000 ms timer and no earlier point at which to act, so a slow Scout call uses the whole budget (1.4).
4. **Scout load at busy hours (external)**: run 1 (about 18:00 Asia/Riyadh) had 4 of 24 requests time out at 5,063 to 5,156 ms in the browser, while run 2 (about 23:40) had none. This is outside our code and cannot be fixed here; the fix limits its effect. The Backup_Model is a different model on the same Workers AI service, so it is unlikely, but not certain, to be slow at the same time.

The exploratory tests below confirm causes 1 to 3 on unfixed code. Cause 4 is only measured, in Run 3 (REQ-BACKUP-18).

## Correctness Properties

Property 1: Bug Condition - Backup race for slow, failing or empty primary

_For any_ request that passes REQ-EXPAND-1 to REQ-EXPAND-7 and any Schedule where the primary has not produced a Winning_Reply before 2,500 ms (isBugCondition returns true), the fixed `handleExpand` SHALL start the Backup_Call exactly once, at `backupStartTime`, with the Backup_Model's messages and settings. It SHALL return 200 with the Reply_Processor output of the earliest Winning_Reply that settles before 5,000 ms (the primary on a tie) and log `model` as that call's source. With no such reply it SHALL return 200 `{"candidates":[]}` with `model: "none"` if any Reply settled before 5,000 ms, and 503 `model_unavailable` with `model: "none"` otherwise. It SHALL settle when the first Winning_Reply arrives, or when both calls have Finished, or at 5,000 ms, whichever comes first, and never after 5,000 ms. It SHALL abort the signal of every call still running at that moment, and SHALL write exactly one log line, unchanged by any later result.

**Validates: Requirements 2.1, 2.2, 2.3, 2.4, 2.5, 2.6, 2.7, 2.8, 2.9, 2.10, 2.11, 2.12, 2.15**

Property 2: Preservation - Fast primary and pre-model rejections unchanged

_For any_ request where the bug condition does NOT hold (isBugCondition returns false), the fixed `handleExpand` SHALL produce the same result as the original function. For a primary Winning_Reply before 2,500 ms, that means the same status, body, headers and settle time, exactly one Model call, no Backup_Call, and the same four logged numbers with `model: "primary"` added. For a request rejected before the Model, it means the same E9 result, no Model call, and the same four logged numbers with `model: "none"` added.

**Validates: Requirements 3.1, 3.2, 3.3, 3.4, 3.5, 3.6**

Property 3: Full-schedule race oracle

_For any_ Schedule pair over the whole outcome space (each model: answer delay 0 to 6,000 ms or never; outcome a Winning_Reply, a 0-valid Reply or a Failure), the fixed `handleExpand` SHALL match `expectedRace(schedule)`. Status is 503 exactly when no call produced a Reply before 5,000 ms. A 200 with Candidates holds the earliest Winning_Reply (primary on a tie). The Backup_Call is made at most once and never before 2,500 ms unless the primary had already Finished without a Winning_Reply, in which case it starts at that moment. The response settles at or before 5,000 ms of fake time after t0.

**Validates: Requirements 2.5, 2.7, 2.9, 2.10, 2.15**

## Fix Implementation

### Changes Required

Assuming our root cause analysis is correct:

**File**: `worker/src/prompt.ts`

**Specific Changes**:
1. **Backup model id**: add `export const BACKUP_MODEL_ID = "@cf/meta/llama-3.3-70b-instruct-fp8-fast";` with a doc comment citing REQ-BACKUP-2. `MODEL_ID` keeps its name and value and is documented as the Primary_Model (REQ-BACKUP-1). `TEMPERATURE`, `MAX_TOKENS`, `SYSTEM_PROMPT` and `buildMessages` are unchanged, so both calls get the same messages and settings.

**File**: `worker/src/model.ts`

**Function**: `workersAiModelCaller`

**Specific Changes**:
1. **Model parameter**: the signature becomes `workersAiModelCaller(ai: Ai, model: string = MODEL_ID): ModelCaller`. The call is `loose.run(model, { messages, temperature: TEMPERATURE, max_tokens: MAX_TOKENS }, { signal })`, still with no `response_format` and no `tags` (REQ-BACKUP-1, REQ-BACKUP-2). The default keeps the existing REQ-EXPAND-8 test, which calls `workersAiModelCaller(ai.asAi())`, valid without change.
2. **Remove `callModelWithTimeout` and `ModelOutcome`**: they are replaced by `raceModels` (D2) and used nowhere else (R5).

**File**: `worker/src/race.ts` (new)

**Function**: `raceModels`

```ts
/** Which model's Candidates were returned (REQ-BACKUP-12). */
export type ModelSource = "primary" | "backup";

export type RaceOutcome =
  | { kind: "winner"; source: ModelSource; candidates: string[] }
  | { kind: "empty" }        // no Winning_Reply, at least one Reply before the deadline
  | { kind: "unavailable" }; // no Reply at all

export interface RaceTiming {
  backupAfterMs: number; // 2500 (REQ-BACKUP-3)
  deadlineMs: number;    // 5000 (REQ-BACKUP-9)
}

export function raceModels(
  primary: ModelCaller,
  backup: ModelCaller,
  tokens: string[],
  timing: RaceTiming,
): Promise<RaceOutcome>;
```

Algorithm (timers are created in this order, D3):

```
raceModels(primary, backup, tokens, timing):
  messages := buildMessages(tokens)
  P := slot(primary, "primary");  B := slot(backup, "backup")   // each: controller, started, finished, replied
  decided := false
  RETURN new Promise(resolve =>
    deadline    := setTimeout(onDeadline, timing.deadlineMs)    // 1st: Q1, the limit is checked first
    backupTimer := setTimeout(startBackup, timing.backupAfterMs) // 2nd: fires before a primary result due at 2,500
    start(P)                                                     // t0, REQ-BACKUP-1

    start(s):
      s.started := true
      (async () => s.caller(messages, s.controller.signal))()    // a synchronous throw becomes a rejection
        .then(r => onReply(s, r), () => onFailure(s))            // both handlers, D5

    onReply(s, reply):
      IF decided THEN RETURN                                     // REQ-BACKUP-11
      s.finished := true; s.replied := true
      c := processReply(reply, tokens)                           // REQ-BACKUP-6
      IF c.length > 0 THEN decide({ winner, s.source, c })       // REQ-BACKUP-7
      ELSE afterNoWin(s)                                         // REQ-BACKUP-8

    onFailure(s):
      IF decided THEN RETURN
      s.finished := true
      afterNoWin(s)

    afterNoWin(s):
      IF s = P AND NOT B.started THEN startBackup()              // REQ-BACKUP-3 (0 valid), REQ-BACKUP-4 (throw)
      ELSE IF P.finished AND B.finished THEN                     // REQ-BACKUP-10, Q3, Q10
        decide(P.replied OR B.replied ? empty : unavailable)

    startBackup():
      IF decided OR B.started THEN RETURN                        // REQ-BACKUP-5: at most once, never after decision
      clearTimeout(backupTimer)
      start(B)                                                   // REQ-BACKUP-2

    onDeadline():
      IF decided THEN RETURN
      decide(P.replied OR B.replied ? empty : unavailable)       // REQ-BACKUP-9

    decide(outcome):
      decided := true
      clearTimeout(deadline); clearTimeout(backupTimer)          // REQ-BACKUP-11
      FOR s IN [P, B]: IF s.started AND NOT s.finished THEN s.controller.abort()   // best effort, R1
      resolve(outcome)
  )
```

Notes on the algorithm:
- A primary Failure or 0-valid Reply after the Backup_Call has started only marks the primary Finished. If the backup has also Finished, the response is decided at once; otherwise the race keeps waiting (Q3, REQ-BACKUP-10).
- A backup 0-valid Reply while the primary still runs keeps waiting (REQ-BACKUP-8).
- `processReply` already returns `[]` for any unexpected exception, so the race cannot throw from a reply.
- The race keeps no reply, Candidate or error object after it resolves, and logs nothing (REQ-LOG-3).

**File**: `worker/src/expand.ts`

**Function**: `handleExpand`

**Specific Changes**:
1. **Dependencies**: `ExpandDeps` gains `backupModelCaller: ModelCaller` (REQ-BACKUP-13). The doc comment of `modelCaller` says it is the Primary_Model.
2. **Constants**: `MODEL_TIMEOUT_MS = 5000` stays, documented as the shared deadline from t0 (REQ-BACKUP-9). Add `BACKUP_START_MS = 2500` (REQ-BACKUP-3).
3. **Step 6**: replace the `callModelWithTimeout` call with:
   ```ts
   const outcome = await raceModels(deps.modelCaller, deps.backupModelCaller, tokens,
     { backupAfterMs: BACKUP_START_MS, deadlineMs: MODEL_TIMEOUT_MS });
   if (outcome.kind === "unavailable") return fail(503, "model_unavailable", tokens.length);
   if (outcome.kind === "empty") return finish(200, { candidates: [] }, tokens.length, 0, "none");
   return finish(200, { candidates: outcome.candidates }, tokens.length,
     outcome.candidates.length, outcome.source);
   ```
4. **Log field**: `finish` gains a `model: LogModel` argument and passes it to `deps.log`. `fail` always passes `"none"`, so every non-200 logs `none` (REQ-BACKUP-12, Q4). Steps 1 to 5 are not otherwise changed (3.2, 3.4).
5. **Doc comments**: cite REQ-BACKUP-1, REQ-BACKUP-7, REQ-BACKUP-9, REQ-BACKUP-10 and REQ-BACKUP-12 where the behaviour now comes from them.

**File**: `worker/src/log.ts`

**Specific Changes**:
1. **Type**: add `export type LogModel = "primary" | "backup" | "none";` and the field `model: LogModel` to `ExpandLogEntry` (REQ-BACKUP-12).
2. **`consoleLog`**: write `{ event, status, latencyMs, tokenCount, candidateCount, model: e.model }`, still built from named fields and never by spreading `e` (REQ-LOG-3). The file header and doc comments change from "four numbers" to "four numbers and the `model` field".

**File**: `worker/src/index.ts`

**Specific Changes**:
1. **Wiring**: pass `modelCaller: workersAiModelCaller(env.AI)` and `backupModelCaller: workersAiModelCaller(env.AI, BACKUP_MODEL_ID)`. Both use the existing `AI` binding, so `env.ts` and `wrangler.jsonc` do not change (3.7).

**File**: `worker/test/support/mocks.ts` (additive only)

**Specific Changes**:
1. **Timed behaviours**: `MockModelBehaviour` gains `{ kind: "after"; ms: number; reply: unknown }` (resolve after `ms` through `setTimeout`) and `{ kind: "afterReject"; ms: number }` (reject after `ms`). Like the binding in R1, the mock ignores its abort signal, so the tests prove the race does not depend on the signal.
2. **Call time**: `MockModelCall` gains `at: number`, set from `Date.now()` when the call is made. Under `vi.useFakeTimers({ toFake: ["setTimeout", "clearTimeout", "Date"], now: 0 })` this is the fake time of the call. Existing tests do not read it.

**File**: `.kiro/steering/tech.md` (REQ-BACKUP-19, Q8)

**Specific Changes**:
1. **Backend line** becomes: "Backend: One Cloudflare Worker, `sounder`, with code in `worker/`. It serves the web build as static assets and handles `POST /expand`, which calls Workers AI (`@cf/meta/llama-4-scout-17b-16e-instruct`, with `@cf/meta/llama-3.3-70b-instruct-fp8-fast` as a backup when Scout is slow or fails). Config is the root `wrangler.jsonc`."

**File**: `eval/expansion_latency.md` (REQ-BACKUP-18)

**Specific Changes**:
1. **Run 3**: after deployment, the user runs `eval/expansion_latency.js` on the hosted site at about 18:00 Asia/Riyadh and gives the agent the output. The agent adds `## Run 3` with the same subsections as Run 2 (Method, Raw results, Medians, Observations, Limits), recomputes the medians from the raw numbers, and compares them with runs 1 and 2. The agent sends no requests and records only what the user provides. The script sees only status, time and candidate count, so Run 3 cannot say which model answered. If the user also reports `model` counts from Workers Logs, they are recorded as given; otherwise Limits says this was not measured.
2. **Expected effect, for the Observations**: a slow-primary request now ends at about 2,500 ms plus the Backup_Model's time (spike 3 medians 1,710 ms and 1,082 ms). So the fix should turn most busy-hour 503s into 200s, but those requests take roughly 3,600 to 4,200 ms. Whether the median falls under 3,000 ms (REQ-LATENCY-1) is not promised. Run 3 records the result either way.

**Not changed**: `wrangler.jsonc`, `.github/workflows/deploy.yml`, `worker/src/env.ts`, `reply.ts`, `validator.ts`, `request.ts`, `fixtures/`, `worker/package.json` (fast-check and vitest are already installed), and everything under `app/`.

## Testing Strategy

### Validation Approach

The testing strategy follows a two-phase approach: first, surface counterexamples that demonstrate the bug on unfixed code, then verify the fix works correctly and preserves existing behavior. All new tests go in `worker/test/backup_race.test.ts`. Every description starts with its requirement IDs and a colon (REQ-BACKUP-16, REQ-WORKERTEST-6). Every model is a `MockModelCaller`, and the Backup_Model caller test uses `MockAi` (REQ-BACKUP-13).

**Shared test setup** (in `backup_race.test.ts`):
- `vi.useFakeTimers({ toFake: ["setTimeout", "clearTimeout", "Date"], now: 0 })` in each test or property run, and `vi.useRealTimers()` in `afterEach` or a `finally`.
- `raceHarness(primary: MockModelBehaviour, backup: MockModelBehaviour)` builds `ExpandDeps` with a `MockRateLimiter(20)`, both mocks, a `now` that counts 1 ms per read (latency only), and a captured `log` array.
- `startExpand(h)` calls `handleExpand` with a valid five-Token request (`I W S W P`), records the fake time at which the promise settles (`.then(r => { settled = r; settledAt = Date.now(); })`), and calls `vi.advanceTimersByTimeAsync(0)` up to 100 times until `primary.calls.length === 1`, as the existing timeout test does. Fake time is still 0, so t0 = 0.
- Reply fixtures: `PRIMARY_WIN = { response: JSON.stringify({ candidates: ["I want some water please"] }) }`, `BACKUP_WIN` with `"I wish someone would phone"` (different, so the source is visible in the body), and `ZERO_VALID = { response: "no json here" }`.

### Exploratory Bug Condition Checking

**Goal**: Surface counterexamples that demonstrate the bug BEFORE implementing the fix. Confirm or refute the root cause analysis. If we refute, we will need to re-hypothesize.

**Test Plan**: On the unfixed code, run a scratch test that calls `handleExpand` with a primary `MockModelCaller` and an extra `backupModelCaller` property on the deps object (cast, since F's type lacks it), under fake timers. Record status, settle time and backup calls. Run these on the UNFIXED code to observe failures. Do not commit the scratch test; its cases become the fix-checking examples.

**Test Cases**:
1. **Never-answering primary**: primary `never`, backup `after 1000 → BACKUP_WIN`. Expect 200 from the backup at 3,500 ms (will fail on unfixed code: 503 at 5,000 ms, 0 backup calls).
2. **Throwing primary**: primary `afterReject 300`, backup `after 1000 → BACKUP_WIN`. Expect 200 at 1,300 ms (will fail on unfixed code: 503 at 300 ms).
3. **0-valid primary**: primary `after 800 → ZERO_VALID`, backup `after 1200 → BACKUP_WIN`. Expect 200 from the backup at 2,000 ms (will fail on unfixed code: 200 `[]` at 800 ms).
4. **Slow but valid primary**: primary `after 4200 → PRIMARY_WIN`, backup `after 500 → BACKUP_WIN`. Expect 200 from the backup at 3,000 ms (will fail on unfixed code: primary at 4,200 ms).

**Expected Counterexamples**:
- The backup mock records 0 calls in every case, and the status and time follow the primary alone.
- Possible causes: only one Model_Caller in `ExpandDeps` (cause 1), an empty reply returned as final (cause 2), no timer before the deadline (cause 3). If case 3 already returned the backup's result, cause 2 would be refuted, and so on.

### Fix Checking

**Goal**: Verify that for all inputs where the bug condition holds, the fixed function produces the expected behavior.

**Pseudocode:**
```
FOR ALL schedule WHERE isBugCondition(schedule) DO
  result := handleExpand_fixed(validRequest, mocksFrom(schedule))   // under fake timers
  ASSERT result = expectedRace(schedule)
END FOR
```

The Oracle, shared by Properties 1 to 3:

```
FUNCTION expectedRace(s)
  INPUT: s.primary, s.backup, each { kind: valid | zeroValid | fail, ms } or { kind: never }
  OUTPUT: { status, body, model, backupStart (ms or none), settleAt }

  pAt := s.primary.kind = never ? ∞ : s.primary.ms
  IF s.primary.kind = valid AND pAt < 2500 THEN backupStart := none          // not in C
  ELSE IF s.primary.kind IN {fail, zeroValid} AND pAt < 2500 THEN backupStart := pAt
  ELSE backupStart := 2500
  bAt := (backupStart = none OR s.backup.kind = never) ? ∞ : backupStart + s.backup.ms

  counts(at) := at < 5000                                                   // Q1
  wins := [ (pAt, primary) IF s.primary.kind = valid AND counts(pAt),
            (bAt, backup)  IF s.backup.kind  = valid AND counts(bAt) ]
  IF wins not empty THEN
    (t, src) := minimum by time, primary first on equal time                // Q5
    RETURN { 200, {candidates: output(src)}, src, backupStart, settleAt: t }
  replied := (s.primary.kind = zeroValid AND counts(pAt)) OR (s.backup.kind = zeroValid AND counts(bAt))
  pDone := s.primary.kind ≠ never AND counts(pAt)
  bDone := s.backup.kind  ≠ never AND counts(bAt)
  settleAt := (pDone AND bDone) ? max(pAt, bAt) : 5000                      // REQ-BACKUP-10, REQ-BACKUP-9
  RETURN { replied ? 200 : 503, replied ? {candidates: []} : {error: "model_unavailable"},
           none, backupStart, settleAt }
END FUNCTION
```

Test oracle only: under Vitest fake timers a 0 ms backup delay settles at +1 ms (bAt := backupStart + (ms = 0 ? 1 : ms)), because a 0 ms timer created during a tick is moved to 1 ms (vitest 5.1.2 index.D5jWOaqm.js line 4758). The Worker code has no such rule.

Note on `backupStart`: the test asserts `backup.calls.length = (backupStart ≠ none AND backupStart ≤ settleAt) ? 1 : 0`, and when it is 1, `backup.calls[0].at = backupStart`. At `settleAt = backupStart = 2500` the backup timer fires first (D3), so the call is made and then aborted. In C every request settles at or after `backupStart`: a primary win before 2,500 ms is outside C, every other primary outcome lets the race run to at least `backupStart`, and a backup result comes after the backup starts. So in C the backup is always called exactly once.

Each run also asserts:
- `primary.calls.length = 1`, `primary.calls[0].at = 0`, and both calls got the same messages, `buildMessages(["I","W","S","W","P"])` (REQ-BACKUP-1, REQ-BACKUP-2).
- After advancing to 6,001 ms: `h.logs.length = 1`, with `status`, `candidateCount`, `tokenCount = 5` and `model` as expected (REQ-BACKUP-11, REQ-BACKUP-12).
- A started call has `signal.aborted = true` exactly when it had not Finished at the decision (REQ-BACKUP-11). The Oracle treats a call as Finished at the decision when its time is before `settleAt`, or equal to `settleAt` and processed no later than the deciding event. Events due at the same fake time are processed in timer creation order (D3): the deadline, then the backup timer, then the primary's result, then the backup's result. A `never` call is never Finished.
- `vi.getTimerCount()` after 6,001 ms is 0, so no race timer is left (REQ-BACKUP-11).
- Response headers match REQ-EXPAND-11 (3.3).

### Preservation Checking

**Goal**: Verify that for all inputs where the bug condition does NOT hold, the fixed function produces the same result as the original function.

**Pseudocode:**
```
FOR ALL input WHERE NOT isBugCondition(input) DO
  ASSERT handleExpand_original(input) = handleExpand_fixed(input)
END FOR
```

**Testing Approach**: Property-based testing is recommended for preservation checking because:
- It generates many test cases automatically across the input domain
- It catches edge cases that manual unit tests might miss
- It provides strong guarantees that behavior is unchanged for all non-buggy inputs

**Test Plan**: Observe behavior on UNFIXED code first for fast primaries and for pre-model rejections, then write tests capturing that behavior. On F, a primary that resolves to a Winning_Reply at `t < 2500` gives 200 with `processReply(reply, tokens)` at `t`, one Model call and a log of `{ status: 200, tokenCount: 5, candidateCount: n }`. The existing tests in `expand.test.ts` already pin every pre-model rejection; they run unchanged on F'.

**Test Cases**:
1. **Fast primary preservation (Property 2)**: for generated `t` in 0 to 2,499 and any backup Schedule, F' gives 200 with the primary's Candidates at fake time `t`, `backup.calls.length = 0`, and the log `{ status: 200, tokenCount: 5, candidateCount: 1, model: "primary" }`.
2. **Pre-model rejection preservation**: the existing 405, 429, 415, 413 and 400 tests in `expand.test.ts` pass unchanged. One new example test checks that a 400 makes no call to either mock and logs `model: "none"`.
3. **Rate limiter preservation**: the existing "21st request returns 429" test passes unchanged, and in it the backup mock has 0 calls, because every 200 there comes from an immediate primary Winning_Reply.
4. **Routing preservation**: `index.test.ts` passes unchanged.

### Existing tests that change (REQ-BACKUP-17)

Only these existing test files change, and only as listed. The reason in each case is a new required dependency (Q7) or the log key list (REQ-LOG-2 amended by REQ-BACKUP-12).

| File | Change | Reason |
|---|---|---|
| `worker/test/expand.test.ts`, `Harness` and `harness()` | Add `backup: MockModelCaller`, built as `new MockModelCaller({ kind: "reject" })`, and `backupModelCaller: backup.caller` in `deps`. No test body changes. | `ExpandDeps.backupModelCaller` is required, so `tsc --noEmit` fails without it (REQ-BACKUP-13, Q7). |
| `worker/test/log.test.ts`, test body | Build `const backup = new MockModelCaller({ kind: "reject" })` and set `backupModelCaller: backup.caller` in `deps`. | Same as above (Q7). |
| `worker/test/log.test.ts`, `LOG_KEYS` | Becomes `["candidateCount", "event", "latencyMs", "model", "status", "tokenCount"]`. | The exact key list of REQ-LOG-2 is amended by REQ-BACKUP-12. |
| `worker/test/support/mocks.ts` | Additive only: two timed behaviours and `MockModelCall.at` (see Fix Implementation). | Shared harness support for the new tests (Q7). |

Why no other existing assertion changes, given a backup mock that rejects at once:

- **"REQ-EXPAND-8: one Model call…"** and **"REQ-EXPAND-10: a valid request returns 200…"**: the primary wins immediately, so `h.model.calls` is still 1 and the backup is never called. The assertion does not contradict the new rules, so it is kept as it is.
- **"REQ-EXPAND-10: an unparseable model reply returns 200 with an empty list"**: the primary's 0-valid Reply starts the backup at once; the backup fails; both have Finished with one Reply, so the result is 200 `[]` immediately (REQ-BACKUP-10). The `toMatchObject` log check ignores the new `model` field.
- **"REQ-EXPAND-9: a Model error returns 503"** and the 503 rows of REQ-EXPAND-11 and `log.test.ts`: the primary fails, the backup starts and fails, so the result is 503 at once (REQ-BACKUP-10).
- **"REQ-EXPAND-9: a Model that never resolves returns 503 after 5 seconds and the signal is aborted"**: the backup starts at 2,500 ms and fails; the primary is still running, so the race waits. At 4,999 ms nothing has settled and the primary's signal is not aborted. At 5,000 ms the result is 503 and the primary's signal is aborted (REQ-BACKUP-9, REQ-BACKUP-11). The test's `toFake: ["setTimeout", "clearTimeout"]` is enough, because the race uses only those.
- **"REQ-EXPAND-8, REQ-WORKERTEST-2: workersAiModelCaller passes the model id…"**: `workersAiModelCaller(ai)` still defaults to `MODEL_ID`.
- `index.test.ts`, `config.test.ts`, `reply.test.ts`, `request.test.ts`, `validator.test.ts` and `fixture_coverage.test.ts` do not touch `ExpandDeps` and do not change.

If any other existing test fails after the fix, the task stops and reports it rather than editing the test.

### Unit Tests

Example tests in `backup_race.test.ts`, one per REQ-BACKUP-14 case. Each also checks the `model` log field.

1. `REQ-BACKUP-14, REQ-BACKUP-1, REQ-BACKUP-12, REQ-BACKUP-17:` fast primary: primary `after 400 → PRIMARY_WIN`. 200 from the primary at 400 ms; advance to 6,000 ms and `backup.calls` stays 0; log `model: "primary"`.
2. `REQ-BACKUP-14, REQ-BACKUP-3, REQ-BACKUP-7:` slow primary, backup wins: primary `never`, backup `after 600 → BACKUP_WIN`. At 2,499 ms `backup.calls` is 0; at 2,500 ms it is 1 with `at = 2500`; 200 with the backup's Candidates at 3,100 ms; primary signal aborted; log `model: "backup"`.
3. `REQ-BACKUP-14, REQ-BACKUP-4:` primary throws early: primary `afterReject 300`, backup `after 500 → BACKUP_WIN`. `backup.calls[0].at = 300`; 200 from the backup at 800 ms; log `model: "backup"`.
4. `REQ-BACKUP-14, REQ-BACKUP-3, REQ-BACKUP-8:` primary 0-valid early: primary `after 700 → ZERO_VALID`, backup `never`. At 699 ms `backup.calls` is 0, and at 700 ms it is 1 with `at = 700`, not 2,500. At 4,999 ms nothing has settled; at 5,000 ms 200 `{"candidates":[]}`; backup signal aborted; log `model: "none"`.
5. `REQ-BACKUP-14, REQ-BACKUP-7, REQ-BACKUP-8:` primary 0-valid, backup wins: primary `after 700 → ZERO_VALID`, backup `after 900 → BACKUP_WIN`. 200 from the backup at 1,600 ms; log `model: "backup"`.
6. `REQ-BACKUP-14, REQ-BACKUP-10:` both 0-valid: primary `after 700 → ZERO_VALID`, backup `after 900 → ZERO_VALID`. 200 `{"candidates":[]}` at 1,600 ms; log `model: "none"`, `candidateCount: 0`.
7. `REQ-BACKUP-14, REQ-BACKUP-10:` both failing: primary `afterReject 200`, backup `afterReject 100`. 503 `model_unavailable` at 300 ms, before 5,000 ms (Q10); log `model: "none"`.
8. `REQ-BACKUP-14, REQ-BACKUP-9, REQ-BACKUP-11:` both never answering: primary and backup `never`. At 4,999 ms nothing has settled and neither signal is aborted; at 5,000 ms 503, and both signals are aborted; log `model: "none"`; `vi.getTimerCount()` is 0.
9. `REQ-BACKUP-9:` reply at exactly 5,000 ms does not count (Q1): primary `after 5000 → PRIMARY_WIN`, backup `never`. 503 at 5,000 ms; one log line.
10. `REQ-BACKUP-7:` tie goes to the primary (Q5): primary `after 3000 → PRIMARY_WIN`, backup `after 500 → BACKUP_WIN` (both due at 3,000 ms). 200 with the primary's Candidates; log `model: "primary"`.
11. `REQ-BACKUP-10:` primary Failure after the backup started changes nothing else (Q3): primary `afterReject 3000`, backup `after 1000 → BACKUP_WIN`. `backup.calls.length` is 1; 200 from the backup at 3,500 ms.
12. `REQ-BACKUP-11:` late result ignored: primary `after 4500 → PRIMARY_WIN`, backup `after 1000 → BACKUP_WIN`. 200 from the backup at 3,500 ms; advancing to 6,000 ms leaves one log line and the same body.
13. `REQ-BACKUP-2, REQ-BACKUP-13:` the Backup_Model caller: `workersAiModelCaller(mockAi.asAi(), BACKUP_MODEL_ID)` makes one `run` with model `"@cf/meta/llama-3.3-70b-instruct-fp8-fast"`, inputs exactly `{ messages, temperature: 0.2, max_tokens: 200 }` and options exactly `{ signal }`, so there is no `response_format` and no `tags`.
14. `REQ-BACKUP-12, REQ-LOG-3:` `consoleLog` with `model` writes exactly the six keys, and a non-200 from the E9 checks (a 400) logs `model: "none"` with no call to either mock.

### Property-Based Tests

All three use `fc.assert(fc.asyncProperty(...), { seed, numRuns: 100 })`, with a fixed seed and at least 100 runs. Inputs are generated to satisfy their preconditions by construction, with no `fc.pre` and no `.filter` (REQ-BACKUP-15). Each run installs fake timers, uses fresh mocks, advances to 6,001 ms, checks against `expectedRace`, and restores real timers in a `finally`.

Generators (in `backup_race.test.ts`, or in `support/arbitraries.ts` if shared):

```ts
// Boundary values are listed per range, so every generated value is in range by construction.
const msArb = (min: number, max: number, boundaries: number[]) =>
  fc.oneof(fc.constantFrom(...boundaries), fc.integer({ min, max }));
const ALL_MS = [0, 2499, 2500, 2501, 4999, 5000, 5001, 6000];
const anyOutcomeArb = fc.oneof(
  fc.record({ kind: fc.constantFrom("valid" as const, "zeroValid" as const, "fail" as const),
              ms: msArb(0, 6000, ALL_MS) }),
  fc.constant({ kind: "never" as const }),
);

// In C by construction: a valid primary at 2,500 ms or later, a 0-valid or failing primary at any time, or never.
const bugPrimaryArb = fc.oneof(
  fc.record({ kind: fc.constant("valid" as const), ms: msArb(2500, 6000, [2500, 2501, 4999, 5000, 5001, 6000]) }),
  fc.record({ kind: fc.constantFrom("zeroValid" as const, "fail" as const), ms: msArb(0, 6000, ALL_MS) }),
  fc.constant({ kind: "never" as const }),
);
// Not in C by construction: a valid primary before 2,500 ms.
const fastPrimaryArb = fc.record({ kind: fc.constant("valid" as const), ms: msArb(0, 2499, [0, 1, 2498, 2499]) });
```

The backup's `ms` is its delay from its own start, so its absolute time is `backupStart + ms` (up to 8,500 ms), which the Oracle handles.

1. **Property 1, bug condition** (seed 701007): `fc.record({ primary: bugPrimaryArb, backup: anyOutcomeArb })`. Checks everything in Fix Checking. **Validates: Requirements 2.1 to 2.12, 2.15.**
2. **Property 2, preservation** (seed 702007): `fc.record({ primary: fastPrimaryArb, backup: anyOutcomeArb })`. Checks the F result for a fast primary: 200 with the primary's Candidates at `primary.ms`, exactly one Model call, `backup.calls.length = 0`, and log `{ status: 200, tokenCount: 5, candidateCount: 1, model: "primary" }`. **Validates: Requirements 3.1, 3.5.**
3. **Property 3, full schedule oracle** (seed 703007): `fc.record({ primary: anyOutcomeArb, backup: anyOutcomeArb })` over the whole outcome space, as REQ-BACKUP-15 asks. Checks: status 503 exactly when no call produced a Reply before 5,000 ms; a 200 with Candidates equals the earliest Winning_Reply's output, primary on a tie; `backup.calls.length ≤ 1`; if `backup.calls[0].at < 2500` then the primary had Finished without a Winning_Reply at exactly that time; and `settledAt ≤ 5000`. **Validates: Requirements 2.5, 2.7, 2.9, 2.10, 2.15.**

Each property test has a comment `// Feature: expansion-backup-model, Property N: …` above it, as the shorthand-expansion properties do.

### Integration Tests

- **Whole Worker suite**: `cd worker && npm test` (`tsc --noEmit && vitest run`) passes with every existing test and the new file (REQ-BACKUP-16, 3.10). `config.test.ts` still passes, which confirms that `wrangler.jsonc` is unchanged, that only `log.ts` calls `console`, and that every description has its ID prefix.
- **Entry point wiring**: one test in `backup_race.test.ts` calls `worker.fetch` from `src/index.ts` with an `Env` whose `AI` is a `MockAi`, and a request whose body makes the mock's reply 0-valid. It checks that `MockAi.runs` holds the Primary_Model first and then the Backup_Model, with the same inputs. This confirms both callers come from the one `AI` binding (REQ-BACKUP-13, 3.7). `MockAi` answers immediately, so no fake timers are needed.
- **Hosted check, Run 3** (REQ-BACKUP-18): after the deploy, the user runs `eval/expansion_latency.js` at a busy hour and provides the output; the agent records it as Run 3 in `eval/expansion_latency.md` with the same method, tables and medians as runs 1 and 2. This is a measurement, not a pass/fail test, and the agent sends no requests.
- **Steering check** (REQ-BACKUP-19): `.kiro/steering/tech.md` names both models on the Backend line.
