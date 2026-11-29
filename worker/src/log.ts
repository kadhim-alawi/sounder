/**
 * Worker_Log: the single log line written for each `/expand` request
 * (REQ-LOG-2, REQ-LOG-3, REQ-BACKUP-12).
 *
 * This is the only Worker file allowed to call `console`. The line holds four
 * numbers and the `model` field and nothing else: no Token, Candidate, request
 * body, Model reply text, header value or IP address ever reaches it.
 */

/**
 * Which model's Candidates were returned for one `/expand` request
 * (REQ-BACKUP-12): `"primary"` or `"backup"` for a 200 with Candidates, and
 * `"none"` for every other response. It is a closed union set by the Worker,
 * never derived from user content, so logging it keeps REQ-LOG-3.
 */
export type LogModel = "primary" | "backup" | "none";

/**
 * The four numbers and the `model` field logged for one `/expand` request
 * (REQ-LOG-2, REQ-BACKUP-12): the response status, the latency in
 * milliseconds, the Token count (0 when the body was not read or was not a
 * valid Token_List), the Candidate count (0 for non-200 responses) and the
 * model whose Candidates were returned.
 */
export interface ExpandLogEntry {
  status: number;
  latencyMs: number;
  tokenCount: number;
  candidateCount: number;
  model: LogModel;
}

/**
 * Writes one JSON line with `event: "expand"` and exactly the four numbers and
 * the `model` field of [e] (REQ-LOG-2, REQ-BACKUP-12). The object is built
 * from the five named fields only, never by spreading [e], so extra properties
 * on the argument cannot reach the log (REQ-LOG-3).
 */
export const consoleLog = (e: ExpandLogEntry): void => {
  console.log(
    JSON.stringify({
      event: "expand",
      status: e.status,
      latencyMs: e.latencyMs,
      tokenCount: e.tokenCount,
      candidateCount: e.candidateCount,
      model: e.model,
    }),
  );
};
