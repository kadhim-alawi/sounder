/**
 * The Primary_Model / Backup_Model race for `POST /expand` (REQ-BACKUP-3 to
 * REQ-BACKUP-11, design D2 to D5).
 *
 * Pure scheduling: it uses only `setTimeout`, `clearTimeout`,
 * `AbortController`, `buildMessages` and `processReply`. It reads no clock,
 * does no I/O beyond the injected Model_Callers, logs nothing (REQ-LOG-3),
 * and keeps no reply, Candidate or error object after it resolves.
 */

import type { ModelCaller } from "./model";
import { buildMessages } from "./prompt";
import { processReply } from "./reply";

/** Which model's Candidates were returned (REQ-BACKUP-7, REQ-BACKUP-12). */
export type ModelSource = "primary" | "backup";

/**
 * The result of one race (REQ-BACKUP-7, REQ-BACKUP-9, REQ-BACKUP-10).
 *
 * - `winner`: the first Winning_Reply before the deadline, with its
 *   Reply_Processor output and its source.
 * - `empty`: no Winning_Reply, but at least one Reply before the deadline.
 * - `unavailable`: no Reply at all.
 */
export type RaceOutcome =
  | { kind: "winner"; source: ModelSource; candidates: string[] }
  | { kind: "empty" }
  | { kind: "unavailable" };

/** The race's two times, both in ms after t0 (REQ-BACKUP-3, REQ-BACKUP-9). */
export interface RaceTiming {
  /** When the Backup_Call starts if the primary has not won (REQ-BACKUP-3). */
  backupAfterMs: number;
  /** The shared deadline for both calls (REQ-BACKUP-9). */
  deadlineMs: number;
}

/** The race's state for one call (design glossary, "Slot"). */
interface Slot {
  readonly caller: ModelCaller;
  readonly source: ModelSource;
  readonly controller: AbortController;
  started: boolean;
  finished: boolean;
  replied: boolean;
}

function slot(caller: ModelCaller, source: ModelSource): Slot {
  return {
    caller,
    source,
    controller: new AbortController(),
    started: false,
    finished: false,
    replied: false,
  };
}

/**
 * Races the Primary_Model [primary] against the Backup_Model [backup] for
 * [tokens] (REQ-BACKUP-3 to REQ-BACKUP-11).
 *
 * - The Primary_Call starts at once, at t0 (REQ-BACKUP-1).
 * - The Backup_Call starts at most once, at the earliest of
 *   `timing.backupAfterMs`, a primary Failure, or a primary Reply with 0 valid
 *   Candidates, and never after the outcome is decided (REQ-BACKUP-3,
 *   REQ-BACKUP-4, REQ-BACKUP-5).
 * - Every Reply goes through `processReply(reply, tokens)` once
 *   (REQ-BACKUP-6). The first one with Candidates wins; on a tie the primary
 *   wins, because its call is always started first (REQ-BACKUP-7, D3).
 * - A 0-valid Reply does not win and the race keeps waiting while the other
 *   call may still answer (REQ-BACKUP-8).
 * - At `timing.deadlineMs` the race ends with `empty` or `unavailable`; a
 *   result due at exactly the deadline loses, because the deadline timer is
 *   created first (REQ-BACKUP-9, D3).
 * - When both calls have Finished without a Winning_Reply, the race ends at
 *   once (REQ-BACKUP-10).
 * - On decision it clears both timers, aborts the signal of every started,
 *   unfinished call (best effort), and ignores every later result
 *   (REQ-BACKUP-11, D5).
 */
export function raceModels(
  primary: ModelCaller,
  backup: ModelCaller,
  tokens: string[],
  timing: RaceTiming,
): Promise<RaceOutcome> {
  const messages = buildMessages(tokens);
  const p = slot(primary, "primary");
  const b = slot(backup, "backup");
  let decided = false;

  return new Promise<RaceOutcome>((resolve) => {
    // Timer creation order encodes the boundary rules (D3): the deadline
    // first, then the backup timer, then the Primary_Call.
    const deadline = setTimeout(onDeadline, timing.deadlineMs);
    const backupTimer = setTimeout(startBackup, timing.backupAfterMs);
    start(p);

    function start(s: Slot): void {
      s.started = true;
      // A synchronous throw becomes a rejection; both handlers are attached,
      // so a late rejection is never unhandled (D5).
      (async () => s.caller(messages, s.controller.signal))().then(
        (reply) => onReply(s, reply),
        () => onFailure(s),
      );
    }

    /** REQ-BACKUP-6, REQ-BACKUP-7, REQ-BACKUP-8, REQ-BACKUP-11. */
    function onReply(s: Slot, reply: unknown): void {
      if (decided) return;
      s.finished = true;
      s.replied = true;
      const candidates = processReply(reply, tokens);
      if (candidates.length > 0) {
        decide({ kind: "winner", source: s.source, candidates });
      } else {
        afterNoWin(s);
      }
    }

    /** REQ-BACKUP-4, REQ-BACKUP-10, REQ-BACKUP-11. */
    function onFailure(s: Slot): void {
      if (decided) return;
      s.finished = true;
      afterNoWin(s);
    }

    /** REQ-BACKUP-3, REQ-BACKUP-4, REQ-BACKUP-8, REQ-BACKUP-10. */
    function afterNoWin(s: Slot): void {
      if (s === p && !b.started) {
        startBackup();
      } else if (p.finished && b.finished) {
        decide(noWinner());
      }
    }

    /** At most once, never after decision (REQ-BACKUP-3, REQ-BACKUP-5). */
    function startBackup(): void {
      if (decided || b.started) return;
      clearTimeout(backupTimer);
      start(b);
    }

    /** REQ-BACKUP-9. */
    function onDeadline(): void {
      if (decided) return;
      decide(noWinner());
    }

    function noWinner(): RaceOutcome {
      return p.replied || b.replied ? { kind: "empty" } : { kind: "unavailable" };
    }

    /** REQ-BACKUP-11. */
    function decide(outcome: RaceOutcome): void {
      decided = true;
      clearTimeout(deadline);
      clearTimeout(backupTimer);
      for (const s of [p, b]) {
        if (s.started && !s.finished) s.controller.abort();
      }
      resolve(outcome);
    }
  });
}
