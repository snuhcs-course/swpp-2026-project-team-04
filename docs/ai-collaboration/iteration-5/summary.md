# AI collaboration report · Iteration 5

Evidence reviewed through 2026-12-04 KST. Compiled for the team by Sangwoo-Hahn. The four member records and their input-only prompt logs below are the source for this synthesis.

## 1. Where AI was used

| Owner | Tools and examples | Member evidence |
| --- | --- | --- |
| Sangwoo-Hahn | Codex for pose scoring, SQLite contention, ranking follow-ups, closed WebSocket handling, pose replay and P19 verification. | [Report](Sangwoo-Hahn.md) · [input prompts](Sangwoo-Hahn-Prompt-Log.md) |
| ishlove77 | Claude Code (Opus 5.5) for Google sign-in, friends, simulated matching, rankings, load tests and failover. | [Report](ishlove77.md) · [input prompts](ishlove77-Prompt-Log.md) |
| hyun-1210 | Claude Code (Opus 5.5) and a read-only reviewer for setup timeout, telemetry, the account-scoped exercise archive and reports. | [Report](hyun-1210.md) · [input prompts](hyun-1210-Prompt-Log.md) |
| g1fted13 | Claude Code (Opus 5.5), its read-only reviewer, and Claude Design for arcade stages and artwork, tutorial and result UI. | [Report](g1fted13.md) · [input prompts](g1fted13-Prompt-Log.md) |

People selected scoring and design rules, approved shared-file exceptions, performed observed device checks, and made merge decisions. GitHub Codex reviews supplied SHA-specific feedback.

## 2. Prompt history

Representative instructions, quoted from the linked member logs:

- Sangwoo-Hahn, 11/24: “무릎대고 푸쉬업하면 +5점 주던거 +0점으로 바꿔줘. PR 머지까지 진행해줘.”
- hyun-1210, 11/25: “남겨둬 그러면” (decision to retain the screen-reader announcement).
- g1fted13, 11/23: “이건 Iteration 5 하네스의 로컬 설정만 고치는 작업이야. 브랜치는 바꾸지 말고 코드도 아직 쓰지 마.”

The individual logs retain the fuller context, including the sign-in scope changes for ishlove77. This summary links the existing input-only logs without copying their session identifiers, personal paths, access links, or raw transcripts.

## 3. What worked

- Codex connected recorded landmarks, the runtime judge, and the scorer in [P18 #116](https://github.com/snuhcs-course/swpp-2026-project-team-04/pull/116). The artifacts expose the gap between regression pass and judgement accuracy across 48 recordings.
- The shared battle-server change in [#112](https://github.com/snuhcs-course/swpp-2026-project-team-04/pull/112) combined a narrow send guard with a test that keeps the unaffected match running. [P19 #140](https://github.com/snuhcs-course/swpp-2026-project-team-04/pull/140) consolidated CI, device observations, local match results, and a separately labelled dummy-input run.
- In [P20 #111](https://github.com/snuhcs-course/swpp-2026-project-team-04/pull/111), separate load and skill-index benchmarks made queue delay and data-processing cost independently measurable.

## 4. Errors and detection

The P20 notes record that Claude inferred an early server exit from a process-name filter. A subsequent port collision identified the existing server process, invalidating two runs. A reviewer also caught lifetime-average CPU being presented as a five-second sample. The report was recomputed from timed samples. In the PM's WebSocket follow-up, Codex first asserted the wrong result payload; a failed test exposed the assumption and the assertion was corrected to use the actual fields.

## 5. Revisions

The PM changed the original knee-rep policy from +5 to 0. The subsequent change covered the scorer, tutorial expectation and online score reconciliation. For P12, the PM's review required the existing global deadline before both cameras opened and the setup deadline afterwards. The revised implementation applied the same rule to periodic checks and requests and added boundary regressions. [Knee scoring](https://github.com/snuhcs-course/swpp-2026-project-team-04/pull/94) · [P12 #86](https://github.com/snuhcs-course/swpp-2026-project-team-04/pull/86)

## 6. Manual changes and next iteration

The cited P12/P14/P17 edits and several arcade steps explicitly record no manual code edits. The PM and load-test logs also distinguish human decisions and checks from agent edits. This report attributes no code edits without a member's record. Next iteration, record the intended invariant before prompting, verify run environment and review SHA, and keep real-device acceptance evidence separate from simulated inputs.
