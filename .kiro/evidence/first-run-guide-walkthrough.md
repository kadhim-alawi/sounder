# first-run-guide: timed walkthrough (REQ-GUIDE-20, G13)

One timed walkthrough on the hosted app, from first load with empty site storage to a Candidate spoken by step 4 of the Guide_Panel. All values below are as reported by the user; nothing was measured or added by the agent.

**Superseded: this count was wrong. Another private window was still open, so browser storage was shared and the Expansion_Notice had already been accepted (REQ-NOTICE-4); one more action was also missed in the count.** The corrected entry is at the end of this file.

| Field | Value |
| --- | --- |
| Date | 2026-12-01 |
| Browser | Chrome 158.0.8127.89 (Official Build) (arm64), private window (starts with empty site storage) |
| Actions | 16, against the 18-action budget: within budget |
| Time | 20 s, from page load to the sentence spoken |
| Under 2 minutes | Yes |

## Note on the action count

requirements.md counts the guided path as 18 actions: 15 switch presses for `I W S W P`, Expand, Send on the first-time Expansion_Notice, and one choice. The user reported 16, which is below that 18-action path. The breakdown of the 16 actions was not provided.

## Who did the walkthrough

The walker is the developer, who knows the flow (G13). The result checks the flow and the press budget. It is not a check with a first-time visitor who has no Morse knowledge, and it is not a user study.

## Corrected entry

2026-12-01, Chrome private window, all other private windows closed first, so this was a true first visit. 18 actions (15 Space presses for I W S W P, Expand, Send on the Expansion_Notice, choose a sentence), budget 18. 24 seconds from page load to the spoken sentence. Done by the developer, who knows the flow (G13); not a first-time user and not a user study. A returning visitor needs 17 actions, because the notice is shown only once.
