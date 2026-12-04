# Sounder

Morse code resurrected as a voice. Tap the first letter of each word; Sounder suggests whole sentences and speaks the one you choose.

## Try it in 2 minutes

Open **https://sounder.kadhim-alawi.workers.dev** in Chrome or Firefox.

On the first visit a built-in guide appears above the key. It walks you through keying `I W S W P`, choosing **Expand**, and speaking a suggestion such as "I want some water please". Press Space (or the large on-screen key): a short press is a dit, a long press is a dah. The **Letters** button lists the Morse code for `A` to `Z`.

## Why

Sounder is for literate people who cannot speak or type but can make one reliable movement, with any switch that sends a key press, or by tapping the screen. With one switch, every letter costs several presses, and every press costs effort and time. Sounder cuts the number of presses by asking only for the first letter of each word.

Sounder is a communication aid, not a medical device.

## The press count

Spelling "I want some water please" letter by letter in Morse takes 44 switch presses. The guided Shorthand flow takes 18 actions. Both numbers come from [`first-run-guide/requirements.md`](.kiro/specs/first-run-guide/requirements.md).

**Spelled in full (44 presses):** each letter costs one press per dit or dah.

| Word | Letters and codes | Presses |
|---|---|---:|
| I | I `..` | 2 |
| want | W `.--` 3, A `.-` 2, N `-.` 2, T `-` 1 | 8 |
| some | S `...` 3, O `---` 3, M `--` 2, E `.` 1 | 9 |
| water | W 3, A 2, T 1, E 1, R `.-.` 3 | 10 |
| please | P `.--.` 4, L `.-..` 4, E 1, A 2, S 3, E 1 | 15 |
| **Total** | | **44** |

**Guided Shorthand flow (18 actions):**

| Step | Actions |
|---|---:|
| `I` 2 + `W` 3 + `S` 3 + `W` 3 + `P` 4 | 15 |
| Expand | 1 |
| Send on the first-time Expansion notice | 1 |
| Choose a sentence (choosing speaks it) | 1 |
| **Total** | **18** |

That is 15 switch presses instead of 44 for the letters themselves.

## How it works

```mermaid
flowchart LR
    S["Switch: Space key or on-screen key"] --> APP
    subgraph APP["Flutter web app (app/)"]
        IN["Input adapters: timestamped press and release"] --> ENG["morse_core LiveDecoder (pure Dart)"]
        ENG --> CMP["Composer: sentence, Undo, Clear"]
        CMP --> DV["Dart validator: drops any candidate whose words do not start with the typed initials"]
        DV --> TTS["Platform text-to-speech (flutter_tts)"]
    end
    CMP -- "POST /expand {tokens}" --> W
    subgraph W["Cloudflare Worker 'sounder' (worker/)"]
        RL["Checks: method, rate limit, type, size, shape"] --> RACE["Model race"]
        RACE --> TV["TypeScript validator, sentence case, de-duplicate"]
    end
    RACE -- "primary" --> SCOUT["Workers AI: Llama 4 Scout 17B"]
    RACE -- "backup after 2.5 s, or at once if Scout fails" --> L33["Workers AI: Llama 3.3 70B fp8-fast"]
    TV -- "up to 4 candidates" --> DV
```

- **Engine.** [`packages/morse_core`](packages/morse_core) is a pure Dart package with no Flutter imports and no I/O. It holds the ITU code table, the encoder and decoder, and the timing engine. The timing engine calibrates press lengths and gap lengths separately, and every threshold is relative to the calibrated values ([adaptive-timing requirements](.kiro/specs/adaptive-timing/requirements.md)). The Key screen uses a default calibration until a calibrate screen exists (key-screen decision K2).
- **App.** [`app/`](app) is a Flutter web app using Riverpod. UI code calls `morse_core` and never decodes Morse itself.
- **Worker.** One Cloudflare Worker, configured in [`wrangler.jsonc`](wrangler.jsonc), serves the web build as static assets and handles `POST /expand`. It calls Workers AI through the `AI` binding, so there is no API key. The primary model is `@cf/meta/llama-4-scout-17b-16e-instruct` (temperature 0.2, max_tokens 200). The backup `@cf/meta/llama-3.3-70b-instruct-fp8-fast` starts when Scout has no valid answer after 2,500 ms, or at once if Scout fails or returns no valid candidate. The server model timeout is 5,000 ms ([`worker/src/expand.ts`](worker/src/expand.ts)).
- **Validator on both sides.** The same initials rule is written twice: [`worker/src/validator.ts`](worker/src/validator.ts) and [`app/lib/compose/initials_validator.dart`](app/lib/compose/initials_validator.dart). Both test suites read the shared fixture [`fixtures/expansion_validator.json`](fixtures/expansion_validator.json). The app checks every candidate again before showing it.
- **Failure.** If no valid candidate arrives, the app shows `No suggestions. Add letters or speak what you typed.` The typed text can always be spoken as it is, so there is no dead end.
- **Deploy.** [`.github/workflows/deploy.yml`](.github/workflows/deploy.yml) runs the Worker, engine and app tests, builds the web app and deploys with Wrangler 4.166.0 on every push to `main`.

## Privacy

- **What is sent.** Only the typed word starts (tokens), for example `{"tokens":["I","W","S","W","P"]}`, to the app's own origin at `/expand`. Recent sentences and conversation context are not sent.
- **Opt-in notice.** The first Expand shows this notice, with Send and Cancel, and sends nothing until you choose Send: `Expand sends the letters you typed to Cloudflare Workers AI to suggest sentences. Sounder stores nothing.` Cancel sends nothing and stores nothing.
- **Nothing stored by Sounder.** The Worker writes no tokens, candidates, request bodies or IP addresses to any storage, cache or binding (REQ-LOG-1). The one exception is the rate limiter, which is keyed by the client IP (REQ-EXPAND-6). The notice wording says "Sounder stores nothing" because Sounder can promise what Sounder does, not what Cloudflare does ([shorthand-expansion requirements](.kiro/specs/shorthand-expansion/requirements.md), S5).
- **No content in logs.** Each `/expand` log line holds only the status, latency in ms, token count, candidate count and which model answered (`primary`, `backup` or `none`). It never holds a token, candidate, request body, model reply, header value or IP address (REQ-LOG-2, REQ-LOG-3, REQ-BACKUP-12; [`worker/src/log.ts`](worker/src/log.ts)).
- **On the device.** Whether you accepted the notice and whether you closed the guide are kept in browser storage. There are no accounts.
- The Flutter web engine (CanvasKit) is loaded from Google's CDN when the page opens; Sounder's own fonts are bundled and no font is loaded from Google.

## Measured results

**Tests.** At the first-run-guide checkpoint on 2026-11-29 ([`LOG.md`](.kiro/evidence/LOG.md)):

| Suite | Command | Result |
|---|---|---|
| Engine (`packages/morse_core`) | `dart test` | 278 passed |
| App (`app/`) | `flutter test` | 234 passed, 0 failed |
| Worker (`worker/`) | `npm test` | 212 passed, 9 files |

Property tests use kiri_check 1.4.0 (Dart) and fast-check 4.11.0 (TypeScript) with fixed seeds.

**Model choice (spike 3, 2026-11-27, [`spikes/RESULTS.md`](spikes/RESULTS.md)).** Six test cases, real Workers AI calls, temperature 0.2.

| Model | Hits | Valid candidates | Median |
|---|---:|---:|---:|
| Llama 4 Scout 17B, run 1 | 5/6 | 22/24 | 2,813 ms |
| Llama 3.3 70B fp8-fast, run 1 | 2/6 | 23/24 | 1,710 ms |
| Llama 4 Scout 17B, run 2 | 4/6 | 22/24 | 1,189 ms |
| Llama 3.3 70B fp8-fast, run 2 | 2/6 | 23/24 | 1,082 ms |

Scout was chosen for its hit rate. 3 of 48 candidates in run 1 failed the initials rule, which is why the validator discards invalid candidates. Gemma 4 26B and GLM-4.7 Flash looped in reasoning in the Workers AI playground and gave no answer.

**Expansion latency on the hosted site ([`eval/expansion_latency.md`](eval/expansion_latency.md)).** The budget is a median under 3,000 ms (REQ-LATENCY-1). Each run sent 24 `POST /expand` requests from the browser console, at least 3.5 s apart. One 17 ms frame is added to each median.

| Run | When | Browser | Median, 200 replies + frame | Median, all requests + frame | Failures | Budget |
|---|---|---|---:|---:|---|---|
| 1 | 2026-11-28, about 18:00 Asia/Riyadh | Firefox 159.0 | 3,881 ms | 4,246 ms | 4 of 24 returned 503 | Not met |
| 2 | 2026-11-28, about 23:40 Asia/Riyadh | Chrome 158 | 2,744 ms | 2,744 ms | 0 of 24 | Met |
| 3 | [TODO: run 3 at a busy hour after the backup model was deployed; expansion-backup-model task 6 is still open] | | | | | |

In run 1, all four 503 replies came at about the 5 s server model timeout, and latency rose during the run: the first 6 requests had a median of 2,250.5 ms and the last 6 a median of 4,740.5 ms. At busy times about 1 Expand in 6 ended in the failure message. That led to the [expansion-backup-model](.kiro/specs/expansion-backup-model/bugfix.md) bugfix, which adds Llama 3.3 70B as a backup when Scout is slow or fails. Runs 1 and 2 were both made before the backup existed, so they measure Scout alone.

**Guided walkthrough ([`first-run-guide-walkthrough.md`](.kiro/evidence/first-run-guide-walkthrough.md)).** On 2026-12-01 the developer, who knows the flow, went from first load in a fresh private Chrome window to a spoken sentence in 18 actions (budget 18) and 24 seconds. A returning visitor needs 17, because the notice is shown once. This checks the flow and the press budget; it is not a test with a first-time visitor and not a user study.

**Manual browser check (key-screen task 9, 2026-11-25, [`LOG.md`](.kiro/evidence/LOG.md)).** In Chrome 157 and Firefox 159: Space with Undo focused makes a press and does not scroll the page; a 100 ms dit decodes as E; Speak says the sentence. The "no system voice" fallback was not checked in a real browser, only by widget tests.

## Known limitations

- **One-switch reach.** Expand, Send, Cancel and the number keys need a keyboard or pointer. A user with only the Space switch cannot reach them until switch scanning exists (shorthand-expansion E25). The same applies to closing the speech-failure view, except through a successful Speak (key-screen K10).
- **Not built yet.** Switch scanning, two-switch mode, the calibrate screen, the phrases and history screen, the offline phrase index and the presses-saved meter are in the hackathon scope in [`product.md`](.kiro/steering/product.md) but have no spec in `.kiro/specs/`. The Key screen uses a default calibration (key-screen K2).
- **No audible press feedback.** Each press gives visible feedback only (key-screen K5).
- **IP-keyed rate limit.** `/expand` allows 20 requests per 60 s per IP. Users behind one IP share that limit, and Cloudflare's limit is approximate and counted per location (shorthand-expansion design L1, E14).
- **Workers AI load.** Latency and failures depend on Workers AI load at the time (latency run 1 vs run 2). Both models share the Workers AI free daily allowance; if it runs out, both calls fail and `/expand` returns 503. Busy-hour requests can make two model calls, so the allowance may run out sooner (expansion-backup-model, Known limitations).
- **Browser speech differences.** Chrome fills its voice list asynchronously, so a Speak right after load could see no voice and show the fallback view (key-screen design L2). Speech that reports success but makes no sound is not detected (K11, L1). The "no system voice" path has not been checked in a real browser.
- **Browser timing.** Firefox with `privacy.resistFingerprinting` coarsens timestamps to 16.7 ms and is not supported (key-screen design L4). If the window loses focus, Space does nothing until the page is clicked (L5).
- **Input limits for Expand.** At most 12 words and 8 letters per word, ASCII letters only (shorthand-expansion E1, E17).
- **Worker tests run in Node 22, not workerd.** The real runtime is covered by manual checks on the hosted site (shorthand-expansion design L3).

## Running locally

Requirements: Flutter 3.47.7 (stable) and Node 22, the versions used in [`deploy.yml`](.github/workflows/deploy.yml).

Build the web app:

```sh
cd app
flutter pub get
flutter build web --release
```

The hosted site is the reference build. Running the Worker locally with /expand has not been tested for the main app; spike 3 called Workers AI through `wrangler dev` after `wrangler login` (spikes/expand_spike). Without the Worker, /expand does not answer with 200, so by design (shorthand-expansion REQ-FAIL-1) Expand shows the failure message; this was not tested locally.

## Deploy your own

Sounder needs no environment variables. The Worker reaches Workers AI through the `AI` binding, and CI reads its credentials from GitHub secrets.

1. Fork this repository.
2. In the Cloudflare dashboard, create an API token that can deploy Workers.
3. In your fork, add two GitHub repository secrets: `CLOUDFLARE_API_TOKEN` (the token) and `CLOUDFLARE_ACCOUNT_ID` (your Cloudflare account ID). [`deploy.yml`](.github/workflows/deploy.yml) reads them on lines 54 and 55.
4. Push to `main`. The workflow runs the tests, builds the web app and deploys the Worker.

## Running tests

Commands from [`tech.md`](.kiro/steering/tech.md):

```sh
cd packages/morse_core && dart test   # engine
cd app && flutter test                # app
cd worker && npm test                 # Worker (tsc --noEmit, then vitest)
```

CI also runs `dart analyze` in `packages/morse_core`.

## Built with Kiro

Sounder was built with Kiro specs, steering, an Agent Stop hook and the Dart MCP server. Every requirement has an ID that tests and doc comments cite. See [KIRO.md](KIRO.md) for how each feature was used and what the specs caught.

## License

MIT. See [LICENSE](LICENSE).
