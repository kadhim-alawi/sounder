// Tests for the Backup_Model race of `POST /expand` (expansion-backup-model
// bugfix, REQ-BACKUP-1 to REQ-BACKUP-15). Every model is a MockModelCaller;
// nothing reaches a real binding or the network (REQ-BACKUP-13,
// REQ-WORKERTEST-2). Tokens and candidates are synthetic test data, not user
// text, and nothing here logs them (REQ-LOG-3). Time is fake: t0 = 0.
import fc from "fast-check";
import { afterEach, describe, expect, it, vi } from "vitest";
import type { Env } from "../src/env";
import { handleExpand, type ExpandDeps } from "../src/expand";
import worker from "../src/index";
import { consoleLog, type ExpandLogEntry } from "../src/log";
import { workersAiModelCaller } from "../src/model";
import { BACKUP_MODEL_ID, MAX_TOKENS, MODEL_ID, TEMPERATURE, buildMessages } from "../src/prompt";
import {
  MockAi,
  MockAssets,
  MockModelCaller,
  MockRateLimiter,
  type MockModelBehaviour,
} from "./support/mocks";

const URL_EXPAND = "https://sounder.test/expand";
const TOKENS = ["I", "W", "S", "W", "P"];
const VALID_BODY = JSON.stringify({ tokens: TOKENS });

/** Synthetic replies. The two Winning_Replies differ so the source shows in the body. */
const PRIMARY_CANDIDATE = "I want some water please";
const BACKUP_CANDIDATE = "I wish someone would phone";
const PRIMARY_WIN = { response: JSON.stringify({ candidates: [PRIMARY_CANDIDATE] }) };
const BACKUP_WIN = { response: JSON.stringify({ candidates: [BACKUP_CANDIDATE] }) };
const ZERO_VALID = { response: "no json here" };

/** Fake timers for every race test (design, shared test setup). */
function useRaceTimers(): void {
  vi.useFakeTimers({ toFake: ["setTimeout", "clearTimeout", "Date"], now: 0 });
}

afterEach(() => {
  vi.useRealTimers();
});

// ---------------------------------------------------------------------------
// Harness
// ---------------------------------------------------------------------------

interface RaceHarness {
  deps: ExpandDeps;
  limiter: MockRateLimiter;
  primary: MockModelCaller;
  backup: MockModelCaller;
  logs: ExpandLogEntry[];
}

/**
 * Builds `ExpandDeps` with a MockRateLimiter(20), a primary and a backup
 * MockModelCaller, a `now` that counts 1 ms per read (latency only) and a
 * captured log (REQ-BACKUP-13).
 */
function raceHarness(primary: MockModelBehaviour, backup: MockModelBehaviour): RaceHarness {
  const limiter = new MockRateLimiter(20);
  const p = new MockModelCaller(primary);
  const b = new MockModelCaller(backup);
  const logs: ExpandLogEntry[] = [];
  let clock = 1000;
  const deps: ExpandDeps = {
    rateLimiter: limiter,
    modelCaller: p.caller,
    backupModelCaller: b.caller,
    now: () => clock++,
    log: (entry: ExpandLogEntry) => logs.push(entry),
  };
  return { deps, limiter, primary: p, backup: b, logs };
}

interface Started {
  readonly settled: Response | undefined;
  readonly settledAt: number | undefined;
}

/**
 * Starts `handleExpand` with the valid five-Token request and lets the checks
 * run (0 ms steps) until the Primary_Call is made, so t0 = 0.
 */
async function startExpand(h: RaceHarness): Promise<Started> {
  const state: { settled: Response | undefined; settledAt: number | undefined } = {
    settled: undefined,
    settledAt: undefined,
  };
  const request = new Request(URL_EXPAND, {
    method: "POST",
    headers: { "Content-Type": "application/json", "CF-Connecting-IP": "198.51.100.23" },
    body: VALID_BODY,
  });
  void handleExpand(request, h.deps).then((r) => {
    state.settled = r;
    state.settledAt = Date.now();
  });
  for (let i = 0; i < 100 && h.primary.calls.length !== 1; i++) {
    await vi.advanceTimersByTimeAsync(0);
  }
  return state;
}

// ---------------------------------------------------------------------------
// Schedules and the Oracle (design, Fix Checking)
// ---------------------------------------------------------------------------

type Outcome =
  | { kind: "valid" | "zeroValid" | "fail"; ms: number }
  | { kind: "never" };

interface Schedule {
  primary: Outcome;
  backup: Outcome;
}

/** The mock behaviour for one model's planned [outcome]. */
function behaviourOf(outcome: Outcome, win: unknown): MockModelBehaviour {
  switch (outcome.kind) {
    case "valid":
      return { kind: "after", ms: outcome.ms, reply: win };
    case "zeroValid":
      return { kind: "after", ms: outcome.ms, reply: ZERO_VALID };
    case "fail":
      return { kind: "afterReject", ms: outcome.ms };
    case "never":
      return { kind: "never" };
  }
}

type Source = "primary" | "backup";

interface Expected {
  status: number;
  body: unknown;
  model: Source | "none";
  candidateCount: number;
  /** ms after t0, or null when no Backup_Call is started. */
  backupStart: number | null;
  settleAt: number;
  /** Finished before or at the deciding event (design D3 order). */
  primaryFinished: boolean;
  backupFinished: boolean;
}

/** Processing order of events due at the same fake time (design D3). */
const RANK = { deadline: 0, backupTimer: 1, primary: 2, backup: 3 } as const;

/** The Oracle `expectedRace(s)` of the design's Fix Checking pseudocode. */
function expectedRace(s: Schedule): Expected {
  const pAt = s.primary.kind === "never" ? Infinity : s.primary.ms;
  let backupStart: number | null;
  if (s.primary.kind === "valid" && pAt < 2500) backupStart = null; // not in C
  else if ((s.primary.kind === "fail" || s.primary.kind === "zeroValid") && pAt < 2500) backupStart = pAt;
  else backupStart = 2500;
  // Vitest fake clock rule (vitest/dist/chunks/index.D5jWOaqm.js, addTimer:
  // `callAt = now + (parseInt(delay) || (clock.duringTick ? 1 : 0))`). The
  // Primary_Call is made outside a tick (the 0 ms advances in startExpand run
  // no timer, so doTick is synchronous), so its 0 ms delay stays 0. The
  // Backup_Call is always made inside `advanceTimersByTimeAsync(6001)`, either
  // from a primary result callback or from the 2,500 ms backup timer, where
  // `duringTick` is true, so its 0 ms delay becomes 1 ms. This effective time
  // is used for every rule below: the deadline (Q1), the tie (Q5) and settleAt.
  // User-approved oracle change, recorded in .kiro/evidence/LOG.md.
  const backupDelay = (ms: number): number => (ms === 0 ? 1 : ms);
  const bAt =
    backupStart === null || s.backup.kind === "never" ? Infinity : backupStart + backupDelay(s.backup.ms);

  const counts = (at: number): boolean => at < 5000; // Q1

  const wins: Array<{ t: number; src: Source }> = [];
  if (s.primary.kind === "valid" && counts(pAt)) wins.push({ t: pAt, src: "primary" });
  if (s.backup.kind === "valid" && counts(bAt)) wins.push({ t: bAt, src: "backup" });

  let result: Omit<Expected, "primaryFinished" | "backupFinished">;
  let decidingRank: number;
  if (wins.length > 0) {
    // Minimum by time, primary first on equal time (Q5): primary is pushed first.
    const win = wins.reduce((a, b) => (b.t < a.t ? b : a));
    result = {
      status: 200,
      body: { candidates: [win.src === "primary" ? PRIMARY_CANDIDATE : BACKUP_CANDIDATE] },
      model: win.src,
      candidateCount: 1,
      backupStart,
      settleAt: win.t,
    };
    decidingRank = RANK[win.src];
  } else {
    const replied =
      (s.primary.kind === "zeroValid" && counts(pAt)) || (s.backup.kind === "zeroValid" && counts(bAt));
    const pDone = s.primary.kind !== "never" && counts(pAt);
    const bDone = s.backup.kind !== "never" && counts(bAt);
    const settleAt = pDone && bDone ? Math.max(pAt, bAt) : 5000; // REQ-BACKUP-10, REQ-BACKUP-9
    decidingRank = pDone && bDone ? (bAt >= pAt ? RANK.backup : RANK.primary) : RANK.deadline;
    result = {
      status: replied ? 200 : 503,
      body: replied ? { candidates: [] } : { error: "model_unavailable" },
      model: "none",
      candidateCount: 0,
      backupStart,
      settleAt,
    };
  }

  const finished = (at: number, rank: number): boolean =>
    at !== Infinity && (at < result.settleAt || (at === result.settleAt && rank <= decidingRank));
  return {
    ...result,
    primaryFinished: finished(pAt, RANK.primary),
    backupFinished: finished(bAt, RANK.backup),
  };
}

// ---------------------------------------------------------------------------
// Generators (design, Property-Based Tests)
// ---------------------------------------------------------------------------

// Boundary values are listed per range, so every generated value is in range by construction.
const msArb = (min: number, max: number, boundaries: number[]) =>
  fc.oneof(fc.constantFrom(...boundaries), fc.integer({ min, max }));
const ALL_MS = [0, 2499, 2500, 2501, 4999, 5000, 5001, 6000];
const anyOutcomeArb = fc.oneof(
  fc.record({
    kind: fc.constantFrom("valid" as const, "zeroValid" as const, "fail" as const),
    ms: msArb(0, 6000, ALL_MS)
  }),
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

// ---------------------------------------------------------------------------
// Running one schedule
// ---------------------------------------------------------------------------

/**
 * Checks one Schedule against the Oracle; runs under fake timers. Returns the
 * harness and the started request so a property can add its own checks.
 */
async function checkSchedule(s: Schedule): Promise<{ h: RaceHarness; started: Started }> {
  const exp = expectedRace(s);
  const h = raceHarness(behaviourOf(s.primary, PRIMARY_WIN), behaviourOf(s.backup, BACKUP_WIN));
  const started = await startExpand(h);
  expect(h.primary.calls).toHaveLength(1);
  expect(h.primary.calls[0]!.at).toBe(0);

  await vi.advanceTimersByTimeAsync(6001);

  const response = started.settled;
  const backupCalled = exp.backupStart !== null && exp.backupStart <= exp.settleAt;
  const log = h.logs[0] as (ExpandLogEntry & { model?: unknown }) | undefined;
  const actual = {
    status: response?.status,
    body: response === undefined ? undefined : JSON.parse(await response.clone().text()),
    model: log?.model,
    logCount: h.logs.length,
    settledAt: started.settledAt,
    backupCalls: h.backup.calls.length,
    backupAt: h.backup.calls[0]?.at ?? null,
    primaryAborted: h.primary.calls[0]!.signal.aborted,
    backupAborted: h.backup.calls[0]?.signal.aborted ?? null,
  };
  const expected = {
    status: exp.status,
    body: exp.body,
    model: exp.model,
    logCount: 1,
    settledAt: exp.settleAt,
    backupCalls: backupCalled ? 1 : 0,
    backupAt: backupCalled ? exp.backupStart : null,
    primaryAborted: !exp.primaryFinished,
    backupAborted: backupCalled ? !exp.backupFinished : null,
  };
  expect(actual).toEqual(expected);

  // REQ-BACKUP-1, REQ-BACKUP-2: both calls got the same messages.
  const messages = buildMessages(TOKENS);
  expect(h.primary.calls[0]!.messages).toEqual(messages);
  if (backupCalled) expect(h.backup.calls[0]!.messages).toEqual(messages);

  // REQ-BACKUP-12: one log line with the expected fields.
  expect(log).toMatchObject({
    status: exp.status,
    tokenCount: 5,
    candidateCount: exp.candidateCount,
    model: exp.model,
  });

  // REQ-EXPAND-11 headers.
  expect(response!.headers.get("Content-Type")).toBe("application/json");
  expect(response!.headers.get("Cache-Control")).toBe("no-store");
  expect(response!.headers.has("Access-Control-Allow-Origin")).toBe(false);

  // REQ-BACKUP-11: no race timer is left. The mocks ignore their signal (design
  // R1), so a mock timer may still be due up to 8,500 ms; run past it first.
  await vi.advanceTimersByTimeAsync(2500);
  expect(vi.getTimerCount()).toBe(0);
  expect(h.logs).toHaveLength(1);
  return { h, started };
}

// ---------------------------------------------------------------------------
// Property 1
// ---------------------------------------------------------------------------

describe("REQ-BACKUP-15: backup race properties", () => {
  // Feature: expansion-backup-model, Property 1: Bug Condition - Backup race for slow, failing or empty primary
  it("REQ-BACKUP-15, REQ-BACKUP-1, REQ-BACKUP-2, REQ-BACKUP-3, REQ-BACKUP-4, REQ-BACKUP-5, REQ-BACKUP-6, REQ-BACKUP-7, REQ-BACKUP-8, REQ-BACKUP-9, REQ-BACKUP-10, REQ-BACKUP-11, REQ-BACKUP-12: Property 1, a slow, failing or empty primary starts the backup once and the result matches the race oracle", async () => {
    // **Validates: Requirements 2.1, 2.2, 2.3, 2.4, 2.5, 2.6, 2.7, 2.8, 2.9, 2.10, 2.11, 2.12, 2.15**
    await fc.assert(
      fc.asyncProperty(fc.record({ primary: bugPrimaryArb, backup: anyOutcomeArb }), async (s) => {
        useRaceTimers();
        try {
          await checkSchedule(s);
        } finally {
          vi.useRealTimers();
        }
      }),
      { seed: 701007, numRuns: 100 },
    );
  });

  // Feature: expansion-backup-model, Property 2: Preservation - Fast primary and pre-model rejections unchanged
  it("REQ-BACKUP-15, REQ-EXPAND-8, REQ-EXPAND-10, REQ-EXPAND-11, REQ-REPLY-1, REQ-LOG-3: Property 2, a primary Winning_Reply before 2,500 ms gives the same 200 as today with no Backup_Call", async () => {
    // **Validates: Requirements 3.1, 3.2, 3.3, 3.4, 3.5, 3.6**
    await fc.assert(
      fc.asyncProperty(fc.record({ primary: fastPrimaryArb, backup: anyOutcomeArb }), async (s) => {
        useRaceTimers();
        try {
          const h = raceHarness(behaviourOf(s.primary, PRIMARY_WIN), behaviourOf(s.backup, BACKUP_WIN));
          const started = await startExpand(h);
          expect(h.primary.calls).toHaveLength(1);
          expect(h.primary.calls[0]!.at).toBe(0);

          await vi.advanceTimersByTimeAsync(6001);

          const response = started.settled;
          expect(response).toBeDefined();
          expect(started.settledAt).toBe(s.primary.ms);
          expect(response!.status).toBe(200);
          expect(JSON.parse(await response!.clone().text())).toEqual({ candidates: [PRIMARY_CANDIDATE] });
          // Exactly one Model call, and no Backup_Call.
          expect(h.primary.calls).toHaveLength(1);
          expect(h.backup.calls).toHaveLength(0);
          expect(h.primary.calls[0]!.messages).toEqual(buildMessages(TOKENS));
          // One log line with the same four numbers as today, plus `model: "primary"` (REQ-BACKUP-12, added in task 3.10).
          expect(h.logs).toHaveLength(1);
          expect(h.logs[0]).toMatchObject({ status: 200, tokenCount: 5, candidateCount: 1, model: "primary" });
          // REQ-EXPAND-11 headers.
          expect(response!.headers.get("Content-Type")).toBe("application/json");
          expect(response!.headers.get("Cache-Control")).toBe("no-store");
          expect(response!.headers.has("Access-Control-Allow-Origin")).toBe(false);
        } finally {
          vi.useRealTimers();
        }
      }),
      { seed: 702007, numRuns: 100 },
    );
  });

  // Feature: expansion-backup-model, Property 3: Full-schedule race oracle
  it("REQ-BACKUP-15, REQ-BACKUP-5, REQ-BACKUP-7, REQ-BACKUP-9, REQ-BACKUP-10: Property 3, any schedule of both models matches the race oracle, settles by 5,000 ms and makes at most one Backup_Call", async () => {
    // **Validates: Requirements 2.5, 2.7, 2.9, 2.10, 2.15**
    await fc.assert(
      fc.asyncProperty(fc.record({ primary: anyOutcomeArb, backup: anyOutcomeArb }), async (s) => {
        useRaceTimers();
        try {
          // The result equals expectedRace(schedule).
          const { h, started } = await checkSchedule(s);
          const response = started.settled!;
          const body = JSON.parse(await response.clone().text()) as unknown;

          // REQ-BACKUP-5: at most one Backup_Call.
          expect(h.backup.calls.length).toBeLessThanOrEqual(1);
          const backupAt = h.backup.calls[0]?.at;

          // REQ-BACKUP-3, REQ-BACKUP-4, REQ-BACKUP-5: a Backup_Call before 2,500 ms
          // only when the primary Finished without a Winning_Reply at exactly that time.
          if (backupAt !== undefined && backupAt < 2500) {
            expect(s.primary.kind === "fail" || s.primary.kind === "zeroValid").toBe(true);
            expect(s.primary.kind !== "never" && s.primary.ms).toBe(backupAt);
          }

          // Absolute reply times from the schedule and the observed backup start.
          // A 0 ms backup delay is 1 ms on the fake clock (see expectedRace).
          const pAt = s.primary.kind === "never" ? Infinity : s.primary.ms;
          const bAt =
            backupAt === undefined || s.backup.kind === "never"
              ? Infinity
              : backupAt + (s.backup.ms === 0 ? 1 : s.backup.ms);
          const isReply = (kind: Outcome["kind"]): boolean => kind === "valid" || kind === "zeroValid";

          // REQ-BACKUP-9, REQ-BACKUP-10: 503 exactly when no call produced a Reply before 5,000 ms.
          const anyReply = (isReply(s.primary.kind) && pAt < 5000) || (isReply(s.backup.kind) && bAt < 5000);
          expect(response.status === 503).toBe(!anyReply);

          // REQ-BACKUP-7: a 200 with Candidates holds the earliest Winning_Reply, primary on a tie.
          const pWin = s.primary.kind === "valid" && pAt < 5000 ? pAt : Infinity;
          const bWin = s.backup.kind === "valid" && bAt < 5000 ? bAt : Infinity;
          if (pWin !== Infinity || bWin !== Infinity) {
            const winner = pWin <= bWin ? PRIMARY_CANDIDATE : BACKUP_CANDIDATE;
            expect(response.status).toBe(200);
            expect(body).toEqual({ candidates: [winner] });
          } else if (response.status === 200) {
            expect(body).toEqual({ candidates: [] });
          }

          // REQ-BACKUP-9: the response settles by 5,000 ms after t0.
          expect(started.settledAt).toBeDefined();
          expect(started.settledAt!).toBeLessThanOrEqual(5000);
        } finally {
          vi.useRealTimers();
        }
      }),
      { seed: 703007, numRuns: 100 },
    );
  });
});

// ---------------------------------------------------------------------------
// Example tests (design, Unit Tests; REQ-BACKUP-14)
// ---------------------------------------------------------------------------

/** Advances fake time to [t] ms after t0. */
async function advanceTo(t: number): Promise<void> {
  await vi.advanceTimersByTimeAsync(t - Date.now());
}

/** The parsed JSON body of a settled response. */
async function bodyOf(started: Started): Promise<unknown> {
  return JSON.parse(await started.settled!.clone().text());
}

/** Runs one schedule under fake timers and returns the harness and its started request. */
async function startRace(
  primary: MockModelBehaviour,
  backup: MockModelBehaviour,
): Promise<{ h: RaceHarness; started: Started }> {
  useRaceTimers();
  const h = raceHarness(primary, backup);
  const started = await startExpand(h);
  expect(h.primary.calls).toHaveLength(1);
  expect(h.primary.calls[0]!.at).toBe(0);
  return { h, started };
}

describe("REQ-BACKUP-14: backup race examples", () => {
  it("REQ-BACKUP-14, REQ-BACKUP-1, REQ-BACKUP-12, REQ-BACKUP-17: a fast primary answers at 400 ms and no Backup_Call is made", async () => {
    const { h, started } = await startRace({ kind: "after", ms: 400, reply: PRIMARY_WIN }, { kind: "after", ms: 0, reply: BACKUP_WIN });
    await advanceTo(400);
    expect(started.settledAt).toBe(400);
    expect(started.settled!.status).toBe(200);
    expect(await bodyOf(started)).toEqual({ candidates: [PRIMARY_CANDIDATE] });
    await advanceTo(6000);
    expect(h.backup.calls).toHaveLength(0);
    expect(h.logs).toHaveLength(1);
    expect(h.logs[0]).toMatchObject({ status: 200, tokenCount: 5, candidateCount: 1, model: "primary" });
  });

  it("REQ-BACKUP-14, REQ-BACKUP-3, REQ-BACKUP-7: a primary that never answers starts the backup at 2,500 ms and the backup wins", async () => {
    const { h, started } = await startRace({ kind: "never" }, { kind: "after", ms: 600, reply: BACKUP_WIN });
    await advanceTo(2499);
    expect(h.backup.calls).toHaveLength(0);
    await advanceTo(2500);
    expect(h.backup.calls).toHaveLength(1);
    expect(h.backup.calls[0]!.at).toBe(2500);
    await advanceTo(3099);
    expect(started.settled).toBeUndefined();
    await advanceTo(3100);
    expect(started.settledAt).toBe(3100);
    expect(started.settled!.status).toBe(200);
    expect(await bodyOf(started)).toEqual({ candidates: [BACKUP_CANDIDATE] });
    expect(h.primary.calls[0]!.signal.aborted).toBe(true);
    expect(h.backup.calls[0]!.signal.aborted).toBe(false);
    expect(h.logs).toHaveLength(1);
    expect(h.logs[0]).toMatchObject({ status: 200, tokenCount: 5, candidateCount: 1, model: "backup" });
  });

  it("REQ-BACKUP-14, REQ-BACKUP-4: a primary that throws at 300 ms starts the backup at once and the backup wins", async () => {
    const { h, started } = await startRace({ kind: "afterReject", ms: 300 }, { kind: "after", ms: 500, reply: BACKUP_WIN });
    await advanceTo(300);
    expect(h.backup.calls).toHaveLength(1);
    expect(h.backup.calls[0]!.at).toBe(300);
    await advanceTo(800);
    expect(started.settledAt).toBe(800);
    expect(started.settled!.status).toBe(200);
    expect(await bodyOf(started)).toEqual({ candidates: [BACKUP_CANDIDATE] });
    expect(h.logs[0]).toMatchObject({ status: 200, candidateCount: 1, model: "backup" });
  });

  it("REQ-BACKUP-14, REQ-BACKUP-3, REQ-BACKUP-8: a primary with 0 valid Candidates at 700 ms starts the backup at 700 ms, and with no backup answer the result is an empty list at 5,000 ms", async () => {
    const { h, started } = await startRace({ kind: "after", ms: 700, reply: ZERO_VALID }, { kind: "never" });
    await advanceTo(699);
    expect(h.backup.calls).toHaveLength(0);
    await advanceTo(700);
    expect(h.backup.calls).toHaveLength(1);
    expect(h.backup.calls[0]!.at).toBe(700);
    await advanceTo(2500);
    expect(h.backup.calls).toHaveLength(1);
    await advanceTo(4999);
    expect(started.settled).toBeUndefined();
    expect(h.backup.calls[0]!.signal.aborted).toBe(false);
    await advanceTo(5000);
    expect(started.settledAt).toBe(5000);
    expect(started.settled!.status).toBe(200);
    expect(await bodyOf(started)).toEqual({ candidates: [] });
    expect(h.backup.calls[0]!.signal.aborted).toBe(true);
    expect(h.logs).toHaveLength(1);
    expect(h.logs[0]).toMatchObject({ status: 200, candidateCount: 0, model: "none" });
  });

  it("REQ-BACKUP-14, REQ-BACKUP-7, REQ-BACKUP-8: a primary with 0 valid Candidates at 700 ms, then a backup Winning_Reply after 900 ms, gives the backup's Candidates at 1,600 ms", async () => {
    const { h, started } = await startRace({ kind: "after", ms: 700, reply: ZERO_VALID }, { kind: "after", ms: 900, reply: BACKUP_WIN });
    await advanceTo(1599);
    expect(started.settled).toBeUndefined();
    await advanceTo(1600);
    expect(started.settledAt).toBe(1600);
    expect(started.settled!.status).toBe(200);
    expect(await bodyOf(started)).toEqual({ candidates: [BACKUP_CANDIDATE] });
    expect(h.logs[0]).toMatchObject({ status: 200, candidateCount: 1, model: "backup" });
  });

  it("REQ-BACKUP-14, REQ-BACKUP-10: when both models reply with 0 valid Candidates the result is an empty list as soon as both have Finished", async () => {
    const { h, started } = await startRace({ kind: "after", ms: 700, reply: ZERO_VALID }, { kind: "after", ms: 900, reply: ZERO_VALID });
    await advanceTo(1599);
    expect(started.settled).toBeUndefined();
    await advanceTo(1600);
    expect(started.settledAt).toBe(1600);
    expect(started.settled!.status).toBe(200);
    expect(await bodyOf(started)).toEqual({ candidates: [] });
    expect(h.logs).toHaveLength(1);
    expect(h.logs[0]).toMatchObject({ status: 200, tokenCount: 5, candidateCount: 0, model: "none" });
  });

  it("REQ-BACKUP-14, REQ-BACKUP-10: when both models fail the result is 503 as soon as both have Finished, before the deadline", async () => {
    const { h, started } = await startRace({ kind: "afterReject", ms: 200 }, { kind: "afterReject", ms: 100 });
    await advanceTo(299);
    expect(started.settled).toBeUndefined();
    await advanceTo(300);
    expect(started.settledAt).toBe(300);
    expect(started.settled!.status).toBe(503);
    expect(await bodyOf(started)).toEqual({ error: "model_unavailable" });
    expect(h.logs).toHaveLength(1);
    expect(h.logs[0]).toMatchObject({ status: 503, tokenCount: 5, candidateCount: 0, model: "none" });
  });

  it("REQ-BACKUP-14, REQ-BACKUP-9, REQ-BACKUP-11: when neither model answers the result is 503 at 5,000 ms, both signals are aborted and no race timer is left", async () => {
    const { h, started } = await startRace({ kind: "never" }, { kind: "never" });
    await advanceTo(4999);
    expect(started.settled).toBeUndefined();
    expect(h.backup.calls).toHaveLength(1);
    expect(h.primary.calls[0]!.signal.aborted).toBe(false);
    expect(h.backup.calls[0]!.signal.aborted).toBe(false);
    await advanceTo(5000);
    expect(started.settledAt).toBe(5000);
    expect(started.settled!.status).toBe(503);
    expect(await bodyOf(started)).toEqual({ error: "model_unavailable" });
    expect(h.primary.calls[0]!.signal.aborted).toBe(true);
    expect(h.backup.calls[0]!.signal.aborted).toBe(true);
    expect(h.logs).toHaveLength(1);
    expect(h.logs[0]).toMatchObject({ status: 503, model: "none" });
    expect(vi.getTimerCount()).toBe(0);
  });

  it("REQ-BACKUP-9: a primary Winning_Reply at exactly 5,000 ms does not count", async () => {
    const { h, started } = await startRace({ kind: "after", ms: 5000, reply: PRIMARY_WIN }, { kind: "never" });
    await advanceTo(5000);
    expect(started.settledAt).toBe(5000);
    expect(started.settled!.status).toBe(503);
    expect(await bodyOf(started)).toEqual({ error: "model_unavailable" });
    await advanceTo(6000);
    expect(h.logs).toHaveLength(1);
    expect(h.logs[0]).toMatchObject({ status: 503, model: "none" });
  });

  it("REQ-BACKUP-7: when both models give a Winning_Reply at the same time the primary wins", async () => {
    const { h, started } = await startRace({ kind: "after", ms: 3000, reply: PRIMARY_WIN }, { kind: "after", ms: 500, reply: BACKUP_WIN });
    await advanceTo(2500);
    expect(h.backup.calls).toHaveLength(1);
    await advanceTo(3000);
    expect(started.settledAt).toBe(3000);
    expect(started.settled!.status).toBe(200);
    expect(await bodyOf(started)).toEqual({ candidates: [PRIMARY_CANDIDATE] });
    expect(h.logs).toHaveLength(1);
    expect(h.logs[0]).toMatchObject({ status: 200, candidateCount: 1, model: "primary" });
  });

  it("REQ-BACKUP-10: a primary Failure after the backup started changes nothing else and the backup wins", async () => {
    const { h, started } = await startRace({ kind: "afterReject", ms: 3000 }, { kind: "after", ms: 1000, reply: BACKUP_WIN });
    await advanceTo(3000);
    expect(started.settled).toBeUndefined();
    await advanceTo(3500);
    expect(started.settledAt).toBe(3500);
    expect(started.settled!.status).toBe(200);
    expect(await bodyOf(started)).toEqual({ candidates: [BACKUP_CANDIDATE] });
    expect(h.backup.calls).toHaveLength(1);
    expect(h.backup.calls[0]!.at).toBe(2500);
    expect(h.logs[0]).toMatchObject({ model: "backup" });
  });

  it("REQ-BACKUP-11: a late primary result after a backup win is ignored", async () => {
    const { h, started } = await startRace({ kind: "after", ms: 4500, reply: PRIMARY_WIN }, { kind: "after", ms: 1000, reply: BACKUP_WIN });
    await advanceTo(3500);
    expect(started.settledAt).toBe(3500);
    expect(started.settled!.status).toBe(200);
    expect(await bodyOf(started)).toEqual({ candidates: [BACKUP_CANDIDATE] });
    expect(h.primary.calls[0]!.signal.aborted).toBe(true);
    await advanceTo(6000);
    expect(started.settledAt).toBe(3500);
    expect(await bodyOf(started)).toEqual({ candidates: [BACKUP_CANDIDATE] });
    expect(h.logs).toHaveLength(1);
    expect(h.logs[0]).toMatchObject({ status: 200, candidateCount: 1, model: "backup" });
  });

  it("REQ-BACKUP-2, REQ-BACKUP-13: the Backup_Model caller makes one run with the Backup_Model id, the same inputs and only the signal", async () => {
    const ai = new MockAi({ response: "{}" });
    const caller = workersAiModelCaller(ai.asAi(), BACKUP_MODEL_ID);
    const messages = buildMessages(TOKENS);
    const signal = new AbortController().signal;

    await caller(messages, signal);

    expect(ai.runs).toHaveLength(1);
    expect(ai.runs[0]!.model).toBe("@cf/meta/llama-3.3-70b-instruct-fp8-fast");
    expect(ai.runs[0]!.inputs).toStrictEqual({ messages, temperature: 0.2, max_tokens: 200 });
    expect(Object.keys(ai.runs[0]!.options as object)).toEqual(["signal"]);
    expect((ai.runs[0]!.options as { signal: AbortSignal }).signal).toBe(signal);
  });

  it("REQ-BACKUP-12, REQ-LOG-3: consoleLog writes exactly six keys, and a 400 calls neither model and logs model none", async () => {
    const logSpy = vi.spyOn(console, "log").mockImplementation(() => undefined);
    try {
      consoleLog({ status: 200, latencyMs: 12, tokenCount: 5, candidateCount: 1, model: "backup" });
      expect(logSpy).toHaveBeenCalledTimes(1);
      const entry = JSON.parse(String(logSpy.mock.calls[0]![0])) as Record<string, unknown>;
      expect(Object.keys(entry).sort()).toEqual([
        "candidateCount",
        "event",
        "latencyMs",
        "model",
        "status",
        "tokenCount",
      ]);
      expect(entry).toEqual({ event: "expand", status: 200, latencyMs: 12, tokenCount: 5, candidateCount: 1, model: "backup" });
    } finally {
      logSpy.mockRestore();
    }

    const h = raceHarness({ kind: "resolve", reply: PRIMARY_WIN }, { kind: "resolve", reply: BACKUP_WIN });
    const response = await handleExpand(
      new Request(URL_EXPAND, {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ tokens: TOKENS, extra: 1 }),
      }),
      h.deps,
    );
    expect(response.status).toBe(400);
    expect(h.primary.calls).toHaveLength(0);
    expect(h.backup.calls).toHaveLength(0);
    expect(h.logs).toHaveLength(1);
    expect(h.logs[0]).toMatchObject({ status: 400, tokenCount: 0, candidateCount: 0, model: "none" });
  });

  it("REQ-BACKUP-13: the entry point builds both callers from the one AI binding, primary first and backup second with the same inputs", async () => {
    const ai = new MockAi(ZERO_VALID);
    const env: Env = {
      ASSETS: new MockAssets().asFetcher(),
      AI: ai.asAi(),
      EXPAND_RATE_LIMITER: new MockRateLimiter(20) as unknown as RateLimit,
    };
    const logSpy = vi.spyOn(console, "log").mockImplementation(() => undefined);
    try {
      const response = await worker.fetch(
        new Request(URL_EXPAND, {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: VALID_BODY,
        }),
        env,
      );
      expect(response.status).toBe(200);
      expect(await response.json()).toEqual({ candidates: [] });
    } finally {
      logSpy.mockRestore();
    }
    expect(ai.runs.map((r) => r.model)).toEqual([MODEL_ID, BACKUP_MODEL_ID]);
    expect(ai.runs[1]!.inputs).toStrictEqual(ai.runs[0]!.inputs);
    expect(ai.runs[0]!.inputs).toStrictEqual({
      messages: buildMessages(TOKENS),
      temperature: TEMPERATURE,
      max_tokens: MAX_TOKENS,
    });
  });
});
