# Expansion latency (REQ-LATENCY-1)

**REQ-LATENCY-1: met in run 3 (928 ms, 0 of 24 failed, after the backup model was deployed) and run 2 (2,744 ms, 0 of 24 failed), not met in run 1 (3,881 ms, 4 of 24 returned 503). The result depends on Workers AI load at the time of the run.**

Status: three runs recorded. Run 1 did not meet the budget; runs 2 and 3 did. Task 13.2 is complete. Run 1 led to the expansion-backup-model bugfix; run 3 was made after it was deployed (REQ-BACKUP-18). No requirement or budget was changed because of these results.

## Run 1

### Method

- Date: 2026-11-28.
- Site: https://sounder.kadhim-alawi.workers.dev/ (the hosted Worker `sounder`).
- Browser: Firefox 159.0, developer tools console.
- Connection: broadband (not further specified by the user).
- Run by: the user. The agent sent no requests.
- Script: `eval/expansion_latency.js`, pasted into the console on the hosted page.
- Requests: the six spike-3 Token_Lists (L1 to L6) in turn, four rounds, 24 `POST /expand` requests in total. Sends start at least 3.5 s apart, so the Worker's limit of 20 requests per 60 s is never reached.
- Timing: `performance.now()` from just before `fetch()` to the parsed JSON reply, rounded to whole ms.
- One frame (17 ms) is added to the reported median for showing the result (design L5).
- Recorded: request number, Token_List id, HTTP status, duration and candidate count. No candidate text, reply bodies or error messages were printed or recorded.

### Raw results

| Request | List | Status | ms | Candidates |
|---:|:---:|:---:|---:|:---:|
| 1 | L1 | 200 | 2063 | 3 |
| 2 | L2 | 200 | 3494 | 4 |
| 3 | L3 | 200 | 3710 | 3 |
| 4 | L4 | 200 | 2438 | 2 |
| 5 | L5 | 200 | 1651 | 1 |
| 6 | L6 | 200 | 1175 | 3 |
| 7 | L1 | 200 | 3196 | 3 |
| 8 | L2 | 200 | 4017 | 4 |
| 9 | L3 | 200 | 3391 | 3 |
| 10 | L4 | 503 | 5226 | - |
| 11 | L5 | 200 | 4709 | 1 |
| 12 | L6 | 200 | 3460 | 3 |
| 13 | L1 | 200 | 3284 | 2 |
| 14 | L2 | 200 | 4126 | 4 |
| 15 | L3 | 200 | 5109 | 4 |
| 16 | L4 | 503 | 5207 | - |
| 17 | L5 | 200 | 5056 | 1 |
| 18 | L6 | 200 | 5233 | 3 |
| 19 | L1 | 503 | 5121 | - |
| 20 | L2 | 200 | 4486 | 4 |
| 21 | L3 | 200 | 4332 | 3 |
| 22 | L4 | 200 | 4581 | 2 |
| 23 | L5 | 503 | 5145 | - |
| 24 | L6 | 200 | 4900 | 3 |

Raw ms, all requests in order: 2063, 3494, 3710, 2438, 1651, 1175, 3196, 4017, 3391, 5226, 4709, 3460, 3284, 4126, 5109, 5207, 5056, 5233, 5121, 4486, 4332, 4581, 5145, 4900.

Statuses: `{"200":20,"503":4}`. No aborts or network errors.

Network panel durations for the 503 replies, as read by the user: request 10 5156 ms (HTTP/3 503), request 16 5063 ms, request 19 5084 ms, request 23 5084 ms. The console durations are 37 to 144 ms longer because they also include reading and parsing the reply.

### Medians

Recomputed from the raw numbers above. They agree with the snippet's printed summary; the snippet rounds half up.

| Measure | Exact | Snippet printed |
|---|---:|---:|
| Median, 200 replies only (20) | 3863.5 ms | 3864 ms |
| Median, 200 only, + one frame | 3880.5 ms | 3881 ms |
| Median, all 24 requests | 4229 ms | not printed |
| Median, all 24 requests, + one frame | 4246 ms | 4246 ms |

Budget: under 3,000 ms. Both medians are over it. REQ-LATENCY-1 times every request until the Candidate_List or the Failure_Message is shown, so the all-requests figure (4,246 ms) also applies, and it is further over budget.

### Observations

- **503 replies at the server model timeout.** All four 503 replies took 5,121 to 5,226 ms in the console (5,063 to 5,156 ms in the network panel). That matches the Worker's 5 s server model timeout (REQ-EXPAND-9) plus transfer time. The app would show the Failure_Message for these, within the 6 s client timeout. The 503 replies were for L4 twice, L1 once and L5 once. None came in the first 9 requests.
- **Latency rose during the run.**

  | Requests | Median (all statuses) | Median (200 only) |
  |---|---:|---:|
  | 1 to 6 (round 1) | 2250.5 ms | 2250.5 ms |
  | 7 to 12 (round 2) | 3738.5 ms | 3460 ms |
  | 13 to 18 (round 3) | 5082.5 ms | 5056 ms |
  | 19 to 24 (round 4) | 4740.5 ms | 4533.5 ms |

  The first 6 requests had a median of 2,250.5 ms, under budget. The last 6 had a median of 4,740.5 ms. This one run cannot tell whether the rise came from the model service, the connection or the request rate.
- **Candidate counts per list** (200 replies only): L1 3, 3, 2; L2 4, 4, 4, 4; L3 3, 3, 4, 3; L4 2, 2; L5 1, 1, 1; L6 3, 3, 3, 3. Every 200 reply had at least one candidate.

### Limits

- One run, one browser, one connection that was not further described.
- The snippet measures send to parsed reply. The frame that shows the result is added as a fixed 17 ms (design L5), not measured.

## Run 2

### Method

- Date and time: 2026-11-28, about 23:40 Asia/Riyadh.
- Site: https://sounder.kadhim-alawi.workers.dev/ (the hosted Worker `sounder`).
- Browser: Chrome 158.0.8127.89 (Official Build) (arm64), developer tools console.
- Connection: broadband (not further specified by the user).
- Run by: the user. The agent sent no requests.
- Script: `eval/expansion_latency.js`, pasted into the Chrome developer tools console on the hosted page.
- Requests: the six spike-3 Token_Lists (L1 to L6) in turn, four rounds, 24 `POST /expand` requests in total. Sends start at least 3.5 s apart, so the Worker's limit of 20 requests per 60 s is never reached.
- Timing: `performance.now()` from just before `fetch()` to the parsed JSON reply, rounded to whole ms.
- One frame (17 ms) is added to the reported median for showing the result (design L5).
- Recorded: request number, Token_List id, HTTP status, duration and candidate count. No candidate text, reply bodies or error messages were printed or recorded.

### Raw results

| Request | List | Status | ms | Candidates |
|---:|:---:|:---:|---:|:---:|
| 1 | L1 | 200 | 3149 | 3 |
| 2 | L2 | 200 | 2485 | 4 |
| 3 | L3 | 200 | 1956 | 4 |
| 4 | L4 | 200 | 2198 | 2 |
| 5 | L5 | 200 | 3036 | 1 |
| 6 | L6 | 200 | 2392 | 3 |
| 7 | L1 | 200 | 3829 | 2 |
| 8 | L2 | 200 | 3252 | 4 |
| 9 | L3 | 200 | 2483 | 4 |
| 10 | L4 | 200 | 3671 | 3 |
| 11 | L5 | 200 | 4126 | 1 |
| 12 | L6 | 200 | 2893 | 1 |
| 13 | L1 | 200 | 3076 | 2 |
| 14 | L2 | 200 | 3085 | 4 |
| 15 | L3 | 200 | 2239 | 4 |
| 16 | L4 | 200 | 1928 | 2 |
| 17 | L5 | 200 | 2939 | 1 |
| 18 | L6 | 200 | 2631 | 3 |
| 19 | L1 | 200 | 2712 | 2 |
| 20 | L2 | 200 | 2500 | 4 |
| 21 | L3 | 200 | 1462 | 4 |
| 22 | L4 | 200 | 1641 | 2 |
| 23 | L5 | 200 | 2760 | 1 |
| 24 | L6 | 200 | 2741 | 3 |

Raw ms, all requests in order: 3149, 2485, 1956, 2198, 3036, 2392, 3829, 3252, 2483, 3671, 4126, 2893, 3076, 3085, 2239, 1928, 2939, 2631, 2712, 2500, 1462, 1641, 2760, 2741.

Statuses: `{"200":24}`. 24 of 24 replies were 200.

### Medians

Recomputed from the raw numbers above. They agree with the snippet's printed summary; the snippet rounds half up.

| Measure | Exact | Snippet printed |
|---|---:|---:|
| Median, 200 replies only (24) | 2726.5 ms | 2727 ms |
| Median, 200 only, + one frame | 2743.5 ms | 2744 ms |
| Median, all 24 requests | 2726.5 ms | not printed |
| Median, all 24 requests, + one frame | 2743.5 ms | 2744 ms |

Budget: under 3,000 ms. Every request returned 200, so both medians are the same, and both are under budget.

### Observations

- **No failures.** All 24 replies were 200, with no 503 replies.
- **Latency by round.**

  | Requests | Median (all statuses) | Median (200 only) |
  |---|---:|---:|
  | 1 to 6 (round 1) | 2438.5 ms | 2438.5 ms |
  | 7 to 12 (round 2) | 3461.5 ms | 3461.5 ms |
  | 13 to 18 (round 3) | 2785 ms | 2785 ms |
  | 19 to 24 (round 4) | 2606 ms | 2606 ms |

  Round 2 had the only round median over budget. Durations ranged from 1,462 ms (request 21) to 4,126 ms (request 11); 8 of the 24 were 3,000 ms or more.
- **Candidate counts per list:** L1 3, 2, 2, 2; L2 4, 4, 4, 4; L3 4, 4, 4, 4; L4 2, 3, 2, 2; L5 1, 1, 1, 1; L6 3, 1, 3, 3. Every reply had at least one candidate.

### Limits

- One run, one browser. The connection was not described.
- The snippet measures send to parsed reply. The frame that shows the result is added as a fixed 17 ms (design L5), not measured.

## Run 3

Recorded for REQ-BACKUP-18, after the expansion-backup-model fix (Llama 3.3 70B as the Backup_Model behind Scout) was deployed.

### Method

- Date and time: 2026-12-04, about 21:15 Asia/Riyadh (18:15 UTC, during US working hours).
- Timing against the plan: REQ-BACKUP-18 asked for a busy-hour run at about 18:00 Asia/Riyadh, the time of run 1. This run was about 3 hours and 15 minutes later than that, so it is not at the same time of day as run 1.
- Site: https://sounder.kadhim-alawi.workers.dev/ (the hosted Worker `sounder`).
- Deploy: the user reports that the backup-model fix was deployed before this run.
- Browser: Chrome, normal window, developer tools console. The user did not give the version.
- Connection: broadband (not further specified by the user).
- Run by: the user. The agent sent no requests.
- Script: `eval/expansion_latency.js`, pasted into the Chrome developer tools console on the hosted page.
- Requests: the six spike-3 Token_Lists (L1 to L6) in turn, four rounds, 24 `POST /expand` requests in total. Sends start at least 3.5 s apart, so the Worker's limit of 20 requests per 60 s is never reached.
- Timing: `performance.now()` from just before `fetch()` to the parsed JSON reply, rounded to whole ms.
- One frame (17 ms) is added to the reported median for showing the result (design L5).
- Recorded: request number, Token_List id, HTTP status, duration and candidate count. No candidate text, reply bodies or error messages were printed or recorded.

### Raw results

| Request | List | Status | ms | Candidates |
|---:|:---:|:---:|---:|:---:|
| 1 | L1 | 200 | 1313 | 2 |
| 2 | L2 | 200 | 769 | 4 |
| 3 | L3 | 200 | 951 | 4 |
| 4 | L4 | 200 | 1650 | 2 |
| 5 | L5 | 200 | 917 | 1 |
| 6 | L6 | 200 | 1009 | 3 |
| 7 | L1 | 200 | 736 | 2 |
| 8 | L2 | 200 | 849 | 4 |
| 9 | L3 | 200 | 593 | 4 |
| 10 | L4 | 200 | 694 | 3 |
| 11 | L5 | 200 | 973 | 1 |
| 12 | L6 | 200 | 771 | 3 |
| 13 | L1 | 200 | 1050 | 2 |
| 14 | L2 | 200 | 1424 | 4 |
| 15 | L3 | 200 | 682 | 4 |
| 16 | L4 | 200 | 1592 | 2 |
| 17 | L5 | 200 | 1215 | 1 |
| 18 | L6 | 200 | 904 | 3 |
| 19 | L1 | 200 | 805 | 2 |
| 20 | L2 | 200 | 784 | 4 |
| 21 | L3 | 200 | 641 | 4 |
| 22 | L4 | 200 | 1636 | 2 |
| 23 | L5 | 200 | 1201 | 1 |
| 24 | L6 | 200 | 757 | 3 |

Raw ms, all requests in order: 1313, 769, 951, 1650, 917, 1009, 736, 849, 593, 694, 973, 771, 1050, 1424, 682, 1592, 1215, 904, 805, 784, 641, 1636, 1201, 757.

Statuses: `{"200":24}`. 24 of 24 replies were 200.

### Medians

Recomputed from the raw numbers above. The two middle values are 904 ms and 917 ms. The results agree with the snippet's printed summary; the snippet rounds half up, as in runs 1 and 2.

| Measure | Exact | Snippet printed |
|---|---:|---:|
| Median, 200 replies only (24) | 910.5 ms | 911 ms |
| Median, 200 only, + one frame | 927.5 ms | 928 ms |
| Median, all 24 requests | 910.5 ms | not printed |
| Median, all 24 requests, + one frame | 927.5 ms | 928 ms |

Budget: under 3,000 ms. Every request returned 200, so both medians are the same, and both are under budget. REQ-LATENCY-1 was met in this run.

Comparison with runs 1 and 2 (all figures + one frame, rounded as the snippet prints them):

| Run | Median, 200 only | Median, all requests | Failures | Slowest request |
|---|---:|---:|---|---:|
| 1 (2026-11-28, ~18:00 Asia/Riyadh, Scout only) | 3,881 ms | 4,246 ms | 4 of 24 returned 503 | 5,233 ms |
| 2 (2026-11-28, ~23:40 Asia/Riyadh, Scout only) | 2,744 ms | 2,744 ms | 0 of 24 | 4,126 ms |
| 3 (2026-12-04, ~21:15 Asia/Riyadh, with backup) | 928 ms | 928 ms | 0 of 24 | 1,650 ms |

The run 3 median is about one third of run 2's and under a quarter of run 1's all-requests median.

### Observations

- **Expected effect of the fix (from the design).** A request whose primary is slow now starts the Backup_Model at 2,500 ms and ends at about 2,500 ms plus the Backup_Model's time. At a busy hour, most requests that returned 503 in run 1 should become 200 replies at roughly 3,600 to 4,200 ms. The design does not promise that the median falls under 3,000 ms; this run reports it as measured.
- **No request reached the backup trigger.** No request in run 3 took more than 1,650 ms, and none came near 2,500 ms. So this run shows no request that needed the backup because the primary was slow, and it does not test the busy-hour case the fix was built for. The backup can also start earlier, when the primary fails or returns 0 valid Candidates. These data cannot rule that out or confirm it for any request.
- **The faster median cannot be credited to the fix.** The fix leaves the fast-primary path unchanged (Property 2, preservation). Every run 3 request finished well under 2,500 ms, which fits Scout answering quickly at the time of the run. The drop from runs 1 and 2 therefore most likely reflects Workers AI load at the time, but this run cannot show the cause.
- **No failures.** All 24 replies were 200, with no 503 replies.
- **Latency by round.**

  | Requests | Median (all statuses) | Median (200 only) |
  |---|---:|---:|
  | 1 to 6 (round 1) | 980 ms | 980 ms |
  | 7 to 12 (round 2) | 753.5 ms | 753.5 ms |
  | 13 to 18 (round 3) | 1132.5 ms | 1132.5 ms |
  | 19 to 24 (round 4) | 794.5 ms | 794.5 ms |

  Unlike run 1, latency did not rise during the run. Durations ranged from 593 ms (request 9) to 1,650 ms (request 4). The three slowest requests (1,592 to 1,650 ms) were all L4.
- **Candidate counts per list:** L1 2, 2, 2, 2; L2 4, 4, 4, 4; L3 4, 4, 4, 4; L4 2, 3, 2, 2; L5 1, 1, 1, 1; L6 3, 3, 3, 3. Every reply had at least one candidate.

### Limits

- One run, one browser. The Chrome version and the connection were not described.
- The script sees only status, time and candidate count, so run 3 cannot say which model answered any request.
- Workers Logs were not enabled, so there are no counts of the `model` log field (`primary`, `backup`, `none`). This run cannot show how many replies, if any, came from the Backup_Model.
- The run was at about 21:15 Asia/Riyadh (18:15 UTC), not at about 18:00 Asia/Riyadh as REQ-BACKUP-18 specified and as run 1 was. Workers AI load at the time may differ from run 1, so run 3 is not a like-for-like busy-hour comparison with run 1.
- The snippet measures send to parsed reply. The frame that shows the result is added as a fixed 17 ms (design L5), not measured.
