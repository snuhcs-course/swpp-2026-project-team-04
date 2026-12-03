# AI Collaboration notes: Iteration 5 (2026-11-21 ~ 2026-12-04) – Woohyun Song
Status: draft (iteration open) | Written by: Woohyun Song | Merged by the PM into `AI-Collaboration-Report-Iteration-5.md` (P27)
Tools used: Claude Code (Opus 5.5), with the repo's `reviewer` subagent; Claude Design (the user's design canvas); Claude on claude.ai (A2's spec and data; P8's spec and state mockups; A9's spec; A11's spec and its screenshots; A19's spec; A18's two specs and idle data, and its design options on the canvas; A20's spec and its design options on the canvas; A25's spec and its design options on the canvas); Claude on claude.ai with the Claude Design canvas (the arcade art)

Evidence per step, items a–f of the AI Collaboration Report Guidelines v1.1. Input prompts are in
[g1fted13-Prompt-Log.md](g1fted13-Prompt-Log.md).

## A2 `codex/iter5-arcade-stages` – Build arcade stage rules (team order #8 before the PM's renumbering), 2026-11-23

### a. Where AI was used
- **Planning the split (local harness, not committed):** the user split P16 (the arcade) into five steps due 11/24 for
  the 11/25 TA meeting; the PM's new harness later named this one A2. Claude Code added the four new steps to the local ownership rules and team plan, then checked
  them in a throwaway clone: commits, `--check-diff` and `--push` on all five stacked branches.
- **The code and tests:** Claude Code wrote all of A2's code and tests in six commits (18 files), plus a merge of `main`:
  - `7cbbab8`: the `BotPace` interface in `lib/models/bot_difficulty.dart` (L1–20). `BotOpponent` now takes it
    (`lib/services/opponent/bot_opponent.dart` L41–43, L109). The tests pin the old rounds in
    `test/services/opponent/bot_opponent_test.dart` (L57–163).
  - `5569621`: `lib/models/arcade_ai_level.dart`, `arcade_stage.dart`, `arcade_floor.dart` and `arcade_catalog.dart`,
    with their four tests.
  - `3bf2515`: `lib/models/arcade_progress.dart`, `lib/services/arcade/arcade_star_judge.dart` and
    `arcade_progress_store.dart`, with their three tests.
  - `6b6b2b4`: the store records a stage itself (`ArcadeProgressStore.recordStage`), after the review (item d).
  - `03edd7f` merges `main` at `ad8a6f7` (#87, push-up grading). `9f14b6f` copies the new
    `BattleRules.kneeAverageEnabled` into the floor rules, and `141c8df` pins the bot rounds of `ad8a6f7`
    (items c and d).
- **Generated, then checked:** the 24 stage constants in `arcade_catalog.dart` were printed from `arcade_data.json` by a
  throwaway Python script. Claude Code did not type them by hand. The catalog test compares every value with a copy of
  the JSON.
- **The hand-off:** the spec (`SPEC.md` v1), `arcade_data.json` and the AI level simulation `tools/ai_level_sim.py`
  were written by Claude on claude.ai, from the mockups on the Claude Design canvas "GymRats 메인 메뉴 시안" (page
  "아케이드 · 들어가기와 흐름").
- **Not done by AI:**
  - The rules and numbers in the hand-off were decided and reviewed by Woohyun Song: the stage layout, the character
    rotation, the AI LV ranges and the star conditions.
  - The user answered the spec's two open questions: stars when two warnings end a hold, and stars when a stage is
    played again.
  - The user decided how the ownership guard treats the stacked branches, and added the three compensating rules.
- **Review:** the `reviewer` subagent returned CHANGES_REQUESTED on the first run (item d). The fixes are in `6b6b2b4`
  and in these notes.

### b. Prompt history (representative; the input prompts are in the Prompt Log)
- [Woohyun Song, 11-23] (the harness split, pasted; excerpt) "앞 단계 머지를 기다리지 않고 앞 단계 브랜치에서 갈라져 작업할 거라, 선행 조건 때문에 브랜치 생성이나 커밋이 막히지 않게 해 줘(막는 구조라면 어떻게 할지 먼저 나에게 물어봐)."
- [Woohyun Song, 11-23] (after choosing an option, pasted; excerpt) "after 비움 + 앞 단계 경로 허용으로 가되 세 가지를 더해 줘. 1. 뒷 단계가 앞 단계 파일을 고치지 않게 task.md와 reviewer 지시에 규칙을 넣어. … 3. 이건 하네스 검사를 약하게 하는 예외라 progress.md에 적어 줘."
- [Woohyun Song, 11-23] (the step's start, pasted; excerpt) "고칠 기존 파일은 bot_difficulty.dart와 bot_opponent.dart(시그니처만)뿐이고, 초보·중수·고수 동작은 하나도 바뀌면 안 돼. 같은 시드의 planRound 결과가 바꾸기 전과 같은지 테스트로 확인해."

### c. What AI did well
- **Found that the guard would block the plan, before anything was set up.** The user asked whether prerequisites
  would block branch creation or commits. Claude Code read the guard and found three blocks:
  - `after` blocks edits, commits and pushes until the earlier step merges.
  - A push or `--check-diff` compares the branch with `origin/main`, so a stacked branch fails on the earlier steps'
    files.
  - Branch creation and a clean `git merge` are not blocked, because no `pre-merge-commit` hook exists.
  Claude Code asked the user to choose with three options, as the user had asked. A throwaway clone then confirmed the
  chosen setup: all five stage branches passed, an out-of-scope file stayed blocked, and an earlier-stage edit passed
  the guard but showed in the review diff.
- **Pinned "the bot is unchanged" before touching the bot.** Before editing `bot_opponent.dart`, Claude Code printed
  the rounds that 초보, 중수 and 고수 plan at `25509ee`. The printed 고수 rounds matched the pins already in the test.
  The new tests pin these values, and they pass on the changed code. Changing one constant (`_jitter` 0.15 → 0.16)
  made 7 of the 8 new tests fail.
- **Saw a gap in the stacked-PR rule.** P16-3 and P16 start from A2 and P16-2 merged together, and a GitHub PR has
  only one base. Claude Code chose a base for those PRs and wrote a review command for that case: the intersection of
  the two diffs with `comm -12`. It said in the rules that the PR also shows P16-2's files until both are merged.
- **Checked `main` before the push.** Right before the push, `main` moved to `ad8a6f7`. Claude Code read its diff
  before merging and found two effects on this step. First, #87 changed the bot's rejection reasons, so the pins
  from `25509ee` no longer described `main`. Claude Code printed them again from an export of `ad8a6f7` (outside the
  working tree) and showed that only the reasons differ. Second, `BattleRules` had a new field that the floor
  rules did not copy.
- **Read the existing results instead of re-scoring.** The fight stars use `BattleResult.outcome` and `end`,
  `myInvalidReps`, `GoalProgress.longestCombo` and `GameGradeCounts.ofReps`, as the spec says. Claude Code first
  confirmed in the code that each one exists. No judge or score code changed.

### d. Hallucinations / errors
- **A helper that could wipe the saved progress.** Claude Code added `recordArcadeStage`, which read the store and
  then wrote the result. A store that fails to read reads as the first state (spec 7), so one passing read failure at
  the end of a stage would have written a nearly empty list over the saved progress. The tests did not check this
  case. The reviewer found it on the first run. Fixed in `6b6b2b4`: the store records a stage itself and writes
  nothing when the read fails. The test 'a store that fails to read keeps the saved progress: nothing is written'
  covers it. Cost: one fix commit and three tests.
- **A copy that drops new fields.** `ArcadeFloorRule` builds a floor's `BattleRules` by copying every value of the
  base. When `main` added `kneeAverageEnabled` the same day, the copy left it out: a base with it off would have
  come back with it on. No test failed, because the merged code still compiled and the tests used the default.
  Claude Code saw it in `main`'s diff before the push. Fixed in `9f14b6f`, and the floor test's base now turns the
  switch off, so a value left out fails the test. A new `BattleRules` field still needs the copy updated by hand.
- **An unsupported claim in these notes.** The first draft said the user wrote `SPEC.md` and `arcade_data.json`. The
  reviewer pointed out that the spec speaks of the user in the third person. The claim became a TODO, and the user
  then said who wrote the files and who set the rules (item a).
- **Garbled Korean in the generated constants.** The first run of the catalog script redirected its output in the
  Windows code page, so every Korean label came out garbled. Claude Code saw this when it printed the output, and reran
  the script with `python -X utf8` before using the result. Cost: one rerun.
- **A wrong "outside scope" from the guard.** Claude Code ran `--check-paths` with a path relative to `gymrats_app/`,
  but the guard reads paths from the repo root. Rerun with the root path: ok. Cost: one rerun.
- **A syntax slip:** a comma before `else` in a collection `if` in `arcade_catalog_test.dart`. Claude Code caught it
  when it reread the file, before the first run.
- **A grep pattern that matched nothing:** in the mutation check, `\d` does not work in `grep -E`. Claude Code saw the
  empty output and reran with a plain `tail` to read the result.
- **The harness patch first failed on two files.** `personal.md` and `README.md` use CRLF line endings, and `patch`
  needs `--binary` for them. Claude Code found this by testing the patch on a copy of the zip template, and wrote
  `--binary` into the recovery steps.

### e. Prompt revisions
- Before: "after 비움 + 앞 단계 경로 허용" (the option the user picked).
- After: the same option plus three rules: later steps never edit earlier steps' files; stacked PRs use the previous
  step's branch as base; the weakened check is recorded in `progress.md`.
- Why it worked: the option made the guard pass the earlier steps' files, so it could no longer stop a later step from
  editing them. The added rules moved that check into the task spec and both reviewers' instructions, with a command
  that shows such an edit.

### f. Manual fixes and why
- None in this step: nobody edited A2's code by hand.

## A3 `codex/iter5-arcade-art` – Create arcade artwork (team order #8), 2026-11-23

### a. Where AI was used
- **The art:** Claude on claude.ai drew the four gym owners and the five floor backgrounds as SVG on the Claude Design
  canvas. The app's art data (`gymrats_app/assets/arcade/gym_art.json`) was carried over from those SVGs by an
  extraction script that Claude made (the user's statement, 2026-11-23, in the Prompt Log).
- **The code and tests:** Claude Code wrote all of A3 in commits `de3a969`, `c00eced` and `a5f0d7d` (4 `lib/`
  files, 3 test files, the art's JSON and 17 design shots under `gymrats_app/assets/arcade/`):
  - `lib/widgets/gym_background_art.dart` (L1–398): the parser (`GymArt`, `GymArtShape`, `GymArtSegment`) and the
    painter `GymArtPainter`, which follows the design's reference renderer; `GymArt.warmUp` (L74–89, `c00eced`)
    builds all 701 paths at start-up;
  - `lib/widgets/gym_owner_figure.dart` (L1–130): `GymOwnerFigure` with its breathing, `GymOwnerFace`,
    `gymOwnerFaceCenters`;
  - `lib/widgets/gym_background.dart` (L1–48): `GymBackground`, `gymBackgroundSize`, `gymBackgroundFloorLineY`;
  - `lib/widgets/gym_background_art_data.dart` (L1–9): the string `gymArtJson`, written by a Python script from
    `gym_art.json`, not typed; `test/widgets/gym_background_art_test.dart` checks it equals the JSON file.
- **Checking against the design:** Claude Code compared the drawings with the hand-off's 17 shots pixel by pixel (in
  the tests) and by eye from a widget capture (`docs/testing/iteration-5/g1fted13.md`, A3 entry).
- **Course notes:** Claude Code drafted this section and the testing notes. The Prompt Log comes from the course
  Session Exporter and `extract_prompts.py`; the Chrome extension's injected `<browser_instruction>` text (3 blocks,
  not typed by the user) was removed from it by a script, the prompts themselves are unchanged.
- **Not done by AI:**
  - Woohyun Song directed the art's composition, expressions and props, and chose among Claude's candidates,
    including the sports goggles (C) for the owners and the props backgrounds (A). The spec, `gym_art.json` (kept as
    `gymrats_app/assets/arcade/gym_art.json`) and the shots (now `gymrats_app/assets/arcade/shots/`) were handed over
    by the user as a local design hand-off, which is not committed.
  - Running A3 in its own worktree beside the P16-1 session was the user's decision (the step's start prompt in
    the Prompt Log).

### b. Prompt history (representative; the input prompts are in the Prompt Log)
- [Woohyun Song, 11-23] (the step's start, pasted; excerpt) "SPEC.md를 처음부터 끝까지 읽고 그대로 만들어. gym_art.json은
  손으로 옮기지 말고 그대로 Dart 상수 문자열로 넣고, 기존 캐릭터 파일(character_rig.dart, character_figure.dart 등)과 다른 단계의
  파일은 고치지 마. 새 패키지도 넣지 마. 그린 결과는 shots/의 그림과 대조해서 다른 곳이 있으면 고치지 말고 그림 이름과 함께 나에게
  알려 줘."
- [Woohyun Song, 11-23] (checking the worktree's instructions before starting) "파일을 직접 열지 말고, 세션이 시작될 때 받은
  CLAUDE.md 내용만으로 답해 줘. 첫 문단을 한 줄로 요약하고, 디자인 시안 규칙(.claude/design/INDEX.md를 먼저 읽고 .dc.html 값을 그대로
  쓴다는 줄)이 있는지 알려 줘."

### c. What AI did well
- **No hand-copied numbers.** The 179,842-character JSON went into Dart by script, and a test pins the two together
  character for character, so the 701 shapes cannot drift from the hand-off.
- **The drawings match the design.** All 17 shots match at 2x: no pixel differs by more than 20 in a channel (the
  owners by at most 8). The test also proves it would catch another face, another floor or one missing shape.
- **Traced a look-alike to its source instead of "fixing" it.** 펭뚱이's `watch` and `ok` shots are byte-identical.
  Claude Code found the cause in the design part (`design/CoachB.dc.html` L276: the penguin's mouth is `M0 0` in both
  faces) and reported it to the user without changing the data, as the prompt asked; the user decided to keep it.
- **Stayed inside the step's files.** The shots could not go to `test/widgets/` as W3's did (the step's file list in
  the local harness allowed only `gym_*` tests), so they went to `gymrats_app/assets/arcade/shots/` (`de3a969`), not listed in `pubspec.yaml` and so
  not bundled in the app.

### d. Hallucinations / errors
- **A too loose shot limit.** The first shot test allowed 0.1% of pixels to differ; its own check "the comparison
  catches a wrong picture" failed, because the seal's `watch` and `ok` differ only in the mouth (0.074%). Caught by
  that test on the first run; the limit became 0.03%, the W3 value. Cost: a few minutes.
- **A test that could never pass.** The first parser test compared records holding lists, which Dart compares by
  identity. Claude Code saw it while reading the test back, before running it, and compared plain lists instead.
- **Reviewer, run 1 (CHANGES_REQUESTED, 2 Major and 4 Minor), all fixed:**
  - Major: no test could fail if the painter lost the opacity. The reviewer removed the 93 floor-line opacities in a
    scratch probe and every shot still matched (the shot tolerance hides it). Fixed in `a5f0d7d`: the parser test
    checks the paints' alpha, width, ends and joins, and a pixel test draws a see-through fill and outline. Removing
    the opacity now fails both tests.
  - Major: these notes said the art was the user's own work, which nothing here supports (Claude Design is an AI
    tool). Now only the user's choices are stated, with a TODO for the rest.
  - Minor: the spec builds the paths "앱이 시작할 때"; the code built them on first paint. `GymArt.warmUp`
    (`c00eced`) lets P16 build them at start-up.
  - Minor: the testing notes pointed to a Plan section they do not have and had no acceptance-criteria list; these
    notes cited the local `progress.md` and a PR that did not exist yet; the local progress row was stale.
- **Reviewer, run 2 (APPROVE) on `a5f0d7d`:** it confirmed every fix (3840 passed, 0 failed, 10 skipped) and left two
  Minor findings outside the code: the PR draft's test lists missed the two new tests, and the local review log sat
  under the P16-1 heading. Both were fixed before the PR was opened.

### e. Prompt revisions
- Before (worktree setup): the worktree's `CLAUDE.md` and `gymrats_app/CLAUDE.md` were one-line `@…` imports of the
  original folder's files.
- After: "import가 안 불러와지니 복사 방식으로 바꾸자. … 원래 폴더(C:/dev/swpp-2026-project-team-04)의 같은 파일 내용으로 그대로
  덮어써. 내용을 손으로 옮겨 적지 말고 파일 복사로 해."
- Why it worked: a new session in the worktree then had the project rules loaded; the user checked it with the second
  prompt in item b (it found the first paragraph and the design-mockup rule).

### f. Manual fixes and why
- None in this step: no AI-generated code was edited by hand, so there is no manual-fix marker.

## A4 `codex/iter5-hold-plank` – Implement high-plank hold stages (team order #8.3), 2026-11-23

### a. Where AI was used
- **The spec and the designs:** Claude on claude.ai wrote the hold stage's spec (SPEC v1–v3), and Claude drew the
  designs (`P16Hold`, `P16HoldGrid`, `ArcResult`, `ArcFlowGrid`) on the Claude Design canvas (the user's statement,
  2026-11-23, in the Prompt Log). They reached this step as a local design hand-off, which is not committed.
- **The code and tests:** Claude Code (Opus 5.5) wrote all of A4 in `0933ba6`, `c5b954d` and `1dbf9ec` (17 new files, 4 of them tests, and
  additions at the end of `lib/theme/app_theme.dart`):
  - `lib/services/pose/hold_judge.dart`: the common part, `HoldTimeline` (time, warnings, unknown, entry) and
    `HoldJudge` (3·2·1 frames to the reader only);
  - `lib/services/pose/high_plank_hold.dart`: `HighPlankReader`, whose lines are read from the push-up judge's and the
    setup's configs (`RepJudgeConfig`, `SetupConfig`), not typed in;
  - `lib/services/pose/hold_pose_definition.dart`, `hold_poses.dart`, `lib/models/hold_reading.dart`,
    `hold_progress.dart`: the pose bundle, its one selector, and the values they pass;
  - `lib/viewmodels/hold_stage_viewmodel.dart` and `lib/screens/hold_stage_*.dart` (5 files): the stage from the
    briefing to the result, on the battle's unchanged `SetupViewModel`, `BattleCameraArea`, `BattleCameraView` and
    countdown bands; `HoldColors` and `HoldText` in `app_theme.dart` with the values of the `.dc.html` sources;
  - `lib/demo/hold_stage_demo.dart`: the phone entry point the spec asks for (section 7).
- **Checking against the design:** Claude Code captured the five scenes with the app's fonts in a throwaway widget
  test (deleted) and compared them by eye with the hand-off's shots (testing notes, A4 entry).
- **Review:** the repo's `reviewer` subagent ran three times on the code (the uncommitted tree that became the
  commits) and once more on these notes (see item d).
- **Course notes:** Claude Code drafted this section and the testing notes. The Prompt Log comes from the course
  Session Exporter and `extract_prompts.py`, run on a copy of the export that holds only this session (the folder also
  holds A3's sessions). Two script fixes, the prompts otherwise unchanged: the Chrome extension's injected
  `<browser_instruction>` text (not typed by the user) was removed, and the profanity filter's false hit on "꺼져서"
  ("the power went off") was put back as written.
- **Not done by AI:**
  - Woohyun Song confirmed the designs and made the decisions during the build (the user's statement, 2026-11-23):
    keeping the 'standing up' check (an upright body counts as off screen; asked after reviewer run 1) and the
    warning sound (the battle's reject sound; spec section 12, asked before starting).
  - Woohyun Song also set the branch, the merge of A2 and A3, the draft PR and its wording, and the recovery checks
    after the laptop lost power.

### b. Prompt history (representative; the input prompts are in the Prompt Log)
- [Woohyun Song, 11-23] (the step's start, pasted; excerpt) "앞 단계 파일은 상속만 하고 고치지 않는다. 기존 판정
  코드(rep_judge.dart, squat_rep_judge.dart, pose_metrics.dart, setup_checker.dart)도 고치지 않고 가져다 쓴다. 고쳐야만 하면 먼저
  물어봐."
- [Woohyun Song, 11-23] (after the power loss, pasted; excerpt) "같은 폴더에서 A3 세션이 프롬프트 기록의 A4 프롬프트 항목을
  빼는 커밋을 하려 했다. codex/iter5-arcade-art의 마지막 커밋이 무엇인지, 그 커밋이 이 브랜치에 들어와 있는지, A3의 커밋이 이
  브랜치(codex/iter5-hold-plank)에 잘못 올라오지는 않았는지 확인해 줘."

### c. What AI did well
- **Reused the battle's setup without touching it.** The setup, its 3 s auto start (the 3·2·1), the camera, its
  failures and pause come from the unchanged `SetupViewModel`; the setup look from `BattleCameraArea` and
  `BattleCameraView`. No setup, battle or judge file is in the diff (`--check-diff`, reviewer runs 1–3).
- **Found a gap in the spec; the user confirmed after review.** By the spec's table a user standing up with the arms down would read as
  holding (the hands stay below the shoulders). Claude Code used the judge's existing upright-body line
  (`maxTorsoDrop`), wrote it down as beyond the spec, and the user decided to keep it after the reviewer asked.
- **Caught layout faults by looking.** The capture against the design shots found three faults that no test had:
  the stage tag stretched across the top, the clock centred on the screen instead of between its neighbours, and the
  results 28 dp low. Each was fixed and captured again.
- **Recovered cleanly after the power loss.** Before going on it checked the branch, `index.lock`, the end of every
  changed file and the A3 branch, merged A3's new commit (`32893b5`), and finished the edit that was cut off.

### d. Hallucinations / errors
- **Names that do not exist.** `RepPhase.top` (the enum has `up`) in a test and `AppColors.shadow` in the result
  screen (it is `RepBotColors.shadow`). Both caught at once by the analyzer.
- **Test helpers that missed real behaviour.** The cue stream delivers on a microtask, so the first warning-cue test
  found no cue (fixed by flushing microtasks in the helper); the owner is drawn five times for its white outline, so
  `find.byType(GymOwnerFigure)` found too many (the tests take the last one); the top row overflowed with the test
  font (rebuilt so it cannot overflow). All caught on the first test run.
- **Two plank fixtures that tested the wrong rule.** A leg at 140° also put the knees in the judge's knees-beside-hands
  range, and arms at 150° sat on the classifier's boundary. Seen while re-reading the tests before running them;
  changed to 145° and 152°.
- **Reviewer, run 1 (CHANGES_REQUESTED, 3 Major, 4 Minor):** the upright-body rule had no user approval (asked; kept);
  the Design doc changes named three screen files without their classes; bare `gap`/`spacing` numbers in the briefing;
  the next stage card's gap was 6, the design 8; one file not formatted; A5 cannot edit `hold_poses.dart` or the demo
  under the local ownership, and `design_tokens_test.dart` does not list the hold screens (both for the PR body).
- **Reviewer, run 2 (CHANGES_REQUESTED, 1 Major, 1 Minor):** the fix for the card's gap brought in a bare `6`; now
  `ArcadeResultFrame.strikesGap`. Minor: the testing notes' count of checked paths had to come from the run they
  quote; filled from the run on `1dbf9ec`.
- **Reviewer, run 3:** APPROVE on the tree committed as `0933ba6`–`1dbf9ec`, with one Minor left for the PR body: A5 needs a scope exception to add its line to `hold_poses.dart` and to open the chair stages in the demo, and `design_tokens_test.dart` does not list the hold screens. Both are for the PR body.
- **Reviewer, run 4 (APPROVE, notes only):** every cited test name exists and the counts and checks match the runs;
  four wording Minors fixed before the notes commit: a check said to run on a pushed head before the push, two lines
  said the PR text existed before the PR, a heading in item c said Claude asked before the review did, and this item
  missed run 2's Minor.

### e. Prompt revisions
- None in this step: the step ran on its start prompt; the later prompts answered questions or added the power-loss
  checks, without changing what was asked.

### f. Manual fixes and why
- None in this step: no AI-generated code was edited by hand, so there is no manual-fix marker.

### Follow-ups on this branch (2026-11-23 to 11-24, from the A5 session `dfb39c07`)
These were made from the A5 session at the user's word; their full evidence is in the A5 section of this file on
`codex/iter5-hold-chair` (PR #92). In short:
- **a. Where AI was used:** Claude Code (Opus 5.5) wrote `014e4f0` (guide lines from the reader), `1c325ab` ("시작"
  after an entry), `397f498` (a test comment), `f78ac2b` (the result on small screens, found by the P16 session),
  `4ef8a2f` (one bent arm, from the Codex review on #90), `3ffed5f` (the hold effects: spec and designs by Claude on
  claude.ai from the phone check of 11-24, the picks by Woohyun Song), `94f6416` (the leave dialog at a stage's end,
  found by the P16 session), the `main` merges `166de3b`, `78e61dc`, `6bda1e0`, and `f430051` and `f28cac6` (the
  leave button hidden at a stage's end), with their testing notes; the reviewer subagent ran A4 runs 5–13. The phone check of
  2026-11-24 and every decision on these are the user's.
- **d. Hallucinations / errors:** the win or lose jingle came 1.5 s late at a second warning (run 9, Major, fixed);
  a screen check that could not fail (run 9, fixed); the bent-arm check on the mean of both arms let one bent arm pass,
  which no local review caught and the Codex review on #90 did (fixed in `4ef8a2f`); the leave dialog stayed open in
  a second warning's 1.5 s, so leaving lost the stars (found by the P16 session, fixed in `94f6416`); that fix left
  the leave button drawn and announced in the 1.5 s, though it opened nothing (run 12, Minor, left to the user, who
  had it hidden as in a battle: `f430051`).
- **e. Prompt revisions:** merging A2 straight into this branch was blocked by the local pre-commit guard (its
  hand-made merge commit counted `main`'s files as outside A4); the session aborted and asked, and the user's answer
  (2026-11-24, in the Prompt Log) changed the order to `origin/main` first, then A2 and A3.
- **f. Manual fixes:** none; no AI-generated code was edited by hand.

## A5 `codex/iter5-hold-chair` – Add chair-pose judging (team order #8.4), 2026-11-23

### a. Where AI was used
- **The spec and the designs:** Claude on claude.ai wrote the chair pose's spec (SPEC v1–v2), and Claude drew the
  chair pose's designs (P16Hold's sit scenes and the warning icons) on the Claude Design canvas. Woohyun Song confirmed
  the designs and answered the spec's section 9 questions (the user's statement, 2026-11-23, in the Prompt Log). They
  reached this step as a local design hand-off, which is not committed.
- **The code and tests:** Claude Code (Opus 5.5), session `dfb39c07`, wrote all of A5 in `7f26016` and `e1b0a76`:
  - `lib/services/pose/chair_hold.dart`: `ChairHoldReader` (the squat judge's depth worked out in the reader, the
    hips and knees reading, the squat guide's snapshot, a debug-only print for the phone check), `chairHold`,
    `ChairFaults`, `ChairLines`;
  - `test/services/pose/chair_hold_test.dart` (30 tests) and `chair_hold_stage_test.dart` (10 widget tests);
  - the approved small changes in earlier-stage files: the chair line of `hold_poses.dart` (with its import, and
    the now unused `_notYet` removed), the demo's `enabled` line, and one test in each of the two A4 test files that
    asserted the chair was stopped.
- **A4 changes made from this session** (on A4's branch, then merged here; the user's decisions): `014e4f0` guide lines
  from the reader, `1c325ab` "시작" after an entry, `397f498` a test comment, `f78ac2b` the result screen on small
  screens (overflows found by the P16 session), with their testing notes `82e281a` and `be6509a`.
- **Codex reviews (2026-11-24):** on PR #92 at `fe3460c` the bot's one finding (P2, freeze the standing baseline at
  GO) was already the code since `77e1a75`, so Claude Code answered on the thread with the code lines and tests and
  changed nothing. On PR #90 at `be6509a` its finding (P2, one bent arm passing on the mean of both) was right: Claude
  Code fixed it on A4's branch (`4ef8a2f`, notes `ed76b18`, 3 tests), answered on the thread and merged it here
  (`adeb74f`).
- **The effects spec and designs:** Claude (claude.ai) made the hold effects' designs (on the Claude Design canvas)
  and their spec `SPEC-FX.md` by drawing candidates from the phone check of 11-24. Woohyun Song picked among the
  candidates the fail effect (A2 + A3, shown as F4), the star effect (B2) and the start notice (C1), had the bubbles'
  size and place and the chair pose's words changed, and decided to reuse the background music and to give the stars
  a sound (the user's statement, 2026-11-24, in the Prompt Log). They reached this session as a local design hand-off
  (`p16-3-fx`), which is not committed.
- **The hold effects (2026-11-24, from this session; the user's picks on the design canvas):** on A4's branch
  `3ffed5f` (music at the battle's moments, the start bubble, the stars' cheer with a pop and `SoundEffect.good`, the
  second warning's 1.5 s with "실패!" and the fail screen's reasons) and notes `47ea0d1`; merged here (`37e987c`) with
  the chair pose's two-line start words (`4767873`).
- **The follow-up of 2026-11-24** (the user's decision): `77e1a75` keeps the 3·2·1's standing thigh from GO on (the
  spec's "follows while standing" narrowed to before GO), with 7 new tests, among them a slow sit over 3, 4 and 6 s.
- **The leave dialog and `main` (2026-11-24, from this session; the user's instruction):** on A4's branch `94f6416`
  (the leave dialog closes when a hold stage ends and opens no more in the 1.5 s before its result; 3 tests). Then
  `origin/main` was merged up the stack: A2 `da3a039` (notes `dc5947b`), A3 `f482e99` (`c1f5f5f`), A4 `166de3b`,
  `78e61dc`, `6bda1e0`, and here `6a8ce7f`, `ca2cf6a`. Merging A2 straight into A4 was blocked by the local pre-commit
  guard; Claude Code aborted that merge and asked, and the user chose to merge `origin/main` into A4 and A5 first.
- **The leave button (2026-11-24, the user's decision on A4 run 12's Minor):** on A4's branch `f430051` and
  `f28cac6` (the leave button gone from the screen and the semantics tree from a second warning to the result, as in
  a battle; 2 new tests, 2 changed), merged here in `29e1337`; `200816d` checks the button on a chair stage (there in
  the entry, its way out; gone from a second warning), from A5 run 9's Minor.
- **Checking against the design:** the chair scenes captured with the app's fonts in a throwaway widget test (deleted)
  and compared by eye with the hand-off's shots (testing notes, A5 entry).
- **Review:** the repo's `reviewer` subagent ran on the A4 follow-up (runs 5–7), on A5's code (run 1), on
  these notes (runs 2–3), on the follow-up of 2026-11-24 (run 4), on A4's one-arm fix (A4 run 8), on A4's effects
  (A4 runs 9–10), on the chair's start bubble (run 5), on the records of the phone check and the user's answers
  (A4 run 11, A5 run 6), and on the leave dialog fix with the `main` merges (A4 run 12, A5 runs 7–8), and on the leave button
  (A4 run 13, A5 run 9).
- **Course notes:** Claude Code drafted this section and the testing notes. The Prompt Log comes from the course
  Session Exporter and `extract_prompts.py`, run on a copy of the export that holds only this session (the folder
  also holds the A3 and A4 sessions). Two fixes, the prompts
  otherwise unchanged: the Chrome extension's injected `<browser_instruction>` text (not typed by the user) was
  removed, and the two messages sent while a turn was running, which `extract_prompts.py` skips (the export stores
  them as queued commands), were copied in by hand from the same redacted export, verbatim.
- **Not done by AI:** Woohyun Song answered the spec's three questions (a fixed 0.8 knee line; sitting deeper is
  held; no time limit on the entry) and chose how to handle the three A4 gaps found before building (the two A4 tests
  changed here; the guide lines and "시작" fixed on A4's branch). Mid-way the user added the plank guide check, the
  rule that A4 commits hold only A4 files and records, one reviewer run before the A4 push and a plain merge, and
  passed on the P16 session's two overflows. The user also set the branch, the draft PR and its wording. The phone
  check of 2026-11-24 is the user's (testing notes), and so is keeping "삐익!" on a clear ended by warnings.

### b. Prompt history (representative; the input prompts are in the Prompt Log)
- [Woohyun Song, 11-23] (the step's start, pasted; excerpt) "A4에 의자 자세의 아이콘, 실루엣, 스쿼트 안내선이 없으면 이
  단계에서 그리지 말고 멈춰서 알려 줘. 기존 판정 코드(squat_rep_judge.dart, setup_checker.dart, pose_metrics.dart,
  rep_judge.dart)는 고치지 않고 가져다 쓴다."
- [Woohyun Song, 11-23] (mid-task, pasted; excerpt) "1. 하이 플랭크의 푸쉬업 안내선도 따로 도는 판정기에서 오는지
  확인하고, 오래 버티면 같은 식으로 사라지면 같은 커밋에서 함께 고쳐 줘."
- [Woohyun Song, 11-24] (pasted; excerpt) "깊이 기준은 폰 확인을 기다리지 말고 지금 고치자. 천천히 앉을 때 기준이 같이
  내려가서 깊이가 낮게 읽히기 때문이다(reviewer 시뮬레이션에서 0.8이 0.73~0.75로 읽힘)."
- [Woohyun Song, 11-24] (pasted; excerpt) "A4 PR #90에 Codex 리뷰(be6509a)가 왔다. P2 \"Check each arm against the plank
  angle\"다. … 맞는 지적이니 A4 브랜치에서 고치자."
- [Woohyun Song, 11-24] (pasted; excerpt; under A4's heading) "A4 연출 추가 작업이다. … 고른 것 (다시 묻지 않는다)
  1. 배경음: 버티기 판에서도 대결과 같은 배경음을 같은 코드, 같은 방식으로 깐다."
- [Woohyun Song, 11-24] (pasted; excerpt; under A4's heading) "1. 별을 받은 뒤 두 번째 경고로 끝나는 클리어는 지금처럼
  둔다(\"삐익!\" 1.5초, win jingle, 클리어 화면). 클리어인데 \"실패!\"를 띄우면 뒤의 클리어 화면과 맞지 않기 때문이다."
- [Woohyun Song, 11-24] (pasted; excerpt; under A4's heading) "두 번째 경고 뒤 1.5초(\"실패!\", 또는 별을 받은 경우
  \"삐익!\") 동안 아직 나가기 창이 열리고, 이때 나가면 결과 화면 없이 끝나 별이 저장되지 않는다. 대결은 판이 끝나는
  순간 나가기 창을 닫는다."

### c. What AI did well
- **Checked the harness before committing a merge.** Before merging A2 into A4, the session merged without
  committing and ran the pre-commit guard by hand; it blocked, so the merge was aborted and the user was asked, as the
  instruction said, instead of a merge commit being forced through.
- **Found A4's gaps before building on them.** Reading A4's view model against the spec's sections 5 and 6 showed that
  the squat guide came from a separate `SquatRepJudge`, which drops a squat (`lost`) 12 s after it starts down, so the
  squat lines would vanish in every chair stage (20–45 s), and that nothing read "시작" after the entry. It asked
  before touching A4; the user chose A4's branch, and A5 merged the fix.
- **Checked a claim with the real code instead of assuming.** For the user's question about the plank's push-up guide
  it wrote a test that runs the real push-up judge through a 60 s plank (`hold_stage_viewmodel_test.dart`); the guide
  stays, so nothing was changed there. Reviewer run 5 confirmed it against `rep_judge.dart`.
- **Proved the depth is the squat judge's.** `chair_hold_test.dart` feeds the same 33 ms frames to `SquatRepJudge` and
  the reader for 12 s and compares the depth exactly (more than 300 frames), then shows the squat judge losing it past
  12 s while the reader keeps it. (Since `77e1a75` this holds for the frames read as in the 3·2·1; after GO the depth
  differs on purpose, see d.)
- **Reproduced before fixing.** For the P16 session's overflow report it first wrote the size tests and saw them fail
  with the reported 28, 20 and 12 px, then fixed and saw them pass, with a test that the design's sizes stay.

### d. Hallucinations / errors
- **Wrong timings in the first test draft.** Working the smoothing through by hand before running found five wrong
  expectations: standing up reads 'hips too high' from the first frame, not the second; the second warning needed
  0.1 s more frames; the standing thigh taken after GO is the smoothed one at 3.4 s, not 180 at 3.3 s; "시작" needs
  0.8 s of sitting, not 0.7 s; and a `const` empty frame is the same object each time, which the view model skips.
  The first run found one more: after 0.9 s of smoothing the depth was 1.9e-7 from 0.9 (tolerance 1e-9 → 1e-3).
- **Analyzer findings:** a local `started` hiding the test helper `started()`, an unused import, and a list element
  the lint wanted null-aware.
- **A wrong test comment:** the 60 s plank test's comment said the app runs the judge on the hold's clock; the app's
  judge keeps its own stopwatch (reviewer run 5, Minor; fixed in `397f498`).
- **A design-doc gap:** the new `HoldGuideReader` was missing from the local Design doc changes list (reviewer run 5,
  Major; added).
- **A layout first try and a measurement taken with the wrong font:** the first overflow fix padded the button's words
  on the left only, which would have moved them off centre; dropped before testing. The fix then kept no margin at
  all, reasoning that the button had "about 8 px to spare" at 360 wide, and the notes gave the overflows as 28 and
  12 px. Both numbers came from the widget tests' font, whose every glyph is 1 em wide. Reviewer A4 run 7 measured
  the app's font: the words overflow only at 320 × 640 with 1.3x text (5 and 16 px), and the slack at 360 is 33–42 px.
  A 4-point margin was added and the notes now say which font the numbers are from.
- **A blocked command:** the post-push check's `grep` was stopped by the repo's commit-text hook, because the command
  itself contained the searched words; rewritten with character classes.
- **Reviewer, A5 run 1 (APPROVE, 3 Minors):** a slow sit (3–6 s to a true 0.8) can read 0.73–0.75 because the copied
  follow rule lowers the standing thigh while the depth is under 0.25 (kept as the spec's formula; added to the phone
  check, a change waits for the user); a clock going back gives 0 where the squat judge gives a negative weight
  (commented); the debug print leaked into the stage tests' output (silenced).
- **Reviewer, A4 run 7 (APPROVE, the small-screen fix, 2 Minors):** the margin and the font, as above; it also ran
  the new tests on the old code and saw them fail with the reported numbers.
- **Reviewer, A5 run 2 (CHANGES_REQUESTED, notes only; 1 Major, 4 Minors):** these notes cited two local A4 commits
  that were redone before the push (`cefcaa4`, `cbd8af0`; the pushed ones are `f78ac2b`, `be6509a`). Minors: the
  export holds the A3 and A4 sessions, not A2's; the earlier-stage changes are small, not one line each; the
  stacked-branch count must match the commit it is quoted for; the command block lacked the six-file run behind
  "156 passed". All fixed. Its own full run hit one flaky online test outside A5 (in the testing notes).
- **Reviewer, A5 run 3 (APPROVE, notes only):** run 2's findings verified fixed; no new finding.
- **A rule copied faithfully that did not fit the pose.** Following the spec, the reader copied the squat judge's
  rule that the standing thigh follows a standing user. On the way down the thigh still counts as standing for a
  while, so a slow sit lowered the standing thigh and a good chair pose read "더 앉아요". The parity test could not
  catch it (it checks the copy, not the pose); reviewer A5 run 1 found it by simulation, and the session first left
  it for the phone check. The user had it fixed the next day: the new tests show the squat judge's rule reading under
  0.75 on the same slow-sit frames where the reader now reads the true 0.8.
- **Reviewer, A5 run 4 (APPROVE, the follow-up of 2026-11-24; 4 Minors):** the new tests fail on the old reader and
  on a reader that never follows. Fixed before the commit: the skips' reason in the testing notes, item c's parity
  claim (now limited to the 3·2·1), item e's "the spec only allowed" (the spec ties changes to the phone check), and a
  test named "halfway up" that never went halfway up. Left for the phone check, as the user's wording asks for it: a
  standing thigh taken after GO is taken once, so a slow rise after GO can fix it before the user is fully up.

- **A mean that hid one bent arm (A4, found by Codex).** A4's high plank reader (also written by Claude Code)
  checked bent arms on `PoseMetrics.elbowAngle`, the mean of both arms, so 180° and 130° made 155° and passed. No
  local reviewer run had caught it; the Codex review on PR #90 did. Fixed with the less straight arm (`4ef8a2f`).
- **A stale finding from Codex.** On PR #92 Codex asked to freeze the standing baseline at GO, which the head it
  reviewed already did; checked against the code and tests and answered instead of changed.
- **Comments naming the review tool:** the first one-arm commit's comments said "Codex review on A4"; code may carry
  only the AI marker, so they now say "PR #90 review" (reviewer A4 run 8, Minor; fixed before the push).

- **The jingle a beat late (A4 effects, reviewer A4 run 9, Major).** The first version started the win or lose
  jingle with the result screen, 1.5 s after a second warning, while a battle's starts when it ends; it now starts
  with the warning's moment. The same run found a screen check that could never fail (a third warning cannot come
  after the judge ended); it now checks that the frames in the moment are not read.
- **A call made without asking.** A clear ended by a second warning (a star already earned) keeps "삐익!" and plays
  the win jingle instead of showing "실패!"; the session decided it, wrote it down as beyond the spec and put it to
  the user in the PR and the report. The user kept it (2026-11-24): "실패!" on a clear would not match the clear
  screen after it.

- **Reviewer, A5 run 5 (APPROVE, the merge of A4's effects and the chair's start bubble; 5 Minors):** two prompts out
  of time order in the Prompt Log and item b; size tests that could not fail for the two-line bubble (now both lines
  inside the bubble and the bubble on screen); the testing entry lacked its criteria and phone-check lines; item a did
  not say who wrote the effects spec (a TODO now); the local progress log lacked this work. All fixed.
- **Phone-check steps that could not be done (reviewer A5 run 7, Major).** The first draft of the slow rise after GO
  said to sit as soon as the 3·2·1 starts, but a user upright at its first frame gives the reader 0.3 s of standing at
  once, and that thigh stays for the play; its fallback ("the case cannot happen on the phone") did not follow from
  the code, since the setup counts standing from 0.25 of the shin and the reader from 0.7. Now: a half squat held
  through the count, reopening the stage when a thigh was taken, and writing down the bends tried. Two Minors (the
  fault ids, `null` before a value exists) fixed with it; run 8 APPROVE.

### e. Prompt revisions
- Before (the user's answer, 2026-11-23): "A4 브랜치에서 고치고 merge (Recommended)".
- After (mid-task, pasted): "1. 하이 플랭크의 푸쉬업 안내선도 따로 도는 판정기에서 오는지 확인하고, 오래 버티면 같은 식으로
  사라지면 같은 커밋에서 함께 고쳐 줘. 2. codex/iter5-hold-plank로 바꾸기 전에 A5 작업 중인 변경이 A4 커밋에 섞이지 않게
  정리해 줘. … 3. A4 커밋은 reviewer를 한 번 돌리고 push한다. 그다음 A5 브랜치로 돌아와 hold-plank를 그냥 git merge로 받아 온다."
- Why it worked: the answer only said where to fix; the revision said what else to check, what the A4 commits may hold,
  and in which order to review, push and merge, so the A4 fix went out as four A4-only commits with their own review.
- Before (the step's start, pasted; the spec's rule it pointed to): "테스트는 SPEC.md 7절 기준이다." (SPEC 3: the
  standing thigh "서 있는 동안만 천천히 따라감"; SPEC 1: "폰으로 찍어 보고 바꾸면 이유와 찍은 기록을 테스트 근거에 남긴다").
- After (2026-11-24, pasted): "깊이 기준은 폰 확인을 기다리지 말고 지금 고치자. … 1. GO 뒤에는 서 있는 기준을 따라가지
  않는다. … 2. 3~4초에 걸쳐 천천히 앉아도 깊이를 실제대로 읽어 \"더 앉아요\"가 뜨지 않는지 보는 테스트를 더한다."
- Why it worked: the spec tied changes to the phone check; the new prompt named the rule to change, how far
  (before GO only), and the test that proves it, so the change was small and testable without the phone.
- Before (2026-11-24, pasted, then interrupted by the user): "2. A4 브랜치에서 고친다: 두 번째 경고 때도 첫 번째 경고와 같은
  경고 화면 … 을 1.5초 보여 준 뒤 실패 화면으로 넘어간다. … 3. 같은 A4 커밋에, 별이 채워질 때의 가벼운 효과를 넣는다. …
  말풍선과 배경음은 다음 iteration으로 미룬다고 PR 본문에 적는다."
- After (2026-11-24, pasted): "A4 연출 추가 작업이다. … 이번 iteration이 마지막이라 다음으로 미루지 않는다. 명세와 시안은
  p16-3-fx 묶음 v2(SPEC-FX.md, design/, shots/)에 있다."
- Why it worked: the first message described the effects in words and deferred the bubbles and music; the revision
  pointed at a spec and picked designs, named every value's source, and kept all four effects in this iteration.
- Before (2026-11-24, pasted): "A4에 A2와 A3를 merge한다(1번 수정 포함). - A5에 A4를 merge한다. … 하네스가 merge
  커밋을 막거나 앞 단계 파일을 고쳐야 하면, 우회하지 말고 멈추고 보고한다."
- After (2026-11-24, the user's answer to the session's question): "1번(A4에 main 먼저)으로 간다. A4에 origin/main을
  먼저 merge한 뒤 A2, A3를 merge한다. A5도 같은 방식으로 한다."
- Why it worked: merging A2 straight in needed a merge commit made by hand (the notes' conflict), which the guard
  checks against A4's own scope, so `main`'s files were outside it; the guard leaves them out only when the merge's
  second parent is `origin/main`. The revision gives the same content in an order the guard accepts.

### f. Manual fixes and why
- None in this step: no AI-generated code was edited by hand, so there is no manual-fix marker.

## P16 `codex/iter5-ai-opponents` – Build arcade screens (team order #8.5), 2026-11-23

### a. Where AI was used
- **The code and tests:** Claude Code (Opus 5.5) wrote all of P16's code and tests in four commits on top of the
  A2 + A3 merge `1ae69d1` (20 new files, 10 in `lib/` with about 5,500 lines and 10 tests, and 24 changed files: 9,554 lines added, 298 removed):
  - `d2bb818`: the arcade's 13 color tokens and the `ArcadeText` styles in `lib/theme/app_theme.dart`.
  - `e5c74ee`: optional arcade values on `Opponent` (`lib/models/matchup.dart` L6–97), the stage's floor picture and
    boss round (`lib/widgets/battle_arena.dart`, `battle_stage.dart`), and the exit button's label.
  - `5bb0e48`: the arcade view model (`lib/viewmodels/arcade_viewmodel.dart`: `ArcadeViewModel` L30,
    `finishBattle` L118, `ArcadeMatchups.rulesOf`/`battleOf` L260–300), the map (`lib/widgets/arcade_map.dart`
    L19–100, from the `ArcMap` script's numbers), the stage sheet, the boss screen, the result screens and
    `ArcadeFlow`, the `/arcade` route and `GymArt.warmUp()` (`lib/main.dart` L61, L129).
  - `c8d6044`: the play page's two cards, the versus, battle and report changes, and the rewritten AI 1v1 tests.
  - After A4 (`codex/iter5-hold-plank`, PR #90) was merged in (`f9d1eba`), `d429c8c`: section 8, the hold stages
    (`lib/screens/arcade_flow.dart` `holdScreen`/`openHold`, the map's next stage after a hold), the chair stages run
    as high plank until A5, and the fight and boss results moved onto A4's `ArcadeResultFrame` (the interim frame
    deleted). `8b975cf`: the boss intro and break scroll on short phones. `6074bf4` merges A4's four follow-up
    commits.
  - After A5 (`codex/iter5-hold-chair`, PR #92) was merged in (`0deb979`): `ca88a59` removes the high-plank stand-in,
    so the chair stages are judged by A5's chair pose; `b03ca98` tests the five results on a 320-wide phone and with
    1.3x text.
  - After the user's phone check on `9b59537`: `fcacca1` makes the break's 자세 잡기 span the content as in the design
    (`lib/screens/arcade_boss_screen.dart`, `_Break`) and lets the ink button's words shrink to fit
    (`lib/widgets/arcade_parts.dart`, `ArcadeDarkButton`).
  - After the A5 session's hold effects: `2ab24c3` merges `codex/iter5-hold-chair`, and Claude Code traced the music
    of a hold stage from the arcade against a fight stage's in the code (`hold_stage_screen.dart`,
    `sound_battle.dart`, `background_music.dart`, `arcade_flow.dart`). One difference (a hold closed on its
    briefing after a jingle brought the menu track back) is fixed in `359ea18`: `ArcadeHoldMusic`
    (`lib/widgets/arcade_hold_music.dart`), given to A4's screen by `ArcadeFlow.holdScreen`.
  - After `main`'s #86, #93 (Google sign-in) and #94 came up the stack: `c92006c` merges `origin/main` first (the
    `main.dart` conflict resolved by keeping #93's Google sign-in lines and P16's arcade lines), then `670aecf`
    merges `codex/iter5-hold-chair` with A4's leave dialog fix (`94f6416`); Claude Code resolved both, checked
    each side's lines and the fix against `ArcadeHoldMusic`. No P16 code changed.
  - After `main`'s #95 (friend battles) and A4's hidden leave button (`d56e1f5`): `18ea16c` merges `origin/main`
    (five conflicts: `main.dart`, `play_screen.dart` and three of their tests; P16's two cards kept, with #95's
    친구와의 대전 row under them), then `03cac86` merges `codex/iter5-hold-chair`. Claude Code resolved both and
    wrote `test/screens/arcade_hold_stage_test.dart` (`7362fb4`), which runs A4's screen with the arcade's
    `ArcadeHoldMusic`.
  - The invite alert fix (`c02a9ff`, the user's decision): Claude Code named the arcade's stage routes in
    `main.dart` (`arcadeSheetRoute`, `arcadeHoldRoute`, `arcadeBossRoute`, `arcadeBreakRoute`,
    `arcadeResultRoute`), set them where `ArcadeFlow`, `ArcadeBossScreen` and the stage sheet open the routes,
    added them to #95's `busyRoutes` (P9's file, act first and report after), and wrote 7 tests in
    `arcade_flow_test.dart` and `main_test.dart`.
  - The next-stage fix (`fbfef4c`, PR #91's Codex review, the user's steps): Claude Code checked the finding in the
    code, wrote the failing tests first, then changed `ArcadeViewModel` (`saving`, `takeOpenRequest`, a read begun
    during a save dropped) and `ArcadeScreen` (the map waits for the read, looks again while a save goes on, and
    drops a waiting request when covered or left), with 13 tests.
  - The hold stage's 다음 스테이지 (`5b09d87`, the user's decision to fix it in P16 with A4's files read only):
    `ArcadeViewModel.holdStore`, a wrapper of the arcade's store handed to A4's screen by `ArcadeFlow.openHold`, and
    `_playHold` on a fight's path, with 10 tests.
- **Design values:** every size, color and position came from the `.dc.html` sources in
  `.claude/design/arcade/p16/design/` (read by Claude Code, not estimated from the shots), e.g. the map's `FH`,
  `BAND`, `WIP`, `P` and `me` values and the `ArcResult` frame.
- **Review:** the `reviewer` subagent ran sixteen times (item d): CHANGES_REQUESTED, APPROVE, then after section 8
  CHANGES_REQUESTED and APPROVE, APPROVE after the A5 merge, APPROVE after the phone check's fix, after the merge
  of the hold effects CHANGES_REQUESTED, then APPROVE on the music fix, APPROVE (4 Minors, fixed) on the `main` merge, and CHANGES_REQUESTED, then
  APPROVE, on the #95 merge, APPROVE (5 Minors, fixed) on the invite alert fix, APPROVE (5 Minors, fixed) on
  the last phone check's notes, CHANGES_REQUESTED, then APPROVE (3 Minors: two fixed, one for the user), on the
  next-stage fix, and APPROVE (4 Minors, fixed) on the hold stage's fix.
- **The hand-off:** the arcade screens' spec (SPEC v1–v2) was written by Claude on claude.ai, and the mockups
  (PlayX, ArcMap, ArcMenuAll, P16Found, ArcPlay, P16Scene, P16Arc, ArcResult, P16Boss) were drawn by Claude on the
  Claude Design canvas. Woohyun Song chose the layout of 게임 시작, the map and the boss match, and answered the
  questions of section 13.
- **Not done by AI:** the four open questions of spec 13 were answered by the user (remove 이어하기 now, 5F from the
  start, "STAGE 8 · 물렁범" as the record name, the report's exits inside the arcade). The user also set the branch
  plan, the PR rules (draft, merge order #8.5) and the rule that earlier steps' files are not edited. After the first
  push the user decided to merge A4 instead of waiting for A5, to use A4's result frame for the fights and the boss
  match, to open the chair stages as high plank until A5, and to base the PR on `codex/iter5-hold-plank`. When A5
  came up the user decided to merge it, remove the stand-in and move the PR's base to `codex/iter5-hold-chair`.
- **The phone check:** done by Woohyun Song on the Galaxy S26+ (`9b59537`, 2026-11-24); the user asked for the fix's
  rule (the design's shape kept, shrinking only on a narrow screen or with large text) and the sizes to test. The
  last phone check (2026-11-24 22:21–22:25, the build of `21fc291`) was also the user's, and its results, with the
  app's sounds in the screen recording, came from the user; Claude Code wrote them into the TODO spots of P16's,
  A4's and A5's testing entries, copied #88's and #89's CI coverage numbers into A3's and A2's entries, and listed
  the follow-ups.

### b. Prompt history (representative; the input prompts are in the Prompt Log)
- [Woohyun Song, 11-23] (the step's start, pasted; excerpt) "앞 단계(A2~A5)의 파일은 상속만 하고 고치지 않는다. 고칠 것이 보이면 멈추고 알려 줘. … 판정, 점수, 봇의 rep 계산은 건드리지 않는다. 온라인 대결은 하나도 바뀌면 안 된다."
- [Woohyun Song, 11-23] (mid-task) "프롬프트 기록을 뽑을 때는 이 세션의 프롬프트만 P16 제목 아래 넣고, 같은 폴더에서 돌던 A2 세션의 프롬프트는 넣지 마."
- [Woohyun Song, 11-23] (after the first push, pasted; excerpt) "hold-chair를 기다리지 말고, 지금 codex/iter5-hold-plank(A4, PR #90)를 그냥 git merge로 받아 와서 8절을 진행한다."
- [Woohyun Song, 11-24] (when A5 came up, pasted; excerpt) "의자 자세 판(5, 11, 17, 23)을 하이 플랭크로 열던 대체를 지우고 의자 자세로 연다. 대체를 확인하던 테스트도 맞게 고친다."
- [Woohyun Song, 11-24] (after the phone check, pasted; excerpt) "고칠 것: 보스 매치 라운드 사이 화면의 "자세 잡기" 버튼 글자가 버튼 밖으로 거의 삐져나온다."
- [Woohyun Song, 11-24] (after the hold effects, pasted; excerpt) "아케이드에서 버티기 판에 들어가 결과 화면을 거쳐 아케이드 홈으로 돌아오는 길이 아케이드 대결 판과 같은 순서로 곡이 바뀌는지 코드로 확인한다. 특히 jingle이 두 번 나거나 곡이 겹치지 않는지 본다."
- [Woohyun Song, 11-24] (the last phone check's results, pasted; excerpt) "A2~A5 PR은 지금 HEAD에서 Codex 리뷰가 끝나 더 커밋하지 않기로 했다. 그래서 A4·A5 몫의 폰 확인 결과도 이 브랜치의 테스트 기록에 함께 적는다."
- [Woohyun Song, 11-23] (after the laptop lost power, pasted; excerpt) "이어서 하기 전에 먼저 상태를 확인해 줘. 1. 지금 브랜치가 codex/iter5-ai-opponents인지, git status, 남아 있는 .git/index.lock이 있는지 본다."

### c. What AI did well
- **Porting the map from its script:** the map's layout is the design's own arithmetic (`top(f)`, the six places,
  cell sizes, the `me` offsets) in `ArcadeMapLayout`, pinned by `test/widgets/arcade_map_test.dart` ('5F 공사중 on top,
  250 high; each floor 390 with a 46 band').
- **Keeping the shared files small:** the online battle is untouched. Every value added to shared widgets is optional,
  and the report's `PopScope` was moved into a Stack child, so `result_screen.dart` changes only the needed lines
  (35 added, 3 removed; with a wrapper it was 122 changed lines).
- **Tests that found real bugs before the phone:** a sheet whose `scopesRoute` semantics asserted, a band row and a star
  row that overflowed (three 16-point stars with a gap after each are 51 > 50; the design's `gap` is only between
  them), and floor tags that never showed until the first scroll. Each was fixed with a test that failed first.
- **Checking the record against the code:** the phone check's "2F 열림" did not fit A2's rule (stage 7 opens only
  after the boss's star, and the boss match was not won). Flagged in the report; the user said it was the 2F floor
  shown on the map with its first stage locked, and the record was corrected.
- **Checking the stack before merging:** the user's message said A2–A5 had taken `main`; a fetch showed none of the
  four had it yet and A5 had no dialog fix (the A5 session was still merging), so nothing was merged on the old
  branches, and the merge waited for A5's push (`b6e90d7`).
- **A gap between two merged features, found while merging:** #95's invite alert hides only on named routes
  (`FriendInviteRouteWatch.busyRoutes`), and the arcade opens its hold stages, boss intro and break as unnamed
  routes, so a friend's invite can show over them. Claude Code saw it while resolving `main.dart`, checked it
  with a throwaway test (not committed), and reported it instead of changing #95's file. The user called it a real
  bug and set the fix (`c02a9ff`): with the five names taken out again, the 7 new tests fail.
- **Checking a review finding before fixing it:** for PR #91's Codex P2, the two new flow tests were run on the old
  screen first and failed (no sheet after a late save), so the finding was real; reading A2's store for the order
  of `recordStage` and `read` then showed a second case (a read during the save could put the older progress back),
  fixed in the same commit with its own test.
- **Recovery after the power loss:** the state check (branch, `index.lock`, diffs, line endings, ownership, analyze)
  took a few minutes and found nothing half-written.

### d. Hallucinations / errors
- **Tokens in the wrong class:** the first edit put the arcade colors after `RepBotColors.shadow`, not in `AppColors`
  (`warning` undefined). Caught by the analyzer at once; moved.
- **Test edits by script:** two scripts appended a test group after the last `}` of the file, which was a helper after
  `main()`; one dropped `_rounded` from `versus_screen_test.dart`. A Python escape turned `\'` into `'` in three test
  names. All caught by `flutter analyze` before any run; fixed by inserting before `main()`'s closing brace.
- **A shell command that hung:** a stray `cat > "$TMP/x"` waited on input for two minutes before it was stopped.
- **Reviewer run 1 (CHANGES_REQUESTED):** the battle-end logic sat in a screens file (`ArcadeFlow`), so it was held to
  the View target and only widget-tested; no test checked the AI level and floor rules handed to the battle; bare
  design numbers in named arguments; no Design doc changes in progress.md; the interim result frame used the same
  class names as A4's uncommitted frame; the map computed locks itself instead of A2's `isOpen`. All fixed:
  `ArcadeViewModel.finishBattle` with a sealed outcome and unit tests, `ArcadeMatchups.rulesOf`/`botOf`/`battleOf`
  with tests, named constants, the `ArcadeBattle*` names. Run 2 approved with one Minor, also fixed.
- **Reviewer run 3 (CHANGES_REQUESTED), missed in runs 1 and 2:** the boss intro and the break did not scroll, so on
  a 360 x 640 phone or with 1.3x text their buttons were cut off (by up to 40 points). Caught by the reviewer's own
  layout check; fixed with a fill-then-scroll wrapper and tests at both sizes, which also showed the break's score line
  overflowing at 1.3x text. The reviewer also found that A4's dark button overflows with "R1부터 다시" at 1.3x text;
  A4's file is not edited here, so it was reported to the user for A4's branch.
- **Reviewer run 4 (APPROVE, 3 Minor):** a test named for "the user's character" gave no character view model, so
  it only checked the default; it now picks another character and checks that one reaches A4's screen. A4's branch had
  four new commits since `f9d1eba`; merged in `6074bf4`. A4's result frame also overflows on a 320-wide phone (its
  three 92-wide star columns); reported with the button for A4's branch.
- **Reviewer run 5 (APPROVE, 1 Minor):** the local progress file still described the stand-in as current; updated.
  Before the run, the new result test was also run once against A4's result files from before its fix,
  and 7 of its 10 tests failed with the overflows the reviewer had found, so the test guards them.
- **The break's button, missed by the tests and the reviewer:** the design's break puts 자세 잡기 in a full-width
  column (`width: 100%`); the port left it in a centred column, so the button was only as wide as its words and the
  slanted words' corners reached 2.4 px past its edge. The layout tests checked overflow and reachability, not the
  painted words, so they passed. Caught by the user on the phone (`9b59537`); fixed in `fcacca1` with a test that
  checks the slanted words' corners against each button's rounded shape on the boss screens, and fails on the old
  code. Cost: one fix commit and its tests.
- **Reviewer run 6 (APPROVE, 1 Minor):** the narrow-button test checked only the words' top corners, not the bottom
  left one that the slant leans out; it now checks all four against the button's round shape, and fails when the
  room for the slant is taken out.
- **The music check written too kindly (reviewer run 7, CHANGES_REQUESTED):** my first trace of the hold stages' music
  found that a hold closed on its briefing after a jingle brings the menu track back, where a fight keeps the
  silence, but left it as harmless, and my notes then said the order "matched", that two tracks "never go on
  together" (the music service cross-fades for 0.6 s at every change) and that the map "stays silent after any
  result". The reviewer read the code on its own and also found that A4's leave dialog still opens in a second
  warning's 1.5 s moment. The user's rule was to fix a difference on the P16 side, so `359ea18` adds `ArcadeHoldMusic`
  with tests that fail without it, the notes were rewritten, and the dialog was reported for A4's branch. Cost: one
  code commit, its tests and the notes again. Run 8 approved the fix, with three Minors: wording in the local progress
  file, the new file missing from `design_tokens_test.dart`'s list (added in `5553521`), and origin/main's #93 not
  yet in the A2–P16 stack (left to the user).
- **Reviewer run 9 (APPROVE, 4 Minors), on the `main` merge:** my new testing entry put #93's tests in
  `main_test.dart` (they are in `test/auth_flow_test.dart`) and said that if the app was closed in a second warning's
  moment `ArcadeHoldMusic` would keep the jingle, though a closed app need not dispose its screens and its sound ends
  with it. Both were rewritten before the commit; the other two Minors were PR #91's stale body and this file's
  missing P16 evidence.
- **Reviewer run 10 (CHANGES_REQUESTED), on the #95 merge:** my testing entry for this round had no test-case table
  and no acceptance criteria → tests, though the round added a test file and the merge changed two; it also called
  A5's `chair_hold_stage_test.dart` one of A4's files. The code and both merges passed its checks. Both fixed before
  the commit; run 11 approved, with two wording Minors, also fixed.
- **A path in my notes:** the post-push check matched `.claude/...` in the spec's path in my testing notes; fixed in a
  new commit (`7a1d46c`).
- **A race the tests and twelve reviewer runs missed (Codex, PR #91 on `f27a7e8`):** the map took the stage asked
  for one frame after coming back, while the stars could still be saving, so a slow save lost it. Every test used
  a store that answers at once. Fixed in `fbfef4c` with a store whose saves end late.
- **My first fix for it (reviewer run 14, CHANGES_REQUESTED):** a request still waiting when the map was left
  stayed asked for, and a later visit opened that stage's sheet by itself; my tests had pinned the two drops only
  together. Fixed before the commit (dropped when the map goes; each drop with its own test, each checked by taking
  it out alone). Run 15 approved, and its Minor about a page opened during the read was fixed too.
- **The hold stage's fix:** my `dart format lib …` reformatted two files of other steps (`character_motion.dart`,
  `player_avatar.dart`); seen in `git status` at once and restored before anything else. Reviewer run 16 approved
  and found that no test left the hold from a page of its own, so the map's two runs back were not exercised (test
  added, failing on the old `_playHold`), and that another account's save counted as this account's (guarded).
- **A placeholder body on PR #91 (2026-11-24):** my patch to the script that writes PR #91's body, sent through a
  shell heredoc, put real line breaks into a Python string and broke it (`SyntaxError`). The `gh pr edit` chained
  after it still ran and uploaded the older dry-run body, with the placeholders `TEST` and `@N@`, to PR #91. Caught
  by reading the live body back; the script was fixed in the editor, the body made again, uploaded, and read back
  with no placeholder left. Cost: a few minutes, and a wrong body public for under a minute (38 s in the PR's edit
  history, 13:37:15Z to 13:37:53Z). Since then the body is made and checked first and uploaded in a separate step.

### e. Prompt revisions
- Before (2026-11-24, pasted): "1. fetch 뒤 codex/iter5-hold-chair를 P16 브랜치에 merge한다. main.dart와
  online_lobby_screen_test.dart 충돌은 main의 구글 로그인과 P16 변경을 모두 살려 푼다."
- After (the same day, pasted; excerpt): "하네스는 두 번째 부모가 origin/main인 merge만 main 파일을 빼고 본다. …
  1. hold-chair에 main과 나가기 창 수정이 들어왔는지 확인한 뒤, P16 브랜치에 origin/main을 먼저 merge한다. … 2. 그다음
  codex/iter5-hold-chair를 merge한다."
- Why it worked: on A4 the user had seen the pre-commit guard block a merge commit made by hand that carried
  `main`'s files. With `main` first, `c92006c`'s check compared the index with `origin/main` (111 paths, all P16's
  own or inherited) and `670aecf`'s held only 5 paths, so both passed without any bypass.
- Before (2026-11-24, pasted): "P16 브랜치에 origin/main을 먼저 merge한다."
- After (the same day, pasted): "origin/main이 69b0520보다 앞서 있으면 origin/main을 먼저 merge한다."
- Why it worked: the message also said `origin/main` was still `69b0520`, but #95 had been merged to `main` by
  then (`18b9259`). The condition covered that case, so the merge order needed no question.
- None for the code in this step. The user added one rule mid-task (only this session's prompts under the P16 heading)
  and, after the power loss, gave the state check as a numbered list, which made the recovery a checklist.

### f. Manual fixes and why
- None: no code was edited by hand in this step, nor after the phone check (the user, 2026-12-03).

## P8 `codex/iter5-auth-screens` – Redesign the sign-in and sign-up screens (team order #5), 2026-11-25

### a. Where AI was used
- **The hand-off** (Woohyun Song's account, 2026-11-25):
  - The menu mockups `LoginFinal.dc.html`, `LoginB.dc.html`, `ChL.dc.html` (the group photo's poses and motion)
    and `LoginCSheet.dc.html` were made earlier by Woohyun Song with Claude in Claude Design, on the canvas
    "GymRats 메인 메뉴 시안".
  - `SPEC.md` v1, `LoginS.dc.html` and `LoginStateBoard.dc.html` were made by Claude (claude.ai chat, Claude Opus 5.5).
    Woohyun Song chose among the mockups on the canvas: the C1-A first screen, the id login as a bottom sheet, the
    id sign-up screen kept as it is, and the L1, C2 and F1 states.
  - The screen values come from these `.dc.html` sources as they are; this session (Claude Code) moved them to
    Flutter.
- **Planning:** before any code, Claude Code read the spec, the mockups and the character engine. It compared ChL's
  drawing with the app's W3 + W4 + W5 drawing lists shape by shape, using a throwaway Python script. The result: the
  six bodies are identical, and only the faces, the thumb and RepBot's back glove are new. It then reported the plan
  of spec section 11 and waited. The user approved it with three decisions and five additions (Prompt Log, 11-25 02:40).
- **Local harness (not committed):**
  - P7's and P9's branches in `ownership.json` were changed to the branches that really merged (#93, #95). The guard
    had reported "P7 미머지" and blocked every P8 edit.
  - The ownership exceptions file got 15 P8 lines.
- **Generated, then checked:**
  - `lib/widgets/auth_cast_data.dart` (142 lines) was written by a throwaway converter from `ChL.dc.html`
    `motions.d1` and `LoginB.dc.html`. It asserts each LoginB value it copies against the file.
  - `test/widgets/auth_cast_golden.json` was written by running ChL's own JavaScript (`RIGX.vals`) in node.
  - Neither script is committed (the user's decision).
- **The code and tests:** Claude Code wrote all of it, in four commits (`68597e4`, `5e5c8aa`, `e1b88b1`, `c91a8f3`)
  after the code reviews passed, then merged `origin/main` (`def1c5e`).
  - **The group photo:** `lib/widgets/auth_cast.dart` (L1–892). The model is `AuthCast` (L24); the clock is
    `AuthCastStageState` (L652); the painter is `AuthCastPainter` (L745).
  - **The screens:** `lib/screens/login_screen.dart` has the first-screen layout (L189), the id sheet (L324) and the
    sheet's edge (L480). `lib/screens/social_signup_screen.dart` is the nickname step.
  - **The parts:** `lib/widgets/auth_form.dart` gets the new parts (L185–941), including the line-break helpers
    `keepWordsWhole` (L845), `authLines` (L863) and `AuthWords` (L902).
  - **The tokens:** `lib/theme/app_theme.dart` gets `AuthColors`, `AuthLayout` and `AuthText` (L1267–end).
  - **The view model:** `lib/viewmodels/login_viewmodel.dart` gets `cancelledWith` and `failedWith` (L16–40, L130–148).
  - **The color reader:** `lib/models/character_rig.dart` `_color` (L529) also reads `#RRGGBBAA`.
  - **Tests:** 3 new test files and 8 changed ones (the testing notes' table).
- **Review:** the `reviewer` subagent ran four times: 1 and 3 CHANGES_REQUESTED, 2 and 4 APPROVE (item d).
- **Not done by AI:**
  - The user checked the 27 comparison images against the mockups and found the line-break problem (item d).
  - The user decided the three open design points, the F1 box covering the characters at the smallest size, and
    the commit and phone-check order.

### b. Prompt history (representative; the input prompts are in the Prompt Log)
- [Woohyun Song, 11-25] "3. 코드를 쓰기 전에 SPEC.md 11절의 계획(단체 사진을 그리는 방법, 새 파일과 범위 밖 파일, 취소 신호, 테스트 목록과 순서)을 보고하고 기다린다."
- [Woohyun Song, 11-25] "4. golden 시각: 키 포즈 시각만이 아니라 다음 시각도 넣는다. 그래야 보간과 이징이 틀린 것이 잡힌다."
- [Woohyun Song, 11-25] "1. 한글 줄바꿈: 320×640, 글자 1.3배에서 단어 중간이 잘린다. … 인증 화면의 한글(버튼, F1 칸, 취소 줄, 시트, 닉네임 화면)은 띄어쓰기 자리에서만 줄이 바뀌게 한다."

### c. What AI did well
- **Using the engine instead of copying ChL:**
  - The shape-by-shape comparison showed that ChL's pose arrays map one to one onto the home rig's key poses.
  - So the photo runs on the app's own engine. No existing character file changed except one additive color rule.
  - The golden test checks 645 sampled frames against the design's own code with no difference. The times include
    eased mid-segments and ±1 ms around every hop, rock, flag and face change, and the 18 s wrap.
- **The reviewer's data check:** in run 1 the reviewer compared every number of `auth_cast_data.dart` with
  ChL line 738 and LoginB by script, with 0 differences.
- **Render comparisons:** throwaway widget tests drew every state with the app's fonts into PNGs, kept in the
  scratchpad. They caught three layout bugs before any widget test was written (item d).
- **Finding the minimal signal:** `LoginViewModel` needed two defaulted fields. With them the screen can tell a cancel
  (C2), a Google failure (F1) and the expired session apart without changing any message.

### d. Hallucinations / errors
- **Logo slant:** Claude Code first slanted the lime bar and GYMMOUSE the wrong way. It took CSS `skewX(-14deg)` as
  leaning left, then passed a tangent where `Matrix4.skewX` takes an angle. Caught by comparing the render with
  `state_base.png`; fixed before any commit. Cost: one re-render.
- **Podium outline:** it assumed SVG strokes are drawn inside a shape's edge and deflated the podium's outline. SVG
  centres them. Caught on re-reading its own code before the first render.
- **Sheet border:** a rounded `Border` with no bottom side throws in Flutter. The first render test failed on it, so
  it was replaced by a small edge painter (`login_screen.dart` L480).
- **Field text offset:** the theme's input padding leaked into the sheet's fields. Caught by the render.
- **Reviewer run 1:**
  - Major: two public enums were missing from the Design doc changes.
  - Minor: closing the sheet during a login let a wrong-password result show as an F1 box on the first screen. This
    broke the user's rule (b). The fix got a test that fails on the old code.
- **Korean line breaks:** at 320 × 640 with text 1.3, Korean broke inside a word ("Google 로그인에 실패했어 / 요."). It
  was not seen by Claude Code, whose overflow tests only check that nothing spills out. The user found it in the
  images. The fix keeps words whole and balances two lines.
- **Smaller slips:**
  - `pumpAndSettle` never settles while the photo's ticker runs, so the first clock tests timed out.
  - The new `AuthText` widget's name clashed with a theme extension; it was renamed to `AuthWords`.
  - A unit test expected a split that was a tie.
  - The first prompt-log entry included the harness-injected `<browser_instruction>` block. It was removed, since
    only the user's words belong there.
- **Reviewer run 3:**
  - Major: the notes were written as new files, but `origin/main` already had them with A2's entries (#89 merged
    meanwhile). Committing them as they were would have dropped A2's evidence. They were merged into main's files
    after merging `origin/main` (`def1c5e`).
  - Minor: the balanced line break measured lines without the device's bold text. Fixed in `c91a8f3`.
- **Found on the phone:** after a wrong password, closing the sheet made Samsung Pass offer to save the login. The
  sheet's `AutofillGroup` committed on dispose (Flutter's default), which no widget test had looked at. The user found
  it in the phone check and named the fix: cancel on close, save only after a login that worked (`dd08911`, with a
  test that fails without it).
- **A risk the user caught in review:** the `#RRGGBBAA` reader puts the alpha last, while a Flutter color keeps it
  first. A swapped order would not change any pose or face, so the golden test could not catch it. The user asked
  for a unit test that pins the order (`'#FF000080'` is half red).

### e. Prompt revisions
- **The golden times:**
  - Before (the approved plan): golden values at the key-pose times.
  - After (11-25 02:40): also mid-segment eased points, both sides of every hop/rock range and flag change, and the
    18 s wrap.
  - Why it worked: the key-pose times alone would pass with a wrong easing or an off-by-one range.
- **Line breaks:**
  - Before: "넘치지 않기" (spec section 8), checked only as "no overflow".
  - After: "띄어쓰기 자리에서만 줄이 바뀌게 한다", with a suggested method (U+2060 in the drawn text only, screen readers
    and finders untouched) and the expected splits.
  - Why it worked: the expected splits showed the greedy wrap's "Google로 로그인하는 / 중…" was still wrong, which led
    to the balanced two-line break.

### f. Manual fixes and why
- None: no code was edited by hand in this step, so there are no manual-fix markers.

### Takeaway
- Render comparisons at the smallest size with large text catch what overflow tests do not. Look at the pictures
  before calling a screen done.

## A7 `feat/iter5-defeat-pose` – PvP 패배 포즈 추가 및 무승부 표시 수정 (a separate task in the PM's merge plan), 2026-11-26

### a. Where AI was used
- **The hand-off:** `ldfx/SPEC.md` v2 and the mockups `LdA.dc.html` (lose and draw), `LdAFrames`, `LdALose`,
  `LdADraw`, with `ChB`, `ChX` and `W5Report` (not committed). The screen values come from `LdA.dc.html` as they are;
  this session (Claude Code, Claude Opus 5.5) moved them to Flutter. Who made them (Woohyun Song, 2026-11-26):
  - **The mockups (LdA):** Claude made three directions, A, B and C, in Claude Design on claude.ai (the canvas
    "GymRats 메인 메뉴 시안", page "패배·무승부 연출 시안"). Woohyun Song chose A ("거울 컷인"), the loss panel's
    #FF3B30, and A as it is for the draw.
  - **SPEC v2:** Claude (Opus 5.5) wrote it in a claude.ai project chat from the mockups, the code and the PM's
    acceptance criteria. Woohyun Song set the mockup's direction and colors and how A7 is run. The PM's approval
    of 11/26 (due 11/28, the two exceptions) went into its v3.
- **Planning:** before any code, Claude Code read the spec, the mockups and the victory, result and character code.
  It found that the mockup's two characters are the app's own drawings: `ChB` (guard and fist) is the battle stage's
  `CharacterFigurePainter` with the stage's draw patch, and `ChX` `frus` is the W5 rig's `frustrate` motion. So no
  character file had to change. It reported the plan of spec section 9 with three open points (where the values
  live, a new file or not, the overlay's argument) and waited. The user and the PM approved it with decisions A, B
  and C and the due date (Prompt Log, 11-26 11:49).
- **Local harness (not committed):**
  - The A7 step and five exception lines.
  - The v3 reinstall had put back `resolve()` in `.claude/hooks/ownership_guard.py`. Through the `.claude` junction
    the hook then read the main folder's branch, and the edit check let every file of this worktree through. Claude
    Code found it when `--status` showed the wrong branch and restored the one line from the backup.
- **Generated, then checked:** `test/widgets/victory_defeat_golden.json` was written by running `LdA.dc.html`'s own
  `renderVals()` in node, with `toFixed` made exact. The script is not committed (the user's decision).
- **The code and tests:** Claude Code wrote all of it, in four commits after the code reviews passed:
  - `4a1266d` the scenes:
    - `lib/widgets/victory_defeat.dart` (new, L1–675): the values `VictoryDefeat` (L36), the frames
      `VictoryDefeatScene` (L228; loss L383, fighters L463).
    - `lib/widgets/victory_scene.dart`: the new frame types (L619–845).
    - `lib/widgets/victory_overlay.dart`: the painter's new layers (L327–620), `opponent` (L52, L57).
  - `c146864`: `lib/services/game/online_battle_result.dart` L50.
  - `d6c917e`: `lib/screens/result_screen.dart` L513, and the PM acceptance test.
  - `cd7677e`: `lib/demo/result_scene_demo.dart`.
  - Tests: 4 new files and 6 changed ones (the testing notes' table).
- **Review:** the `reviewer` subagent ran three times: run 1 CHANGES_REQUESTED, run 2 APPROVE on the code, run 3
  APPROVE on the commits and these notes, with two Minor points fixed before the push (item d).
- **Not done by AI:**
  - The user and the PM decided the open points and the PR's shape: decisions A, B and C, the order before P15, and
    the Win/Loss/Draw checklist.
  - The phone check was the user's (2026-11-26, SM S947N, a release build of the demo): all four cases as
    expected; the four recordings are in PR #101's comment, posted by the user.

### b. Prompt history (representative; the input prompts are in the Prompt Log)
- [Woohyun Song, 11-26] "4. 코드를 쓰기 전에 SPEC.md 9절의 계획을 보고하고 기다린다."
- [Woohyun Song, 11-26] "2. progress.md를 쓸 때 SyntaxWarning(invalid escape sequence)이 났다. progress.md와 ownership 파일을 다시 열어, Windows 경로의 역슬래시가 깨진 곳(특히 \t, \n이 탭이나 줄바꿈으로 바뀐 곳)이 없는지 확인하고 고친다."
- [Woohyun Song, 11-26] "8. … Draw: LOSE나 '패배' 대신 '무승부' 문구가 나오고, 장면에 내 캐릭터와 상대 캐릭터가 함께 나온다(주먹을 맞부딪치는 순간)."

### c. What AI did well
- **Reusing the drawings:** by reading `ChB.dc.html` and `ChX.dc.html` against the app, Claude Code showed that the
  draw's fighters and the loss's frustration already exist in the app. No `character_*` file or asset changed, and the
  W5 rig file stayed the bundle's.
- **A golden that matches the formulas:** the mockup rounds positions to 0.1 px for its CSS, which is coarser than
  the 0.01 tolerance. Making `toFixed` exact in the node run kept the formulas' own values. The reviewer re-ran the
  extraction and got byte-identical output. Three deliberate mistakes (an ease, a 1 ms shift, a rate) each made the
  test fail.
- **The PM's criteria through every screen:** one test file follows a server-ended draw, win and loss through the
  stage's verdict and poses, the report's scene and title, the 기록보관소 row and the report opened from it.
- **Render comparison:** a throwaway test drew the twelve LdAFrames moments with the app's fonts into one sheet,
  compared by eye with `shots/LdAFrames.png` before the review.

### d. Hallucinations / errors
- **Reviewer run 1:**
  - Major: no test tapped through a draw (SPEC 7.5). Added for a loss and a draw; it fails when the draw's skip
    button is hidden.
  - Minor: two doc comments in `victory_scene.dart` still described W5's loss.
- **Reviewer run 3 (notes):** the notes said the reviewer ran twice, and the testing notes did not say that a
  non-arcade AI 1v1 report plays the same scenes (the result screen turns the scene off only for past and arcade
  reports). Both added before the push.
- **The progress.md write:** the first Python heredoc held Windows paths in normal strings and raised a
  SyntaxWarning for `\d`. The user asked for a check. The three harness files were re-read: no tab, newline or
  control character had replaced a backslash. Later scripts use forward slashes.
- **Smaller slips, each caught by a failing run:**
  - `[700.0, 1000, 1400]` inferred `List<num>` (analyze).
  - The demo test tapped the opponent row's 곰탱이 instead of mine (the name is in both rows).
  - The demo test used `pageBack` on a screen with no back button; it now uses system back.
  - An unquoted heredoc mangled a path in the export step.
- **Timing tests:** three unrelated timing tests failed once each in full runs and passed alone (testing notes). They
  were not changed.

### e. Prompt revisions
- **The exceptions' wording:**
  - Before (first message): the two exceptions are "선조치 후보고".
  - After (11-26 11:49): "PM approved 2026-11-26", due 11/28, and the `result_screen_test.dart` line widened to the
    one old-scene test.
  - Why it worked: the PM's approval came between the plan and the code, so the harness and the PR could say so.
- **The PR's shape:**
  - Before: the spec asked only for a phone check proposal.
  - After: a checklist of the PM's three cases with the test names and a place for the user's screenshots.
  - Why it worked: each PM case maps to named tests and to one picture.

### f. Manual fixes and why
- None: no code was edited by hand in this step, so there are no manual-fix markers.

### Takeaway
- Read the mockup's helper components against the app's code before planning: here they showed that nothing in the
  character engine had to change.

## A8 `feat/iter5-hold-character` – Hold stage: my character holds along (local step, PM approved 2026-11-27), 2026-11-26

### a. Where AI was used
- **The hand-off** (Woohyun Song's account, 2026-11-27):
  - **The mockups:** `HoldMe.dc.html` (with `HoldMeLiveA`, `HoldMeAAll`, `HoldMeLieA`, the data and the shots) were
    made by Claude in the Claude Design canvas on claude.ai (canvas "GymRats 메인 메뉴 시안", page "버티기 · 내 캐릭터
    연출 시안"). Claude made three directions (`dir` a, b, c), two star actions and three lying candidates.
  - **The choices:** Woohyun Song chose direction A1 (hold together, a pop at each star in place), the lying pose
    A, and the bubbles' current place (2026-11-26).
  - **The spec:** `SPEC.md` v1 was written by Claude in a claude.ai project chat, from the mockups and the code.
  - **In planning:** Woohyun Song decided that with reduced motion the chair pose's star moment shows the arms-up
    pose.
- **Planning:** before any code, Claude Code read the spec, the mockup's `calc()` and markup, the rig data, and the
  hold stage, character and victory code. It reported the plan of spec section 10 and waited. The user approved it
  with three scope additions and one change: reduced motion's chair star (Prompt Log, 11-26 22:38).
- **Local harness (not committed):** step A8 in `ownership.json` (ID, branch and due 11/29 as the PM approved them on 2026-11-27), and its
  allow list from spec section 0 plus two approved paths. Two exception lines: `design_tokens_test.dart` and, after
  the full run, `chair_hold_stage_test.dart` (item d).
- **Generated, then checked (scripts not committed, as the spec says):**
  - `lib/widgets/hold_me_rig_data.dart`: the bundle's `hold_me_rig.json` with each list on one line. The script
    asserts it is JSON-equal to the bundle file.
  - `lib/widgets/hold_me_drawing_data.dart`: the three drawings and the effect art, converted from the `.svg.txt`
    copies. The script checks each copy is the same text as its group in `HoldMe.dc.html`.
  - `test/widgets/hold_me_golden.json`: picked from the bundle's golden. Extra mid-curve moments came from the
    mockup's own `renderVals()` run in node, after the run reproduced five bundle moments exactly.
- **The code and tests:** Claude Code wrote all of it, in eleven commits (`189144c` to `eb91408`, as rebased on
  `main` `38726e8` with A7 and P14; `a27b5ac` and `f9c3dae` fix reviewer run 1's findings, `0403faa` run 2's,
  `eb91408` run 3's).
  - **Parser:** `lib/widgets/hold_me_rig.dart` (`HoldMeRig` L17, `HoldMePlace` L107, `HoldMeShape` L251).
  - **Pure scene:** `lib/widgets/hold_me_scene.dart` (`HoldMeTimeline` L122, `HoldMeCheer` L319,
    `HoldMeScene.frameAt` L388, `flightAt` L538).
  - **Painters:** `lib/widgets/hold_me_figure.dart` (`HoldMePainter` L39, `HoldMeFlightPainter` L210). The rig is
    drawn by the existing `CharacterFigurePainter` with the home and W5 drawing changes (`_paintRig` L91).
  - **The stage:** `lib/screens/hold_stage_play.dart` `_StageState` (L203–518): the ticker, the timeline, the
    character, the flight, the bar stars and the bubbles, each child keyed (`_build` L299).
  - **Timing values:** `HoldTiming` in `lib/services/pose/hold_judge.dart` (L29–49).
  - **Demo:** a reduced-motion switch in `lib/demo/hold_stage_demo.dart`.
  - **Tests:** four new test files and four changed ones (the testing notes' table).
- **Review:** the `reviewer` subagent ran on the code (run 1 on `f04a85e`: CHANGES_REQUESTED), on the fixes and
  these notes (run 2 on `4a3fea8`: APPROVE with two Minors, fixed in `0403faa` and this line), and on that fix (run 3
  on `8b8f1a8`: APPROVE with three Minors, fixed in `eb91408`, the rebase and the testing notes), and on the rebased
  branch (run 4 on `523ba89`: APPROVE with three wording Minors, fixed in `091ee2c` and these notes); item d.
- **Not done by AI:**
  - The user chose the direction and the place, decided reduced motion's chair star, and approved each scope
    addition.
  - No real-phone check yet: the camera pose setup was not possible, so the user moved it to the app build after
    the merge (2026-11-27).

### b. Prompt history (representative; the input prompts are in the Prompt Log)
- [Woohyun Song, 11-26] "지금은 큰 말풍선, 관장 웃는 얼굴(GymOwnerFace.ok), 막대 별 튀기기(popStar)가 모두 cheer callout 하나에 묶여 HoldTiming.cheer(1초) 동안만 보인다. 이번에는 별을 딴 순간에서 각각 800ms, 700ms, 900ms에 시작하므로 따로 떼어야 한다."
- [Woohyun Song, 11-26] "뷰모델 변경은 되도록 작게, 그 부분들과 떨어진 곳에 둔다. 시간 재기는 가능하면 위젯 쪽에서 한다."
- [Woohyun Song, 11-26] "3. 움직임 줄이기 중 별 순간은 이렇게 바꾼다. 의자 자세는 만세 자세(up)로 바로 바뀌어 win 표정으로 1.6초 보인 뒤 바로 버팀 자세로 돌아온다."

### c. What AI did well
- **No change to the view model's code:** the cheer callout already lived in the view model for `HoldTiming.cheer`.
  Raising that value to 2.4 s and timing the 0.7/0.8/0.9 s parts on the screen kept `hold_stage_viewmodel.dart`,
  `hold_stage_screen.dart` and `hold_stage_result.dart` untouched. Those are the files a teammate's P13 edits.
- **Reusing the engine:** the rig characters use the W5 victory rig's drawing changes and its `grit` (atk + teeth)
  through `CharacterFigurePainter` and `blendPoseTables`. No character, victory or owner file changed, so the spec's
  exception for character files was not needed.
- **The mockup as the test oracle:** running the mockup's own `renderVals()` in node gave rig values at mid-curve
  times the bundle's golden lacked. Nine deliberate mutations, four in the scene and five in the stage, were each
  caught by the tests.
- **A render by eye before wiring:** a throwaway test drew 5 characters × 7 moments per pose. It matched the
  bundle's shots before the stage was touched.

### d. Hallucinations / errors
- **A test missed in the plan:** the plan listed the hold screen and view model tests that pin the 1 s cheer. It
  missed `test/services/pose/chair_hold_stage_test.dart` (A5), which looked for "좋아!" 0.2 s after the star. The
  first full run failed it at three sizes. Claude Code then tried to add an ownership exception line itself; the
  permission check refused it, since no approval existed yet. It asked the user, who approved it (2026-11-27). Cost:
  one more full run.
- **Converter and script slips:**
  - The drawings' converter first rejected the teeth group nested inside the atk group.
  - Its JSON then lacked the closing brace.
  - A scripted edit of the golden extractor left an unescaped quote.
  - All were caught by the scripts' own checks before any file reached the repo.
- **Reviewer run 1 (Major): bubbles popping in twice.** The flying star was an unkeyed child of the stage's
  Stack. When it went at 0.9 s, the cheer's (or a warning whistle's) unkeyed `Positioned` took its element, and the
  bubble's pop-in started over. The same slip replaced the owner's element when the character first showed. Claude
  Code's tests looked for each widget, never at whether it kept its element. The reviewer measured it in a probe
  test (the cheer 121 wide at 901 ms against 243 at rest). Fixed in `a27b5ac` with a key per child. Four new tests
  fail on the old code. Cost: one fix commit and a full run.
- **Reviewer run 1 (Minor):**
  - With reduced motion, the second star's look gave way to the strain at 1.35 s while the cheer still showed, which
    SPEC 7 does not allow. It followed the motion rule. Fixed in `f9c3dae`.
  - The clock rebuilt the whole stage every frame, setup included.
  - The golden's cheer timeline was committed but read by no test.
  - The fit test could not fail for the character.
  - All three were fixed in `a27b5ac`.
- **Reviewer run 2 (Minor):** to stop the clock during the setup, Claude Code set the ticker's `muted` itself on
  every change of the play. That overrode the muting `TickerMode` gives a covered screen, so a covered stage would
  keep ticking. The reviewer showed it in a probe. Now the ticker keeps its time and only leaves the stage unbuilt
  during the setup (`0403faa`). A new test fails on the old code (its first version passed on the old code too,
  since its two 375 ms pumps made a full breathing half-cycle, where the breath is back at 1).
- **Reviewer run 3 (Minor): an age below zero.** That fix recorded times at the clock's latest tick but still drew
  at the last rebuild, which stands still during the setup. A tick in the setup, then a covered screen and a star,
  made the star's age −2 s, and the character was drawn twice as tall for a frame. No route in the app covers the
  stage like that today; the reviewer found it in a probe. The stage now draws at the time it records (`eb91408`),
  with the probe as a regression test.
- **The rebase on A7 (#101):** both A7 and A8 had appended to the three personal notes, so Git split the appends into
  several conflicting hunks around lines the two sections share. Instead of editing the markers, a script rebuilt
  each file as `main`'s file plus exactly what the A8 commit had appended. `git range-diff` showed every code commit
  unchanged.
- **Timeline edge:** a stage first seen while already paused recorded the warning's start at that first look. The
  timeline test 'a stage that starts stopped shows the warning in full' failed, and the look now leaves it unset.
- **Test-side mistakes, caught by their first runs:**
  - An `expect` outside a test.
  - Drawing counts that forgot the strain's sweat and the landing's dust.
  - Comparing `Paint` colors as doubles: Paint keeps 32-bit colors.
  - Recorded canvas calls that keep null optional arguments.
  - A view model test that put the star on the 15000 ms frame, when the time runs from the first frame (15100).
- **The token check's false hit:** `HoldMeColor(0xFF000000 | …)` matched the raw-color rule `Color\(0x`. The value
  is now built first.

### e. Prompt revisions
- **Reduced motion's star:**
  - Before (the plan): the hold pose with `win` for every pose.
  - After (11-26 22:38): the chair pose jumps to its arms-up pose with `win` for 1.6 s, then straight back.
  - Why it worked: it matches spec section 7's "each moment's pose and face" and the warning, which also shows its
    pose at once.

### f. Manual fixes and why
- None: no code was edited by hand in this step, so there are no manual-fix markers.

### Takeaway
- When a shared timing value changes, search every test for it and for the keys it drives (`hold-cheer`,
  `HoldTiming.cheer`, "좋아!") before the plan, not only the step's own files.

## A9 `feat/iter5-coach-voice` – 코치 대화 · 캐릭터 어미 다듬기 (a separate task approved by the PM 2026-11-27), 2026-11-27

### a. Where AI was used
- **The hand-off:** `coach-voice/SPEC.md` v1, then v1.1 (only the exception wording and the PR's shape changed),
  outside the repo and not committed; its dialogue table was used as written. Who made it (Woohyun Song,
  2026-11-27):
  - The problem was found while recording the demo video and shared at the team meeting on 11/25.
  - SPEC v1 and v1.1: Claude (Opus 5.5) wrote them in a claude.ai project chat after reading `coach_script.dart`.
    Claude proposed the rule (the ending only after '-다!') and the nine new lines; Woohyun Song checked them. v1.1
    changed only the PR's shape.
  - Woohyun Song decided to leave the result card's line to P15.
- **Planning:** before any code, Claude Code (Claude Opus 5.5) read the spec, `coach_script.dart`, the coach view
  model, screen and widgets, and their three tests. It reported the plan of spec section 8 and waited (Prompt Log,
  11-27 02:31). It also found a reader of `CoachVoice.ending` that the spec had not listed: the result card's line
  "이번 판 이야기해 줄게{e}!" (`result_screen.dart` L180, `result_cards.dart` L446), which breaks the same rule. Before
  the plan it measured every new line with the app's fonts in a throwaway test (not committed), so the plan could say
  that no sentence needed shortening.
- **Local harness (not committed):** the A9 step, its allow list narrowed to the PM's two files, and one exception
  line for `coach_viewmodel_test.dart`. `.codex-harness` is a junction shared with the A8 session in the main folder,
  so every change added or edited single lines.
- **The code and tests:** Claude Code wrote all of it, in commits `c7157ef` (the code and tests) and `d68cfd9` (the reviewer's two test fixes):
  - `lib/services/feedback/coach_script.dart`: `CoachVoice.exclaim` (L249–255), the doc of `ending` (L245–247), and
    every line of the talk through `exclaim` (L693, L744, L758, L770, L791, L810, L866, L894, L980, L993,
    the question L1049–1059, the answers L1062–1091, the end L1094–1097); the slowed pace (L881) now has none.
  - `test/services/feedback/coach_script_test.dart`: the helpers `_endings`, `_talks`, `_branchMarks`, the new group
    "the ending only after "~다", before "!" (A9 spec 1 and 5)", and the 14 old expectations.
  - `test/viewmodels/coach_viewmodel_test.dart`: 5 lines (the exception).
- **Review:** the `reviewer` subagent: run 1 APPROVE on `c7157ef` with four Minor points, all fixed; run 2
  CHANGES_REQUESTED on `bc36d8c` (two Major and three Minor points in the notes and the PR draft, all fixed; item d).
- **Rebase onto `main` (11-27):** after A8 (#104) merged, the three notes files conflicted. Claude Code rebased the
  branch onto `037b58e`, as the user asked (not a merge). A small script resolved each conflict: A8's section
  first, then A9's. It checked that the A9 code was unchanged and that each file was exactly main's file plus A9's
  lines. The commits are now `07aee1a`, `1434cd2`, `0274949`, `14b5067` and `122f0ad` (they were `c7157ef`,
  `d68cfd9`, `bc36d8c`, `1a707b6` and `5937c1b`). `extract_prompts.py` also offered the automatic summary written
  when this session's context was compacted. That is not an input prompt, so only the user's request went into the
  log.
- **The last line (11-27):** the user relayed the PM's request for a new end line, because A10 (송현우) changes the
  talk's end buttons to [돌아가기] and [상세 리포트로 →]. The request gave the new line, "오늘 이야기는
  여기까지다{e}! 자세한 건 상세 리포트에서 볼 수 있어.", and split the work: A10 owns the buttons and the result card,
  A9 the line and its tests. Claude Code
  changed `CoachScript.end` (`coach_script.dart` L1094–1099, commit `bef1d1b`) and the three test expectations, and checked that the
  rule and overflow tests pass unchanged. It also searched the wiki: Requirements does not quote the old end line.
- **Not done by AI:**
  - Woohyun Song decided the result card (neither of the plan's two options: it stays P15's, and `ending` stays
    readable) and the PR's shape (SPEC v1.1); the PM approved the two files, and the exception was act first, report
    after.
  - The phone check: not done on a device for this PR (the user's decision, 11-27). It is checked on a real phone
    at the team meeting after the merge (11/29); the wording and the overflow are covered by the tests.

### b. Prompt history (representative; the input prompts are in the Prompt Log)
- [Woohyun Song, 11-27] "4. 코드를 쓰기 전에 SPEC 8절의 계획을 보고하고 기다린다. SPEC 1절과 2절의 대사 표는 정해진 것이라 다시 묻지 않는다. 다만 넘침 때문에 줄여야 할 문장이 있으면 계획 보고에 적는다."
- [Woohyun Song, 11-27] "결과 카드는 A도 B도 아니고 이렇게 한다."
- [Woohyun Song, 11-27] "PR 본문에 체크리스트 절을 만들지 않고, 하네스 pull-request 스킬의 형식을 그대로 따른다."

### c. What AI did well
- **A rule test that can fail:** the rule check builds 21 talks for each of the five characters and checks every
  line. A table of 34 branch marks fails the test when a talk is dropped and a branch goes unsaid. Four deliberate
  mistakes in `coach_script.dart` (the old end line, a typed-in "수고했다범!", the ending twice, the old question)
  each made it fail, and the file was put back identical.
- **The overflow question answered before the code:** measuring the new lines with the app's fonts at the overflow
  test's sizes showed that the longer questions still fit, so the plan could leave the widgets alone, and
  `coach_screen_test.dart` passed unchanged.
- **The unlisted reader of `ending`:** found by a search before the plan, so the PM could decide the result card
  before any code depended on making `ending` private.

### d. Hallucinations / errors
- **The spec's count:** SPEC 5.4 said about 36 places in `coach_script_test.dart`. The diff changed 12 tests (14
  expectations, 18 lines) that expected the changed lines. The other lines with an ending ("수고했다범!", "미션 성공이다범!") already
  follow the rule and did not change.
- **Slips in this session, each caught:**
  - progress.md first said 33 branch marks; a count of the map gave 34.
  - One mutation command broke on shell quoting; the mutations then ran from a small script file.
  - Three edits of progress.md were refused: twice "File has not been read yet" and once "File content has changed
    since it was last read" (the file is shared with the A8 session). Each time it was re-read and the edit applied
    to the current text only.
- **Reviewer run 1 (Minor points, all fixed):**
  - The rule test's branch set was shared by the five characters, so it checked less than its comment said; now
    each character must say every branch.
  - `coach_viewmodel_test.dart` L467 had been narrowed to the line's fixed words; it expects the whole recall line
    again.
  - The wiki Requirements 5.6 (criterion 4) still quotes the old shapes "다음 판 미션, 뭐로 할까…?" and "지난번
    미션 기억나…?"; it is now a design-doc change for the PM (the PR's Review notes).
  - The local exception line still said "PR Exceptions"; it now says Review notes (SPEC v1.1).
- **Reviewer run 2 (notes and the PR draft):**
  - Major, a claim that was not checked: the plan before the code (11-27) and the drafts said the battle demo's result opens
    the talk. It does not: the result screen pushes `/coach` (`result_screen.dart` L394), and
    `lib/demo/battle_demo.dart` L98–112 routes only the result and the next battle. The phone check is now planned in
    the app, and the user was told.
  - Major: "14 tests" was the count of changed expectations, not tests (12), and the PR had no list of them (SPEC
    5.4). Both fixed.
  - Minor: the refused edits above were described with a cause the transcript does not show; L881 was listed as an
    `exclaim` line; the PR called the spec the design hand-off's (who wrote it is still a TODO).
  - Minor: a Python `write_text` turned the whole local `ownership-exceptions.txt` from LF to CRLF (Windows newline
    translation), though progress.md said LF was kept. Restored to LF; the file is the old one plus the A9 line.

### e. Prompt revisions
- **The result card:**
  - Before (the plan): A, fix the card's line too (scope added to `result_cards.dart`, one line of P15's
    `result_screen.dart`), or B, leave the card and keep `ending` public.
  - After (11-27 02:49): neither. The card line is P15's, `ending` stays readable with a doc saying the talk uses
    `exclaim` only, and the rule is held by tests.
  - Why it worked: the plan named the files and owners, so the PM could keep A9 to two files.
- **The PR's shape:**
  - Before (the approval message and SPEC v1): a checklist and an Exceptions section.
  - After (SPEC v1.1, 11-27 03:02): the `pull-request` skill's sections only; the table in What it does, the tests in
    How to test, the exception and the P15 note in Review notes.
  - Why it worked: the body follows the same skill as the team's other PRs.

### f. Manual fixes and why
- None: no code was edited by hand in this step, so there are no manual-fix markers.

### Takeaway
- Search for every reader of a field before planning to hide it: here the one reader outside the spec decided the
  design.

## A11 `feat/iter5-friend-battle-ui` – 친구와의 대전 개편 (an Unexpected task approved by the PM 2026-11-27, due 12/1), 2026-11-27

### a. Where AI was used
- **The hand-off:** `.claude/design/a11-friend-battle-ui/SPEC.md` v2 (2026-11-27, with the PM's approval) and its design bundle (`design/Fr*.dc.html`, the canvas page "친구 대전 · 신청과 알림 시안", confirmed by the user on 11/27), local and not committed.
  - Who made them (Woohyun Song, 2026-11-27):
    - The designs: Woohyun Song made them with Claude on the Claude Design canvas ("GymRats 메인 메뉴 시안", page "친구 대전 · 신청과 알림 시안"), over several rounds. Claude drew the candidates: friend card A, B and C, alert A, B and C, two name alignments, and six panel colors. Woohyun Song chose among them and said what to change, and so settled: friend card A, name A1 (two lines, centered), the first sky color, 그루 and 곰탱이 at 0.65, alert A (the top banner), the inviter's character shown, the "수락 대기!" sticker instead of a count, the new order of the friends page, and the minute's ring instead of the radar.
    - SPEC v1: Claude on claude.ai (Claude Opus 5.5) read the team repo's `main` code and the settled designs and wrote the draft; Woohyun Song reviewed it. The same session made the bundle's screenshots by drawing the `.dc.html` originals.
    - SPEC v2: the same Claude added the PM's conditions for the approval (the A11 number and branch, the 12/1 due date, the P9 files, both the ring and the banner counting from the server's `expires_at`, older apps still working, the deploy order after the merge) and the 11/28 phone-check date; Woohyun Song checked it.
- **Planning:** Claude Code (Claude Opus 5.5) did this before any code (Prompt Log, 11-27 17:31):
  - It added the local A11 step and 14 exception lines for the P9 files (not committed), and created the branch from `origin/main` `819e4ca`.
  - It read the spec, the four designs and the code, then reported the plan of SPEC 10 and waited.
  - The reading found three things the spec had not foreseen:
    - The friends page has no `HomeViewModel`, so it had no profile for `showExerciseSheet`.
    - The lobby drops the wait view model when a wait ends, so the end's kind was lost.
    - `GoalSticker.period` and `poseAt` are already public, so `exercise_sheet.dart` did not need a change.
  - The plan asked three questions: the card's scale, `endedBy`, and the profile.
- **The user's answers (11-27 17:51):**
  - The picture's scale formula and a least card height of 132 (not the plan's fixed 1×).
  - `endedBy` approved, and the profile as a route argument with a re-read after a battle.
  - Four out-of-scope test files approved, and P11's space left out.
- **The code and tests:** Claude Code wrote all of it, in seven commits:
  - `c133c40`, the server: the optional `character` field (`friends_views.py` L43–46, L250–256), the model field and migration `0006`.
  - `40025b5`, the data and view models: `BattleInvite.character` and `secondsLeftAt` (`friend_repository.dart` L67–80); `_LocalExpiry` (`friends_viewmodel.dart` L280); `FriendWaitEnd` (L317); the 1 s ticks; the profile (L146–185).
  - `4112df9`, the theme: `FriendColors` and `FriendText` (`app_theme.dart` L2147 on).
  - `92d0360`, the 게임 시작 card: `FriendBattleCard.pictureScale` (`friend_battle_card.dart` L58), `FriendWaitSticker`, and `ArcadeFriendPanel` (`arcade_play_card.dart` L328).
  - `ab07d2e`, the friends page and the alert: `friend_invite_parts.dart`, `friends_screen.dart`.
  - `9bea2be`, the waiting room: `friend_wait_view.dart`, `online_lobby_screen.dart` `_friendWait` (L381).
  - `a5af8c1`, the token list.
  - Each intermediate commit was analyzed in a throwaway worktree; all were clean.
- **Review:** the `reviewer` subagent ran three times:
  - Run 1: CHANGES_REQUESTED, with 2 Major and 2 Minor points (item d).
  - Run 2: APPROVE, with 1 Minor (a test's name promised more than it checked; fixed).
  - Run 3: APPROVE on the user's closing changes, with no findings.
- **Not done by AI:**
  - The PM approved the task and the P9 files.
  - Woohyun Song made the six decisions:
    - the scale formula;
    - '친구 추가' as the label (SPEC 1's list had left it out by mistake);
    - the device-clock rule;
    - the reduced-motion test setup kept;
    - P11's harness line left untouched;
    - the two-phone check deferred to the team meeting on 11/28, after the merge.

### b. Prompt history (representative; the input prompts are in the Prompt Log)
- [Woohyun Song, 11-27] "명세 0절대로 로컬 하네스(ownership.json, ownership-exceptions.txt)에 A11 단계를 더하고, origin/main에서 브랜치를 만든 뒤, 10절의 계획 보고까지만 해줘. 코드는 내가 계획을 확인한 다음에 써."
- [Woohyun Song, 11-27] "1. 카드가 152와 다를 때 (질문 1): 1배 고정 대신 배율 s 하나로 정해."
- [Woohyun Song, 11-27] "2. 기기 시계가 빠를 때: 받은 신청이 아예 안 보이는 건 고치자."

### c. What AI did well
- **Problems found before any code:** the missing profile on the friends page, and the wait's end being lost in `_release()`. Both reached the plan as questions, so the user decided them before they became bugs.
- **A layout that measures well:**
  - The play page measures its children (`IntrinsicHeight`), and a `LayoutBuilder` cannot be measured.
  - So the card reports its least height through a tight `ConstrainedBox` and takes the given height when laid out (`friend_battle_card.dart` L74).
  - The scale is tested at 360×780, 320×640 and 412×915, with Do Hyeon loaded, and the name is not shrunk.
- **One count everywhere:** `secondsLeftAt` is used by the alert, the friends page and the waiting room. A test runs the three on one invite and one clock.
- **Words kept in step without touching the file:** the waiting room's setup words are checked word for word against the matching screen's card, so `matching_screen.dart` stayed unchanged.

### d. Hallucinations / errors
- **The device-clock approach:**
  - The first code dropped an invite already at 0 by the phone's clock the moment it was read. On a phone over a minute ahead, no invite would ever show, and before A11 they did.
  - The reviewer (run 1, Minor 3) flagged it, and Woohyun Song set the rule now in `_LocalExpiry`: hide at 0 only an invite first seen with time left.
- **Styles changed in the views (run 1, Major):** three places changed a font family or a paint beyond color and weight, against Design Documentation 2.5.1. They are now named styles.
- **The Design doc changes block was missing (run 1, Major):** it is now in the step's notes, with the wiki lines made stale by removing 규칙 보기 (Requirements L395–396 and L465; Design Documentation L137, L434 and L629).
- **The code field's name (run 1, Minor):** the redesign had dropped its label for a screen reader; it is restored with existing words.
- **The label read too literally:** Claude Code kept '친구 코드로 추가' because '친구 추가' was not in SPEC 1's word list. The user ruled that the list was wrong and the design right.
- **Found only by the full run:** 4 failures in two test files outside A11's scope, where finders looked for the old one-line texts (`main_test.dart` L256, `home_screen_test.dart` L380). They were fixed after the exception lines were added.
- **Slips in this session, each caught by a test or a check:**
  - A test measured the `FractionallySizedBox` instead of its fill.
  - Two `Paint` colors compared unequal although both were the same ink.
  - `find.textContaining('1')` also matched '01 / PLAY'.
  - Two `open()` calls in one test reused the first app's navigator.
  - A script assumed LF in a file with CRLF (it wrote nothing).
  - `TextField` has no `semanticsLabel` parameter.
  - The first full run kept the old `useProfile` notification, which was later removed.

### e. Prompt revisions
- **The card's height:**
  - Before (the plan): draw the picture at 1× and bottom-align it, with the sky above, so a taller card would not crop.
  - After (11-27 17:51): the formula `s = min(h/152, (w−128)/190, 1.3)` and a least height of 132.
  - Why it worked: one number fixes both narrow and tall phones, and the tests pin it at three sizes.
- **The device clock:**
  - Before (the code after run 1): an invite at 0 on arrival was over on this phone, and the trade-off was only recorded.
  - After (11-27 20:12): only an invite first seen with time left can end by the local clock; one first seen at 0 shows 0:00 until the server's list drops it.
  - Why it worked: the rule keeps the PM's "count only from `expires_at`" and removes the case where no invite ever appears.

### f. Manual fixes and why
- None: no code was edited by hand in this step, so there are no manual-fix markers.

### Takeaway
- Check how a screen is measured before choosing its layout widgets: the page's `IntrinsicHeight` decided how the card could fill the rest.

## A12 `feat/iter5-tutorial` – 튜토리얼 개편 · 그림, 문구, 화면 틀 (an Unexpected task approved by the PM 2026-11-28), 2026-11-28

### a. Where AI was used
- **The hand-off:** `.claude/design/tutorial/SPEC.md` v1.1 and its design bundle (`design/Tut*.dc.html`, `design/ref/`, the figure scripts `design/src/figcore_c.js`, `cam2.js`, `cam3.js`, and 22 confirmed screenshots), local and not committed. The user confirmed the designs on 11/28.
  - Who made them (Woohyun Song, 2026-11-27 to 11-28):
    - **The designs:** Woohyun Song made them with Claude on the Claude Design canvas ("GymRats 메인 메뉴 시안",
      pages "튜토리얼 개선 · 확정안 (C 잉크 실루엣)" and "튜토리얼 그림 시안 · 3장 이후"), over several rounds in one
      claude.ai chat ("튜토리얼 UI 및 문구 개선"). Woohyun Song gave the requirements; Claude drew the candidates;
      Woohyun Song chose and asked for changes.
      - The opening request (11-27): remove RepBot from the words, since it now remains only as one arcade
        character; redraw the person, which looked unnatural, from about five candidates in different directions,
        a character style allowed ("제일 괜찮은 이미지를 뽑으려고 하니 다양한 방향으로 시안을 5개 정도 만들어줘"); and
        match the other pictures to the current app.
      - Claude drew five figure styles (A app characters, B pictogram, C ink silhouette, D big-head athlete, E flat
        illustration). Woohyun Song chose C (11-27, "C가 제일 좋아") and asked for three fixes: the squat with both
        hands together, the right fist wrapped by the left hand, and the setup pose to match the app's; the phone
        leaning against a wall at about 60–70° for both exercises, with no stand and no angle shown; and the 게임 소개
        page as two game screenshots, an online battle in play and the arcade lobby or a boss intro, with candidates.
      - For the pages from 3 on, Claude drew three ways for each item (A game screen and a zoom, B person and the
        phone's reaction, C game screen large). Woohyun Song picked A for the battle, combo, fever and KO, B for the
        four grades, and a character's talk for the report.
      - The last round (11-28): 물렁범 as the talker, the setup silhouette redrawn from the app's coordinates, and
        the screen frame's words ("1. 물렁범으로 가자. 2. 실루엣 바꾼 것 좋아. 3. 스크린 프레임 글도 동의해.").
        Woohyun Song then reviewed every final page before the hand-off.
    - **SPEC v1 and v1.1:** Claude on claude.ai (Claude Opus 5.5) read the team repo's main code and the settled
      designs and wrote them (v1.1 moved the work folder after A11 merged). The same session made the bundle's 22
      screenshots. Woohyun Song reviewed the spec.
- **Planning:** Claude Code (Claude Opus 5.5) added the local A12 step (`ownership.json`), read the spec, the originals and the code, and reported SPEC 9's eight items before any code (Prompt Log, 11-28 01:35). The reading found four points the spec had not foreseen, each asked as a question:
  - The real reject sign's band says '무릎 떼기' (`signLabel`); the design's '무릎을 바닥에서 떼요' is only what a screen reader hears (`koreanMessage`).
  - The game has no '인정!' pill on the camera, only a green frame.
  - The tutorial's new loops would hang two tests outside A12 that open the tutorial without reduced motion.
  - `ArcadeMap` alone has no header or 도전 bar; those are private to the arcade screen.
- **The user's answers (11-28 01:51, 03:12):** seven decisions (the real sign words, no 인정! pill, points shaped as the game's, the arcade header and bar redrawn, the two outside tests changed minimally, the token list widened, `AccentButton` kept), the real frame colors on average and fail, and the screen-reader particles fixed with `Josa`.
- **The code and tests:** Claude Code wrote all of it, phase by phase (SPEC 8), in five commits (rebased onto `2e59012` before the push):
  - `bd53b8f`: the words (`help_rules.dart`) and the frame (`help_screen.dart`: `_ExerciseTabs` with tab semantics, the card, dots, 이전).
  - `0c2a056`: `tutorial_person.dart`, a line-by-line Dart port of the design's joint engine and camera figures; `tutorial_figure_painters.dart`; pages 1–2 (`tutorial_setup_scenes.dart`).
  - `346c71f`: `tutorial_game_shot.dart` (a still battle screen from `BattleStage`, `BattleCameraArea`, `ChestHeightGuidePainter`/`SquatHeightPainter`, `BattleRejectSignView`), ways a and b (`tutorial_draft.dart`).
  - `69bb735`: the game page (`tutorial_welcome.dart`: the online clip, the arcade shot) and way d (the coach talk); the particle fix.
  - `3dc2c2c`: the RepBot mannequin removed.
- **Review:** the `reviewer` subagent ran ten times (item d), the last after the second rebase (APPROVE, no findings).
- **PR review:** Codex reviewed `0490bc6` on PR #110 and left two P2 threads, then `11c81d6` and left one more (item d); Claude Code made each fix in one commit, and the `reviewer` subagent checked them (runs 11 and 12).
- **Checking against the design:** a local capture tool (a test file kept out of git) drew each page with the app's fonts for comparison with the screenshots after every phase; the 22 pages were saved outside the repo for the user.
- **Not done by AI:** the PM approved the task and its conditions; Woohyun Song confirmed the designs and made every decision above; the phone check is the team's, at the 11/28 meeting.

### b. Prompt history (representative; the input prompts are in the Prompt Log)
- [Woohyun Song, 11-28] "2. 코드를 쓰기 전에 SPEC.md 9절의 여덟 가지를 보고하고 멈춰. 내가 확인하면 시작해."
- [Woohyun Song, 11-28] "2. '인정!' 알약: 빼. 실제 게임에 없는 표시라서 SPEC 1절 원칙(\"게임에 실제로 나오는 표시만\")대로 초록 테두리만 남겨."
- [Woohyun Song, 11-28] "화면 읽기 문장의 '푸시업를', '물렁범가'는 시안 원본의 맞춤법 실수야. 원본대로 두지 말고 고쳐."

### c. What AI did well
- **A port checked against its source:** the joint engine's expected numbers in `tutorial_person_test.dart` come from running the design's own JS with node; every joint matched to 1e-3 on the first run.
- **The real game's parts, not copies:** the battle stills are assembled from the stage's widgets and the game's line painters, fed with a pose frame as large as the drawn camera, so the tutorial shows what the game draws.
- **Spec gaps raised before code:** the sign's words, the missing 인정! pill and the hanging tests reached the plan as questions, so the user ruled on them first.

### d. Hallucinations / errors
- **CSS box model misread twice (reviewer runs 4 and 6, Major):** the design's `border-box` puts a child inside the border; the phone, the bubble, the battle bar and then the screenshots were placed at the outer edge. Caught by the reviewer's pixel probes; fixed with padding by the edge and tests that pin the rectangles.
- **Accessibility on Android (run 1, Major):** `SemanticsRole.tab` is not passed to Android in Flutter 3.47.5, so TalkBack would not have heard tabs; a button flag and the position as the value were added. Still to be heard on a phone.
- **The clip took the stills' values (run 6, Major):** a '+10' band, the band and star tops and the names came from `TutGame`, not `TutShotOnline`.
- **The combo mark (run 4, Major):** drawn upright at full width instead of the game's rest (−6°, ×0.72).
- **Smaller slips:** a whole-picture `IgnorePointer` made `game_panel_fonts_test` fail (found by the full run); the wall stripes slanted the wrong way; a decorative painter swallowed taps; `Rect.width` used in a constant; text styles first resized with `fontSizeFactor` (wiki 2.5.1 rule 3; changed before review).
- **A literal kept too long:** the design's '푸시업를' and '물렁범가' were kept as "the original"; the user ruled them misspellings.
- **A design value ported without checking what it shows (Codex on PR #110, two P2):** the game page's still for reduced motion took the design's t=960 (SPEC v1.1), 10 ms after the push-up's bottom, where GOOD is at 6% opacity and 0.21× its size. Ten reviewer runs and the tests checked the still's frame, shoulder line and attack, not the band. The designer fixed SPEC 4 (v1.2) and the design's default to 1150 on 11/28; `welcomeStillMs` follows, and both still tests now pin GOOD at full opacity and size. Cost: one small commit and another Codex round.
- **A reused part's look taken as the design's (Codex on PR #110, P2):** the battle stills reuse the stage's own bar, which fills up to the fighters' meeting point, so the KO scene's bar stopped at about 83% while the design's KO fills it to the end. The KO test checked the bar's screen-reader value (100%), not its drawn fill. Fixed by the user's choice: only the KO scene's bar is filled to the end; the test now measures the drawn fill.

### e. Prompt revisions
- **The particles:**
  - Before (the phase 3 report): keep the design's labels word for word, misspelled particles included, and ask later.
  - After (11-28 03:12): "조사는 고정 문자열로 붙이지 말고 lib/utils/korean_josa.dart의 Josa를 써".
  - Why it worked: the particle now follows the word before it, and a test pins all three.

### f. Manual fixes and why
- None: no code was edited by hand in this step, so there are no manual-fix markers.

### Takeaway
- Read a design's box model (CSS `border-box`) before porting positions: two of the three Major rounds came from it.
- When a still is taken from an animation, check every animated value at that moment, not only the ones the spec names.

## A13 `feat/iter5-ranking-tutorial` – 튜토리얼 게임 소개 2장 + 주간 랭킹 화면 개편 (an Unexpected task approved by the PM 2026-11-28 17:49), 2026-11-28

### a. Where AI was used
- **The hand-off:** `.claude/design/a13/SPEC.md` v1.0 with its designs (`design/TutModes.dc.html`, `RankD1`, `RankG2`, `RankG3`, `RankF1`–`RankF3`, `RankRules`) and screenshots, local and not committed.
- **Where the designs and SPEC came from:** a claude.ai chat (project "소개원실 팀 프로젝트", Claude Opus 5.5) and the Claude Design canvas "GymRats 메인 메뉴 시안", 2026-11-28. Woohyun Song set the direction and chose the designs. Claude read the code of PR #108 (weekly rankings) and PR #110 (A12), then made the designs, SPEC v1.0 and the design bundle (`a13-bundle`).
  - **Tutorial page 2:**
    - Woohyun Song chose A of designs A, B and C, and Claude drew five variants on A.
    - Woohyun Song asked for the online battle's text to say '1:1 대결, KO승 10점·승리 5점… 점수로 주간 랭킹'. Of four new variants, A6 was confirmed.
    - Woohyun Song's changes to A6 are in item f.
  - **Weekly rankings:**
    - Claude redrew the current screen on the canvas from P11's code on `main` `2e59012`. Its first designs, A, B and C, were not taken.
    - Woohyun Song gave another game's leaderboard as a reference, asked for the points-rules line to move into a '?' sheet, and asked for this week's information to be large.
    - Of D1–D5, D1 was confirmed. Claude then drew the friends tab and the edge states, and those were confirmed too.
- **Planning:** Claude Code (Claude Opus 5.5) added the local A13 step, read the spec, the originals and the code, and reported SPEC 7's items before any code. The user answered three questions:
  - The design's text sizes became named styles in a `RankingText` extension (owner's approval).
  - The calculations moved into a plain model file (`ranking_standing.dart`).
  - The tutorial wiring waited for A12's merge and the PM's approval.
- **Order:** the step was started on A12's unmerged branch (the user's instruction), with new files only. After the PM approved and #110 merged, the commits were rebased onto `main`.
- **The code and tests:** Claude Code wrote all of it, in eight commits:
  - `9269f48`: `RankingText` in `app_theme.dart`.
  - `eb27c61`: `ranking_standing.dart` (week words, my standing, goal lines).
  - `77f9e9d`: `tutorial_modes.dart`, the page 2 picture; the arcade card's parts are private, so their shapes were redrawn.
  - `7c6b01d`: the six `weekly_rankings_*.dart` parts.
  - `446e2e4`: tutorial page 2 wired in, including P17's `tutorial_viewmodel.dart`.
  - `d436819`: the parts fitted to the app's names and large text.
  - `f84ad93`: the view model's getters.
  - `c4a38b7`: the screen rebuilt from the parts.
- **Review:** the `reviewer` subagent ran three times (item d).
- **Checking against the design:** a local capture test (kept out of git) drew the picture, the parts and then the real screen with the app's fonts, compared with `TutG1`, `RankD1`, `RankF2` and `RankRules`. Two fixes came from it: the row's points were moved to the middle, and the exercise tab's name was changed.
- **Not done by AI:** the PM approved the scope. Woohyun Song set the designs' direction, chose and changed them, made the decisions above and the corrections in item d. The phone check is the team's, after the merge.

### b. Prompt history (representative; the input prompts are in the Prompt Log)
- In the claude.ai chat (the designs and SPEC; not in the Prompt Log, which holds the Claude Code and Codex sessions):
  - [Woohyun Song, 11-28] "진영이 형 PR 및 코드를 GitHub에서 꼼꼼히 파악해서 랭킹 시스템을 파악하고 나에게 설명해봐. 그리고 그 다음에 두 번째 장을 어떻게 구성할지 claude design으로 시안을 뽑은 후에 claude code 작업으로 옮겨보자."
  - [Woohyun Song, 11-28] "A~C 모두 'KO승 10점, 승리 5점, ..' 과 같은 규칙이 순위표 바로 위에 있는데 이 부분은 없애줘. '?' 버튼 같은 걸 놓고 눌렀을 때 점수규칙을 볼 수 있게 하는 게 맞아."
- In Claude Code:
  - [Woohyun Song, 11-28] "가 단계부터 시작해라. 단계마다 flutter analyze, flutter test, reviewer APPROVE를 거쳐 로컬 커밋한다. 공유 파일(progress.md, ownership.json, design_tokens_test.dart)은 고치기 직전에 다시 읽고 A13 줄만 고친다."
  - [Woohyun Song, 11-28] "git fetch origin 후 git rebase origin/main 으로 A13 로컬 커밋을 최신 main(지금 5e607fb) 위로 옮긴다. 아직 push하지 않았으니 rebase가 맞다."
  - [Woohyun Song, 11-28] "랭킹 화면의 운동 탭 글자는 '푸시업'을 직접 적지 말고 지금 화면처럼 exercise.koreanName을 쓴다. 앱의 이름표는 '푸쉬업'이다."

### c. What AI did well
- **Pure rules first:** the goal-line rules were written as a plain model with the clock passed in, so ties, the server's 50-row cut and "no battle yet" were each pinned by a unit test before any widget drew them. The screen then needed only getters.
- **The data tests kept:** P11's read-once, per-scope, reload-after-the-background and retry tests kept their checks through the redraw; only the finders changed.
- **A name clash found by reading, not by a failure:** `exercise_sheet.dart` already has a public `WeeklyRankingsRow`. The new row was renamed before any file imported both.

### d. Hallucinations / errors
- **Fills over rounded edges (reviewer run 1, Major):** the tab halves, my card's panel, the rank cells and the goal bar painted over the ink edge at the corners. The cause was a `Container` border drawn under a child clipped to the outer shape. Fixed with the edge drawn on top and the content clipped inside it (`WeeklyRankingsOutline`); tests pin the paint order.
- **A formatter run too wide:** `dart format lib test` rewrote nine files outside A13. They were reverted at once and never committed; since then only changed files are formatted.
- **Large text not tried at P11's size:** the parts were tested at 1.3×, but P11's own test uses 1.6× on a 320 phone, and the banner flag and my card overflowed there. The full suite caught it. The banner and my card now stop growing at 1.3×, and my rank and points shrink to a share of the card.
- **The AI-made designs and SPEC, corrected by Woohyun Song:**
  - **The exercise name:** the design wrote '푸시업', and the exercise tab copied it. The app's label is '푸쉬업', so the tab now uses `koreanName`.
  - **Text styles:** SPEC 4's "no new text style constants" did not fit the design-token rule: views may not write `fontSize:`, so the design's sizes had nowhere to go. Woohyun Song decided to add `RankingText`.
  - **Where the logic lives:** SPEC 3.6 put the calculations in P11's view model. They went into `models/ranking_standing.dart` instead, with getters only in the view model. The tutorial wiring became one phase.
- **Smaller slips:**
  - wrong expected Mondays in the first week-name tests;
  - a missing `flutter/rendering.dart` import;
  - an import of a model file that does not exist;
  - two weak or failing test finders, found by the reviewer or by running the tests.

### e. Prompt revisions
- **The exercise name:**
  - Before (the plan, phase 가): copy the design's label '푸시업', as the tutorial writes it.
  - After (11-28): "운동 탭 글자는 '푸시업'을 직접 적지 말고 지금 화면처럼 exercise.koreanName을 쓴다."
  - Why it worked: the tab now follows the app's one source for exercise names, and the tutorial keeps its own label on purpose.

### f. Manual fixes and why
- **Code:** none. No code was edited by hand in this step, so there are no manual-fix markers.
- **The design, before it was confirmed:** Woohyun Song made these changes to tutorial page 2's A6:
  - removed the sentence at the bottom;
  - moved the VS chip off GYM마우스;
  - removed the wall post from the chair-pose icon;
  - moved and resized the clocks;
  - sized the chair-pose person to match the squat's.

  The picture's tests pin the last three: no wall, the clock clear of the people, and the chair pose within 10% of the squat's height.

### Takeaway
- Before calling a part done, run the existing screen's own large-text test on it, not only the spec's sizes.
- Format only the files a change touches.

### A13 follow-up `feat/iter5-tutorial-tab-edge` – the tutorial tabs' ink edge at the round ends, 2026-11-28
- **a. Where AI was used:** Woohyun Song found the bug on a Galaxy S26+ release build of `main` and wrote its cause and the fix to copy. Claude Code (Claude Opus 5.5) then did the following:
  - made the branch and changed A13's branch in the local harness;
  - wrote the fix in `gymrats_app/lib/screens/help_screen.dart` (`_ExerciseTabs`, L299–L315) and the tests in `test/screens/help_screen_test.dart` (L236–L320), commit `980a565`;
  - ran the reviewer subagent (run 4 APPROVE, two Minor findings, both fixed) and wrote these notes.

  Woohyun Song did the phone check on a release build of `980a565`.
- **b. Prompt history:** [Woohyun Song, 11-28] "Container가 테두리 두께만큼 안으로 들인 네모 Row를 그리는데, 둥근 양 끝에서 이 네모의 모서리가 안쪽 곡선 밖으로 나가 테두리를 덮는다." (from the 21:10 prompt; both prompts of this follow-up are in the Prompt Log).
- **c. What AI did well:** it showed the new test was meaningful, not only green: with the fix stashed, the test failed on the old code. The reviewer also checked the geometry. The stroke is drawn inside the pill (`strokeAlign` −1), so its inner rim and the 2-inset clip are the same stadium (radius 21).
- **d. Hallucinations / errors:** this was the same fault reviewer run 1 had found in the A13 rankings pills. At that time, the tutorial's tabs were A12's file and read only, so nobody checked them for it, and the fault reached `main`. Cost: one phone round and this follow-up PR. Two smaller slips:
  - The first edit left the `ClipPath` without its closing bracket. The IDE's analyzer caught it at once.
  - The first new test did not pin `strokeAlign` (reviewer Minor 1).
- **e. Prompt revisions:** none; the first prompt named the cause, the file to copy and the checks.
- **f. Manual fixes and why:** none. No code was edited by hand, so there is no marker.
- **Takeaway:** when a review finds a drawing fault, search the whole app for the same pattern, including read-only files, and report the matches to their owner.

## A15 `feat/iter5-score-ladder` – 온라인 대결 점수 변동 · 순위 사다리 (an Unexpected task approved by the PM 2026-11-29), 2026-11-29

### a. Where AI was used
- **The hand-off:** `.claude/design/a15/SPEC.md` (v1, now v1.2) and the design files in `.claude/design/a15/design/` (`SpScene.dc.html` `v="E"`, `INDEX.md`), local and not committed.
- **Where the idea came from:** the 2026-11-28 team meeting suggested showing, on the result's character-motion scene, how the points rise (or stay) after an online battle.
- **Where the designs came from:** Claude on claude.ai made designs A–E on the Claude Design canvas "GymRats 메인 메뉴 시안", page "온라인 대결 점수 변동 시안". The reference was a capture Woohyun Song gave of Overwatch's competitive skill-rating change screen. Woohyun Song and the team chose E (the rank ladder) over A–D together in a meeting.
- **Where SPEC v1 came from:** Claude on claude.ai wrote it. It read the public repo's `server/matches/rankings.py`, `server/lib/battle_server.dart` and the app's `result_report.dart` and `victory_overlay.dart`, and put two facts into the spec, which is why the design reads the ranking twice (before and after the battle):
  - the battle server sends `match.finished` to the app before it stores the result in Django, so a ranking read right after the report opens may not have this battle yet;
  - the global ranking lists only the top 50, and my row comes separately.
- **Planning:** Claude Code (Claude Opus 5.5) did the planning before any code.
  - It added the local A15 step and the five PM-approved exception lines.
  - It read the SPEC, the design and the scene, report and battle screen code.
  - It reported SPEC 10's six items: where the before ranking is read, the lines per file owned by others, the model's shape, the 0.88 s decision and the HOLD in the scene, the chip in the seat, and the demo and tests.
- **The code and tests:** Claude Code wrote all of it, in six commits.
  - `868e0aa`: `lib/models/ranking_ladder.dart` (the design's `pick`/`win`/`startSlot`/`finalSlot`, server ranks only) and the shared case data `ScoreLadderCase` in the demo.
  - `efc329b`: `lib/viewmodels/ranking_ladder_viewmodel.dart` (the reads at 0, 0.4, 1, 2 and 4 s, stopping after 6 s; `decide()`) and two optional fields in `battle_result.dart`.
  - `6b2821d`: six `RankingText` styles in `app_theme.dart`.
  - `34606d9`: the HOLD in `victory_scene.dart` and `victory_defeat.dart` (the design's `bt` as `heldTime`), the band lift, `victory_ladder.dart`, and the overlay and seat wiring.
  - `f3a4256`: the lines in `online_battle_screen.dart`, `online_battle_result.dart`, `result_screen.dart` and `main.dart`, with two new test files.
  - `dc17bd7`: the demo picker.
- **The expected values:** a node script ran the design's own `renderVals()`. It is kept outside the repo; the method is in the test headers. Its output became the tables in `ranking_ladder_test.dart` and `victory_ladder_golden.json`.
- **Review:** the `reviewer` subagent ran eight times (item d).
- **Not done by AI:**
  - The PM approved the scope and set the server-ranks-only condition.
  - Woohyun Song made the decisions in items d and e.
  - The phone check is after the merge.

### b. Prompt history (representative; the input prompts are in the Prompt Log)
- The claude.ai chat that made the designs and SPEC v1 is not in the Prompt Log (it holds the Claude Code sessions), and its prompts are not quoted here.
- [Woohyun Song, 11-29] "A15 작업을 시작해. PM 상우가 11/29에 승인했어."
- [Woohyun Song, 11-29] "5. 명세 10절의 여섯 가지를 계획으로 보고하고 멈춰. 특히 경기 전 랭킹을 받는 정확한 자리(어느 상태 변화에서 부르는지), 주인이 다른 파일마다 바꾸는 줄 수, 0.88초에 갈래를 정해 HOLD를 기존 VictoryScene 시간표에 넣는 방법을 분명히 적어. 내가 "진행"이라고 하면 코드를 써."
- [Woohyun Song, 11-29] "상우가 승인하면서 조건을 붙였어. "경기 결과가 랭킹에 늦게 반영되더라도 리포트는 바로 열리고, 등수는 서버에서 확인된 값만 표시되게 해 주세요.""
- [Woohyun Song, 11-29] "남의 기존 테스트 파일은 고치지 마. 대신 대결 화면·결과 화면 테스트를 victory_ladder_test.dart에 몰아넣지 말고, 새 테스트 파일 두 개를 만들어 A15 allow에 더해."

### c. What AI did well
- **Two server facts found while writing the spec (claude.ai):** reading `battle_server.dart` (`match.finished` sent before the Django store) and `rankings.py` (top 50, my row apart) led to the before/after reads, before any app code was written.
- **The design's logic, ported once:**
  - The model's table of 8 cases × 5 results came from the design's `renderVals()`, and all 97 first-run tests passed.
  - That covers the ties, the tie at the server's 50-row cut (`enter` draw) and the design's stable-sort order.
  - A trace of the server's ordering (`server/matches/rankings.py`, points, then nickname, then id) explained why my row can be missing from the 50 rows yet ranked 50th.
- **A HOLD that leaves the old scenes alone:**
  - Only the formulas the design reads with `bt` were switched to `heldTime`, and big-scene branches use `t < outFromMs` where the design uses `T < X0`.
  - The 124 existing victory, defeat and overlay tests passed unchanged right after the switch.
- **Checking before coding:**
  - The plan checked open PRs that touch `result_screen.dart` (none).
  - Before the push it found PR #121 (송현우), which also changes `online_battle_screen.dart`, and showed with `git merge-tree` that the two merge without a conflict.

### d. Hallucinations / errors
- **Text styles (reviewer 다 runs 1–2, Major):**
  - First the ladder built its own styles with `fontFamily:`. Then the fix only resized theme styles with `apply(fontSizeFactor:)`, citing the W5 band.
  - Both break wiki 2.5.1 rule 3 (views change only a style's color and weight). That rule was already in `progress.md` from A11 and W2, so the AI should have found it.
  - Cost: two review rounds. Woohyun Song chose named styles in `RankingText` (item e).
- **A getter that fixed the path (reviewer 나 run 1, Minor):** reading `chip` or `holds` before 0.88 s would have fixed the path at `late` for good. It was not reachable from the current wiring, but phase 다 could have hit it. Replaced with an explicit `decide()`.
- **Test harness mistakes, caught by failing tests:**
  - A test report showed the seat from the start, so the seat chose the path at 0 s. The real report shows the seat only after the scene.
  - A late-chip test expected the chip absent while it was in the tree at opacity 0.
  - A demo chip below the fold was tapped before the scroll settled.
- **A formatter run too wide again:** `dart format lib/widgets/` rewrote `character_motion.dart` and `player_avatar.dart` (not A15's). Both were reverted before any commit. This is the same slip as A13's Takeaway.
- **Two problems found by Codex on PR #122 (`53f5b90`, both P2 on `ranking_ladder.dart`):**
  - Starting slots compared other players' points after the battle with mine before it, so a player who played during my battle could start on the wrong side of my row.
  - A battle across the Monday 00:00 KST week reset compared two weeks' rankings: the chip could never come, or a ladder could mix the weeks.
  - Neither was caught by the reviewer runs or the tests. Woohyun Song decided to fix both in this PR: rows start by their points before the battle (`a2560a3`), and across a week reset there is no ladder, only the chip once the new week has the battle (`221401d`).
- **The picker pushed A7's demo switch out of view.** The existing demo test failed, so the new chips moved below 리포트 열기 instead of the test being edited.

### e. Prompt revisions
- **The estimated path:**
  - Before (the plan, SPEC v1 2.4): with no confirmed after at 0.88 s, add N to the before ranking and draw the ladder from that estimate.
  - After (11-29, the PM's condition): "LadderPath에서 estimated를 없애. 갈래는 confirmed, late, none 세 가지야." and "화면의 등수는 모두 서버 값이어야 해."
  - Why it worked: only server values appear, the report never waits, and the model and view model lost a branch and its tests. Woohyun Song decided to drop the estimated branch from the AI's SPEC v1 under the PM's 11-29 condition; SPEC 2.4–2.5 were rewritten to match (v1.2).
- **Text sizes:**
  - Before: keep sizes in the widget file because SPEC 5 says "새 글자 스타일 상수는 만들지 않는다".
  - After (11-29, the user's choice in a question): "app_theme에 이름 붙은 스타일 추가 (Recommended)".
  - Why it worked: it follows A13's precedent and the team rule. SPEC 5 changed for styles only.

### f. Manual fixes and why
- **Code:** none. No code was edited by hand in this step, so there are no manual-fix markers. Woohyun Song's part was the decisions above and the PM's relayed condition.
- **The design, before it was confirmed:** after the first designs, Woohyun Song asked for three things. From them Claude added the "E 확정" area: a redrawing of today's app report as the base (`SpReport`), the rank chip left on the report, and a board of the ten cases.
  1. Keep the points on the report after the scene ends.
  2. The first designs' report base was an old placeholder without '상세 리포트 보기'; it must have it, as the app does now.
  3. Check many cases, such as a large rank and being alone.

### Takeaway
- Search `progress.md` "Decisions and notes" for a team rule before choosing a precedent from older code.
- Format files by name, never by folder.

## A19 `feat/iter5-pushup-wording` – '푸시업' 표기 통일 (an Unexpected task approved by the PM 2026-12-01, first numbered A17), 2026-12-01

### a. Where AI was used
- **The hand-off:** `.claude/design/a17-pushup-wording/SPEC.md` v1.0, local and not committed; read from the main folder only, since this step ran in the worktree `C:\dev\swpp-a17` while A18 ran in the main folder. A19 SPEC v1.0 was written by Claude (Opus 5.5) in a claude.ai project chat, from Woohyun Song's decisions (spell everything '푸시업', split it out as its own task (then A17), include the goal titles saved on the phone); it found and sorted every '푸쉬업' on `main` `cb78a50`, and Woohyun Song reviewed it. It was revised the same day with a line moving the work to a git worktree.
- **Harness check before any code:** Claude Code (Claude Opus 5.5) read the Claude hooks, the shared git hooks (`pre-commit`, `commit-msg`, `pre-push`) and the Session Exporter command. It reported how each finds the repo root, the branch, `ownership.json` and the export folder. None pointed at the main folder. It added the local step (first A17, renumbered A19 by the PM) (n 26, 49 allowed paths, `only` lines for 15 files of other owners) and checked that a write outside the step is blocked.
- **The survey:** it sorted the `git grep` hits into screen text (three lines), comments (20 lines in 11 files), tests (131 lines in 34 files), the README line and records left as they are. It checked every store on the phone: only `FeedbackGoal.title` keeps Korean exercise text.
- **The code and tests:** Claude Code wrote all of it, in four commits.
  - `e3a1153`: the spelling in 47 files and the new `test/wording/pushup_wording_test.dart`.
  - `5295538`: `lib/models/feedback_goal.dart` `fromJson`, and two tests in `goal_store_test.dart`.
  - `7ecc3b7` and `051165b`: the reviewer's two Minors.
- **Review:** the `reviewer` subagent ran twice (item d).
- **Not done by AI:** the phone check (Woohyun Song, release build on the Galaxy S26+), and the decisions in item e.

### b. Prompt history (representative; the input prompts are in the Prompt Log)
- [Woohyun Song, 12-01] "셋 중 하나라도 원래 폴더나 A16 브랜치를 보고 있으면 아무것도 고치지 말고 멈춘 뒤 나에게 알린다. 고칠 방법이 있으면 함께 제안한다."
- [Woohyun Song, 12-01] "명세폴더를 추가했어. 다시 아까 지시한 작업 처음부터 다시 해줘"
- [Woohyun Song, 12-01] "3. 프롬프트 로그는 네 제안대로 해. 폰 확인이 끝났다고 내가 말하면, push 직전에 ai-report 스킬의 내보내기를 --repo "C:/dev/swpp-a17"로 실행해."
- [Woohyun Song, 12-01] "폰 확인 끝났어. 게임 시작 종목 시트, 주간 랭킹 탭, 상대 찾기 알약, 아케이드 판 정보와 보스 소개, 운동일지 칩·개인 최고·경기 줄, 지난 리포트와 상세 리포트 모두 '푸시업'으로 나왔어. 정해 둔 순서대로 진행해."

### c. What AI did well
- **The harness check found a gap before the push:** the `pre-push` hook never writes the Prompt Log. It only checks the files' scope and AI attribution. So the user's step 6 ("pre-push 훅이 … 넣지 않으면 push하지 말고 멈춘다") would always stop. The report proposed running the export with `--repo "C:/dev/swpp-a17"` before the push, and the user agreed. The export then held this worktree's session only (A18's sessions are under another path).
- **Shared files edited safely:** `ownership.json` and `progress.md` are shared with the A18 session. Each edit re-read the file, checked that rewriting it changed no other byte (CRLF, indent), and checked it had not changed before writing.
- **Tests that prove they catch the problem:** the saved-title test failed before the fix. The `lib/` scan and the name test failed when the old spelling was put back for a moment.

### d. Hallucinations / errors
- **Broke two of the session's rules, then said so:**
  - It ran one read-only git command (`git -C <main folder> branch --show-current`) in the main folder, which the first prompt forbade. The user accepted it as a one-off.
  - It started a local `flutter test --coverage` before reading the 11-22 note: ask first, and take coverage from CI. It was stopped within a minute.
- **The find-and-replace changed line endings:** `sed -i` in Git Bash wrote LF into 47 CRLF working files. git's warning showed it; the files were set back to CRLF before the commit (the stored text was the same).
- **Reviewer run 1, two Minors:**
  - The replace made a dated comment wrong (`weekly_rankings_tabs.dart:39-40`, "('푸시업', user 2026-11-28)", a decision made with the old spelling).
  - The guard test checked only the first and last syllables of its search word.
  - Both were fixed in `7ecc3b7` and `051165b`.
- **The reviewer's report did not arrive:** the subagent stopped without handing back its verdict until asked again. Its re-check of the fixes could not be delivered, so a new reviewer ran. Cost: about an hour of waiting.

### e. Prompt revisions
- **Where the spec was:**
  - Before: "명세는 .claude\design\a17-pushup-wording\SPEC.md 에 있으니 끝까지 읽는다." The folder was empty, so the session read the hooks but stopped before any change.
  - After: "명세폴더를 추가했어. 다시 아까 지시한 작업 처음부터 다시 해줘". The file was in the main folder; the next prompt said reading it there was enough.
  - Why it worked: the work restarted from step 1 with the spec in hand, instead of guessing it.
- **How the Prompt Log is checked:**
  - Before: "먼저 pre-push 훅이 이 폴더의 세션 프롬프트를 [REDACTED:custom_term]-Prompt-Log.md에 넣는지 … 확인해 알려 준다. 넣지 않으면 push하지 말고 멈춘다."
  - After: run the export right before the push, "그다음 [REDACTED:custom_term]-Prompt-Log.md에 새로 붙은 부분을 보여 줘. 그 부분에 이 세션(A17) 프롬프트만 있고 A16 세션 프롬프트가 섞이지 않았는지, 비밀번호·토큰·개인정보가 없는지 확인한 뒤 push".
  - Why it worked: it checks the real result (which session's prompts went in) instead of a hook that never wrote the log.

### f. Manual fixes and why
- **Code:** none. No code was edited by hand, so there are no manual-fix markers.
- **Prompt Log:** as in A15, the client's injected `<browser_instruction>` text in front of the first prompt was cut, and the phone's device id was redacted (both noted in the log). Woohyun Song's part was the decisions in item e and the phone check.

### Takeaway
- After a bulk find-and-replace, read the replaced comments that carry a date or a decision.
- Check the local rules in `progress.md` before starting a long command.

## A18 `feat/iter5-ui-refresh` – UI 개선 (대기 동작 · 캐릭터 선택 · 매칭 대기 · 운동일지 · 튜토리얼 문구; an Unexpected task, act first and report 12/1, approved by the PM 12/1 and 12/1 18:00; first numbered A16), 2026-12-01

### a. Where AI was used
- **The hand-off:** two bundles, local and not committed:
  - `.claude/design/a16-ui-refresh/` (`SPEC.md` v1.0, `INDEX.md`, the `design/*.dc.html` sources, `data/idle_rig.json` and `data/idle_golden.json`);
  - `.claude/design/a18-ui-refresh-2/` (`SPEC-12.md`, after the phone check).
- **Where the designs came from:** Claude on claude.ai drew several options on the Claude Design canvas "GymRats 메인 메뉴 시안", and Woohyun Song chose among them.
  - 12/1 morning: the idle motions, a hero-select 캐릭터 선택 in the style of Overwatch, 매칭 대기 D, 운동일지 A and 튜토리얼 B+C. Woohyun Song decided to roll back 물렁범's new motion, so it keeps its W3 one.
  - 12/1 afternoon, after the phone check: 캐릭터 칸 C (the tall cards), the 운동일지 header 03 / ARCHIVE and 운동량 설명 B. Woohyun Song decided that the legend's names follow the reports' row names.
- **Where the specs came from:** Claude on claude.ai wrote both from Woohyun Song's decisions.
  - They are the bundle's `SPEC.md` and the afternoon `SPEC-12.md`, which are versions v1.0 to v1.3 of the claude.ai project document `a18-ui-refresh-spec.md`.
  - PM 한상우 approved the scope: in the morning of 12/1, and the afternoon additions at 18:00.
- **Where the idle data came from:** Claude on claude.ai made `idle_rig.json` and `idle_golden.json` with a script.
  - The script moved the canvas designs' motions into the app's `CharacterMotion` JSON format.
  - It also computed the golden values by the app's `frameAt` rules: find the span, ease, interpolate linearly, and delay each key by its `delayMs`.
  - Woohyun Song chose the motions by watching them on the canvas.
- **Planning:** Claude Code (Claude Opus 5.5) did the planning before any code.
  - It added the local step (first A16, renumbered A18 by the PM) and its exception lines.
  - It read both bundles and the screens' code.
  - It reported SPEC 9's six items, and later SPEC 12's plan (where the sentence function lives, the widgets that change, the tests that break).
- **The code and tests:** Claude Code wrote all of it, in twelve commits.
  - `1db4ef7`: `lib/widgets/character_idle_rig.dart` and `character_idle_rig_data.dart`, with the golden test.
  - `7be3cf3`: the drawing places (figure, stage, MATCH FOUND, victory scene, tutorial stills).
  - `099316b`: 캐릭터 선택 as a hero select.
  - `11e4ca7`: the matching radar.
  - `32681f2` and `1b14e8c`: the tutorial wording and icon.
  - `3aae97e`: 운동일지, with 30 `LogText` styles.
  - `6236deb`: the A16 → A18 comment renames.
  - After the phone check (SPEC 12):
    - `b70fd8e`: the 60 × 76 cards.
    - `0641fd5`: '03 / ARCHIVE'.
    - `9ec28e6`: `lib/widgets/body_weight_note.dart`, used on 운동일지, the match report and the hold report.
    - `d46a2a5`: the 운동량 legend.
- **The merges:** `bf8c862` merged A19 (#130) and `953b977` merged #129. Claude Code resolved the four A19 conflicts and checked each file line by line against the commit before.
- **After the PR opened:** Claude Code rendered the PR's seven screenshots from the widgets. A temporary capture test kept in the scratchpad drew them with the app's fonts and made-up data, and PIL scaled them to 540 wide. The renders showed the 경기별 점수 label overlap, and Claude Code fixed it in `1af7581` (`ArchiveBarPainter.meanLabelRect`, with tests).
- **Review:** the `reviewer` subagent ran 15 times on the code phases (at least once per phase) and twice on the notes before the push, then once more for `1af7581` and twice for these notes (the first asked for changes) (item d).
- **Not done by AI:**
  - The PM approved the scope twice (12/1, then 18:00 for SPEC 12, with two conditions).
  - Woohyun Song made the decisions in item e and both phone checks (Galaxy S26+, release builds `953b977` and `d46a2a5`).

### b. Prompt history (representative; the input prompts are in the Prompt Log)
- [Woohyun Song, 12-01] "A16 UI 개선 작업을 시작한다. PM 보고와 동시에 시작하는 작업이라 승인을 기다리지 않는다(팀 규칙: 선조치 후보고)."
- [Woohyun Song, 12-01] "3. 코드를 쓰기 전에 명세 9절의 여섯 가지를 나에게 보고하고 답을 기다린다."
- [Woohyun Song, 12-01] "1. git fetch origin 후 origin/main을 이 브랜치에 merge해. rebase가 아니라 merge로 해. 충돌이 나면 A19가 '푸쉬업'을 '푸시업'으로 바꾼 것과 A18의 변경을 둘 다 살리는 쪽으로 풀고, 파일마다 어떻게 풀었는지 보여 줘."
- [Woohyun Song, 12-01] "폰 확인에서 세 가지를 더 고치기로 했어. 시안은 확정됐고 묶음을 .claude\design\a18-ui-refresh-2\ 에 넣었어."
- [Woohyun Song, 12-01] "2. 버튼 위치: 712로 옮기지 말고 지금처럼 710에 둬. 원본의 712는 시안에서 여유로 넣은 값이고, 카드 줄 598에 카드 76과 이름표를 더해도 700에서 끝나서 710이면 충분해."

### c. What AI did well
- **The idle motions matched the design's own numbers:** 48 golden cases × 7 chains matched within 0.01. A frame-by-frame check (every 10 ms) keeps each eye at or under y 56. 물렁범 and RepBot keep the W3 motion, and the existing attack, hit and KO tests passed with only the idle values changed.
- **Merges checked, not trusted:** after resolving A19's four conflicts to A18's side, each file was compared with the commit before the merge. Each differed only by the spelling (2, 11, 7 and 6 lines). '푸쉬업' was then searched with the user's exclusion of the recorded `ai_eval` note.
- **One sentence for three screens without touching the numbers:** `bodyWeightSentence` replaced three separately built strings. The reviewer confirmed that the hold report's default weight (now `metrics.weightKg.round()`, before `HoldMetrics.defaultWeightKg.round()`) is the same 65, because `HoldMetrics.of` sets the weight to the default when none is given.
- **Others' tests kept as they were where possible:** `feedback_screen_test` (P14's) finds the 운동일지 tabs as `Tab` widgets, so the new pill keeps its words in `Tab`. My edit of the tab finder in `history_screen_test` was undone.
- **Rendering the screens found what the tests and two phone checks missed:** the screenshot render showed the 경기별 점수 chart's newest value (240) on its '평균 266' label. The fix's drawn test was checked to fail without the fix (the label box on the '240' box). A reviewer Minor added a test for the base-line rule, which was checked to fail without that rule.
- **A side effect found while coding SPEC 12:** keeping the button at 710 left 10 under the name tag, too little for the '저장된 캐릭터를 불러오는 중…' line. The line moved into the tag's row while the saved character is read, and the change was recorded in Decisions.

### d. Hallucinations / errors
- **The formatter run too wide, a fourth time:** `dart format lib/widgets` rewrote `character_motion.dart` and `player_avatar.dart` (not A18's). Both were reverted before any commit. The same slip is recorded for P16, A13 and A15.
- **Commits that did not pass the full run:**
  - `32681f2` went in while its new check failed, because the command chain checked the exit code of `tail`, not of the test. It was fixed in the next commit, `1b14e8c`, which compares the colour by `toARGB32()`.
  - `7be3cf3` (the drawing places) still failed the old 캐릭터 선택 overlap tests, which the next commit `099316b` replaced. Splitting the phases into commits left one commit red.
- **Design doc changes entries missing again:** three reviewer Majors (가 run 1, 다 run 2, 차 run 1) were for missing or incomplete entries for new public classes and files. Another Major (다 run 1) was for unused imports left in the rewritten test.
- **Other reviewer findings, all fixed:** 마 run 1 had two Majors: the summary's split by exercise was no longer heard, and a hold row's title was cut at 360. Its Minors included an overflow at 320 × 2.0 and stars drawn as grey text. 카 had five Minors; one moved the weight sentence into its own screen-reader node.
- **Scope:** adding `battle_arena_test.dart` to the step without asking was refused by the guard. The user then approved it and `main_test.dart` as act first, report after.
- **Shell mistakes:**
  - Python edit scripts written through Bash heredocs lost their `\'`, `\n` and `\\` escapes three times; the scripts moved to files in the scratchpad.
  - A `cat >` waited on input until stopped.
  - A JSON rewrite of `ownership.json` changed every CRLF to LF. The diff showed it, and the line endings were restored before anything else.
- **The bar chart's average label, ported without a collision check:** the design's example has two bars, and the port copied its '평균 N' place without checking it against the bars. With four or more bars and the newest near the mean, its value sat on the label. Neither the reviewer runs nor the phone checks caught it; the screenshot render did, after the PR opened. The user chose to fix it in this PR (`1af7581`). Cost: one more code commit, a CI run and a review.
- **Screenshots first planned on the phone:** the phone was not connected (`adb devices` empty), and Claude Code asked the user to reconnect it instead of offering to render the screens by code. It also first wrote the capture test under `gymrats_app/test/`, which the ownership guard refused; the test moved to the scratchpad, and the guard was not bypassed.
- **A test that guessed the screen-reader tree:** the 운동량 legend test expected the sentence as its own node. In the old and new code it was merged with the section's title. The failing run showed this; the reviewer then asked for its own node, which now comes after the card's rows.

### e. Prompt revisions
- **The '푸쉬업' lines:**
  - Before (12-01, A19 running in the other folder): "A16에서는 '푸쉬업'이 들어간 줄(문자열과 주석)을 바꾸지 말고 지금 그대로 둬."
  - After A19 merged: "git grep -n "푸쉬업" -- gymrats_app/lib gymrats_app/test 가 비어 있어야 해". The recording note under `test/ai_eval/cases` remained, so the check became "git grep -n "푸쉬업" -- gymrats_app/lib gymrats_app/test ":!gymrats_app/test/ai_eval"".
  - Why it worked: A18 left the '푸쉬업' lines alone, so each of the four conflicts at `bf8c862` was A18's rewrite against A19's respelling, and it could be resolved to A18's side with A19's spelling. The final check matched A19's scope instead of asking A18 to change a record.
- **The weight words:**
  - Before (the PM's approval, 12-01): "운동일지는 화면 구성과 숫자 아래 설명만 고치고 데이터·계산·체중 기준 문구는 유지".
  - After the phone check: "4. 같은 체중 문장을 상세 리포트(feedback_screen.dart)와 버티기 리포트(hold_report_screen.dart)에도 써. … 세 화면이 같은 함수로 문장을 만들게 해." The PM approved it at 18:00 with two conditions: check for overlap with 송현우's work, and name the changes of the two report files in the PR's Exceptions.
  - Why it worked: one function fixed the three places that each built their own string, and the prompt named what must not change (values, sums, the estimate check, the row names).
- **The button:**
  - Before: the plan followed the source's 712.
  - After: "712로 옮기지 말고 지금처럼 710에 둬."
  - Why it worked: the four screen-fit tests and the 18 under the button stayed. The cost, the loading line's place, was found and handled while coding (item c).
- **The screenshots:**
  - Before (12-01): "폰 [REDACTED:device_id]이 USB로 연결돼 있어. … 화면 이동은 adb로 직접 해." (as in the Prompt Log)
  - After: "스크린샷을 폰을 연결해서 찍는 게 아니라 너가 에뮬레이터를 돌려서 찍던가 코드를 통해서 사진을 만들라는 거야"
  - Why it worked: no device was needed. The screens are drawn from the branch's widgets by a temporary test (not committed), show made-up data only, and have no status bar or account details to crop.

### f. Manual fixes and why
- **Code:** none. No code was edited by hand, so there are no manual-fix markers. Woohyun Song's part was the decisions in item e and the two phone checks.
- **Prompt Log:** as in A15 and A19, four entries' worth of text that is not the user's was cut from this step's section, and the cuts are noted in the log:
  - the client's injected `<browser_instruction>` notice in front of three prompts (02:57, 11:23, 14:50);
  - the 15:52 entry, the context summary the client sent when the conversation was compacted.

  The phone's device id was redacted by hand. The next export added the 15:52 summary back, as its key was not in the log; it was cut again, and this time its key stays. Part of the 19:56 prompt is left out at the user's word, marked […].

### Takeaway
- Format files by name, never by folder. This is the fourth time.
- Write the Design doc changes entry in the same edit that adds a public class or file, before the reviewer runs.
- Render the changed screens with realistic data before the phone check. A design example with few items hides layout collisions.

## A20 PR 1 `feat/iter5-report-redesign` – 리포트 다시 그리기 (게임 리포트 · 상세 리포트 · 아케이드 버티기 결과 버튼; an Unexpected task approved by the PM 12/1, due 12/4; PR 2 is the form analysis screen and the hold report), 2026-12-01 ~ 12-02

### a. Where AI was used
- **The hand-off:** a local bundle, not committed: `.claude/design/report-redesign/` (`SPEC.md` v1.2, `INDEX.md`, 18 `design/*.dc.html` sources, `screenshots/design/` and `screenshots/now/`).
- **Where the designs came from:** Claude on claude.ai drew several options for each part on the Claude Design canvas "GymRats 메인 메뉴 시안", and Woohyun Song chose among them. The canvas has three pages: '리포트 · 상세 리포트 개선 시안 (12/1 저녁)', '리포트 고른 안 합본 · 엉덩이 각도 새 시안 (12/1 밤)' and '범위 추가 · 버티기 리포트, 푸시업 팔꿈치 각도 (12/1 밤)'.
  - The game report: C. Woohyun Song asked for the scores and the counted and turned-down reps to be made larger.
  - The detailed report: head B, 자세 분석 B, 경기 유형 C (Woohyun Song asked for units on the numbers), 운동 분석 A, 성과 B, 변화 A and 코치 한마디 A (Woohyun Song asked for a line the character would really say, not only its name).
  - The form analysis screen: 잘한 점 A, 10초 구간 B and 앉은 깊이 A. For 엉덩이 각도 none of the first three options was chosen; Woohyun Song chose E from the new ones drawn after.
  - The added scope was Woohyun Song's decision: the merged hold report, 팔꿈치 각도 A, 30° as the bound for '비슷하다', and the arcade hold result's link made a button.
- **Where the spec came from:** Claude on claude.ai wrote SPEC v1.0 to v1.2 from Woohyun Song's decisions. It is the claude.ai project document `report-redesign-spec.md`.
  - Claude set the coach line's rules and sentences, and Woohyun Song accepted them as the spec.
  - v1.2 carries PM 한상우's approval (12/1 21:00: A20, due 12/4).
  - Two things were added after it. Claude found that the trend chart's mean line is an existing feature and kept it in; making the screenshots by code was Woohyun Song's decision.
- **Planning:** Claude Code (Claude Opus 5.5) did the work before any code.
  - It checked that the new worktree `C:\dev\swpp-a20` is the harness's root (the edit hook allowed and blocked paths there as expected).
  - It added the local steps A20 and A20.2 and the exception lines for 송현우's files, and recorded them in `progress.md`.
  - It read SPEC v1.2, `INDEX.md`, the originals and the screens' code, and reported SPEC 8's items: where the preview card's values come from, the widgets that change or go, the coach line function, the angle windows, the hold report's character, styles and icons, the tests that break, and the commit order.
- **The code and tests:** Claude Code wrote all of it, in seven commits.
  - `2f74e05`: `lib/widgets/report_parts.dart` (the shared parts) and eight text styles.
  - `4a90f02`: `lib/services/feedback/report_coach_line.dart` (the coach line rules, SPEC 3.7) and `ReportHighlightKind`.
  - `13f0d1d`: the phase 1 review fixes.
  - `62d9b39`: the game report (score row, one-row story card, the preview card fed by the detailed report's own view model, the best chip) and the arcade hold result's full-width button.
  - `722114f`: the detailed report and `lib/widgets/report_charts.dart`; the pentagon, the tabs, the average bars and the old trend painter removed.
  - `f8f9ef5`: badge lines kept whole (found in the screenshots).
  - `cc9861f`: the phase 3–4 review fixes.
- **Screenshots:** Claude Code rendered the PR's four screenshots from the branch's widgets with a temporary capture test kept in the scratchpad (the app's fonts and Material icons loaded, made-up data, weight 70 kg) and split the detailed report with PIL.
- **Review:** the `reviewer` subagent ran five times on the code before the notes (item d); every phase ended with APPROVE, the last on `cc9861f`. One reviewer could not report while its own background test run was waiting; it was stopped and a new one, told to run in the foreground, re-reviewed the fix.
- **Not done by AI:**
  - PM 한상우 approved the scope and the split on 12/1.
  - Woohyun Song decided the items in item e and did the phone check (SPEC 7, PR 1's items, 2026-12-02: no problem).

### b. Prompt history (representative; the input prompts are in the Prompt Log)
- [Woohyun Song, 12-01] "A20 작업을 시작해. 리포트 화면들(게임 리포트, 상세 리포트, 자세 분석 화면, 버티기 리포트, 아케이드 버티기 결과의 리포트 버튼)을 확정 시안대로 다시 그리는 일이야. PM 상우가 12/1에 범위를 승인했고 마감은 12/4(금)야."
- [Woohyun Song, 12-01] "아직 없으면 코드는 쓰지 말고 그렇다고 보고해."
- [Woohyun Song, 12-01] "버티기 쪽은 PR 2로 옮겨. PR 1이 버티기 파일을 건드리지 않게 하려는 거야."
- [Woohyun Song, 12-01] "앱이 이미 쓰는 방식이라 그게 더 어울려. 직접 그리지 마."
- [Woohyun Song, 12-01] "새 글자 스타일은 기존 스타일과 값이 같으면 새로 만들지 말고 기존 것을 써. 더한 스타일 목록은 PR 본문에 적어."
- [Woohyun Song, 12-02] "다시 한 번 확인해봐"

### c. What AI did well
- **No new calculation for the preview card:** its three values and changes come from the same `FeedbackViewModel` the detailed report uses, with the same store and profile. The reviewer confirmed `previewOf` uses `scoreChange`, `validReps − meanValidReps` (as `rowsOf`) and `axisChange`, rounded as the report's chips are.
- **Others' tests kept their meaning:** P14/P15 tests were changed only where SPEC removed a shape (the pentagon, the tabs, the average bars, the old link); the values, words and taps they checked are still checked. The reviewer checked each edited test.
- **Rendering the screens found a defect the tests missed:** a badge line broke inside a word ('없 / 이'). The badges now keep words whole like the coach lines (`f8f9ef5`).
- **Only eight new text styles:** every other size of the designs reuses an existing style of the same family, size and weight; the reviewer parsed every style in `app_theme.dart` and found no duplicate.
- **#131 waited for:** no code was written until `origin/main` had #131's merge, as the user asked, and the branch then followed it with `--ff-only`.

### d. Hallucinations / errors
- **Design doc changes missed again:** phase 1's run 1 had a Major for no Design doc changes entry, the takeaway of A18. The entry was then kept with each commit.
- **A chart rule changed without approval:** the trend chart's top tick was three steps of tens (at least 30) instead of SPEC 3.6's "rounded up to ten, at least ten". It was a coding choice recorded in Decisions but never asked; the reviewer's Major sent it back to the spec as written (`cc9861f`).
- **A layout test that could not fail:** seven dates under the trend chart overlapped at 320 (at 1.0 too). The "nothing overflows" test checked `takeException()`, which a `CustomPainter` never raises. A painter test of the names' rects now checks it.
- **Text cut at 320 × 1.3:** the ink head band cut the date (shown nowhere else), and a section title's line wrapped (phase 1 Major and Minor). At 2.0 and 320 the head band, the section titles and the pace row overflowed in the screen tests; they now shrink to fit and keep whole words.
- **A background test run read half-edited files:** a full run of commit 1 kept going while commit 2's files were being edited; it was stopped, commit 2's files were set aside, and commit 1 was run again.
- **The formatter run too wide, a fifth time:** `dart format lib test` rewrote ten files outside A20. They were reverted before the commit.
- **Shell escapes again:** Python edits through Bash heredocs left `\'` in two test names (caught by `flutter analyze`) and a heredoc with a full-width space failed to parse; the scripts moved to files.
- **Test fixtures that did not mean what they said:** the "late" pace fixture produced a steady pace, and a push-up fixture with no reps still measured arm balance from its samples, so its score was not empty. The failing tests showed both.
- **A local coverage run against this PC's rule:** started for the notes and stopped; coverage comes from CI.
- **A screenshot with a transparent background:** the capture test drew the arcade hold result without the `Scaffold` that paints its background in the app (`hold_stage_screen.dart`), and the split script's RGBA → RGB turned the 430,109 transparent pixels black. The image was checked by eye on a white viewer, where it looked right. The user saw it black on GitHub after PR #132 opened. Fixed in `628f5e1`: the capture uses the app's parents, and every saved PNG's alpha is checked. Cost: one docs commit, a CI run and the PR body's links.

### e. Prompt revisions
- **The screenshots:**
  - Before (SPEC 9): "스크린샷은 세션이 폰에서 직접 찍어 `docs/images/testing/<작업>/`에 커밋하고, …"
  - After (the start prompt): "PR 본문 스크린샷은 폰으로 찍지 말고 코드로 만들어 넣어. 명세 9절의 "폰에서 직접 찍어"는 이 지시로 바뀌었어. 폰 연결도 요청하지 마. 방법은 A18 마무리 때와 같아."
  - Why it worked: A18's revision carried over: no device, made-up data, and the renders found the keep-all defect before the phone check.
- **The hold coach line:**
  - Before (SPEC 3.7): "버티기 리포트의 `metrics.coachLine`은 범위 밖이라 그대로다." against SPEC 5.6, which changes it.
  - After: "3.7절과 5.6절이 다르게 적힌 곳은 5.6절이 맞아(명세 실수). 계획대로 가."
  - Why it worked: the plan report named the conflict and which section it would follow, so the answer was one line.
- **The PR split:**
  - Before (SPEC 0): if split, PR 1 is sections 2–3 (with 2.1) and PR 2 sections 4–5; the coach line rules and the highlight kinds of both reports would have gone in with the detailed report.
  - After: "버티기 쪽은 PR 2로 옮겨. 옮길 것: ReportCoachLine.hold, HoldMetrics.coachLine 변경, HoldMetrics 성과 종류. 아케이드 버튼(hold_stage_result.dart의 HoldReportLink)만 PR 1에 둬."
  - Why it worked: it named the files, so the harness step A20 could drop the four hold files and A20.2 take them; PR 1's guard now refuses any edit of the hold report.

### f. Manual fixes and why
- **Code:** none. No code was edited by hand, so there are no manual-fix markers.
- **Prompt Log:** the export before the push (`2026-12-02_feat-iter5-report-redesign.zip`, one session, re-scan passed) gave six prompts. The client's injected `<browser_instruction>` notice in front of the first one was cut by hand, as in A15, A18 and A19, and the cut is noted in the log.

### Takeaway
- A chart's layout needs a test of its drawn rects; an overflow test cannot see a painter's overlap.
- Ask before changing a value the spec states, even when the change reads better.

## A20 PR 2 `feat/iter5-report-redesign-2` – 리포트 다시 그리기 (자세 분석 화면 · 버티기 리포트, and two follow-ups to the detailed report; the same Unexpected task, local step A20.2; PR 1 is #132), 2026-12-02

### a. Where AI was used
- **The code and tests:** Claude Code (Claude Opus 5.5) wrote all of it, in thirteen commits on top of a merge of PR 1's branch (the eleventh, `7d3fb3a`, rewords two comments after the follow-ups' review; the twelfth, `c0fa3b2`, fixes the automatic Codex review's finding; the thirteenth, `0ae8a4d`, states its known limit in a comment); `main` was merged in at `f3720c9` after PR 1 merged.
  - `ec67316`: `lib/services/feedback/rep_bottom_angles.dart` (each counted rep's bottom hip or elbow angle from the stored samples) and the `FormFeedback` fields the screen draws.
  - `088c14f`: the form analysis screen (잘한 점 cards, 10초 구간 rows, depth bars, the hip and elbow figures) and `lib/widgets/report_figures.dart`; the old line charts and their panel removed.
  - `4339e02`: `ReportCoachLine.hold` (SPEC 5.6) and the hold highlights' kinds.
  - `d26992e`: the hold report redrawn with PR 1's parts.
  - `93e4e60`, `8d7efe4`: the two reviews' fixes. `0696a67`: whole words in the notes (found in the screenshots). `eec2806`: the re-review's test for the round span ends.
  - After the user's phone check, two decisions of the user (12/2, acted on first and reported after): `06431eb` leaves out the parts of the form score an exercise never measures (a squat's 좌우 균형), and `3e6fcde` takes tempo out of the form score, its report row and the coach line. Claude Code added the exception lines for 송현우's `report_metrics.dart` and its test: the reason the user gave for taking tempo out, and one more sentence for `ReportAxis.appliesTo` (decision 1), which the user had not worded. Woohyun Song chose on 12/2 to keep that sentence, after the reason as worded.
- **Screenshots:** Claude Code rendered the seven images (the seventh, the detailed report's top after 12/2, with PR 1's capture data) from the branch's widgets with a temporary capture test in the scratchpad (PR 1's method, made-up data close to the boards' numbers) and cut each long screen at a grey gap with PIL; every PNG's alpha was checked (PR 1's lesson).
- **Review:** the `reviewer` subagent ran twice on PR 2's phases (both CHANGES_REQUESTED, item d), once on the fixes (APPROVE on `0696a67`, two Minors fixed), once on the notes and images (APPROVE on `15d312c`, five note Minors fixed), on the 12/2 follow-ups (CHANGES_REQUESTED for the score example, item d) and their fixes (APPROVE on `e376084`), before the push (CHANGES_REQUESTED: two prompts missing from the Prompt Log, item f, then APPROVE on `efee8b1`), and on the Codex fix (CHANGES_REQUESTED: the cards' known limit, item d; then APPROVE on `02462bd`). Every brief told it to run in the foreground; the re-review's brief also told it to run on an exported copy while the screenshots ran in the worktree (item e).
- **Not done by AI:**
  - PM 한상우 approved the scope on 12/1.
  - Woohyun Song approved the widened exception line (item e), did the phone check on 12/2 and decided the two follow-ups from it. The phone check of PR 2 and the follow-ups passed (Woohyun Song, 12/2, a build of `e376084`).

### b. Prompt history (representative; the input prompts are in the Prompt Log)
- [Woohyun Song, 12-02] "사진 확인했어. 격자는 코드대로가 맞으니 그대로 둬. 폰 캡처는 필요 없어. CI 커버리지 옮기는 것과 PR 2 계속 진행해."
- [Woohyun Song, 12-02] "#132는 CI test 끝났어"
- [Woohyun Song, 12-02] "템포는 인정된 회의 평균 하강 시간을 0.25초(0)~0.6초(1)로 재는데, 스쿼트는 깊이 0.25부터 인정 깊이 0.75까지, 곧 내려가는 동작의 가운데 절반만 재. 그래서 폰에서 해 본 스쿼트 판은 전부 '부족'이었고, 코치 한마디도 매번 "천천히 앉아 보자"로 나왔어."
- [Woohyun Song, 12-02] "종목이 재는 항목인데 이번 판에 값이 없을 때는 지금처럼 빗금과 '측정 안 됨'을 그대로 둬."
- [Woohyun Song, 12-02] "codex review 온 거 확인해봐.
최종 codex review 남기는 걸 PM이 하는 거지만,이미 자동으로 온 코덱스 리뷰에 대응하지 않을 이유는 없어. 진짜 문제인지 확인하고, 문제가 있다면 수정해"
- [Woohyun Song, 12-02] "예외 문구 넓힌 건 그대로 가도 돼. PM 승인 범위(UI 변경에 필요한 만큼) 안이야. Exceptions 줄에는 "기존 계산은 바뀌지 않고, 자세 분석 화면이 그릴 값을 넘기기만 함"이 드러나게 적어 줘. PR 2 계속 진행하고, 스크린샷까지 끝나면 PR 2 폰 확인 목록(명세 7절 중 PR 2 해당분)을 정리해 줘."

### c. What AI did well
- **New figures from data already kept:** the hip and elbow angles at each rep's bottom come from the samples the report already stores, split by rep; no new measurement and no storage change. The reviewer checked both figures' joints, wedge, arc, head and label against the boards' SVG.
- **The hold numbers untouched:** the reviewer found `holdStarTimes`, the time line's words, the date and `xOf` byte-identical, and every shown hold value from the same expressions; only the look, the chart and the coach sentence changed.
- **The score change checked on the real code:** one squat record (20 counted, each 0.34 s down) was run through the code before and after taking tempo out: 79 → 86, and its coach line moves from '… 천천히 앉아 보자.' to '… 이 자세 그대로 다음 판도 가 보자.' Every place that shows a form score (the head, the recent mean, the trend) works it out again from the stored record with one function, so earlier battles follow; a test pins it.
- **One decision per commit, each passing alone:** the two follow-ups were split into `06431eb` and `3e6fcde`; the first was built with tempo still in, and each passed analyze and the full suite (6085, 6086).
- **PR 1's parts reused:** the hold report is built from `ReportScorePanel`, `ReportStatTile`, `ReportBadgeCard`, `ReportTrendChart` and `ReportCoachBubble`; one field became optional (the tile's icon) and no new text style was needed.
- **The exception line kept honest:** when the view model also passed the deepest rep and the reps' depths, the line that named only the bottom angles was reported to the user with the fields and the fact that no calculation changed, before the PR (item e).

### d. Hallucinations / errors
- **PR 1 code that broke on a new input:** the trend chart's top took `reduce(math.max)` on a `List<num>` holding doubles, a runtime type error. PR 1's tests and its screen pass whole numbers; the hold report's seconds found it (`d26992e`). It never reached `main`.
- **A screen-reader node merged with its neighbour:** PR 1's score chip was read inside the tag's words ('HOLD SCORE …'); the hold report test found it, and the detailed report uses the same panel (`d26992e`).
- **SPEC's acceptance items left without tests, twice:** phases 5–6 had one Major for tests SPEC 6 names (the left-arm and uneven elbow sentences) and phases 7–8 two (the first record's words with the rising and trophy badges; the hold report at 320 × 1.3).
- **Design doc changes missed a third time:** phases 5–6 had a Major for no PR 2 entry, and the next review found a wrong commit credit and two missing lines.
- **A figure tested only at the design's numbers:** at mean elbow angles from about 125° the head rose above the figure's box over the verdict line; a counted push-up can bottom out there. The person now shrinks toward the hand (`93e4e60`).
- **The keep-all defect again:** the angle notes broke inside a word ('앉을수 / 록'), the same defect PR 1 found in the badges; found again in the screenshots, not the tests (`0696a67`).
- **A commit message that named the AI tool:** the message for the designs-and-spec note named it, against the repo's rule. The auto-mode permission check blocked the command twice before anything ran; the message was rewritten and every PR 2 commit message checked clean.
- **A removal path the safety check could not resolve:** a scratch folder was to be removed through a path with `..`; the check stopped it (nothing existed there to delete) and the capture ran into a new folder.
- **A score example whose coach line was not checked:** the first example (74 → 81) said its coach line changed; the record had two turned-down reps, so the line names that issue at both commits and the tempo sentence is never said. The reviewer ran it and found it; the example now uses a record with none turned down, checked at both commits (79 → 86), with its arithmetic.
- **A left-right sentence that could contradict the numbers beside it:** the elbow section put the analyzer's verdict (every working sample) beside each arm's mean of the counted reps' bottom angles. No test or reviewer caught that two sources sat side by side; the automatic Codex review on PR #133 did. Fixed in `c0fa3b2` for that sentence: it is said only when the shown means agree with it. Codex's own suggestion, the verdict from the means, was not taken: it would have contradicted the 잘한 점 card and the 좌우 균형 part, which keep the analyzer's verdict. My first notes called the finding fixed; the reviewer then showed the same screen's arm-balance cards can still point another way than the means in a rare round. Closing that would change an existing calculation or SPEC 4.5, so Woohyun Song chose (12/2) to keep it as a known limit, stated in the notes, the PR and the reply.
- **A note about my own brief:** item e first said the phase 5–6 reviewer was not told to run in the foreground; its brief did say so. The final review asked for the quote, which showed the mistake.
- **Shell escapes and colour checks in tests:** a Bash heredoc failed to parse again (the script moved to a file), and a test compared `Paint.color` with a constant `Color`, which differ in their float channels; the test now compares 32-bit values.

### e. Prompt revisions
- **The exception line:**
  - Before (the local A20.2 line): "코치 한마디를 규칙 함수의 조각 목록으로, 엉덩이·팔꿈치 회 바닥 각도 넘기기만, 기존 계산 그대로".
  - After (Woohyun Song): "예외 문구 넓힌 건 그대로 가도 돼. PM 승인 범위(UI 변경에 필요한 만큼) 안이야. Exceptions 줄에는 "기존 계산은 바뀌지 않고, 자세 분석 화면이 그릴 값을 넘기기만 함"이 드러나게 적어 줘."
  - Why it worked: the report named the file, the two fields and that no calculation changed, so one answer settled both the harness line and the PR's wording.
- **The automatic Codex review:**
  - Before (the PR 1 instructions, kept for PR 2): "Codex 리뷰는 PM이 마지막에 직접 돌려. 봇 결과에는 대응하지 말고 "@codex review"도 요청하지 마."
  - After: "최종 codex review 남기는 걸 PM이 하는 거지만,이미 자동으로 온 코덱스 리뷰에 대응하지 않을 이유는 없어. 진짜 문제인지 확인하고, 문제가 있다면 수정해"
  - Why it worked: it kept the PM's final review where it was but let the automatic review's finding in. That finding was a real inconsistency that no test and no reviewer run had caught (item d), and "진짜 문제인지 확인하고" asked for a check before a fix, which is why its suggested fix was weighed and not taken.
- **The reviewer's brief (Claude Code's prompt to the subagent):**
  - Before (phases 5–6): "IMPORTANT: run every command in the foreground; do not start background tasks. If the full test suite would take too long, run only the changed test files and say so."
  - After (re-review): "please do NOT run flutter in the worktree. Export the commit instead … all in the FOREGROUND."
  - Why it worked: the first brief said how to run but not where; the reviewer chose an export only because the worktree then held uncommitted work. Naming the place let the screenshots run in the worktree at the same time without two `flutter test` runs sharing one build folder.

### f. Manual fixes and why
- **Code:** none. No code was edited by hand, so there are no manual-fix markers.
- **Prompt Log:** the export before the push (`2026-12-02_feat-iter5-report-redesign-2.zip`, one session, re-scan passed) gave nine entries. The client's injected `<browser_instruction>` notice in front of two prompts and the context summary the client sent when the conversation was compacted were cut by hand (not the user's text). Two prompts the user typed while the agent was working (03:35, 03:58) were not in it: the extractor reads only ordinary prompts, and the session keeps these as queued messages. The pre-push review found the gap; they were added by hand from the redacted export. Both are noted in the log. A second export after the Codex fix added the 13:06 prompt, so the section has eleven entries.

### Takeaway
- Turn SPEC's acceptance list into tests before the first review; both PR 2 reviews stopped on tests SPEC named.
- Test a figure at the ends of its input, not only at the design's numbers.
- Check a score's rule against how the phone measures its input: tempo assumed a whole descent and got the middle half.

## A23 `feat/iter5-coach-previous` – 이야기 듣기 '이전' (assigned by the PM 12/2, scope corrected 12/3), 2026-12-03

### a. Where AI was used
- **The hand-off:** the local `.claude/design/a23-a24/SPEC.md` v1.1 (sections 0–3 and 8–11 for A23) and its design bundle (`design/A23*.dc.html` with PNGs), not committed. As the spec records, the designs are the confirmed page "A23 이야기 듣기 ‹ › · A24 튜토리얼 운동일지 장 · 확정 (12/3)" of the canvas "GymRats 메인 메뉴 시안", and the spec was written for two sessions running at once (A24 in another worktree).
- **Planning:** Claude Code (Claude Opus 5.5) made the branch from `origin/main` `7070e24`, added the local A23 step (`ownership.json`, n 28), read the spec, the designs and the coach code, and reported SPEC 11's items before any code: the names `back()`, `canGoBack`, `canGoNext`, the one existing test that breaks, the commits, the screenshot method, the note TODOs it could fill from GitHub and five questions (Prompt Log, 12-03).
  - Two differences from the designs were reported, not changed: the app's past page dots are `textMuted` (the designs, also the 'current' board, draw them `border`), and the end row's gap is 10 in the app (8 in the design, taken).
- **The code and tests:** Claude Code wrote all of it in four commits.
  - `cfe1dd4`: `CoachViewModel.back()`, `CoachState.canGoBack` and `canGoNext`, and `tap()` going on from an answered question.
  - `24b724e`: ‹ › beside the dots, the end row's ‹, the answered question's hint and next mark, and 건너뛰기's 48 tap area.
  - `db93ca5`: 8 at the end buttons' sides, so 상세 리포트로 fits whole at 360 (found in the screenshots).
  - `1937245`: the reviewer's two Minors.
- **The notes' TODOs** (`cc579f2`): Claude Code read the CI comments of PRs #90, #92, #91, #97 and #133 with `gh` and copied their per-layer coverage into the A4, A5, P16, P8 and A20 entries; the user's answers closed the rest (item e).
- **Screenshots:** Claude Code rendered the five scenes from the branch's widgets with a temporary capture test in the scratchpad (A20's method).
- **Review:** the `reviewer` subagent reviewed `cfe1dd4` and `24b724e`: APPROVE with two Minors, fixed in `1937245`. A second run on `db93ca5` to `64e93de`: CHANGES_REQUESTED, one Major and one Minor (item d), fixed in `2007fde` and the notes commit after it.
- **Phone-check fixes** (the user's three, 12/3, 선조치 후보고): Claude Code read the code, reported a short plan, then wrote the fixes and their tests in `a9d2398` (pace card zeros), `61d99df` (the coach's fixes in 반말, `CoachFix` and `CoachVoice.command`) and `0475155` (변화 table names), and rendered the four changed scenes. In the plan it reported that the eleven turned-down reasons' fixes also reach the coach's lines in '-요' and proposed 반말 versions of them, and that the 변화 table is in `report_charts.dart`, not `feedback_screen.dart`. The reviewer: APPROVE, one Minor, fixed in `ddad0b3`. After seeing the eleven sentences in a table, the user joined kneesDown's two into one, then hand_width's; Claude Code changed them with their tests in `f60a863` and `dd688e1`, the table now one sentence per code.
- **CI and Codex:** PR #135's CI on `bde8050` passed with all four coverage targets met (the testing notes); the automatic Codex review on `bde8050` had no findings.
- **Not done by AI:**
  - PM 한상우 assigned A23 on 12/2 and corrected its scope on 12/3.
  - Woohyun Song answered the plan's five questions (the console numbers, the A15 phone check, the P16 manual fixes, who made the A12 designs, the 48 tap areas) and decided 건너뛰기's 48 tap area. Woohyun Song did the phone check (SPEC 8, 2026-12-03 about 2:34, Galaxy S26+, cable out: items 1–6 normal) and found the three minor problems fixed after it; the user wrote the seven 반말 sentences and decided that the ending follows '-라' too (사용자 결정 12/3); after a table of the eleven turned-down sentences, the user kept ten and joined kneesDown's two into one, then replaced hand_width's two with one sentence. Woohyun Song did the phone re-check (2026-12-03 about 3:20, Galaxy S26+, cable out, a build of `e72e552`: the four fixed scenes normal); the two joined sentences came after that build and are checked by tests.

### b. Prompt history (representative; the input prompts are in the Prompt Log)
- [Woohyun Song, 12-03] "이번 세션에서는 Iteration 5의 A23을 한다. PM 상우가 12/2 밤에 나(송우현, g1fted13)에게 배정했다. … **범위 정정:** 처음 배정 문구는 "게임 리포트로 돌아가는 뒤로가기"였지만, PM이 12/3 0:59에 정정했다."
- [Woohyun Song, 12-03] "계획 확인했어. 이대로 코드 시작해. 질문 답은 아래와 같아. … 5. ‹ › 누르는 영역: 네 제안대로 그림은 지름 40, 누르는 영역은 48로 해. … 코치 화면 테스트에 androidTapTargetGuideline 검사(meetsGuideline)를 넣어."
- [Woohyun Song, 12-03, a choice in a question] "건너뛰기도 48로 (권장)"
- [Woohyun Song, 12-03] "폰 확인 중 사소한 문제를 찾았어. A23 PR에 커밋을 나눠 같이 넣어(선조치 후보고, 12/3). … 끝말 규칙: 지금은 '-다!'에만 캐릭터 끝말이 붙어(exclaim). 명령형 '-라'에도 붙게 해서 '…내려가라범!'이 되게 해."

### c. What AI did well
- **One rule for both buttons:** `canGoNext` is exactly "a tap on the dialog box does something", so ›, the box's button state and the next mark all read the same value; the answered question needed one change in `tap()` and none in the picking code, which still saves only while the choices show.
- **Nothing saved twice, checked:** the test counts the fake store's writes and clears across going back to the question, trying to pick again and going on twice.
- **The 48 tap areas without moving anything:** the squares stick out of the circles by 4 on every side and the row starts 4 higher, so the circles, the 18, 14 and 4 gaps and the row's height stay as designed; the test checks the circles' places and that no square reaches the box.
- **A pre-existing gap brought to the user:** the guideline check failed only on 건너뛰기 (44, unchanged since A10); it was asked as a question with both ways, not fixed or skipped quietly.
- **Scope kept:** a required `onBack` broke `coach_parts_test.dart`, which A23 may not edit; making it optional kept the change inside A23's files.
- **A table that cannot miss a new code:** the test reads `form_analyzer.dart`'s `code:` values from its source, so an issue added later fails the test until the coach has a sentence for it.
- **Two things outside the request, reported first:** the eleven turned-down reasons also reached the coach in '-요', and the table the user named was in another file; both went into the plan report before any code.
- **A claim checked against the code:** after kneesDown, the user expected every code to end with one ending; hand_width, from the user's own seven, still had two. It was reported, not changed, and the user joined it.

### d. Hallucinations / errors
- **Two of my own tests were wrong at first:** one counted one tap too few to reach the third line, another checked the end before it had typed out. Both failed on the first run and were corrected before the commit; the code was right.
- **Comparing lines that are rebuilt:** two tests compared the answer line with `==`; `CoachScript.answer` builds a new line each time, so equal text failed. They compare the text now.
- **A layout fault the tests did not catch:** with the new ‹ in the end row, 상세 리포트로 shrank to 74 % (84 of 113). Every test passed; the screenshot showed it. Fixed in `db93ca5` with a test that the words fit whole at 360.
- **A capture that drew squares:** the first screenshots showed every icon as a box because the capture test loaded the app's fonts but not the Material icon font. A capture fix only; the app was right.
- **The reviewer's two Minors:** the end row's ‹ kept an ink edge when it could not be pressed (reachable only without `onBack`), and a test comment said a tap showed more than it could.
- **A forbidden word in the testing notes, again:** the A23 testing entry named the spec by its folder path, which the post-push word check flags; the same mistake needed `7a1d46c` before. The second review found it before the push; the entry now says `a23-a24/SPEC.md`.
- **A test branch that could stop running quietly:** the stage-without-`onBack` test checked the end row only inside `if (state.ended)` and never asserted the end was reached (second review, Minor; `2007fde`).
- **A shell script that did not parse:** the TODO script was first sent inside a Bash heredoc and failed to parse; it was written to a file and run from there, as in A20. In the phone-check fixes a heredoc script lost its backslashes and failed to match the test text, so it was also moved to a file.
- **A fix that would have said what the analyzer did not:** the first `CoachFix.of` gave the coach's sentence even when the issue had no fix, which broke 'an issue without a fix keeps to one page'; it now says nothing without a fix.
- **A test that measured against the wrong line:** the first table test compared each name's height with the head row's '항목', which uses another style; it now lays the name out on one line and compares with that.
- **The reviewer's Minor:** no test kept a zero slice's floor grey in the marked part of the round (`ddad0b3`).
- **A capture without the headline font:** the first report screenshots drew the section titles in a fallback font; the capture loads `BlackHanSans` now. A capture fix only.

### e. Prompt revisions
- **The scope:**
  - Before (the PM's first wording, quoted in the user's prompt): "게임 리포트로 돌아가는 뒤로가기"
  - After (the PM, 12/3 0:59, quoted in the same prompt): "'이전'을 누르면 바로 앞 캐릭터 대사를 다시 들을 수 있게, 기존 '다음' 동작은 유지, 첫 대사에서는 '이전'을 누를 수 없게."
  - Why it worked: the corrected wording named the three rules a test can check (back one line, next unchanged, off on the first line), and the spec's section 1 grew from them.
- **The A12 TODO:**
  - Before (SPEC 9): "디자인 시안과 SPEC v1.1은 claude.ai의 Claude가 캔버스에 그리고 썼고, 사용자가 시안을 골랐다"로 채운다.
  - After (Woohyun Song): "명세의 한 줄 대신, A11 항목처럼 "Who made them"을 아래 내용으로 써. 한국어 인용은 그대로 두고 나머지는 영어로."
  - Why it worked: the user gave the rounds, the choices and their quotes, so the entry records who decided what instead of one line that only names the tool.
- **The tap areas:**
  - Before (my plan): "제 제안은 그림은 40 그대로 두고 누르는 영역만 48로 잡는 것입니다."
  - After (Woohyun Song): "… 누르는 영역이 대화창의 누르는 영역과 겹치지 않는지 확인하고, 코치 화면 테스트에 androidTapTargetGuideline 검사(meetsGuideline)를 넣어."
  - Why it worked: asking for the guideline check, not only the sizes, made the test look at the whole screen, and that is how the old 44 건너뛰기 was found.
- **The two-sentence fixes:**
  - Before (my plan report, and the user's first hand_width): "무릎을 펴고 발끝으로 버텨라 / 힘들면 횟수를 줄여라"; '손을 어깨보다 조금만 넓게 짚어라범! 너무 넓으면 어깨에 부담이 커진다범!'
  - After (Woohyun Song, 12/3): "한 문장으로 합쳐서 끝말을 한 번만 붙여: '무릎을 펴고 발끝으로 버티고, 힘들면 횟수를 줄여라범!'", then "hand_width도 한 문장으로 합쳐 줘: '어깨에 부담이 가지 않게 손을 어깨너비보다 조금만 넓게 짚어라범!' 고칠 점 문장은 모두 끝말이 한 번으로 끝나게 하는 거야."
  - Why it worked: the second prompt stated the rule, not only the case, so the table became one sentence per code and the test checks that no fix has a second sentence.
- **The ending rule:**
  - Before (A9 spec 1, as `CoachVoice` documents it): "The ending follows only a sentence that ends in '다'"
  - After (Woohyun Song, 12/3): "명령형 '-라'에도 붙게 해서 '…내려가라범!'이 되게 해. exclaim처럼 '라'로 끝나는지 확인하는 함수를 하나 더해."
  - Why it worked: it named the new ending, an example and the check to add, so `command` mirrors `exclaim` and the A9 rule test changed in one place. Wiki Requirements 5.6's A9 wording is for 상우 to align in P26.

### f. Manual fixes and why
- None: no code was edited by hand in this step, so there are no manual-fix markers.

### Takeaway
- Look at the screen, not only the tests: a fitted label can shrink without any test failing.
- Check a rule on the whole screen (`meetsGuideline`), not only on the new widgets.

## A24 `feat/iter5-tutorial-archive` – 튜토리얼 운동일지 장 (assigned by the PM 12/2, due 12/4; run at the same time as A23 in a second worktree), 2026-12-03

### a. Where AI was used
- **The plan:** Claude Code (Claude Opus 5.5) read SPEC v1.1 sections 0 and 4–11, the six `A24*` designs and the tutorial, home and journal code. It added the local step A24 (n 29) and two exception lines for 송현우's `tutorial_viewmodel.dart` and its test. Its plan report then listed where the spec, the originals and the current app differ (the phone size, the screen-reader name, the 11.28 day's word, the avatar, the system bars). It also asked one question: the original's phone corners and tags, or the game page's parts.
- **The code and tests:** Claude Code wrote all of it, in seven commits.
  - `9271eb7`: `lib/widgets/tutorial_archive.dart` (the picture: three phones, the arrow, the tags; home and the journal's two tabs drawn from the app's widgets and fixed sample data), a width value for `TutorialScreenshot`, the game page's tag made public, and `test/widgets/tutorial_archive_test.dart`.
  - `dce895b`: `TutorialStep.archive`, `pagesFor` and `positionOf` in `tutorial_viewmodel.dart` (telemetry code unchanged), the page's words and section name, its picture and board size, the help screen's label and dots, and the changed tests.
  - `fa4993f`: the test that could not fail removed (review run 1).
  - `2b452da`, `e598ef3`, `2489a89`, `58af32c`: the four section chips (SPEC v1.2 4.1): `TutorialSection` and `HelpRules.sectionOf` / `sectionLabel`, `_SectionChips` in `help_screen.dart` with one shared text scale on a large system text, and their tests; then the review fixes (the labels kept at 15 where they fit; the journal tabs' `logTab` instead of a letter spacing set in the screen; a doc comment and a token).
- **Screenshots:** Claude Code rendered the three images from `HelpScreen` with a capture test in a scratchpad package (the repo's guard refused a capture file inside `test/`), checked each PNG's alpha and compared them with `A24S`, `A24Sf` and `A24N`.
- **Review:** the reviewer subagent (Claude Code) read the diff twice: run 1 asked for changes (the new file and public API missing from the local design-doc-changes record; a test that could not fail), run 2 approved `fa4993f`. A widget importing a screen's painter was accepted and is noted in the PR.
- **Screenshots of the chips:** the five images rendered again at `58af32c`'s code, two of them new (the game page and push-up 4 / 11 with their chip on); the capture also measured each chip's drawn size at text ×1.0 to ×2.0 with the app's fonts.
- **Review of the chips:** run 3 approved `2b452da` with three Minor findings; run 4 asked for changes (a letter spacing set inside a screen, against Design Doc 2.5.1; a gap test that could not fail on the old room); run 5 approved `58af32c`.
- **CI and Codex:** PR #136's CI on `740f043` (the PM's merge of `main`) passed all seven checks with all four coverage targets met (the testing notes; [run 47025859246](https://github.com/snuhcs-course/swpp-2026-project-team-04/actions/runs/47025859246)); the Codex review the PM asked for on `740f043` found no major issues ([comment](https://github.com/snuhcs-course/swpp-2026-project-team-04/pull/136#issuecomment-7366353219)).
- **Not done by AI:**
  - PM 한상우 assigned the task on 12/2.
  - Woohyun Song chose a new page over the existing one (12/2, after comparing drafts) and decided, on 12/3, that the phones and tags follow the game page's parts, not the original.
  - Woohyun Song checked the page on a Galaxy S26+ (12/3 about 2:55, cable unplugged, a build of `fa4993f`): it shows as the spec says.
  - After that check Woohyun Song chose four chips over the two tabs (design C of three; SPEC 4.1: "시안은 세 가지였다(S 지금 탭 모양 네 칸, C 칩 네 개, N 네 칸 + 장 수). Claude는 S를 추천했고, 사용자는 C를 골랐다."), because the push-up and squat pages look alike and 다음 ran past the last page, and added the rule that a large text shrinks all four labels by one factor with at least 6 between them.
  - Woohyun Song checked the chips on the same phone (12/3 about 4:14, cable unplugged, a build of `58af32c`): the chosen chip follows the page, each chip goes to its section's first page, 다음 and 완료 where they belong, the labels on one line with room between them.

### b. Prompt history (representative; the input prompts are in the Prompt Log)
- [Woohyun Song, 12-03] "이번 세션에서는 Iteration 5의 A24를 한다. PM 상우가 12/2 밤에 나(송우현, g1fted13)에게 배정했다."
- [Woohyun Song, 12-03] "질문(폰 모서리와 이름표)에 대한 답: 명세대로 게임 소개 1장의 부품을 그대로 써. 원본의 모서리 16과 Black Han Sans 이름표는 시안을 그릴 때 생긴 차이라 따르지 않아. 같은 튜토리얼 안의 폰 그림 두 장이 같은 모양이어야 해."
- [Woohyun Song, 12-03] "스크린샷은 계획대로 만들고, 투명 픽셀 검사와 원본 대조 결과를 커밋 3 전에 알려 줘."
- [Woohyun Song, 12-03] "그런데 폰으로 넘겨 보니 푸시업과 스쿼트 장이 비슷해서 '다음'을 빨리 누르다 보면 맨 끝 운동일지 장을 놓치기 쉬워. 그래서 위 탭을 '게임 소개 | 푸시업 | 스쿼트 | 운동일지' 네 칸 칩으로 바꾸기로 했어. 시안 세 가지 중 C(칩 네 개)를 골랐어."
- [Woohyun Song, 12-03] "하나만 더해 줘. 글자를 키운 폰에서 줄이 넘쳐 글자를 줄일 때, 칩마다 따로 줄이지 말고 네 칩에 같은 비율 하나를 적용해서 글자 크기를 똑같이 맞춰."

### c. What AI did well
- **The app's own widgets, not a drawing of them:** the three phones use 16 of the app's widgets (home's menu rows, backdrop and character; the journal's tabs, cards, chips, day heads and rows) with fixed sample data, so the picture follows the app when those widgets change. Only the parts private to `home_screen.dart` and `history_screen.dart` were drawn again, leaving those files untouched.
- **Sample data that agrees with itself:** the 전체 tab's week (2판, 16.5회, 버티기 0회) is the 경기 tab's two battles of 11.30 (24 and 9 reps); the hold is on 11.28, the week before. Seen on 12/1, the first day reads 어제 11.30 (월) as the original does.
- **The other file's owner kept in view:** in 송현우's `tutorial_viewmodel.dart` only the page order and the position changed; the plan named the telemetry's new reading before any code (`pages_total` 24, the first 23 pages' `last_page` unchanged, closing on the squat report now skipped at 23), and a test pins it.
- **Differences found before the code:** the plan report listed where the spec and the original disagree (the phone size, the corners, the tags, the screen-reader name), so the user decided them once instead of in a review.
- **Measured with the app's fonts, not the test font:** the capture drew the chips with the app's fonts at four text sizes and showed the labels at 14.34 on a normal phone, which the tests' wider font could not show (it shrinks there anyway); measuring each label found the cause, the label style's 0.5 letter spacing.
- **A test tried against the bug it should catch:** the tightened gap test was run once on the old room formula and failed (7.00 between chips) before it was kept.

### d. Hallucinations / errors
- **Shell quoting, again:** a Python edit run through Bash turned `exercises\'` into `exercises'` in a test name, which broke the Dart file; a sed fix failed the same way, and the Edit tool fixed it. A heredoc for the notes failed to parse; the text went to a file.
- **A capture that kept the last page's state:** the second screenshot reused the first `HelpScreen`'s state, so it opened on the last page and could not find 다음. Each render now gets a new key.
- **A test that could not fail:** a 'sample data is made once' test compared a `static final` with itself. The reviewer's run 1 caught it; `fa4993f` removed it.
- **A wrong count in a draft of this note:** it said the 전체 tab's figures came from six battles; checking the sample data showed the week (from Monday 11.30) holds two. Caught before commit.
- **Chips shrunk on a normal phone:** the first chips used the counter's style, which carries the theme's 0.5 letter spacing, and charged every chip the chosen edge, so at 360 wide the four were drawn at 14.34, not 15. The capture's measurement showed it and reviewer run 3 flagged the edge; fixed in `e598ef3`.
- **A fix against the design rules:** that fix set `letterSpacing: 0` in the screen, where Design Doc 2.5.1 lets a screen change only a style's colour and weight. Reviewer run 4 caught it; `58af32c` uses the journal tabs' `logTab`.
- **Rounding in the shared scale:** at text ×2.0 the first version left 5.87 between chips, under 6; the words are now measured in the style they are drawn with and measured again after shrinking.
- **Shell quoting, a third time:** an escaped quote in a Dart test name broke again through a Python heredoc; fixed with the Edit tool.
- **Full-suite timing failures:** two full runs on `fa4993f` failed real-time tests of P12 while another worktree's build ran; the file alone and a third full run passed.

### e. Prompt revisions
- **Which wins, the spec or the original:**
  - Before (the session's opening prompt): "명세의 숫자와 원본이 다르면 원본이 맞다."
  - After (Woohyun Song, 12/3): "명세대로 게임 소개 1장의 부품을 그대로 써. 원본의 모서리 16과 Black Han Sans 이름표는 시안을 그릴 때 생긴 차이라 따르지 않아."
  - Why it worked: the first rule could not settle a spec line that names a part ("`TutorialScreenshot`과 같은 틀") against an original drawn with other numbers. The plan report asked about that one case, and the answer named the part and why, so the rest of the plan stayed as reported.
- **How the chips shrink:**
  - Before (SPEC v1.2 4.1): "글자 크기를 키운 폰에서 넘치면, 두 줄로 넘기거나 가로 스크롤하지 말고 글자를 줄여 맞춘다."
  - After (Woohyun Song, 12/3): "칩마다 따로 줄이지 말고 네 칩에 같은 비율 하나를 적용해서 글자 크기를 똑같이 맞춰. 줄였을 때도 칩 사이가 붙지 않게 최소 간격(예: 6)을 남겨."
  - Why it worked: the spec said to shrink but not which chips or how far; one factor and a least gap became two checks in the ×1.3 test, and those checks later exposed the 5.87 gap.

### f. Manual fixes and why
- **Code:** none. No code was edited by hand, so there are no manual-fix markers.
- **Prompt Log:** the export before the push (`2026-12-03_feat-iter5-tutorial-archive.zip`, one session, re-scan passed) gave six entries. The client's injected `<browser_instruction>` notice in front of the first prompt and the context summary the client sent when the conversation was compacted were cut by hand (not the user's text), and the phone's device id was redacted; all noted in the log.

### Takeaway
- Ask about the spec's named parts against the original in the plan report; one answer covered every phone and tag.
- Measure a layout with the app's fonts before trusting the test font's widths.

## A25 `feat/iter5-safety-notice` – 안전 안내 '무리는 금물!' 다시 그리기 (an Unexpected task Woohyun Song proposed on 12/3, not assigned by the PM, act first and report after; 12/3 4:27 PM에게 카톡 보고, 명시적 승인 전에 PR을 엶), 2026-12-03

### a. Where AI was used
- **The idea, the designs and the spec:** Woohyun Song saw the old notice on the phone during an online battle (12/3 1:33–1:38) and asked Claude on claude.ai for a new one. Claude drew four sketches (A–D) on the Claude Design canvas "GymRats 메인 메뉴 시안" at 1:45, with the five characters' pictures and a lime countdown inside the button, and recommended B. Woohyun Song chose A at 1:49 and said what to change (no '끙…', the drops by the face only, the line under the button kept and no count in it, a still picture, '알겠어요'). Claude then placed each character's drops by its face, made the standing characters a little smaller, moved the colors to the app's tokens and changed the AI and arcade line, and wrote the spec from the team repo's `main` code and the chosen boards (as for A11 and A12).
- **The code and tests:** Claude Code (Claude Opus 5.5) wrote all four commits. `3ad7105` adds `lib/widgets/safe_warning_picture.dart` (`SafeWarningPicture`, `SafeWarningScene`, `SafeWarningScenePainter`) and its test. `96c2b37` changes `safe_warning_dialog.dart` (words, the picture, `characterId`; the stick figure painter removed) and `versus_screen.dart` (one call passes the user's character), and updates three test files. `fb08da7` and `5e4f205` fix the review's findings (item d).
- **Checking the designs against the app first:** before any code, Claude Code painted the app's home motion at the spec's five moments with the spec's positions and laid it beside the design's PNG; the pictures matched, and the spec's drop points sat on the design's drops.
- **Review:** the `reviewer` subagent ran twice: CHANGES_REQUESTED on `96c2b37` (two Majors, three Minors, item d), then APPROVE on `5e4f205` with five Minors in the notes' wording, fixed.
- **Harness and screenshots:** Claude Code added the local A25 step and the exception line for 박진영's `online_lobby_screen_test.dart`, and rendered the three screenshots from the branch's widgets with a capture test kept in the scratchpad.
- **CI and Codex:** PR #137's CI on `7b7e950` (the PM's merge of `main`) passed all seven checks with all four coverage targets met (the testing notes; [run 47044564601](https://github.com/snuhcs-course/swpp-2026-project-team-04/actions/runs/47044564601)); the Codex review the PM asked for on `7b7e950` found no major issues ([comment](https://github.com/snuhcs-course/swpp-2026-project-team-04/pull/137#issuecomment-7369059032)).
- **Not done by AI:** Woohyun Song proposed the task, chose the design and its changes, and decided the picture's width on wider and narrower phones and the AI line (12/3). Woohyun Song did the phone check on 12/3 at about 4:00 (Galaxy S26+, a release build of `12ce059`, cable out): online, AI battle and a changed character all passed. PM approval: 12/3 4:27 PM에게 카톡 보고, 명시적 승인 전에 PR을 엶.

### b. Prompt history (representative; the input prompts are in the Prompt Log)
- [Woohyun Song, 12-03 1:33–1:38, to Claude on claude.ai, from the spec's record] "게임 시작 전에 뜨는 안전문구의 그림이 우선 별로야. 그리고 아래 적혀있는 글씨들도 마음에 들지 않아"
- [Woohyun Song, 12-03 1:33–1:38, to Claude on claude.ai, from the spec's record] "그림을 우리 앱의 캐릭터가 쩔쩔매는 (힘들어하는) 모습으로 그리는 게 더 귀여울 거 같아"
- [Woohyun Song, 12-03] "1. 넓은 폰의 그림 칸: (가)로 해. 칸은 폭을 꽉 채우고 높이 150, 캐릭터·땀·떨림(248 장면)은 가운데, 바닥선은 칸 양끝에서 16 안쪽까지야. 반대로 안쪽 폭이 248보다 좁은 폰에서는 장면이 잘리지 않게 폭에 맞춰 줄여(높이도 같은 비율). 넓은 폭(268)과 좁은 폭(예: 320dp 폰)에서 장면이 가운데에 있고 잘리지 않는 테스트를 넣어."

### c. What AI did well
- **A width question found from the phone's own screenshot:** the designs are drawn for a 360 phone (a 248 wide picture). Measuring the user's 1080 px phone capture showed the dialog's inside is about 268 there, so the plan asked how to fill it before any code; the answer also covered narrow phones (item e).
- **The spec's numbers checked, not trusted:** the app's motion at the spec's moments was compared with the designs side by side before writing code, so no position was guessed or tuned afterwards.
- **The home drawing reused:** the picture draws a frame of the home motion with the same painter home uses (`CharacterFigurePainter`, as `LobbyCharacterPainter`), so a character looks the same on both screens and no new art was added.
- **Another owner's test changed narrowly:** in `online_lobby_screen_test.dart` only the 10 lines that looked for '확인 (5)' changed, in 8 places (6 tests and 2 shared helpers), plus one comment; each still checks that the warning is up and counting from 5, or taps its button.

### d. Hallucinations / errors
- **The shell heredoc again:** a Python edit script passed through a Bash heredoc turned the Dart string's `\n` into a real line break, so the match failed (nothing was written). The script moved to a file, as in A20 PR 2.
- **Test assumptions that were wrong at first:** a "no frame scheduled" check failed because the test app itself schedules one (the test now checks for no frame callbacks); a pixel on the floor line at the 208 wide scale fell on its antialiased edge; the screenshot strip was 20 px too narrow and 8 too short for its labels. All were found by the first runs.
- **A test check dropped without a reason:** rewriting the dialog test for the new words, Claude Code removed the text-scale-2 check that the message wraps past two lines; it still held with the new words. The reviewer put it back in a scratch copy, saw it pass, and called the drop a weakened test (Major); restored in `fb08da7`. The same review found a 'fits without scrolling' check that could not fail (it measured the scroll view's own box), now `maxScrollExtent == 0`.
- **The design doc list left empty:** the new file, the new `characterId` and the removed painter were not listed under the local Design doc changes until the reviewer asked (Major, as in A2 and A4).

### e. Prompt revisions
- **The width of the picture:**
  - Before (Claude Code's plan question): "폭이 360보다 넓은 폰의 그림 칸 … (가, 추천) 칸은 폭을 꽉 채우고 높이 150, 캐릭터·땀·떨림(248 장면)은 가운데에 둡니다."
  - After (Woohyun Song): "… 반대로 안쪽 폭이 248보다 좁은 폰에서는 장면이 잘리지 않게 폭에 맞춰 줄여(높이도 같은 비율). 넓은 폭(268)과 좁은 폭(예: 320dp 폰)에서 장면이 가운데에 있고 잘리지 않는 테스트를 넣어."
  - Why it worked: the question covered only wider phones; the answer named the other side and the two widths to test, so one rule (the scene shrinks by width / 248 below 248) and two tests came out of it with no further question.

### f. Manual fixes and why
- **Code:** none. No code was edited by hand, so there are no manual-fix markers.
- **Prompt Log:** the export before the push (`2026-12-03_feat-iter5-safety-notice.zip`, one session, re-scan passed) gave six entries. The client's injected `<browser_instruction>` notice in front of two of them (02:00 and 11:24) was cut by hand (not the user's text), as in A20 PR 2; this is noted in the log.
