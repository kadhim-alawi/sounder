# Bugfix Requirements Document

## Introduction

At busy hours `POST /expand` returns 503 when the one Model, Llama 4 Scout, does not answer within the 5-second server model timeout (REQ-EXPAND-9). The app then shows the Failure_Message `No suggestions. Add letters or speak what you typed.` (REQ-FAIL-1).

Evidence, from `eval/expansion_latency.md`:

- Run 1 (2026-11-28, Firefox): 4 of 24 requests returned 503, each after 5,063 to 5,156 ms in the network panel. The median of all 24 requests plus one frame was 4,246 ms; the 200-only median plus one frame was 3,881 ms. REQ-LATENCY-1 (median under 3,000 ms) was not met. The user reports this run was at about 18:00 Asia/Riyadh; the file itself records the date only.
- Run 2 (2026-11-28, about 23:40 Asia/Riyadh, Chrome): 0 of 24 failed, median plus one frame 2,744 ms.

So at busy times about 1 Expand in 6 ends in the Failure_Message. Judges are likely to test at such times.

The fix keeps Scout as the primary Model and adds a backup Model that is started when Scout is slow or fails. This is a bugfix to the `shorthand-expansion` spec. It amends REQ-EXPAND-8, REQ-EXPAND-9, REQ-EXPAND-10 and REQ-LOG-2 of that spec and leaves every other requirement there unchanged. New criteria use the area `REQ-BACKUP-n`, which no earlier spec uses. Tests and doc comments cite these IDs.

### Model facts (checked 2026-11-29 on the Cloudflare model pages)

- Primary: `@cf/meta/llama-4-scout-17b-16e-instruct` ([model page](https://developers.cloudflare.com/workers-ai/models/llama-4-scout-17b-16e-instruct/)). Text generation, Cloudflare-hosted. Spike 3 (`spikes/RESULTS.md`), run 1 (2026-11-27): 5 of 6 hits, 22 of 24 valid, median 2,813 ms. Run 2 (same script, 2026-11-27): 4 of 6 hits, 22 of 24 valid, median 1,189 ms.
- Backup: `@cf/meta/llama-3.3-70b-instruct-fp8-fast` ([model page](https://developers.cloudflare.com/workers-ai/models/llama-3.3-70b-instruct-fp8-fast/)). Text generation, Cloudflare-hosted, "Llama 3.3 70B quantized to fp8 precision, optimized to be faster". The page's synchronous parameters include `messages`, `max_tokens` (default 256) and `temperature` (default 0.6, range 0 to 5), and its output has a `response` string, so the same call shape and the same Reply_Processor apply. Spike 3 (`spikes/RESULTS.md`), run 1 (2026-11-27): 2 of 6 hits, 23 of 24 valid, median 1,710 ms. Run 2 (same script, 2026-11-27): 2 of 6 hits, 23 of 24 valid, median 1,082 ms.
- Both models are reached through the existing `AI` binding, so `wrangler.jsonc` needs no change.

### Bug condition

A request is in the bug condition when it passes every check before the Model (E9) and the primary Model has not produced a Winning_Reply (defined below) within 2,500 ms of the primary call starting. This includes a primary that throws, a primary that is slow or never answers, and a primary whose reply gives 0 valid Candidates.

```pascal
FUNCTION isBugCondition(X)
  INPUT: X = a POST /expand that passes REQ-EXPAND-1 to REQ-EXPAND-7,
         with the primary outcome (time t, kind: valid | zeroValid | fail | never)
  RETURN NOT (X.primary.kind = valid AND X.primary.t < 2500)
END FUNCTION
```

For a request in the bug condition, the Backup_Call starts at the earliest of: 2,500 ms with no Winning_Reply from the primary; the primary failing; the primary replying with 0 valid Candidates. It starts at most once.

```pascal
FUNCTION backupStartTime(X)
  INPUT: X as above, with isBugCondition(X) = true
  OUTPUT: time in ms after t0
  IF X.primary.kind IN {fail, zeroValid} AND X.primary.t < 2500 THEN
    RETURN X.primary.t
  END IF
  RETURN 2500
END FUNCTION
```

For every request outside the bug condition (all requests rejected before the Model, and every request whose primary gives valid Candidates before 2,500 ms), the response must be the same as today (section 3).

### Terms used below

- **Primary_Model**: `@cf/meta/llama-4-scout-17b-16e-instruct`.
- **Backup_Model**: `@cf/meta/llama-3.3-70b-instruct-fp8-fast`.
- **Primary_Call** and **Backup_Call**: one call to the Primary_Model or Backup_Model through its injected Model_Caller.
- **t0**: the moment the Primary_Call starts. All times below are measured from t0.
- **Reply**: a Model call that resolves with a value before the 5,000 ms limit, whatever the value is. A call that throws is a Failure, not a Reply. An unparseable value is still a Reply (it gives 0 valid Candidates, as REQ-EXPAND-10 already treats it).
- **Winning_Reply**: a Reply for which the existing Reply_Processor (REQ-REPLY-1 to REQ-REPLY-4) returns 1 or more Candidates.
- **Finished**: a call has Finished when it has produced a Reply or a Failure.
- **Model_Log_Field**: the new Worker_Log field `model`, with the value `primary`, `backup` or `none`.

### Decisions on the questions (resolved 2026-11-29)

The brief left these points open. The user has answered each one, and the criteria below follow these decisions. Each criterion that depends on a decision is flagged with its letter.

- **Q1. A reply that arrives after 5,000 ms.** Resolved: default accepted. It is not a Reply. It is ignored and cannot change the response or the log. A reply at exactly 5,000 ms also does not count: the limit is checked first (REQ-BACKUP-9). This matches today's behaviour, where a Model that has not answered at 5,000 ms gives 503.
- **Q2. "Usable answer" for the 2,500 ms trigger.** Resolved: changed from the default. Usable means a Winning_Reply, and a primary Reply with 0 valid Candidates before 2,500 ms starts the Backup_Call at once, as a throw does. The Backup_Call starts at the earliest of: 2,500 ms with no Winning_Reply from the primary; the primary failing; the primary replying with 0 valid Candidates. It still starts at most once per request (REQ-BACKUP-3, REQ-BACKUP-5, REQ-BACKUP-8).
- **Q3. A primary Failure after the Backup_Call has started.** Resolved: default accepted. It changes nothing except that the primary has Finished. The Backup_Call keeps running and is not started again. If the Backup_Call had already Finished, both have Finished and the response is decided at once (REQ-BACKUP-10).
- **Q4. `model` on a 200 with an empty list.** Resolved: default accepted. `none`, because no model's Candidates were returned. `none` is also used for every non-200 response.
- **Q5. Two Winning_Replies at the same instant.** Resolved: default accepted. The Primary_Model wins the tie, because its sentences scored better in spike 3.
- **Q6. The "small margin" for the response time.** Resolved: default accepted. In tests with fake timers the response settles at or before 5,000 ms of fake time after t0, with no extra margin. On the real Worker the margin is the time to build and send the response, which tests do not measure.
- **Q7. Which existing tests may change.** The brief allows changing only the one-Model-call assertion. The existing 503 tests (a primary that rejects, a primary that never answers) and the log privacy test also depend on the new behaviour: they need a Backup_Model mock that fails, and the log test checks the exact set of log keys, which gains `model`. Resolved: default accepted. The shared test harnesses may give the Backup_Model mock a failing default, and the log key list may gain `model`. Every changed test is listed with its reason (REQ-BACKUP-17).
- **Q8. Steering.** `tech.md` names only the Primary_Model for `/expand`. Resolved: default accepted. Add one line naming the Backup_Model, so steering matches what is built.
- **Q9. Spike 3 medians.** Resolved: the 1,082 ms median is from spike 3's second run, made by the user on 2026-11-27 with the same script. It has been added to `spikes/RESULTS.md` under Spike 3 as Run 2. This spec cites both runs: backup median 1,710 ms in run 1 and 1,082 ms in run 2.
- **Q10. When both calls fail early.** The brief's test list says "both fail or time out (503 at 5 s)", but its rules say the response is decided "at the limit, or when both calls have finished". Resolved: default accepted. When both calls have failed, 503 is returned at once, before 5,000 ms; 503 at exactly 5,000 ms applies when a call is still running (REQ-BACKUP-10, REQ-BACKUP-14).
- **Q11. Extra Model cost.** At busy times many requests make two Model calls. Resolved: no extra limit. The brief sets no cost limit, and this spec adds none. The resulting limitation is recorded under Known limitations.

### Known limitations

- Both models share the Workers AI free daily allowance. If it runs out, both calls fail and the request returns 503 `model_unavailable`, as today. Because busy-hour requests can make two Model calls, the allowance may run out sooner than with one model.

## Bug Analysis

### Current Behavior (Defect)

1.1 WHEN a POST `/expand` passes every check before the Model and the Primary_Model has not answered within 5,000 ms THEN the system returns 503 `model_unavailable` and the app shows the Failure_Message, as in 4 of 24 requests of run 1

1.2 WHEN the Primary_Model call throws THEN the system returns 503 `model_unavailable` at once without trying any other model

1.3 WHEN the Primary_Model replies with 0 valid Candidates THEN the system returns 200 with an empty list without trying any other model, and the app shows the Failure_Message

1.4 WHEN the Primary_Model is slow but answers within 5,000 ms THEN the system waits for it with no alternative, so the response time is the Primary_Model's time alone (run 1: 200-only median plus one frame 3,881 ms, over the 3,000 ms budget of REQ-LATENCY-1)

### Expected Behavior (Correct)

2.1 REQ-BACKUP-1: WHEN a POST `/expand` passes REQ-EXPAND-1 to REQ-EXPAND-7 THEN the system SHALL start the Primary_Call to `@cf/meta/llama-4-scout-17b-16e-instruct` at once, with the messages, temperature 0.2 and max_tokens 200 of REQ-EXPAND-8 (amends REQ-EXPAND-8: the Primary_Call is always made, and a Backup_Call may follow)

2.2 REQ-BACKUP-2: WHEN a Backup_Call is made THEN the system SHALL call `@cf/meta/llama-3.3-70b-instruct-fp8-fast` with the same messages as the Primary_Call, temperature 0.2 and max_tokens 200, and SHALL send no `response_format` and no `tags`, as for the Primary_Call

2.3 REQ-BACKUP-3: WHEN 2,500 ms have passed since t0, the Primary_Call has produced no Winning_Reply and the Backup_Call has not started THEN the system SHALL start the Backup_Call; WHEN the Primary_Call replies before 2,500 ms with 0 valid Candidates THEN the system SHALL start the Backup_Call at once (Q2)

2.4 REQ-BACKUP-4: WHEN the Primary_Call throws before 2,500 ms THEN the system SHALL start the Backup_Call at once

2.5 REQ-BACKUP-5: WHEN a request is handled THEN the system SHALL start the Backup_Call at most once, SHALL never start it before 2,500 ms unless the Primary_Call had already Finished without a Winning_Reply (a Failure, or a Reply with 0 valid Candidates), and SHALL never start it after the response has been decided

2.6 REQ-BACKUP-6: WHEN a Reply arrives from either call THEN the system SHALL pass it through the existing Reply_Processor with the request's Token_List, unchanged (REQ-REPLY-1 to REQ-REPLY-4)

2.7 REQ-BACKUP-7: WHEN the first Winning_Reply arrives, from either call, before 5,000 ms THEN the system SHALL return 200 with body `{"candidates":[...]}` holding that Reply's Reply_Processor output; IF two Winning_Replies arrive at the same instant THEN the Primary_Model's SHALL win (Q5)

2.8 REQ-BACKUP-8: WHEN a Reply with 0 valid Candidates arrives from the Primary_Call while the Backup_Call has not Finished (including a Backup_Call started at that moment under REQ-BACKUP-3), or from the Backup_Call while the Primary_Call is still running THEN the system SHALL NOT return it and SHALL keep waiting (Q2)

2.9 REQ-BACKUP-9: WHEN 5,000 ms have passed since t0 and no Winning_Reply has arrived THEN the system SHALL return 200 with `{"candidates":[]}` if at least one call produced a Reply before 5,000 ms, and 503 `model_unavailable` otherwise; a reply settling at or after 5,000 ms SHALL NOT count as a Reply (Q1) (amends REQ-EXPAND-9 and REQ-EXPAND-10: the 5-second limit now covers both calls, measured from t0)

2.10 REQ-BACKUP-10: WHEN both the Primary_Call and the Backup_Call have Finished before 5,000 ms with no Winning_Reply THEN the system SHALL return at once 200 with `{"candidates":[]}` if at least one call produced a Reply, and 503 `model_unavailable` if both calls failed; a Primary_Call Failure after the Backup_Call has started SHALL change nothing else (Q3)

2.11 REQ-BACKUP-11: WHEN the response has been decided THEN the system SHALL abort, best effort, the AbortSignal of every call still running, SHALL clear its timers, and SHALL ignore any later result of either call, which SHALL NOT change the response or be logged

2.12 REQ-BACKUP-12: WHEN a `/expand` response is logged THEN the Worker_Log line SHALL hold exactly the fields `event`, `status`, `latencyMs`, `tokenCount`, `candidateCount` and `model`, where `model` is `primary` or `backup` for a 200 whose Candidates came from that model's Winning_Reply, and `none` for a 200 with an empty list (Q4) and for every non-200 response (amends REQ-LOG-2; REQ-LOG-3 is unchanged and `model` is not user content)

2.13 REQ-BACKUP-13: WHEN the Expand_Endpoint is built THEN the Primary_Model and the Backup_Model SHALL each be reached through an injected Model_Caller, so tests pass mocks whose names begin with `Mock` and no test calls the real AI_Binding (extends REQ-WORKERTEST-2)

2.14 REQ-BACKUP-14: WHEN the Worker tests run THEN they SHALL include example tests with fake timers for: a fast primary Winning_Reply (no Backup_Call); a slow primary with a backup Winning_Reply (200 from the backup, Backup_Call started at 2,500 ms and not at 2,499 ms); a primary that throws early (Backup_Call started at once); a primary 0-valid Reply early, before 2,500 ms (Backup_Call started at once, at the time of that Reply, not at 2,500 ms); a primary 0-valid Reply and a backup Winning_Reply (backup wins); both 0-valid (200 with an empty list); both failing (503 as soon as the Backup_Call fails, before 5,000 ms); both never answering (503 at 5,000 ms and not at 4,999 ms, with both signals aborted); and the `model` log field in each case

2.15 REQ-BACKUP-15: WHEN the Worker tests run THEN they SHALL include a `fast-check` property test, with a fixed seed, at least 100 runs, inputs generated to satisfy their preconditions by construction, and no `fc.pre` or `.filter`, over random outcome schedules for both models (answer time 0 to 6,000 ms or never; outcome a Winning_Reply, a 0-valid Reply, or a Failure), checking that: the status is 503 exactly when neither call produced a Reply before 5,000 ms; a 200 with Candidates holds the output of the earliest Winning_Reply (primary on a tie); the Backup_Call is made at most once and is never started before 2,500 ms unless the Primary_Call had already Finished (a Failure, or a Reply with 0 valid Candidates); when the Primary_Call Finishes before 2,500 ms without a Winning_Reply, the Backup_Call starts at that moment; and the response settles at or before 5,000 ms of fake time after t0 (Q6)

2.16 REQ-BACKUP-16: WHEN the Worker tests run THEN every existing Worker test SHALL still pass, and every test description SHALL begin with the requirement IDs it covers, followed by a colon (REQ-WORKERTEST-6)

2.17 REQ-BACKUP-17: WHEN an existing test is changed THEN the change SHALL be limited to an assertion that contradicts the new requirements (for example the exact one-Model-call assertion of REQ-EXPAND-8 or the exact log key list of REQ-LOG-2) or to giving a shared harness a Backup_Model mock (Q7), and every changed test SHALL be listed with the reason in the task record

2.18 REQ-BACKUP-18: WHEN the fix is deployed THEN the user SHALL re-run `eval/expansion_latency.js` on the hosted site at a busy hour (about 18:00 Asia/Riyadh), and the results the user provides SHALL be recorded as Run 3 in `eval/expansion_latency.md` with the same method, tables and medians as runs 1 and 2; the agent SHALL send no requests and SHALL record only what the user provides

2.19 REQ-BACKUP-19: WHEN the fix is complete THEN `.kiro/steering/tech.md` SHALL name the Backup_Model next to the Primary_Model for `POST /expand` (Q8)

### Unchanged Behavior (Regression Prevention)

3.1 WHEN the Primary_Call produces a Winning_Reply before 2,500 ms THEN the system SHALL CONTINUE TO return the same status, body and headers as today, and SHALL make no Backup_Call; the log line SHALL CONTINUE TO hold the same four numbers, with `model` `primary` added

3.2 WHEN a request is rejected before the Model (405, 429, 415, 413, 400) THEN the system SHALL CONTINUE TO follow REQ-EXPAND-1 to REQ-EXPAND-7 and the E9 check order exactly, make no Model call of either kind, and log the same four numbers, with `model` `none` added

3.3 WHEN any `/expand` response is sent THEN the system SHALL CONTINUE TO set the headers and error bodies of REQ-EXPAND-11, including `{"error":"model_unavailable"}` for 503

3.4 WHEN a POST `/expand` is received THEN the system SHALL CONTINUE TO call the Rate_Limiter exactly once, before reading the body, however many Model calls follow (REQ-EXPAND-6, REQ-EXPAND-7)

3.5 WHEN a Reply is processed THEN the system SHALL CONTINUE TO use the Reply_Processor, the TS_Validator and the Validator_Fixture unchanged (REQ-REPLY-1 to REQ-REPLY-6, REQ-VALIDATOR-1 to REQ-VALIDATOR-7)

3.6 WHEN the Worker handles any request THEN it SHALL CONTINUE TO store no request data (REQ-LOG-1) and to log no Token, Candidate, request body, Model reply text, header value or IP address (REQ-LOG-3)

3.7 WHEN any path is requested THEN routing SHALL CONTINUE TO follow REQ-ROUTE-1 to REQ-ROUTE-5, and `wrangler.jsonc` SHALL CONTINUE TO be exactly as it is, with no change at all

3.8 WHEN code is pushed THEN `.github/workflows/deploy.yml` SHALL CONTINUE TO be exactly as it is (REQ-PIPE-1 to REQ-PIPE-3)

3.9 WHEN the app uses Expand THEN the whole Flutter client SHALL CONTINUE TO behave as today, including the 6-second client timeout (REQ-WAIT-5), the Failure_Message (REQ-FAIL-1) and local validation of every Candidate (REQ-CHOICE-1), with no file under `app/` changed

3.10 WHEN the Worker tests run THEN they SHALL CONTINUE TO run with `cd worker && npm test`, call no real binding or network, and keep the existing property tests with their fixed seeds (REQ-WORKERTEST-1 to REQ-WORKERTEST-6)
