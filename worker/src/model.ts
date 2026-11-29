/**
 * The Model_Caller for `POST /expand` (REQ-EXPAND-8, REQ-BACKUP-1,
 * REQ-BACKUP-2).
 *
 * Nothing here logs or keeps the Tokens, the reply or an error object
 * (REQ-LOG-2, REQ-LOG-3). The only I/O is through the injected binding.
 */

import { MAX_TOKENS, MODEL_ID, TEMPERATURE, type ChatMessage } from "./prompt";

/**
 * Calls the Model with [messages] and resolves to its raw reply
 * (REQ-EXPAND-8). Injected into the Expand_Endpoint so tests can pass a mock
 * (REQ-WORKERTEST-2, REQ-BACKUP-13). [signal] is a best-effort cancel (C2, D6).
 */
export type ModelCaller = (messages: ChatMessage[], signal: AbortSignal) => Promise<unknown>;

/** The slice of the Workers AI binding the Model_Caller uses (C2). */
interface LooseAi {
  run(model: string, inputs: unknown, options: { signal: AbortSignal }): Promise<unknown>;
}

/**
 * Builds the real Model_Caller for [model] over the Workers AI binding
 * (REQ-EXPAND-8, REQ-BACKUP-1, REQ-BACKUP-2, C2). [model] defaults to the
 * Primary_Model, `MODEL_ID`; pass `BACKUP_MODEL_ID` for the Backup_Model.
 *
 * Calls `ai.run(model, { messages, temperature, max_tokens }, { signal })`.
 * It sends no `response_format`, because Scout is not in the JSON Mode list,
 * and no `tags`, so no user text reaches dashboard metadata. Both models get
 * the same inputs.
 */
export function workersAiModelCaller(ai: Ai, model: string = MODEL_ID): ModelCaller {
  // The model union and a loose inputs object do not match one overload, so
  // cast at this boundary (kept from the spike).
  const loose = ai as unknown as LooseAi;
  return (messages, signal) =>
    loose.run(
      model,
      { messages, temperature: TEMPERATURE, max_tokens: MAX_TOKENS },
      { signal },
    );
}
