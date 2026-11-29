/**
 * Fetch entry point of the Sounder Worker (REQ-ROUTE-1, REQ-ROUTE-5, design
 * D1, D2).
 *
 * `run_worker_first: ["/expand"]` in `wrangler.jsonc` sends `/expand` here
 * before asset serving. Other paths reach this script only when they match no
 * asset and are not navigation requests (C1); they are passed to the ASSETS
 * binding unchanged, which applies the same single-page-application fallback.
 */

import type { Env } from "./env";
import { handleExpand } from "./expand";
import { consoleLog } from "./log";
import { workersAiModelCaller } from "./model";
import { BACKUP_MODEL_ID } from "./prompt";

/**
 * The Worker's exported handler (REQ-ROUTE-1, REQ-ROUTE-5): `/expand` goes to
 * `handleExpand` with real dependencies built from `env` (D2); every other
 * request goes to `env.ASSETS.fetch` unchanged (E15).
 *
 * Both Model_Callers come from the one `AI` binding (REQ-BACKUP-13): the
 * Primary_Model through the default `MODEL_ID`, and the Backup_Model through
 * `BACKUP_MODEL_ID`. No new binding or config is needed.
 */
export default {
  async fetch(request: Request, env: Env): Promise<Response> {
    const url = new URL(request.url);
    if (url.pathname === "/expand") {
      return handleExpand(request, {
        rateLimiter: env.EXPAND_RATE_LIMITER,
        modelCaller: workersAiModelCaller(env.AI), // Primary_Model
        backupModelCaller: workersAiModelCaller(env.AI, BACKUP_MODEL_ID), // REQ-BACKUP-13
        now: () => Date.now(),
        log: consoleLog,
      });
    }
    return env.ASSETS.fetch(request); // REQ-ROUTE-5, E15: unchanged in, unchanged out
  },
} satisfies ExportedHandler<Env>;
