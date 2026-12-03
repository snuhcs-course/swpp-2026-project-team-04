# Testing notes – Iteration 5 – Woohyun Song

Per-push Results for my Iteration 5 steps, in the Testing Documentation format. The PM merges them into
`docs/testing/Testing-Documentation.md` (P26).

## Results

#### 2026-11-23 · code at commit `141c8df` · step A2 `codex/iter5-arcade-stages` (Build arcade stage rules; team order #8 before the PM's renumbering)
The arcade (P16 before the PM's renumbering) is split into five steps. A2 is the arcade's values and rules, with no
screen:
- **Data:** the 4 floors, 24 stages and 16 AI levels of the design hand-off `arcade_data.json` (version arcade-1), as
  Dart constants (`ArcadeCatalog`, `ArcadeAiLevel`).
- **Bot:** `BotOpponent` takes a `BotPace`, which `BotDifficulty` and `ArcadeAiLevel` implement. 초보, 중수 and 고수 play
  exactly as before.
- **Rules:** each floor's rule as `BattleRules`; the stars of a fight, a boss match and a hold (`ArcadeStarJudge`).
- **Progress:** the most stars per stage (`ArcadeProgress`), kept per account in secure storage
  (`ArcadeProgressStore`).

The branch starts at `origin/main` `25509ee`. Before the push, `main` moved to `ad8a6f7` (#87, push-up grading), and
I merged it in (`03edd7f`). I ran the commands from the Plan in `gymrats_app/` on Windows, on `141c8df`, without
coverage. Coverage comes from the PR's CI comment, "Tests and coverage (GitHub Actions)".

| Component | Frameworks | Target | Actual | Date | Command / Report |
|---|---|---|---|---|---|
| Model | flutter_test | 90% | 99.4% (841/846), CI on `dc5947b` (this code with `main` merged) | 11/24 | CI comment "Tests and coverage (GitHub Actions)" |
| ViewModel | flutter_test, fakes | 90% | 98.3% (1898/1930; no ViewModel changed), same run | 11/24 | same CI comment |
| Service | flutter_test, fakes | 85% | 97.5% (4796/4920), same run | 11/24 | same CI comment |
| View | flutter_test (widget) | 75% | 98.1% (11320/11542; no View changed), same run | 11/24 | same CI comment |
| API server | pytest, pytest-django, pytest-cov | 90% | not run: `server/` unchanged | 11/23 | – |

- **Tests:** `flutter test` 3908 passed, 0 failed, 10 skipped. `flutter analyze` found no issues. The skipped tests
  were already skipped on `main`, and A2 does not touch them:
  - `test/services/online/public_wss_smoke_test.dart`: a live team-server check that runs only with
    `RUN_PUBLIC_BATTLE_SMOKE`.
  - 9 recordings in `test/services/pose/pushup_error_cases_test.dart`: known push-up judge errors, each with its
    reason in `knownErrors`.
- **Count change:** A2 adds 124 tests: 115 in the seven new arcade test files and 9 in the two bot test files.
  The other 4 new tests came with `main`'s #87. Before the merge, the branch had 3904 passed on `6b6b2b4`.
- **One failed run, not from this step:** the first full run on `6b6b2b4` had one failure in
  `test/services/online/online_battle_integration_test.dart`, 'server deduplicates verdicts, rejects conflicts,
  relays only pose whitelist' (L922: `valid_reps` 0, expected 1). A2 does not touch online battles. That run was
  slow (`flutter analyze` took 150 s instead of 75 s, with another test run on this PC). The file then passed 3 times
  out of 3 on its own (59 tests each), and the next full run on `6b6b2b4` passed (3904). It also passed in the earlier
  full run on `3bf2515` (3901 passed) and in the run on `141c8df` above.
- **The bot is unchanged (spec 3):** before editing `bot_opponent.dart`, I printed `planRound` with the code at
  `25509ee` for 초보, 중수 and 고수: the rounds of seeds 1 and 7, and for seeds 0 to 499 the counts of reps, valid
  reps and deep reps, the sum of their end times and the rejected reps by reason. The printed 고수 rounds equal the ones
  already pinned in the test from `8fc6cb3`. The new tests pin these values, and they pass on the changed code. As a
  check that the pins catch a change, I set the bot's `_jitter` from 0.15 to 0.16 for one run: 7 of the 8 new tests
  failed. The 8th checks only the valid reps of an arcade level, so it does not depend on `_jitter`. Then I set it
  back.
- **The pins after the merge:** #87 maps the bot's simulated `kneesDown` misses to `insufficientDepth`, so `main`'s
  bot is no longer the one pinned at `25509ee`. I printed the same values again from an export of `ad8a6f7` (outside
  the working tree). Only the rejection reasons differ: 초보 seed 1's `kneesDown` rep is now `insufficientDepth`, and
  the `kneesDown` count of seeds 0 to 499 moved to `insufficientDepth` (초보 125 + 107 = 232, 중수 55 + 53 = 108,
  고수 42 + 57 = 99). The times, counts and depths are the same. The pins now hold the `ad8a6f7` values (`141c8df`),
  and they pass on the merged code.
- **A field the merge added:** #87 also added `BattleRules.kneeAverageEnabled`, which a floor's rules did not copy
  from their base. Fixed in `9f14b6f`. The floor test's base now turns it off, and without the copy 'fever sets its
  start, and keeps the base's other values' fails.
- **The data test catches a changed value:** for one run I changed stage 7's label '무효 2회 이하'. The test
  'the 24 stages, every field and star' failed at stage 7. Then I set it back.
- **The JSON copy:** the step's ownership covers only `test/models/arcade_*_test.dart`, so the copy of
  `arcade_data.json` is a raw string in `test/models/arcade_catalog_test.dart` instead of a fixture file. Only the line
  breaks differ from the hand-off file (checked with Python `json.loads(copy) == json.load(file)`).
- **Other checks:** `ownership_guard.py --check-diff` ok (21 files: 18 code and test files, 3 notes), run with the local harness of the time. On 2026-11-23 I also
  matched the 21 files with the A2 paths of the PM's new harness: none is outside them. Server `pytest` was not run because
  `server/` did not change.
- **Coverage:** from the CI comment "Tests and coverage (GitHub Actions)" on PR #89's head `dc5947b` (this code
  with `main` merged in `da3a039`, the entry below, and a notes commit; 2026-11-24 13:19 KST; app and server jobs
  both succeeded; [run 45324655059](https://github.com/snuhcs-course/swpp-2026-project-team-04/actions/runs/45324655059)):
  the table above; app total 98.0% (19235/19635), Other 95.7% (380/397); `flutter test` there 4034 passed,
  10 skipped, 0 failed; server 97% (157 passed). `test/screens/settings_screen_test.dart` timed out in the
  per-file coverage run, so its lines are not in the numbers (its tests ran; not an A2 file).
- **Shortfalls:** none: every layer is above its target (CI, above).
- **Manual check:** none. A2 has no screen. The arcade screens (P16) use these values.
- **Notes-only push (2026-11-23):** the PM's new harness names this step A2, "Build arcade stage rules"; these
  notes, the AI notes and the PR now use that name. The code is unchanged at `141c8df`, so the results above
  stand. The tests were not rerun for this push.

### Test cases added or changed in this step
| Layer | File | What it covers |
|---|---|---|
| Model | `test/models/arcade_catalog_test.dart` (new) | every floor, stage, star and AI level equals the JSON copy; the version and 5F; the characters are the character rig's, with the same names; the JSON's default score rules are `battleRules`; 초보 = LV 1, 중수 counts like LV 4 (combo chance 0.08 vs 0.10), 고수 has no level; six stages per floor in the order push-up, squat, plank, push-up, chair, boss; six characters fight twice each, never twice on a floor, never on their own floor, never in two fights in a row; AI LV 1 to 16 through the fight and boss stages; holds and bosses meet the floor owner; boss rounds push-up then squat; the stars of each kind; the star numbers get harder each floor; 4F's 무효 0회; lookups and range errors |
| Model | `test/models/arcade_ai_level_test.dart` (new) | 16 levels in order; `of(1..16)`, range errors at 0, -1 and 17; LV 1 has every number of 초보 and plans exactly its rounds (100 seeds); one more valid rep at both ends per level; LV 16 counts 20 to 22 in 30 s; every level stays inside its valid and rejected counts (200 seeds each); a bot takes a level |
| Model | `test/models/arcade_floor_test.dart` (new) | 1F is `battleRules`; 2F fever from 15 s; 3F combo bonus 10; 4F excellent 30; every other value (all 12) stays the default; the times multiply the base's own value; fever keeps the base's other values, incl. `kneeAverageEnabled` off |
| Model | `test/models/arcade_stage_test.dart` (new) | `HoldPose` plank and chair with their labels; `ExerciseType` is still push-up and squat; stage kinds; a hold's star times and end time; `ArcadeStars` count, cleared, lit, equality |
| Model | `test/models/arcade_progress_test.dart` (new) | the first state; a stage opens after a star in the one before; the stage to play; a floor cleared only by its boss; 5F after stage 24; all 24 cleared; star total up to 72; playing again never lowers a stage's stars; range errors; 24 counts from 0 to 3; equality; the saved form `{"v":1,"best":[...]}` and 13 broken values |
| Service | `test/services/arcade/arcade_star_judge_test.dart` (new) | fight: loss, win only, condition, KO only, all three, the boundaries n and n ± 1 of 무효 (incl. 0회), 콤보 and Excellent, a wrong second star throws; boss: R1 lost, R2 lost, both won, the excellent sum at its boundary, KO in one round only, both KO, all three; hold: each star second's boundary, ended by two warnings (17 s clears, 9 s fails), each stage's own seconds; a round from a `BattleResult`: win, KO win, loss by KO, draw, rejected reps, longest combo, excellent reps, 3F and 4F rules, no form |
| Service | `test/services/arcade/arcade_progress_store_test.dart` (new) | secure storage: writes and reads under `gymrats.arcade.<account>`, accounts apart, nothing saved, 7 broken values, a failing read; memory store; `recordStage` writes once per stage and keeps the most stars, writes nothing when the storage read fails (the saved progress stays), replaces a broken value |
| Service | `test/services/opponent/bot_opponent_test.dart` (updated) | 초보 and 중수 seeds 1 and 7 plan exactly the rounds printed at `ad8a6f7` (main before this step); seeds 0 to 499 of all three levels plan the same reps; the bot and `planRound` take an arcade level |
| Model | `test/models/bot_difficulty_test.dart` (updated) | every level is a `BotPace` and reads the same through it |

### Acceptance criteria → tests
- Data equals `arcade_data.json` (spec 9) → 'the four floors: name, owner and rule', 'the 24 stages, every field and
  star', 'the 16 AI levels', 'the characters are the rig's, with the same names'
- Stage rules → 'every floor plays push-up, squat, plank, push-up, chair, boss', 'the six characters each fight twice
  in the twelve fights', 'no character fights twice on a floor, nor on its own floor', 'no character fights in two
  fights in a row', 'the AI goes up one level per fight and boss stage, 1 to 16', 'the floor's owner judges its holds
  and plays its boss match'
- AI levels → 'LV 1 has every number of 초보', 'a level outside 1 to 16 throws', 'LV 1 plans exactly the rounds of
  초보', 'LV <n> stays inside its valid and rejected counts' (16 tests)
- 초보·중수·고수 unchanged (user's condition) → '초보 seed 1 plans exactly the same round' and the three other
  seed pins, '초보: seeds 0 to 499 plan the same reps' and the same for 중수 and 고수, the existing 고수 'seed 1 / seed 7
  plans exactly the same round'
- Floor rules → '1F plays by the default rules', '2F: fever from 15 s, the rest as by default', '3F: combo bonus 10,
  twice the default, the rest as by default', '4F: excellent 30, twice the default, the rest as by default'
- Fight and boss stars → 'a loss lights no star, whatever else happened', 'a KO win without the condition lights the
  first and third', '무효 n회 이하: n and fewer meet it, n + 1 does not', '콤보 n 이상: n and more meet it, n - 1 does
  not', 'losing R2 lights no star', 'the excellent reps of both rounds count together, from n', 'a KO in one round
  only is no third star'
- Hold stars and decision 11.1 → 'each star lights at its seconds, not a moment before', 'ended by two warnings: the
  time held so far counts (spec 11.1)'
- Progress and decision 11.2 → 'a stage opens once the one before it has a star', 'the stage to play is the first one
  with no star', 'a floor is cleared by a star in its boss match', '5F shows once the 4F boss match has a star',
  'playing again keeps the most stars of the stage (spec 11.2)', 'all 24 cleared: no stage left, every floor and 5F'
- Storage (spec 7) → 'accounts keep their own progress', 'a broken value, another version, another length or a count
  outside 0 to 3 is the first state', 'a store that fails to read is the first state', 'a store that fails to read
  keeps the saved progress: nothing is written'

#### 2026-11-24 · merge `da3a039` of `origin/main` `69b0520` · step A2: `main` merged in before the draft ends
At the user's word (2026-11-24; the prompt is logged on A4's branch, `codex/iter5-hold-plank`), `origin/main` (#86 setup timeout, #93 Google
sign-in, #94 zero points for knee push-ups) was merged into this branch first, before the steps stacked on it. No
conflict: no file changed on `main` since `ad8a6f7` is one of A2's. A2's code is unchanged at `141c8df`.

Commands, in `gymrats_app/` on Windows, without coverage (this PC's rule): `flutter pub get` (#93 added a package),
`flutter analyze`, `flutter test`.

- **Tests:** `flutter analyze` found no issues. `flutter test` 4034 passed, 0 failed, 10 skipped (2026-11-24, on
  `da3a039`; the same 10 skips as above). The bot pins pass on the merged code.
- **Other checks:** `ownership_guard.py --check-diff` OK (21 paths against `origin/main`, as before). Server `pytest`
  was not run: `server/` is `main`'s, unchanged by A2, and `main`'s own checks cover it.
- **Coverage:** PR #89's CI comment on `dc5947b` (this merge and a notes commit; [run 45324655059](https://github.com/snuhcs-course/swpp-2026-project-team-04/actions/runs/45324655059)):
  Model 99.4%, ViewModel 98.3%, Service 97.5%, View 98.1%, total 98.0%, all above target; the numbers are in
  the first A2 entry's table.

#### 2026-11-23 · code at commit `a5f0d7d` · step A3 `codex/iter5-arcade-art` (Create arcade artwork, team order #8)
The arcade is split into steps. A3 is the arcade's pictures, with no screen:
- **Data:** the design hand-off `gym_art.json` (version arcade-art-1, 701 shapes) kept as
  `gymrats_app/assets/arcade/gym_art.json` and copied unchanged into the Dart string `gymArtJson`.
- **Owners:** `GymOwnerFigure`, the four goggled gym owners (물렁범, 펭뚱이, 그루, 곰탱이) in three faces (watch, blow,
  ok), with optional breathing.
- **Backgrounds:** `GymBackground`, the stage background of 1F–5F, cut to its 360 × 390 picture.

The branch starts at `origin/main` `25509ee` and does not wait for P16-1. The code is three commits: `de3a969` (the
art), `c00eced` (`GymArt.warmUp`) and `a5f0d7d` (opacity tests, after the first review). I ran these in
`gymrats_app/` on Windows, on `a5f0d7d`, without coverage (this PC's rule):

```sh
flutter pub get
flutter analyze
flutter test
flutter test test/widgets/gym_background_art_test.dart test/widgets/gym_background_test.dart test/widgets/gym_owner_figure_test.dart
```

Coverage comes from the PR's CI comment, "Tests and coverage (GitHub Actions)".

| Component | Frameworks | Target | Actual | Date | Command / Report |
|---|---|---|---|---|---|
| Model | flutter_test | 90% | 99.3% (733/738; not changed by A3) | 11/23 | CI comment "Tests and coverage (GitHub Actions)" on PR #88, commit `071c7f0`, [run 45149879412](https://github.com/snuhcs-course/swpp-2026-project-team-04/actions/runs/45149879412) |
| ViewModel | flutter_test, fakes | 90% | 97.6% (1750/1793; not changed by A3) | 11/23 | same CI comment |
| Service | flutter_test, MockClient, fakes | 85% | 95.6% (4573/4785; not changed by A3) | 11/23 | same CI comment |
| View | flutter_test (widget) | 75% | 98.1% (11325/11548); A3's files 99.5% (213/214) | 11/23 | same CI comment; A3's files from the run's lcov parts |
| API server | pytest, pytest-django, pytest-cov | 90% | 96% (114 passed; `server/` not changed by A3) | 11/23 | same CI comment |

- **Tests:** `flutter test` 3840 passed, 0 failed, 10 skipped (2026-11-23, `a5f0d7d`). `flutter analyze` found no issues. The
  skipped tests were already skipped on `main`, and A3 does not touch them:
  - `test/services/online/public_wss_smoke_test.dart`: a live team-server check that runs only with
    `RUN_PUBLIC_BATTLE_SMOKE`.
  - 9 recordings in `test/services/pose/pushup_error_cases_test.dart`: known push-up judge errors, each with its
    reason in `knownErrors`.
- **New tests:** 60, in the three files below (43 + 12 + 5). The first review's run on `de3a969` had 3838 passed;
  `a5f0d7d` adds the opacity test and the warm-up test.
- **Mutation check (2026-11-23):** with the opacity taken out of the paints (`withValues` removed in
  `gym_background_art.dart`), "the parser reads a shape: matrix, path, colors, line ends and opacity" and "GymArtPainter
  paints a see-through fill and a faint outline at their opacity, as the floor lines are" fail; the shot tests alone
  would not notice (their channel tolerance of 64 hides the faint floor lines).
- **Other checks:** `ownership_guard.py --check-staged` ok on every commit (25 files, all inside the step's file list in the local harness; none changed outside them).
- **Checks after merging `origin/main`:** `git fetch origin && git merge origin/main` brought in `ad8a6f7` (PR #87,
  push-up grading; no A3 file). On the merge commit `0b3475a` (2026-11-23): `flutter analyze` found no issues and
  `flutter test` had 3844 passed, 0 failed, 10 skipped (the same skips; PR #87 adds 4 tests).
  `ownership_guard.py --check-diff` ok (25 files). Server `pytest` was not run because
  `server/` did not change.
- **Against the design shots:** the 17 shots of the hand-off (`shots/`, now `assets/arcade/shots/`) are compared pixel
  by pixel at 2x, as for the W3 characters (a pixel differs when a channel is off by more than 64; at most 0.03% may
  differ). On 2026-11-23 no pixel of any shot differed by more than 20 in a channel (the owners by at most 8). The same
  check fails for a wrong face, a wrong floor and a missing shape. Nothing differs from the design.
  - In the design itself, 펭뚱이's `watch` and `ok` are the same picture: its mouth is an empty path (`M0 0`) in both
    faces (`design/CoachB.dc.html` L276). Reported to the user, who decided to keep it as it is (2026-11-23).
- **Coverage:** from the CI comment "Tests and coverage (GitHub Actions)" on PR #88, commit `071c7f0` (2026-11-23 18:58
  KST; app and server jobs both succeeded; [run 45149879412](https://github.com/snuhcs-course/swpp-2026-project-team-04/actions/runs/45149879412)). App total 97.4% (18751/19250), Other 95.9% (370/386).
  - CI also ran `flutter analyze` (no issues) and `flutter test` (3844 passed, 10 skipped, 0 failed), the same as the
    local run on `0b3475a`; `071c7f0` changes only the notes.
  - A3's files, merged by line from the run's four lcov parts: `gym_background.dart` 13/13, `gym_owner_figure.dart`
    42/42, `gym_background_art.dart` 158/159 (`gym_background_art_data.dart` is a constant with no executable line).
    The one line not hit, L265, is the `StateError` for a matrix that is not six numbers, which the parser rejects
    before any shape is built.
  - Left out of the coverage numbers by CI's 240 s per-file limit, none of them A3's: `test/screens/settings_screen_test.dart`,
    `test/services/audio/background_music_test.dart`, `test/services/pose/person_behind_video_replay_test.dart`,
    `test/services/pose/pushup_error_cases_test.dart`. Their tests still ran in `flutter test`.
- **Shortfalls:** none. Every layer and the server meet their targets.
- **Manual check (2026-11-23, widget capture, per the spec's section 4):** the real widgets (`GymOwnerFigure` in
  all 12 owner × face pairs, and `GymBackground` 1F–5F with each floor's owner flipped to face left and standing on
  `gymBackgroundFloorLineY`) were captured at 2x in a throwaway widget test and compared by eye with
  `_owners_overview.png` and `_floors_overview.png`: the same pictures, the owners' feet on the floor line, and no
  floor line drawn outside a background. The phone check waits for the map and the hold stage (P16-3, P16).

### Test cases added or changed in this step
| Layer | File | What it covers |
|---|---|---|
| View | `test/widgets/gym_background_art_test.dart` (new) | the Dart string equals `assets/arcade/gym_art.json` character for character; version arcade-art-1, the 140 × 160 box with feet at (70, 150), the 360 × 390 background and floor line 296; the four owners with their names and three faces; the breathing values; the shape counts of spec 4 (701); every owner in `AppColors.opponent`; the 93 faint floor lines; the parser reads matrix, path, colors, line ends and opacity, and the paints it builds (alpha, width, ends, joins), and rejects an unknown command, a wrong count of numbers, a color that is not #RRGGBB, an empty path or command, a bad matrix, line end, join, outline width or opacity, non-object JSON, a missing face and a bad floor; `GymArt.warmUp` builds all 701 paths and paints and can run again; paths and paints are built once; the painter fills then outlines under each matrix, in order, paints a see-through fill and outline at their opacity, scales the window the same both ways and centres it, draws nothing for a lone move, cuts a background at its window while the floor lines run past it unclipped, repaints only on a change; all 17 design shots match, and the comparison catches another face, another floor and a missing shape |
| View | `test/widgets/gym_owner_figure_test.dart` (new) | the size is the 140 × 160 box times its scale; each owner and face draws its own drawing in its box, unclipped; watch by default; an unknown id draws the seal; screen readers hear "체육관 관장 {name}" as an image, without the face; it stands still unless asked to breathe; breathing about the feet (0.988 × 1.02 a quarter into the 2.2 s cycle, 1 at the half, 1.012 × 0.98 at three quarters, the sine in between); no breathing with reduced motion, stopping and restarting when it changes; the clock stops when it leaves the screen; the face centres of spec 3; the faces match the data |
| View | `test/widgets/gym_background_test.dart` (new) | the width it is given and 390/360 of it as height (360, 412, 180); each floor's drawing, cut to its 360 × 390 picture; an unknown floor (0, 6, −1, 42) draws 1F; decoration that screen readers skip; the published size and floor line equal the data |

### Acceptance criteria → tests (the A3 spec, section 4; the local task.md left the step's criteria to the spec)
- Data equals `gym_art.json`, version arcade-art-1 → "is assets/arcade/gym_art.json character for character", "is
  arcade-art-1: owners in a 140 x 160 box standing on (70, 150), backgrounds 360 x 390 with the floor line at y 296"
- Parser rejects an unknown command, a wrong count of numbers, a non-#RRGGBB color, an empty path → "rejects an unknown
  path command", "rejects a command with the wrong count of numbers", "rejects a color that is not #RRGGBB", "rejects an
  empty path or an empty command"
- Shape counts → "has the shape counts of spec 4 (701 in all)"
- Owner size 140·scale × 160·scale; background width × 390/360 → "is the 140 x 160 box times its scale", "takes the
  width it is given and 390/360 of it as height"
- The background draws nothing outside its picture → "with clip, a background shows nothing outside its window; its
  floor lines run past it", "draws its floor, cut to the 360 x 390 picture"
- Unknown owner id and floor → "an unknown owner draws the seal", "an unknown floor draws 1F"
- Accessibility → "screen readers hear "체육관 관장" and the name, not the face", "is decoration: screen readers skip it"
- Breathing stops with reduced motion → "does not breathe when the device asks for reduced motion", "stops and settles
  when reduced motion is turned on, and starts again when it is turned off"; the formula → "breathes about its feet:
  1.2% narrower and 2% taller a quarter into its 2.2 s cycle, back at the half"
- Picture check, 12 owners and 5 backgrounds → "owner_<id>_<face> matches the design but for edges" (12), "floor_<n>
  matches the design but for edges" (5), "the comparison catches a wrong picture (another face, another floor, a
  missing shape)"
- Drawing rules of spec 2 (order, matrix, fill then outline, opacity) → "draws the shapes in order, the later ones on
  top", "fills, then outlines, each shape under its matrix", "paints a see-through fill and a faint outline at their
  opacity, as the floor lines are", "the parser reads a shape: matrix, path, colors, line ends and opacity"
- Public constants of spec 3 → "publishes each owner face centre in its box (spec 3)", "publishes the picture size and
  the floor line of the art data"
- The PM's redeployed task.md, "9개 자산 로딩 확인" (the 9 pictures: 4 owners, 5 floors) → each one rendered and compared
  with its design shot: "owner_<id>_<face> matches the design but for edges" (each owner in its 3 faces, 12 tests) and
  "floor_<n> matches the design but for edges" (5 tests). The art is drawn from Dart data, not loaded as asset files
  (see the PR's Exceptions).

#### 2026-11-24 · merge `f482e99` of `origin/main` `69b0520` · step A3: `main` merged in before the draft ends
At the user's word (2026-11-24; the prompt is logged on A4's branch, `codex/iter5-hold-plank`), `origin/main`
(#86 setup timeout, #93 Google sign-in, #94 zero points for knee push-ups) was merged into this branch before the
steps stacked on it. No conflict: no file changed on `main` since this branch's base is one of A3's. A3's code is
unchanged.

Commands, in `gymrats_app/` on Windows, without coverage (this PC's rule): `flutter pub get` (#93 added a package),
`flutter analyze`, `flutter test`.

- **Tests:** `flutter analyze` found no issues. `flutter test` 3970 passed, 0 failed, 10 skipped (2026-11-24, on
  `f482e99`; the same 10 skips as `main`'s: a live server smoke test and 9 known push-up judge errors).
- **Other checks:** `ownership_guard.py --check-diff` OK (28 paths against `origin/main`). Server `pytest` was not run: `server/` is `main`'s,
  unchanged by A3, and `main`'s own checks cover it.
- **Coverage:** from the CI comment "Tests and coverage (GitHub Actions)" on PR #88's head `c1f5f5f` (this merge
  and a notes commit; 2026-11-24 13:25 KST; app and server jobs both succeeded;
  [run 45325092621](https://github.com/snuhcs-course/swpp-2026-project-team-04/actions/runs/45325092621)): Model 99.3% (733/738), ViewModel 98.3%
  (1898/1930), Service 97.4% (4738/4862), View 98.1% (11533/11756), Other 95.7% (380/397), total 98.0%
  (19282/19683), all above target; `flutter test` there 3970 passed, 10 skipped, 0 failed; server 97% (157
  passed). `test/screens/settings_screen_test.dart` timed out in the per-file coverage run, so its lines are not
  in the numbers (its tests ran; not an A3 file). A3's own files were not split out for this run; its code is
  unchanged since `071c7f0` (99.5% above).

#### 2026-11-23 · code at commit `1dbf9ec` · step A4 `codex/iter5-hold-plank` (Implement high-plank hold stages, team order #8.3)
A4 is the arcade's hold stage, played with the high plank (the local design hand-off's spec `p16-3/SPEC.md` v3, not committed):
- **Common part:** `HoldTimeline` and `HoldJudge` (`lib/services/pose/hold_judge.dart`): the time runs only while the pose
  is held; 0.5 s broken gives a warning and stops it; 0.6 s held runs it again; no new warning while stopped; the second
  warning or the third star ends the stage; an unknown pose keeps the last reading for 1 s, then is off screen; a pose
  set up standing (the chair pose, A5) first has to be held 0.6 s after GO. The frames of the 3·2·1 reach the pose's
  reader only.
- **Pose bundle:** `HoldPoseDefinition` and the one place that picks it, `HoldPoses.of` (`hold_poses.dart`).
- **High plank:** `HighPlankReader` and `highPlankHold` (`high_plank_hold.dart`), with the push-up judge's and the
  setup's own numbers.
- **Screen:** `HoldStageScreen` and `HoldStageViewModel`: briefing, the battle's push-up setup and 3·2·1, holding,
  warnings, clear and fail, and the stars kept by A2's store.

The branch starts at A2's `f074474` and merges A3 (`f45aa9b`, then `32893b5` for `3d7dee8`). I ran these in
`gymrats_app/` on Windows on the code commit, without coverage (this PC's rule):

```sh
flutter pub get
flutter analyze
flutter test
flutter test test/services/pose/hold_judge_test.dart test/services/pose/high_plank_hold_test.dart test/viewmodels/hold_stage_viewmodel_test.dart test/screens/hold_stage_screen_test.dart
```

No camera, ML Kit, server or secure storage is needed: the tests use a scripted `SetupViewModel` over
`FakeCameraService` and `FakePoseEstimator`, scripted pose readers, `MemoryArcadeProgressStore`, `FakeSoundEffects`,
synthetic pose frames (`test/support/pose_fixtures.dart`) and fake clocks (`fakeAsync`, a test-controlled clock).

| Component | Frameworks | Target | Actual | Date | Command / Report |
|---|---|---|---|---|---|
| Model | flutter_test | 90% | 99.4% (871 / 876) (PR #90 CI, final head `d56e1f5`) | 11/23 | CI comment "Tests and coverage (GitHub Actions)" on the A4 PR |
| ViewModel | flutter_test, fakes | 90% | 98.4% (2127 / 2162) (PR #90 CI, final head `d56e1f5`) | 11/23 | same CI comment |
| Service | flutter_test, fakes | 85% | 97.5% (4973 / 5099) (PR #90 CI, final head `d56e1f5`) | 11/23 | same CI comment |
| View | flutter_test (widget) | 75% | 98.0% (12635 / 12898) (PR #90 CI, final head `d56e1f5`) | 11/23 | same CI comment |
| API server | pytest, pytest-django, pytest-cov | 90% | not changed by A4 | 11/23 | same CI comment |

- **Tests:** `flutter test` 4074 passed, 0 failed, 10 skipped (2026-11-23, `1dbf9ec`). `flutter analyze` found no issues. The 10 skipped
  tests are the ones already skipped on `main` (a live server smoke test and 9 known push-up judge errors), untouched.
- **New tests:** 106, in the four files below (26 + 32 + 22 + 26). The A4 files with `test/design_tokens_test.dart`:
  172 passed.
- **Other checks:** `ownership_guard.py --check-staged` OK on every commit and `--check-diff` OK on `1dbf9ec`
  (64 paths against `origin/main`, A2's and A3's counted as inherited; the stacked-branch
  intersection with A2's and A3's branches lists only the 18 A4 files and the three personal notes). The rules of `test/design_tokens_test.dart`, run by hand over the five `lib/screens/hold_stage_*.dart` files
  (the test's own list does not include them; it is not an A4 file): no problem.
- **Against the design shots:** the briefing, holding, warning, clear and fail scenes were captured with the app's fonts
  at 360 × 780, 2x, in a throwaway widget test (not committed) and compared by eye with `shots/hold_plank_brief.png`,
  `hold_plank_hold.png`, `hold_plank_warn.png`, `result_holdClear.png` and `result_holdFail.png`. Fixed after the first
  capture: the stage tag stretched across the top, the clock was centred on the screen instead of between the tag and
  the warning marks, and the results sat 28 dp low. After the fixes the scenes match within a few pixels. Where the
  camera picture is, the shots show a gray figure; the app shows the camera, and the figure only while there is no
  picture.
- **Coverage:** from PR #90's CI comment on its final head `d56e1f5` (2026-11-25 04:55 KST, [run](https://github.com/snuhcs-course/swpp-2026-project-team-04/actions/runs/45473533173)): `flutter analyze` clean, `flutter test` 4240 passed, 10 skipped, 0 failed; Model 99.4% (871 / 876), ViewModel 98.4% (2127 / 2162),
  Service 97.5% (4973 / 5099), View 98.0% (12635 / 12898), total 97.9%, all four targets met; server pytest 157 passed, 97% (target 90%). Not in
  the coverage numbers: `settings_screen_test.dart` (timed out). Filled 2026-12-03 (A23).
- **Phone check (spec 9, Galaxy S26+), done 2026-11-24** by the user (the user's message of 2026-11-24 02:52, logged
  in A5's Prompt Log under `codex/iter5-hold-chair`), with `lib/demo/hold_stage_demo.dart` built from the worktree's
  HEAD then, A5's `e17e332`, which holds A4's code up to `4ef8a2f` (the one-arm fix). The USB cable was out, so no console numbers were seen. STAGE 3 · 1F: ① 30 s held: a
  clear; ② one arm bent: "팔 펴요"; ④ head down: "머리 들어요"; after fixing, the time ran again; a second warning: the
  fail. ③ knees down and ⑤ standing up were tried as the second warning: the stage failed at the right moment, but it
  went straight to the fail screen before their words could be read. Each warning came almost at once (the user's
  words; with the cable out, the 0.5 s itself was not measured). No line value changed. The missing reason at a second warning is fixed by the
  effects (entry `3ffed5f` below: the owner's "실패!" for 1.5 s with the warning's words kept, then the reasons as
  chips on the fail screen); ③'s and ⑤'s words are seen again in the last phone check (TODO in that entry).

### Test cases added or changed in this step
| Layer | File | What it covers |
|---|---|---|
| Service | `test/services/pose/hold_judge_test.dart` (new) | nothing runs before GO; the time runs between held frames and ends at the third star; a clock going back; broken 0.49 s no warning, 0.5 s a warning and a stop; no time while broken or stopped; held 0.59 s still stopped, 0.6 s running; a break going on while stopped adds no warning; the second warning ends it; the warning's fault is the one read most (the latest of a tie); the fault shown while stopped follows the latest; an unknown pose keeps a held or a broken reading for 1 s, then is off screen; an unknown pose after GO starts nothing; an entry keeps the time at 0 with no warning until 0.6 s held; `HoldJudge` gives the 3·2·1 frames to the reader only, times frames from GO, reads a missing frame as unknown, reads nothing after the end; `HoldFault`, `HoldReading`, `HoldProgress` values |
| Service | `test/services/pose/high_plank_hold_test.dart` (new) | the bundle (push-up setup, no entry, checks, words, icons, figure, guide); the chair pose stopped until A5; the lines are the judge's and setup's (155°, 0.35, 0.6); arms 156° held, 154° bent; hands above the shoulders and an upright body off screen, one hand not seen never; no shoulders, one shoulder, no arm, low likelihood, an empty frame unknown, one arm enough; the head's place from the held frames of the first 0.5 s after GO, never from the 3·2·1, never again; 0.349 held, 0.351 head down; a missing nose waits; knees: the classifier's touching, knees beside the hands at both ends of the judge's range, the hip fold 25° from one plank angle and 20° after three, two kept as their mean, a kneeling start never kept, bent arms read as bent arms; the order of faults; a plank held in a `HoldJudge` to the third star |
| ViewModel | `test/viewmodels/hold_stage_viewmodel_test.dart` (new) | opens on the briefing with its stage, floor and owner; a fight stage and a chair stage are stopped; 자세 잡기 opens the push-up setup once; the setup counting down is the 3·2·1 and a broken pose goes back; 3·2·1 frames reach the reader only, counting; the guide crop and viewport reach the setup check (push-up and squat); GO starts the hold and the guide judge; held to the third star: star cues, the end, 3 stars kept, the camera let go; warning and resumed cues; two warnings before a star is a fail kept as 0; ended by warnings, the stars count the time held; no frame is unknown, then off screen; the clock stands while the camera is not running; a failing store keeps the result; no account keeps nothing; 다시 하기 back to the briefing with a new camera; playing again only after a result; leaving lets the camera go |
| View | `test/screens/hold_stage_screen_test.dart` (new) | the briefing (stage, owner, pose, stars, checks, rule, button) at 412 × 915 and 360 × 780; its back and the system back return `arcade`; the setup in the battle's camera area, the camera switch; the 3·2·1 numbers and the clock at 0:00; the camera failures; GO!, the clock and the green frame, the figure without a camera; the bar and its star marks; each warning (팔 펴요, 무릎 떼요, 머리 들어요, 화면 안으로): 멈춤, red frame, 삐익!, the owner's whistle, a red mark, an amber bar, the reject sound, then gone when held again; the leave dialog (stay, leave = `left`, nothing kept), back asks too, a hold ending while asking; the clear (time, stars, next stage card, buttons, stars kept, `nextStage`); a clear by two warnings; the fail (no star, 경고 2번, buttons, 다시 도전, `arcade`); results at 360 × 780; the next stage names; the chair pose's icon, warnings and figure with a stand-in bundle; the announcements; a fight stage does not open |

### Acceptance criteria → tests (the A4 spec, section 9; the local task.md left the step's criteria to the spec)
- Time and warnings, fake clock → hold_judge_test: 'a broken pose after GO keeps the time at 0, with no warning', 'the
  time starts once the pose is held for 0.6 s' (entry); 'frames of the 3·2·1 reach the reader, not the time or
  warnings'; 'held all along, the hold ends at the third star'; 'broken for 0.49 s gives no warning', 'broken for
  0.5 s gives one warning and stops the time'; 'the time does not run while broken or paused'; 'held for 0.59 s stays
  paused, for 0.6 s runs again'; 'a break that goes on while paused adds no warning'; 'the second warning ends the
  hold'; 'within 1 s an unknown pose keeps a held one: the time runs', 'past 1 s it is off screen, warned 0.5 s
  later'; 'the warning names the fault read most in its run'
- High plank reading → high_plank_hold_test: 'arms at 156° are held, at 154° bent'; 'the head's place is taken from the
  held frames of the first 0.5 s', '0.349 shoulder widths lower is held, 0.351 is the head down'; 'hands above the
  shoulders read as off screen: the user stood up'; 'a frame without the shoulders is unknown'; the knee group ('the
  knee classifier reading touching is knees down', 'knees beside the hands are knees down, far behind them not', 'hips
  folded 25° from the first plank angle are knees down')
- Stars by the time held after two warnings → hold_stage_viewmodel_test 'ended by warnings, the stars count the time
  really held'; hold_stage_screen_test 'a clear by two warnings lights the stars held'
- Screens → hold_stage_screen_test: the briefing, holding and result groups; 'a warning for … stops the clock and
  says …' (4 tests); 'the bar fills toward the third star, its marks light'; 'the leave button asks with the battle's
  dialog'
- Chair icons and figure with a stand-in bundle (spec 3) → 'the chair pose's drawings, with a stand-in bundle' (3 tests)
- Phone check → above (2026-11-24); the effects' phone check, done at the last phone check, in the effects entry below.

#### 2026-11-23 · code at commit `1c325ab` · step A4 follow-up on `codex/iter5-hold-plank` (two gaps found while starting A5)
Starting A5 (the chair pose, spec `p16-4/SPEC.md` v2, not committed) showed two things the chair pose needs from A4's
common part. The user chose to fix them on the A4 branch and merge them into A5 (local task.md, A4 Decisions,
2026-11-23):
- **`014e4f0` guide lines from the reader:** the hold ran the setup exercise's rep judge from GO only for its guide
  lines. The squat judge drops a squat 12 s after it starts down (`RepPhase.lost`), and `SquatHeightOverlay` hides on
  `lost`, so the chair pose (held 20 to 45 s) would lose its squat height lines. A reader that also implements
  `HoldGuideReader` (`hold_pose_definition.dart`) now gives the snapshot itself (`HoldJudge.guide`), and the view model
  makes no rep judge for the lines then.
- **`1c325ab` "시작":** a pose entered after GO keeps the time at 0 until first held; a screen reader now hears "시작"
  once when the time begins (`HoldStageCueKind.started`; the chair spec's section 6).
- **Checked, not changed:** the high plank's push-up guide also comes from a rep judge of its own, but the push-up
  judge's 12 s limit (`maxAttempt`) applies only once a push-up starts down; held at the top it stays `up`, and
  `ChestHeightOverlay` draws whenever both shoulders are seen. A new test runs the real judge (`judgeFor`) on the
  hold's clock through a 60 s plank (stage 21) and finds it `up` with its start height (`topShoulderY`) at 5, 15, 30,
  45 and 59.9 s.

Commands, in `gymrats_app/` on Windows, without coverage (this PC's rule): the same as A4's entry above.

| Component | Frameworks | Target | Actual | Date | Command / Report |
|---|---|---|---|---|---|
| Model | flutter_test | 90% | not changed by the follow-up | 11/23 | CI comment "Tests and coverage (GitHub Actions)" on the A4 PR |
| ViewModel | flutter_test, fakes | 90% | 98.4% (2127 / 2162) (PR #90 CI, final head `d56e1f5`) | 11/23 | same CI comment |
| Service | flutter_test, fakes | 85% | 97.5% (4973 / 5099) (PR #90 CI, final head `d56e1f5`) | 11/23 | same CI comment |
| View | flutter_test (widget) | 75% | 98.0% (12635 / 12898) (PR #90 CI, final head `d56e1f5`) | 11/23 | same CI comment |
| API server | pytest, pytest-django, pytest-cov | 90% | not changed | 11/23 | same CI comment |

- **Tests:** `flutter test` 4080 passed, 0 failed, 10 skipped (2026-11-23, the content of `1c325ab`); the same 10 skips
  as above. `flutter analyze` found no issues. The four A4 test files: 112 passed (110 on `014e4f0` alone).
  `397f498` only rewords one test comment (local reviewer run 5); the four files still pass (112).
- **New tests:** 6, plus one more check in an existing test: `hold_judge_test.dart` 2, `hold_stage_viewmodel_test.dart`
  4, and the "시작" line in `hold_stage_screen_test.dart`'s announcement test.
- **Other checks:** `ownership_guard.py --check-staged` OK on both commits; `--check-diff` OK (64 paths against
  `origin/main`); the stacked-branch intersection with A2's and A3's branches still lists 21 paths (the 18 A4 files and
  the three personal notes).
- **Coverage:** from PR #90's CI comment on its final head `d56e1f5` (2026-11-25 04:55 KST, [run](https://github.com/snuhcs-course/swpp-2026-project-team-04/actions/runs/45473533173)): `flutter analyze` clean, `flutter test` 4240 passed, 10 skipped, 0 failed; Model 99.4% (871 / 876), ViewModel 98.4% (2127 / 2162),
  Service 97.5% (4973 / 5099), View 98.0% (12635 / 12898), total 97.9%, all four targets met; server pytest 157 passed, 97% (target 90%). Not in
  the coverage numbers: `settings_screen_test.dart` (timed out). Filled 2026-12-03 (A23).

### Test cases added or changed in the follow-up
| Layer | File | What it covers |
|---|---|---|
| Service | `test/services/pose/hold_judge_test.dart` | a reader without guide lines gives none (`readsGuide` false, `guide` null); a `HoldGuideReader` gives its snapshot after each frame |
| ViewModel | `test/viewmodels/hold_stage_viewmodel_test.dart` | a reader that gives the guide lines draws them, and no guide judge is made; the real push-up judge keeps the chest guide through a 60 s plank; an entry's end is one `started` cue, and a later resume is `resumed`; without an entry there is no `started` cue |
| View | `test/screens/hold_stage_screen_test.dart` | the announcement for `started` is "시작" |

#### 2026-11-23 · code at commit `f78ac2b` · step A4, second follow-up on `codex/iter5-hold-plank` (overflows found by the P16 session)
The P16 session found two overflows in A4's result screen (passed on by the user; local task.md, A4 Decisions):
- **The ink button's words** (`HoldDarkButton`: "다음 스테이지", P16's "R1부터 다시") overflowed by 28 px at 360 × 780 with
  1.3x text, and by 12 px at 320 × 640 (48 px with 1.3x text). These are widget-test numbers with the test font,
  whose every glyph is 1 em wide. With the app's font (measured by the reviewer, run 7) the words overflow only at
  320 × 640 with 1.3x text: 5 px for "R1부터 다시", 16 px for "다음 스테이지". The words now sit in a `Flexible`
  `FittedBox` (scale down, one line), in a 4-point side margin that the design's size already leaves free.
- **The result's star row** (`ArcadeResultFrame`, 3 × 92 + 2 × 12 = 300 points) overflowed by 20 px on a 320-wide phone,
  whose content is 280 wide (with any font). The row now sits in a `FittedBox` (scale down).
- Both keep the design's sizes where they fit: at 360 × 780 with 1x text (the design's size), 412 × 915 and 600 × 1000
  the stars and the words are drawn at full size; they shrink only on a narrower phone or with larger text.

Commands, in `gymrats_app/` on Windows, without coverage (this PC's rule): the same as A4's entry above.

- **Before the fix:** the three new screen tests failed with the reported overflows: 28 px (360 × 780, 1.3x); 20 and
  48 px (320 × 640, 1.3x); 20 and 12 px (320 × 640, 1x).
- **Tests:** `flutter test` 4084 passed, 0 failed, 10 skipped (2026-11-23, `f78ac2b`); the same 10 skips as above.
  `flutter analyze` found no issues. The four A4 test files with `test/design_tokens_test.dart`: 182 passed.
- **New tests:** 4, in `test/screens/hold_stage_screen_test.dart`.
- **Other checks:** `ownership_guard.py --check-staged` OK; `--check-diff` OK (64 paths).
- **Review:** local reviewer run 7, APPROVE; it also ran the new tests on the old code (they fail with the reported
  numbers). Its two Minors were fixed before the commit: the side margin above, and the font note above.
- **Coverage:** from PR #90's CI comment on its final head `d56e1f5` (2026-11-25 04:55 KST, [run](https://github.com/snuhcs-course/swpp-2026-project-team-04/actions/runs/45473533173)): `flutter analyze` clean, `flutter test` 4240 passed, 10 skipped, 0 failed; Model 99.4% (871 / 876), ViewModel 98.4% (2127 / 2162),
  Service 97.5% (4973 / 5099), View 98.0% (12635 / 12898), total 97.9%, all four targets met; server pytest 157 passed, 97% (target 90%). Not in
  the coverage numbers: `settings_screen_test.dart` (timed out). Filled 2026-12-03 (A23).

### Test cases added in the second follow-up
| Layer | File | What it covers |
|---|---|---|
| View | `test/screens/hold_stage_screen_test.dart` | 'a clear and a fail fit 360 × 780 at 1.3x text', '… 320 × 640 at 1.3x text', '… 320 × 640 at 1.0x text': a clear and a fail with no overflow (a short phone scrolls to its buttons); 'the frame keeps the design sizes where they fit': `ArcadeResultFrame` with "R1부터 다시" draws its words and its middle star (72) at full size at 600 × 1000, 412 × 915 and 360 × 780, has no overflow at the three sizes, and shrinks the stars at 320 wide and the words at 1.3x text on a 360 phone |

#### 2026-11-24 · code at commit `4ef8a2f` · step A4, third follow-up on `codex/iter5-hold-plank` (one arm bent, Codex review)
The Codex review of PR #90 at `be6509a` (P2, "Check each arm against the plank angle") found that the high plank's
arms-bent check used `PoseMetrics.elbowAngle`, the mean of the two arms: one arm at 180° and the other at 130° make
155°, which passed, so a user could hold with one arm bent and earn time and stars. The user had it fixed on A4's
branch (local task.md, A4 Decisions, 2026-11-24):
- **Now:** each arm seen is measured alone (`PoseMetrics.leftElbowAngle`, `rightElbowAngle`, each there only when its
  shoulder, elbow and wrist reach the judge's likelihood line), and the less straight one under the setup's 155° is
  arms bent; with one arm seen, that one. It is chosen in `high_plank_hold.dart`; `pose_metrics.dart` is unchanged.
  The other straight-arm checks (the knees, the hip fold, the plank angle kept) keep the judge's mean.

Commands, in `gymrats_app/` on Windows, without coverage (this PC's rule): the same as A4's entry above.

- **Before the fix:** the two new tests of a bent arm failed on the old reader; the third (one arm seen) passes on both,
  since the mean of one arm is that arm, and guards the new one-arm path.
- **Tests:** `flutter test` 4087 passed, 0 failed, 10 skipped (2026-11-24, `4ef8a2f`; the same 10 skips as above). `flutter analyze` found no issues.
  `test/services/pose/high_plank_hold_test.dart`: 35 passed.
- **New tests:** 3, in `test/services/pose/high_plank_hold_test.dart`.
- **Other checks:** `ownership_guard.py --check-staged` OK; `--check-diff` OK (64 paths); the stacked-branch
  intersection with A2's and A3's branches still lists 21 paths.
- **Review:** local reviewer A4 run 8, APPROVE. It checked the test geometry by hand (the spliced arm keeps the
  shoulder width and the hands under the shoulders) and that keeping the mean for the other straight-arm checks
  loses no fault: a frame with one arm under 155° is still broken (at most it reads "무릎 떼요" first, when the hips
  are folded too), as the push-up judge also uses the mean for its top and the smaller arm only for its lockout. Its
  Minors were fixed before the commit: two comments named the review as "Codex review on A4" (now "PR #90 review"),
  and this entry lacked these two lines.
- **Coverage:** from PR #90's CI comment on its final head `d56e1f5` (2026-11-25 04:55 KST, [run](https://github.com/snuhcs-course/swpp-2026-project-team-04/actions/runs/45473533173)): `flutter analyze` clean, `flutter test` 4240 passed, 10 skipped, 0 failed; Model 99.4% (871 / 876), ViewModel 98.4% (2127 / 2162),
  Service 97.5% (4973 / 5099), View 98.0% (12635 / 12898), total 97.9%, all four targets met; server pytest 157 passed, 97% (target 90%). Not in
  the coverage numbers: `settings_screen_test.dart` (timed out). Filled 2026-12-03 (A23).

### Test cases added in the third follow-up
| Layer | File | What it covers |
|---|---|---|
| Service | `test/services/pose/high_plank_hold_test.dart` | 'one arm bent, 180° and 130°, is arms bent though the mean is 155°' (either side; the metrics' mean is 155°); 'the less straight arm decides: 156° held, 154° bent' (the other arm at 180°); 'with one arm seen, that arm decides' (the right elbow and wrist unseen: the left at 180° held, at 130° bent) |

#### 2026-11-24 · code at commit `3ffed5f` · step A4, effects on `codex/iter5-hold-plank` (the user's picks after the phone check)
After the phone check of 2026-11-24 the user picked the hold stage's effects on the design canvas (local spec
`p16-3-fx/SPEC-FX.md`, not committed; local task.md, A4 Decisions, 2026-11-24). All new times are in `HoldTiming`:
- **Music:** the battle's tracks at the battle's moments, through the same `SoundServices.music` and `MusicCue`s:
  `setup` through the setup and the 3·2·1, `battle` while holding, the `win` or `lose` jingle as the stage ends
  (at a second warning's moment already, as a battle's jingle starts when it ends), and `menu` when the stage is left
  before a result. The battle's `BattleSounds` takes a `BattleStageState`, so the hold
  screen picks the same cues itself; no music or battle file changed.
- **Start bubble (C1):** right after GO the owner's white bubble, as "삐익!"'s, says the pose's start words
  (`HoldPoseDefinition.startWords`; the high plank's "그대로 버텨!") for `startBubble` (2 s), or until the time starts
  for a pose with an entry. A warning takes its place.
- **Stars (B2 revised + sound):** at the first and second star the star pops on the bar (`starPop`, 0.3 s; not with
  reduced motion), the owner smiles (`GymOwnerFace.ok`) behind a big lime bubble "좋아!" / "잘한다!" for `cheer`
  (1 s), its right end per owner as the design's `bubR`, and the app's short `SoundEffect.good`
  (`assets/audio/sfx_hit_good.wav`) plays. The third star is the clear. A warning takes the bubble's place.
- **Second warning (A2 + A3, shown as F4):** the owner's big red "실패!" (the cheer's widget, its color and words
  changed) comes in big and settles (`failPop`, 0.2 s) in place of "삐익!"; the camera box keeps the warning's words,
  the clock says "멈춤", nothing is judged for `endShow` (1.5 s), then the fail screen lists the two warnings' reasons
  as red chips in order where "경고 2번" was. A clear ended by warnings (a star already earned) keeps "삐익!" for the
  same 1.5 s, with the win jingle, then shows the clear: a call beyond the spec that the user kept (2026-11-24, local
  task.md, A4 Decisions), as "실패!" on a clear would not match the clear screen after it.
  This fixes what the phone check of 2026-11-24 found (A4 entry above): a second warning went straight to the fail
  screen, so its reason could not be read.
- **Screen reader:** the start words and "실패!" are announced as the warnings are (a `callout` cue), and the first two
  stars' announcements end with their cheer.

Commands, in `gymrats_app/` on Windows, without coverage (this PC's rule): the same as A4's entry above.

- **Tests:** `flutter test` 4109 passed, 0 failed, 10 skipped (2026-11-24, `3ffed5f`; the same 10 skips as above). `flutter analyze` found no
  issues. The four A4 test files with `test/design_tokens_test.dart`: 207 passed.
- **New tests:** 22 (view model 8, screen 14). Changed for the new behavior: the start words' cue in two
  cue lists, the result after `endShow` in four screen test bodies (six runs, with the size cases) and one view model
  test, the reasons in place of "경고 2번" in the fail test, and the stars' announcements with their cheer.
- **Other checks:** `ownership_guard.py --check-staged` OK; `--check-diff` OK (64 paths); the stacked-branch
  intersection with A2's and A3's branches still lists 21 paths.
- **Review:** local reviewer A4 run 9, CHANGES_REQUESTED: the result jingle came 1.5 s after a second warning, while a
  battle's starts when it ends (now at once), and the local design-doc list lacked the new API (added); Minors: a
  screen check that could not fail (now: the frames in the moment are not read), and this entry's counts and lines.
  The clear ended by warnings (no "실패!") was the session's call: said in the PR and asked of the user, who kept it
  on 2026-11-24. Run 10: APPROVE (all fixed; no new code finding).
- **Coverage:** from PR #90's CI comment on its final head `d56e1f5` (2026-11-25 04:55 KST, [run](https://github.com/snuhcs-course/swpp-2026-project-team-04/actions/runs/45473533173)): `flutter analyze` clean, `flutter test` 4240 passed, 10 skipped, 0 failed; Model 99.4% (871 / 876), ViewModel 98.4% (2127 / 2162),
  Service 97.5% (4973 / 5099), View 98.0% (12635 / 12898), total 97.9%, all four targets met; server pytest 157 passed, 97% (target 90%). Not in
  the coverage numbers: `settings_screen_test.dart` (timed out). Filled 2026-12-03 (A23).
- **Phone check of the effects: the last phone check, done 2026-11-24 22:21–22:25** by the user on the Galaxy
  S26+ with the build of `21fc291` (it holds A4's `d56e1f5`), the phone off the laptop, checked on a screen
  recording. Recorded on P16's branch: A2–A5 take no more commits after their Codex reviews (the user,
  2026-11-24; the message is in P16's Prompt Log). STAGE 3 (the high plank), two rounds:
  - First round: a 30 s clear with three stars: "그대로 버텨!", ★1 "좋아!", ★2 "잘한다!", and the stars' pop.
  - Second round: warnings at 0:02 and 0:05 ("무릎 떼요"). At the second, "실패!" and the warning's words showed
    together for about 1.4 s and the leave button was gone; the fail screen had two reason chips.
  - The sounds, from the app's audio in the recording: the setup track, then the battle track right after GO; a
    short sound right after ★1 and right after ★2; the whistle at the first warning; at the second warning the
    battle track stopped and the jingle started; at the 30 s clear the jingle started (about 4 s).
  - Timed on the recording: "그대로 버텨!" was covered by the GO! text for its first 0.6–0.8 s and clearly seen
    for about 1.2 s; each star bubble for about 1 s. The user finds them too fast: a follow-up after the merge.
  - The second warning was standing up, but its reason read "무릎 떼요": checked in the follow-up.
  - Not in the recording: a clear ended by warnings after a star ("삐익!", the win jingle, the clear). It stands
    on the tests 'a clear by two warnings lights the stars held' and 'a clear ended by warnings plays the win
    jingle at once'. Leaving mid-stage is not in the results either ('leaving before a result brings the menu
    music back').

### Test cases added in the effects follow-up
| Layer | File | What it covers |
|---|---|---|
| ViewModel | `test/viewmodels/hold_stage_viewmodel_test.dart` | 'GO shows the pose's start words for 2 s, read out'; 'with an entry the start words stay until the time starts'; 'a warning takes the start bubble'; 'the first two stars are cheered for 1 s, the third is not'; 'a warning takes the cheer'; 'a second warning with no star: 실패! for 1.5 s, nothing judged'; 'a second warning after a star: the whistle stays, then a clear'; 'leaving in the moment shows no result and keeps nothing' |
| View | `test/screens/hold_stage_screen_test.dart` | 'GO: "그대로 버텨!" in the white bubble for 2 s, read out'; 'a warning takes the start bubble's place'; 'the first and second stars: a lime cheer, a smile, a pop and the good sound, once each'; 'the cheer ends at the owner on every floor' (142, 140, 150); '"잘한다!" fits 360 × 780 at 1.3x text / 320 × 640 at 1.3x / 320 × 640 at 1.0x'; 'with reduced motion the stars do not pop'; 'a warning takes the cheer's place'; 'a second warning with no star: "실패!" over the stage, the warning kept below for 1.5 s, then the reasons in order'; 'the battle's music at the battle's moments'; 'a second warning with no star plays the lose jingle at once'; 'a clear ended by warnings plays the win jingle at once'; 'leaving before a result brings the menu music back'; the size tests 'a clear and a fail fit …' now also see "실패!" |

#### 2026-11-24 · code at commit `3ffed5f` (notes only) · step A4: the phone check and the user's answers
No code changed. The user's phone check of 2026-11-24 went into A4's entry above (spec 9, with the build it ran),
and the user's answer on a clear ended by warnings into the effects entry (local task.md, A4 Decisions, 2026-11-24).

Commands, in `gymrats_app/` on Windows, without coverage (this PC's rule): the same as A4's entry above.

- **Tests:** `flutter analyze` found no issues. `flutter test` 4109 passed, 0 failed, 10 skipped (2026-11-24, on
  `47ea0d1`, the code of `3ffed5f`; the same 10 skips as above). The first full run had one failure outside A4:
  `test/services/online/online_battle_integration_test.dart`, 'the game on the phones +5 AVERAGE shows at once; the
  same answer keeps it, and a third phone's average rep reads as average'. It is an intermittent failure outside A4;
  its cause was not found (that run kept only the summary, not the failure message). The file then passed twice alone
  (60 tests each time), and the full rerun passed. Nothing in `lib/services/online/`, its tests or `server/` changed
  here. Plan: watch it in the PR's CI run; it is not A4's file, so it is left to that file's owner if it fails again.
- **Review:** local reviewer A4 run 11, APPROVE; its five Minors were fixed before the commit (two references a reader
  of this branch could not follow, the timing note, this failure's reason and plan, the local status row).
- **Coverage:** from PR #90's CI comment on its final head `d56e1f5` (2026-11-25 04:55 KST, [run](https://github.com/snuhcs-course/swpp-2026-project-team-04/actions/runs/45473533173)): `flutter analyze` clean, `flutter test` 4240 passed, 10 skipped, 0 failed; Model 99.4% (871 / 876), ViewModel 98.4% (2127 / 2162),
  Service 97.5% (4973 / 5099), View 98.0% (12635 / 12898), total 97.9%, all four targets met; server pytest 157 passed, 97% (target 90%). Not in
  the coverage numbers: `settings_screen_test.dart` (timed out). Filled 2026-12-03 (A23).

#### 2026-11-24 · code at commit `94f6416` · step A4, fourth follow-up on `codex/iter5-hold-plank` (the leave dialog at a stage's end; `main` merged in)
The P16 session found, and the user had it fixed (local task.md, A4 Decisions, 2026-11-24): in a second warning's
1.5 s (`HoldTiming.endShow`, with "실패!", or "삐익!" after a star) the leave dialog stayed open and could be opened,
and leaving then closed the stage without its result, so its stars were not kept. A battle closes the dialog when it
ends.
- **Now (`94f6416`, `lib/screens/hold_stage_screen.dart`):** the moment the stage ends (a second warning's moment, or
  the result at the third star) an open dialog closes, and until the result shows neither back nor the leave button
  opens one. The result and its stars always come with the result screen. The view model is unchanged.
- **`main` merged in (the user's word, 2026-11-24):** `origin/main` `69b0520` (#86, #93, #94) first (`166de3b`, no
  conflict), then A2 (`78e61dc`) and A3 (`6bda1e0`), each bringing only its own merge entry; the testing notes'
  conflicts kept both sides, each step's new entry after its own section. The user chose this order after the local
  harness blocked merging A2 straight in: the merge commit, made by hand for the notes' conflict, counted `main`'s
  62 files as outside A4's scope, and the harness leaves `main`'s files out only when the second parent is
  `origin/main`.

Commands, in `gymrats_app/` on Windows, without coverage (this PC's rule): `flutter pub get` (#93 added a package),
then the same as A4's entry above.

- **Before the fix:** the three new tests failed on the old screen (the dialog stayed in the moment, and opened in it).
- **Tests:** `flutter analyze` found no issues. `flutter test` 4238 passed, 0 failed, 10 skipped (2026-11-24, on
  `6bda1e0`; the same 10 skips as above): 4109 before, 3 new, and 126 that came with `main`.
  `test/screens/hold_stage_screen_test.dart`: 47 passed.
- **New tests:** 3, in `test/screens/hold_stage_screen_test.dart`.
- **Other checks:** `ownership_guard.py --check-staged` OK on the fix and on the two hand-made merge commits;
  `--check-diff` OK (64 paths against `origin/main`); the stacked-branch intersection with A2's and A3's branches
  still lists 21 paths. Server `pytest` was not run: `server/` is `main`'s, unchanged by A4.
- **Review:** local reviewer A4 run 12, APPROVE. It ran the three new tests on a copy with the old screen (each
  fails at its dialog check), checked the third-star path (the existing 'the hold ending while asking closes the
  question'), a dialog opened just before the end, and that each merge differs from the automatic one only in the
  notes, by exactly the lower step's own entry. Its Minors: these AI notes lacked the follow-ups' evidence (a short
  block added to A4's section), the local status row (updated), and one left for the user: in the 1.5 s the leave
  button is still drawn and announced, though it opens nothing, while the battle hides its button once decided.
- **Coverage:** from PR #90's CI comment on its final head `d56e1f5` (2026-11-25 04:55 KST, [run](https://github.com/snuhcs-course/swpp-2026-project-team-04/actions/runs/45473533173)): `flutter analyze` clean, `flutter test` 4240 passed, 10 skipped, 0 failed; Model 99.4% (871 / 876), ViewModel 98.4% (2127 / 2162),
  Service 97.5% (4973 / 5099), View 98.0% (12635 / 12898), total 97.9%, all four targets met; server pytest 157 passed, 97% (target 90%). Not in
  the coverage numbers: `settings_screen_test.dart` (timed out). Filled 2026-12-03 (A23).

### Test cases added in the fourth follow-up
| Layer | File | What it covers |
|---|---|---|
| View | `test/screens/hold_stage_screen_test.dart` | 'a second warning while asking closes the question at once, then the fail screen' (the dialog gone with "실패!", then 다시 도전, the screen not closed); 'in a second warning's moment back and the leave button open no dialog' (then the fail screen); 'a star, then a second warning while asking: the clear shows and its star is kept' ("삐익!", back opens nothing, then 클리어! and the store keeps 1 star) |

#### 2026-11-24 · code at commit `f28cac6` · step A4, fifth follow-up on `codex/iter5-hold-plank` (the leave button at a stage's end)
The reviewer's Minor in the fourth follow-up (run 12) was left to the user: in a second warning's 1.5 s the leave
button was still drawn and announced, though it opened nothing. The user had it hidden as in a battle (local
task.md, A4 Decisions, 2026-11-24).
- **Now (`f430051`):** `lib/screens/hold_stage_screen.dart` passes no leave action to `HoldStagePlay` once the stage
  is over, and `lib/screens/hold_stage_play.dart` takes it as nullable (null hides the button), as `BattleArena`
  does once a battle is decided. `BattleCameraArea` then draws no button and keeps its place empty, as in a battle.
  The third star goes straight to the result, which has no leave button (`f28cac6` asserts it). The view model is
  unchanged.

Commands, in `gymrats_app/` on Windows, without coverage (this PC's rule): the same as A4's entry above.

- **Before the fix:** the two new tests and the changed one failed on the old screen (the button was still found).
- **Tests:** `flutter analyze` found no issues. `flutter test` 4240 passed, 0 failed, 10 skipped (2026-11-24, on
  `f430051`; the same 10 skips as above): 4238 before and 2 new. `test/screens/hold_stage_screen_test.dart`: 49
  passed, on `f430051` and again on `f28cac6` (one assertion added to an existing test).
- **New tests:** 2, and 2 changed, in `test/screens/hold_stage_screen_test.dart`.
- **Other checks:** `ownership_guard.py --check-staged` OK on `f430051` and `f28cac6`. Server `pytest` was not run:
  `server/` is unchanged.
- **Review:** local reviewer A4 run 13, APPROVE. It checked the button and its semantics node are gone for the whole
  1.5 s in both cases, the third-star path and back in the moment, and that `94f6416` stays. Its three Minors were
  fixed: "optional" in this entry (the parameter is nullable, still required), the third-star check (`f28cac6`), and
  the PR body.
- **Coverage:** from PR #90's CI comment on its final head `d56e1f5` (2026-11-25 04:55 KST, [run](https://github.com/snuhcs-course/swpp-2026-project-team-04/actions/runs/45473533173)): `flutter analyze` clean, `flutter test` 4240 passed, 10 skipped, 0 failed; Model 99.4% (871 / 876), ViewModel 98.4% (2127 / 2162),
  Service 97.5% (4973 / 5099), View 98.0% (12635 / 12898), total 97.9%, all four targets met; server pytest 157 passed, 97% (target 90%). Not in
  the coverage numbers: `settings_screen_test.dart` (timed out). Filled 2026-12-03 (A23).
- **Phone check:** done at the last phone check (the effects entry above): at the second warning the leave
  button was gone while "실패!" showed.

### Test cases added or changed in the fifth follow-up
| Layer | File | What it covers |
|---|---|---|
| View | `test/screens/hold_stage_screen_test.dart` | 'a second warning with no star: the leave button is gone for the whole moment, on the screen and to a screen reader' and 'a second warning after a star: …' (the button's icon and its semantics label `게임 나가기` are there before the warning; from the warning, at 0.75 s and 0.1 s before the end, neither is found; then 다시 도전 or 클리어!, the screen not closed); renamed from the fourth follow-up's 'in a second warning's moment back and the leave button open no dialog': 'in a second warning's moment there is no leave button and back opens no dialog' (the button is not found, back opens nothing, then the fail screen); 'the hold ending while asking closes the question' now also finds no leave button on the clear (`f28cac6`) |

#### 2026-11-23 · code at commit `0579a65` · step A5 `codex/iter5-hold-chair` (Add chair-pose judging, team order #8.4)
A5 adds the second held pose, the chair pose, on A4's hold stage (the local design hand-off's spec `p16-4/SPEC.md` v2,
not committed): the chair reading and the chair pose's bundle (`lib/services/pose/chair_hold.dart`). The screen, the
time and warnings, the icons, the sitting figure and the squat guide are A4's; the bundle only picks them. The user's
answers to the spec's section 9: knees in below 0.8 of the ankles' gap (a fixed line); sitting deeper than a level
thigh is held; no time limit on the entry.
- **Depth:** `SquatRepJudge.update`'s formula, worked in `ChairHoldReader` because that judge drops a squat 12 s after
  it starts down. Its public numbers (`passDepth` 0.75, `minLikelihood` 0.6, `smoothingTau` 65 ms, `baselineTau`
  500 ms) are read from the class; its private literals (0.7 standing, 300 ms, the 0.25 / 0.15 lines of the
  standing thigh's follow) are copied into `ChairLines`.
- **Reading:** unknown without a leg or the standing thigh; hips too high under 0.75 (standing up too); knees in when
  both knees and both ankles are seen and the knees are under 0.8 of the ankles' gap; both: the hips.
- **Earlier-stage files changed, approved by the user (act first, report after):** the chair line of
  `hold_poses.dart`, the demo's chair stages, and the two A4 tests that asserted the chair was stopped.
- **Built on A4's follow-up** (`014e4f0`, `1c325ab`, above): the reader gives the squat lines itself
  (`HoldGuideReader`), and the start after the entry is read as "시작".

The branch starts at A4's `82e281a`; A5's code is `7f26016` and `e1b0a76`, and A4's small-screen fix came in by
`git merge` (`0579a65`), so the runs below are on `0579a65`. I ran these in `gymrats_app/` on Windows on the code commit, without coverage
(this PC's rule):

```sh
flutter pub get
flutter analyze
flutter test
flutter test test/services/pose/chair_hold_test.dart test/services/pose/chair_hold_stage_test.dart
flutter test test/services/pose/chair_hold_test.dart test/services/pose/chair_hold_stage_test.dart test/services/pose/hold_judge_test.dart test/services/pose/high_plank_hold_test.dart test/viewmodels/hold_stage_viewmodel_test.dart test/screens/hold_stage_screen_test.dart
```

No camera, ML Kit, server or secure storage is needed: the tests use synthetic pose frames
(`test/support/pose_fixtures.dart`), the real `SquatRepJudge` and `HoldJudge` on a test clock, and for the screen a
scripted `SetupViewModel` over `FakeCameraService` and `FakePoseEstimator`, `MemoryArcadeProgressStore`,
`FakeSoundEffects` and a camera controller that is never opened.

| Component | Frameworks | Target | Actual | Date | Command / Report |
|---|---|---|---|---|---|
| Model | flutter_test | 90% | not changed by A5 | 11/23 | CI comment "Tests and coverage (GitHub Actions)" on the A5 PR |
| ViewModel | flutter_test, fakes | 90% | not changed by A5 (A4's view model, run with the chair bundle) | 11/23 | same CI comment |
| Service | flutter_test, fakes | 85% | 97.6% (5076 / 5199) (PR #92 CI, final head `d0d57f5`) | 11/23 | same CI comment |
| View | flutter_test (widget) | 75% | not changed by A5 (A4's screens, run with the chair bundle) | 11/23 | same CI comment |
| API server | pytest, pytest-django, pytest-cov | 90% | not changed by A5 | 11/23 | same CI comment |

- **Tests:** `flutter test` 4124 passed, 0 failed, 10 skipped (2026-11-23, `0579a65`). `flutter analyze` found no issues. The 10 skipped tests are
  the ones already skipped on `main` (a live server smoke test and 9 known push-up judge errors), untouched. In the
  notes review's own run (2026-11-24, same commit) one test outside A5 failed once under load,
  `test/services/online/online_battle_integration_test.dart` 'two real Flutter sessions match, exchange avatar pose
  and use server result', and passed twice when run alone; nothing in `lib/services/online/`, its tests or `server/`
  changed here.
- **New tests:** 40, in two files (30 + 10). Two A4 tests changed (the exception above). The two chair files with A4's
  four hold test files: 156 passed.
- **Other checks:** `ownership_guard.py --check-staged` OK on every commit and `--check-diff` OK on `0579a65` (67 paths against `origin/main`, A2's, A3's and A4's counted as inherited). The stacked-branch
  diff against `codex/iter5-hold-plank` lists 7 paths on `0579a65` (the three A5 files and the four approved
  earlier-stage files), and 10 after the notes commit (with the three personal notes).
- **Against the design shots:** the briefing, holding and both warnings of STAGE 5 were captured with the app's fonts
  at 360 × 780, 2x, with the real chair bundle, in a throwaway widget test (not committed), and compared by eye with
  `shots/hold_chair_brief.png`, `hold_chair_hold.png`, `hold_chair_warn.png` and `hold_chair_warn_knees.png`: the pose
  name and icon, the star times, the two checks, the clock, the warning words and icons and the sitting figure match.
  The "삐익!" bubble first looked half its size: it pops in over 0.22 s and the capture was taken in that frame; taken
  0.5 s later it matches. Where the shots draw the "엉덩이" line on the gray figure, the app draws the squat lines over
  the camera (`chair_hold_stage_test.dart` checks them with a camera controller).
- **Coverage:** from PR #92's CI comment on its final head `d0d57f5` (2026-11-25 05:06 KST, [run](https://github.com/snuhcs-course/swpp-2026-project-team-04/actions/runs/45475353662)): `flutter analyze` clean, `flutter test` 4294 passed, 10 skipped, 0 failed; Model 99.4% (871 / 876), ViewModel 98.4% (2127 / 2162),
  Service 97.6% (5076 / 5199), View 98.0% (12635 / 12898), total 97.9%, all four targets met; server pytest 157 passed, 97% (target 90%). Not in
  the coverage numbers: `settings_screen_test.dart` and `chair_hold_stage_test.dart` (timed out). Filled 2026-12-03 (A23).
- **Phone check (spec 7, Galaxy S26+), done 2026-11-24** by the user (the user's message of 2026-11-24 02:52, in the
  Prompt Log), with `lib/demo/hold_stage_demo.dart` built from the worktree's HEAD then, `e17e332` (the chair code of
  `77e1a75`, A4's code up to `4ef8a2f`). STAGE 5 · 1F: ⑤ sitting down slowly: no warning; ① 20 s held: a clear;
  ② the hips up: "더 앉아요"; ③ knees in: "무릎 벌려요". ④ leaving the picture: hard to do in a good pose, so another
  warning came first; left to the tests ('out of the picture for over 1 s is off screen' in `chair_hold_test.dart`,
  'out of the picture: the clock stops and the box says 화면 안으로' in `chair_hold_stage_test.dart`). Each warning
  came almost at once (the user's words). The USB cable was out, so neither the 0.5 s itself nor the console's
  `standingThigh`, depth and knee numbers were seen; by what the poses did, the 0.8 knee line was right. No line
  value changed.
- **Shortfall against spec 7:** its last item asks for the depth range of a good chair pose and the knee ratios
  (good, knees in) in these notes; they were not seen. The user's decision (2026-11-24): they are measured at the last
  phone check, with the USB cable in, from the `flutter run` console (the lines to read are in the start bubble's
  entry below). They could not be seen there: the last phone check (2026-11-24 22:21–22:25) did not try the chair
  pose and had to run with the phone off the laptop, so there was no console. Closed: 콘솔로 재지 않음(사용자 확인 12/3).

### Test cases added or changed in this step
| Layer | File | What it covers |
|---|---|---|
| Service | `test/services/pose/chair_hold_test.dart` (new) | the bundle (squat setup, entry, checks, words, icons, figure, guide; `HoldPoses.of` on stages 5, 11, 17, 23); the numbers are the squat judge's and one new knee line; the same frames give `SquatRepJudge`'s depth exactly within 12 s, and past 12 s the squat judge drops it while the reader goes on; a frame gap keeps the standing thigh; depth 0.751 held, 0.749 hips too high; standing up is hips too high; a depth over 1 is held; knees 0.79 in, 0.81 held; hips and knees together read as hips; each knee or ankle not seen skips the knees; no leg, an ankle above its knee, or no standing thigh is unknown; the standing thigh from 300 ms standing in the 3·2·1, or after GO, unchanged while seated or halfway up, following slowly while standing; the guide's hips, knees and phases; no lines without a leg; the debug print twice a second; with `HoldJudge` on a fake clock: no time or warning while standing after GO, the start 0.6 s after first held, a hips-too-high and a knees-in warning ending the stage, off screen after 1 s unseen, the third star at 20 s |
| View | `test/services/pose/chair_hold_stage_test.dart` (new) | STAGE 5 with the real bundle: the briefing at 412 × 915 and 360 × 780 (pose, icon, stars, two checks); the squat setup and its standing figure; standing after GO keeps 0:00 in a green frame with no warning; seated, "시작" is read once and the clock runs; the squat lines stay over the camera past 12 s with no squat judge of their own; each warning (더 앉아요, 무릎 벌려요, 화면 안으로): words, icon, red frame, 멈춤, the reject sound, the announcement, and the time running again; held to the third star, a clear with three stars kept |
| Service | `test/services/pose/high_plank_hold_test.dart` (changed, approved exception) | 'the chair pose is A5's bundle, not this one' replaces 'the chair pose is stopped until A5' |
| ViewModel | `test/viewmodels/hold_stage_viewmodel_test.dart` (changed, approved exception) | 'a chair stage opens on A5's chair pose' replaces 'a chair stage is stopped until A5 gives its pose' |

### Acceptance criteria → tests (the A5 spec, section 7; the local task.md left the step's criteria to the spec)
- Depth → chair_hold_test: 'the same frames give the squat judge's depth, within 12 s', 'past 12 s down the squat
  judge drops it; the depth goes on'
- Judging → chair_hold_test: 'a depth of 0.751 is held, 0.749 is the hips too high' (0.75 line), 'knees at 0.79 of the
  ankles' gap are knees in, at 0.81 held' (0.8 line), '… not seen: the knees are not read' (4 tests), 'no leg seen is
  unknown', 'without the standing thigh it is unknown', 'hips under the knees (a depth over 1) are held'
- Standing thigh → chair_hold_test: 'standing in the 3·2·1 takes it after 300 ms', 'not standing in the 3·2·1, it is
  taken after GO', 'it does not change while seated, nor halfway up'
- Entry, fake clock → chair_hold_test: 'standing after GO: the time stays at 0, with no warning', 'seated, the time
  starts 0.6 s after the pose is first held', 'then a warning is A4's: 0.5 s of hips too high, then knees in'
- Screens → chair_hold_stage_test: 'names the chair pose, its stars and its two checks at …' (2 tests); '… the box
  says …' (3 tests: words and icon per reason); '자세 잡기 opens the squat battle's setup and its figure'; 'the squat
  height lines stay over the camera past 12 s'
- Regression → the full `flutter test` above (A4's high plank and the squat battle's tests pass)
- Phone check → above (2026-11-24); the start bubble's phone check is the last TODO, in the start bubble's entry below.

#### 2026-11-24 · code at commit `77e1a75` · step A5 follow-up: the standing thigh after GO
The user decided (2026-11-24, local task.md, A5 Decisions) to narrow the spec's "the standing thigh follows while
standing" to the 3·2·1, without waiting for the phone check. `SquatRepJudge`'s rule lets the standing thigh follow
while the depth is under 0.25 and the thigh still counts as standing (at least 0.7 of the shin), which is also true
on the way down; a slow sit therefore lowered it, and a true 0.8 read under 0.75 ("더 앉아요"; reviewer A5 run 1).
- **Now:** the 3·2·1's frames take the standing thigh and follow it as the squat judge's does (the depth parity of
  section 7 holds there); from GO on it is fixed for the play. Without one by GO, the first 300 ms standing after GO
  takes it, once, and it is not followed either.
- This replaces, for frames after GO, the A5 entry's "the standing thigh's follow" above; that entry is kept as it was.

Commands, in `gymrats_app/` on Windows, without coverage (this PC's rule): the same as the A5 entry above.

- **Tests:** `flutter test` 4131 passed, 0 failed, 10 skipped (2026-11-24, `77e1a75`; the same 10 skips as above). `flutter analyze` found no issues. The two chair files: 47
  passed (37 + 10).
- **New tests:** 7 in `test/services/pose/chair_hold_test.dart`; 4 changed (the depth parity test now reads the frames
  as the 3·2·1 does; the 12 s test takes GO at 1 s and expects the real 0.9; the two follow tests run in the 3·2·1).
- **Coverage:** from PR #92's CI comment on its final head `d0d57f5` (2026-11-25 05:06 KST, [run](https://github.com/snuhcs-course/swpp-2026-project-team-04/actions/runs/45475353662)): `flutter analyze` clean, `flutter test` 4294 passed, 10 skipped, 0 failed; Model 99.4% (871 / 876), ViewModel 98.4% (2127 / 2162),
  Service 97.6% (5076 / 5199), View 98.0% (12635 / 12898), total 97.9%, all four targets met; server pytest 157 passed, 97% (target 90%). Not in
  the coverage numbers: `settings_screen_test.dart` and `chair_hold_stage_test.dart` (timed out). Filled 2026-12-03 (A23).
- **Review:** local reviewer A5 run 4, APPROVE; it ran the new tests on the old reader (8 fail) and on a reader that
  never follows (the 3·2·1 tests fail), so both halves of the rule are guarded. Its Minors were fixed before the
  commit (the skips' reason here, two wording lines in the AI notes, a halfway-up step in 'after GO it never
  changes'), except one left for the phone check: a standing thigh taken after GO is taken once, so a user who sat
  through the 3·2·1 and then rises slowly after GO can have it taken before fully up (simulated: a 3 s rise, then a
  true 0.8 reads 0.739). The setup's auto start restarts its count on any frame that is not ready, so the user
  normally stands through the 3·2·1.
- **Phone check:** ⑤ (sitting down slowly) checks this change: done 2026-11-24 on `e17e332`, no warning (A5 entry
  above). The slow rise after GO above is not in the user's results. The user's decision (2026-11-24): the last phone
  check tries it once (the start bubble's entry below says how and which console lines to read). It could not
  be tried: the last phone check had to run with the phone off the laptop (no console), and the chair pose was
  not tried.

### Test cases added or changed in the follow-up
| Layer | File | What it covers |
|---|---|---|
| Service | `test/services/pose/chair_hold_test.dart` | 'down to 0.8 over 3 s / 4 s / 6 s reads 0.8 and is held, where the squat judge's rule reads under 0.75' (3 tests: the reader's depth is the true 0.8 and held, while `SquatRepJudge` on the same frames reads under 0.75); 'the entry ends and the time runs, with no warning' (a slow sit after GO on A4's `HoldJudge`); 'sitting again slowly after a warning runs the time again'; 'after GO it never changes: standing, halfway up or seated'; 'taken after GO, it is taken once and not followed'; changed: 'the same frames give the squat judge's depth, within 12 s' (as the 3·2·1 reads them), 'past 12 s down the squat judge drops it; the depth goes on' (GO at 1 s, the real 0.9), 'in the 3·2·1 it does not change while seated, nor halfway up', 'in the 3·2·1, standing, it follows slowly' (renamed from the A5 entry's 'it does not change while seated, nor halfway up' and 'standing, it follows slowly', which ran after GO) |

#### 2026-11-24 · code at commit `4767873` · step A5: the chair pose's start bubble (A4's effects merged)
A4's hold effects (`3ffed5f`, its entry above) came in by `git merge` (`37e987c`; the notes' add/add conflicts kept every
entry). The chair pose's part (the effects spec 3 and 7): its start words "스쿼트 자세로" / "버텨!" on two lines
(`chairHold.startWords`), shown from GO and gone when the time starts, when "시작" is read.

Commands, in `gymrats_app/` on Windows, without coverage (this PC's rule): the same as the A5 entry above.

- **Tests:** `flutter test` 4159 passed, 0 failed, 10 skipped (2026-11-24, `4767873`; the same 10 skips as above). `flutter analyze` found no
  issues. The two chair files: 50 passed (37 + 13).
- **New tests:** 3 (the size cases); 3 changed: the bundle test checks the two lines, and the two entry tests now see
  the bubble and hear "스쿼트 자세로 버텨!" before "시작".
- **Other checks:** `ownership_guard.py --check-staged` OK; `--check-diff` OK (67 paths).
- **Review:** local reviewer A5 run 5, APPROVE; its Minors fixed before the commit (stronger size checks, these
  lines, the Prompt Log's order).
- **Coverage:** from PR #92's CI comment on its final head `d0d57f5` (2026-11-25 05:06 KST, [run](https://github.com/snuhcs-course/swpp-2026-project-team-04/actions/runs/45475353662)): `flutter analyze` clean, `flutter test` 4294 passed, 10 skipped, 0 failed; Model 99.4% (871 / 876), ViewModel 98.4% (2127 / 2162),
  Service 97.6% (5076 / 5199), View 98.0% (12635 / 12898), total 97.9%, all four targets met; server pytest 157 passed, 97% (target 90%). Not in
  the coverage numbers: `settings_screen_test.dart` and `chair_hold_stage_test.dart` (timed out). Filled 2026-12-03 (A23).
- **Phone check of the start bubble (the last phone check, with A4's effects):** not done: the chair pose was not
  tried at the last phone check (2026-11-24 22:21–22:25, the build of `21fc291`, the phone off the laptop);
  recorded on P16's branch, as A4's. The chair's judging stands on the check of 02:52 on `e17e332` (the A5 entry
  above), the two-line start bubble on the tests (the criteria below). The two console checks planned with it
  (the user's decisions, 2026-11-24) could not be seen: they need the USB cable in (`flutter run -t
  lib/demo/hold_stage_demo.dart -d <device>`, a debug build), and the check had to run with the phone off the
  laptop. Closed: 콘솔로 재지 않음(사용자 확인 12/3). Left as planned:
  1. **The numbers of spec 7.** The reader prints twice a second, on Android after `I/flutter (…):`,
     `chair_hold <3-2-1|hold> depth=<0.000> knees=<0.000> standingThigh=<0.0> <reading>`; each number is `null`
     until it exists (depth and the standing thigh until a standing thigh is taken, knees until a frame shows both
     knees and both ankles, then the last such frame's). The reading is `HoldReading.ok`, `HoldReading.unknown`,
     `HoldReading.broken(chair.low)` ("더 앉아요") or `HoldReading.broken(chair.kneesIn)` ("무릎 벌려요"); "화면
     안으로" comes from the time's rule, not this line. Read the `chair_hold hold` lines (after GO): `depth=` while
     seated in a good chair pose (its lowest and highest; held from 0.75), `knees=` in a good pose and with the knees
     pulled in (knees in under 0.8), and `standingThigh=` (the standing thigh, fixed from GO). Write the ranges here.
  2. **The slow rise after GO (reviewer A5 run 4), once.** The case needs no standing thigh by GO. Two lines decide
     it: the setup counts a leg as standing from a thigh of 0.25 of the shin (`SetupChecker`, its standing check),
     the reader only from 0.7 (`ChairLines.standingThigh`), for 0.3 s (`ChairLines.standingFor`). A full sit restarts
     the 3·2·1, so bend to about a half squat in the setup, before the 3·2·1 can start, and hold that bend through
     the count. The `chair_hold 3-2-1` lines should then show `standingThigh=null` up to GO. A thigh once taken stays
     for the whole play (the reader is made at 자세 잡기): if a `3-2-1` line shows a number, leave and open the stage
     again. After GO, rise slowly, over about 3 s, then sit down into a good pose. The first `chair_hold hold` line
     with a number after `standingThigh=` shows the thigh taken; compare it with the `standingThigh=` of a play where
     you stood through the 3·2·1, and note the seated `depth=` and whether "더 앉아요" came. If no bend keeps the count
     going with `standingThigh=null`, write down the bends tried and whether the count restarted.
- **Acceptance criteria → tests (the effects spec, the chair's part):** 6.1 shown while entering and gone at the
  start → 'standing after GO: 0:00, 버틴 시간, a green frame, no warning', 'seated, the time starts with "시작" and
  runs'; 6.5 sizes → 'the two-line start bubble and "좋아!" fit …' (3 tests); 6.6 read out → the `said` checks in the
  same two entry tests.

### Test cases added or changed for the start bubble
| Layer | File | What it covers |
|---|---|---|
| Service | `test/services/pose/chair_hold_test.dart` | 'is set up as a squat, entered after GO, with its own words' now checks `startWords` |
| View | `test/services/pose/chair_hold_stage_test.dart` | 'standing after GO: 0:00, 버틴 시간, a green frame, no warning' (the two lines shown and read); 'seated, the time starts with "시작" and runs' (the bubble goes when the time starts); 'the two-line start bubble and "좋아!" fit 360 × 780 at 1.3x text / 320 × 640 at 1.3x / 320 × 640 at 1.0x' (new) |

#### 2026-11-24 · code at commit `4767873` (notes only) · step A5: the chair pose's phone check, A4's notes merged
No code changed. A4's notes of the same day (`f3f45ac`: the plank's phone check, the user's decision on a clear
ended by warnings) came in by `git merge` (`ac30f40`; the testing notes' conflict kept both sides, A4's entry before
A5's). The chair pose's phone check of 2026-11-24 went into the A5 entry above (spec 7, with the build it ran).

Commands, in `gymrats_app/` on Windows, without coverage (this PC's rule): the same as the A5 entry above.

- **Tests:** `flutter analyze` found no issues. `flutter test` 4159 passed, 0 failed, 10 skipped (2026-11-24, on
  `ac30f40`, the code of `4767873`; the same 10 skips as above).
- **Review:** local reviewer A5 run 6, APPROVE (the merge checked against both parents, the results against the
  message). Its Minors were fixed before the commit: the slow sit's and the slow rise's lines said more than the
  message (now a TODO for the user's choice), the missing numbers of spec 7 named as a shortfall (TODO), one word
  added to the user's statement in the AI notes, these lines. One was left: `origin/main` is ahead of every stage
  branch; it is merged up the stack before the PRs leave draft (not a notes change).
- **Coverage:** from PR #92's CI comment on its final head `d0d57f5` (2026-11-25 05:06 KST, [run](https://github.com/snuhcs-course/swpp-2026-project-team-04/actions/runs/45475353662)): `flutter analyze` clean, `flutter test` 4294 passed, 10 skipped, 0 failed; Model 99.4% (871 / 876), ViewModel 98.4% (2127 / 2162),
  Service 97.6% (5076 / 5199), View 98.0% (12635 / 12898), total 97.9%, all four targets met; server pytest 157 passed, 97% (target 90%). Not in
  the coverage numbers: `settings_screen_test.dart` and `chair_hold_stage_test.dart` (timed out). Filled 2026-12-03 (A23).

#### 2026-11-24 · code at commit `4767873` (A5 unchanged) · step A5: `main` and A4's leave dialog fix merged in
No A5 code changed. At the user's word (2026-11-24, the Prompt Log under A4's heading), `origin/main` `69b0520`
(#86, #93, #94) was merged first (`6a8ce7f`, no conflict), then A4 (`ca2cf6a`: its leave dialog fix `94f6416`, and
A2's and A3's `main` merges). That merge's conflicts were only in the testing notes and the AI notes, where A4's new
entries and A5's met at the same place; both kept, A4's first. The user's two decisions for the last phone check
(spec 7's numbers with the cable in; the slow rise after GO, once) are in the TODOs above, with the console lines.

Commands, in `gymrats_app/` on Windows, without coverage (this PC's rule): `flutter pub get` (#93 added a package),
then the same as the A5 entry above.

- **Tests:** `flutter analyze` found no issues. `flutter test` 4288 passed, 0 failed, 10 skipped (2026-11-24, on
  `ca2cf6a`; the same 10 skips as above): 4159 before, A4's 3 new and 126 from `main`.
- **Other checks:** `ownership_guard.py --check-staged` OK on `ca2cf6a` (the notes and A4's two inherited files);
  `--check-diff` OK (67 paths against `origin/main`); the stacked-branch diff against `codex/iter5-hold-plank` lists
  10 paths, as before. Server `pytest` was not run: `server/` is `main`'s, unchanged by A5.
- **Review:** local reviewer A5 run 7, CHANGES_REQUESTED: the slow rise's steps could not be done as written (a
  user upright when the 3·2·1 starts gives the reader 0.3 s of standing at once, and the thigh stays for the play),
  and their fallback ("the case cannot happen") did not follow from the code (the setup counts standing from 0.25 of
  the shin, the reader from 0.7); now a half squat held through the count, the two lines, what to do when a thigh
  was taken, and what to write if no bend works. Minors: the two fault ids, and `null` before a value exists. All
  fixed; run 8: APPROVE (its one Minor, run 7 missing from the AI notes, fixed before the commit).
- **Coverage:** from PR #92's CI comment on its final head `d0d57f5` (2026-11-25 05:06 KST, [run](https://github.com/snuhcs-course/swpp-2026-project-team-04/actions/runs/45475353662)): `flutter analyze` clean, `flutter test` 4294 passed, 10 skipped, 0 failed; Model 99.4% (871 / 876), ViewModel 98.4% (2127 / 2162),
  Service 97.6% (5076 / 5199), View 98.0% (12635 / 12898), total 97.9%, all four targets met; server pytest 157 passed, 97% (target 90%). Not in
  the coverage numbers: `settings_screen_test.dart` and `chair_hold_stage_test.dart` (timed out). Filled 2026-12-03 (A23).

#### 2026-11-24 · code at commit `200816d` (tests only) · step A5: A4's leave button fix merged in
No A5 app code changed. At the user's word (2026-11-24, the Prompt Log under A4's heading), A4 `d56e1f5` was merged in
(`29e1337`): from a second warning to the result the leave button is gone from the screen and the semantics tree, as
in a battle (`f430051`, `f28cac6`). The chair pose's stages use the same screen; A4's tests drive the high plank,
so `200816d` checks it on a chair stage too (reviewer run 9's Minor). `origin/main` had not moved (`69b0520`, already merged), so it was not merged
again. The only conflict was in the testing notes, where A4's new entry and A5's met at the same place; both kept,
A4's first. The merge brings exactly A4's change (6 files, the same added and removed lines as `471885d..d56e1f5`).

Commands, in `gymrats_app/` on Windows, without coverage (this PC's rule): the same as the A5 entry above.

- **Before the test:** the new chair test failed on A5's screen from before the merge (`b6e90d7`): the button was
  still found at the second warning.
- **Tests:** `flutter analyze` found no issues. `flutter test` 4290 passed, 0 failed, 10 skipped on `29e1337`, then
  4291 passed, 0 failed, 10 skipped on `200816d` (2026-11-24; the same 10 skips as above): 4288 before, A4's 2 new
  and 1 new here. `test/services/pose/chair_hold_stage_test.dart`: 14 passed.
- **New tests:** 1, and 1 changed, in `test/services/pose/chair_hold_stage_test.dart` (table below).
- **Other checks:** `ownership_guard.py --check-staged` OK on `29e1337` (A4's three inherited files and the notes)
  and on `200816d`;
  `--check-diff` OK (67 paths against `origin/main`); the stacked-branch diff against `codex/iter5-hold-plank` lists
  10 paths, as before. Server `pytest` was not run: `server/` is unchanged.
- **Review:** local reviewer A5 run 9, APPROVE. It checked the merge carries exactly A4's change (the three code
  files equal A4's), A5's own lines untouched, the conflict, and that `origin/main` had not moved. Its one Minor: no
  chair-stage test checked the leave button, though the entry has no time limit and the button is its way out
  (decision 9.3); fixed in `200816d`.
- **Coverage:** from PR #92's CI comment on its final head `d0d57f5` (2026-11-25 05:06 KST, [run](https://github.com/snuhcs-course/swpp-2026-project-team-04/actions/runs/45475353662)): `flutter analyze` clean, `flutter test` 4294 passed, 10 skipped, 0 failed; Model 99.4% (871 / 876), ViewModel 98.4% (2127 / 2162),
  Service 97.6% (5076 / 5199), View 98.0% (12635 / 12898), total 97.9%, all four targets met; server pytest 157 passed, 97% (target 90%). Not in
  the coverage numbers: `settings_screen_test.dart` and `chair_hold_stage_test.dart` (timed out). Filled 2026-12-03 (A23).

### Test cases added or changed with A4's leave button fix
| Layer | File | What it covers |
|---|---|---|
| View | `test/services/pose/chair_hold_stage_test.dart` | 'standing after GO: 0:00, 버틴 시간, a green frame, no warning' now also finds the leave button's icon and its semantics label `게임 나가기` while entering; new 'a second warning: no leave button until the result' (hips up twice: the button there after the first, gone from the second, still gone 0.1 s before the end, then 다시 도전) |

#### 2026-11-23 · code at commit `c8d6044` · step P16 `codex/iter5-ai-opponents` (Build arcade screens, team order #8.5)
P16 builds the arcade's screens on A2's rules and A3's art (P16 spec v2):
- **게임 시작:** two cards, 온라인 대결 and 아케이드 (design `PlayX`); the AI 1v1 card and the 이어하기 row are gone.
- **아케이드 홈:** the building's map with the 24 stages, the stars of 72, the bar with the stage to play, the stage
  sheet.
- **Stages:** a fight through the versus screen and the battle to its clear or fail; a boss match with its intro, R1,
  the break, R2 and the floor cleared (4F: 4층 클리어 with 5F 공사중). Stars are kept per account.
- **Shared screens, values only:** the battle gets the stage's character, AI level, floor rules, floor picture and
  boss round; the versus screen and the report name the stage. Online battles do not change.
- **Not yet:** section 8, the hold stages, waits for `codex/iter5-hold-chair` (A4 and A5) on origin.

The branch starts at `1ae69d1` (A2 `f074474` + A3 `071c7f0`). I ran the commands from the Plan in `gymrats_app/` on
Windows, on `7677fb6` (code `c8d6044`; `7677fb6` only merges A3's two newer note commits), without coverage. Coverage
comes from the PR's CI comment, "Tests and coverage (GitHub Actions)".

| Component | Frameworks | Target | Actual | Date | Command / Report |
|---|---|---|---|---|---|
| Model | flutter_test | 90% | 99.4% (884 / 889) (PR #91 CI, final head `12d44d5`) | 11/23 | CI comment "Tests and coverage (GitHub Actions)" |
| ViewModel | flutter_test, fakes | 90% | 98.5% (2503 / 2540) (PR #91 CI, final head `12d44d5`) | 11/23 | same CI comment |
| Service | flutter_test, fakes | 85% | 95.7% (5316 / 5552) (PR #91 CI, final head `12d44d5`) (no service changed) | 11/23 | same CI comment |
| View | flutter_test (widget) | 75% | 98.0% (14640 / 14940) (PR #91 CI, final head `12d44d5`) | 11/23 | same CI comment |
| API server | pytest, pytest-django, pytest-cov | 90% | not run: `server/` unchanged | 11/23 | – |

- **Tests:** `flutter test` 4131 passed, 0 failed, 10 skipped. `flutter analyze` found no issues. The 10 skipped tests
  are the same as on `main` (the live team-server smoke test and 9 known push-up judge errors).
- **Count change:** the 10 new test files hold 128 tests (view model 30, map 13, parts 26, flow 16, home 12, boss 9,
  matchup 9, sheet 6, result frame 4, play card 3). Changed files gained 26 (result screen 6, versus 5, battle 5,
  stage 4, arena 2, theme 2, report 1, exit button 1). In `play_screen_test.dart` and `main_test.dart` 7 AI 1v1 tests
  were replaced by 7 arcade ones (spec 3, 13.1).
- **Bugs the tests found before the phone:** the stage sheet's route semantics asserted (`scopesRoute` without
  `explicitChildNodes`); a band row and a star row overflowed (the design's 1-point gap is between the three stars,
  not after each); the floors' name tags did not show until the first scroll. Each test failed first, then passed.
- **Earlier failing runs, fixed in this step:** the first full run after the play page changed had 20 failing tests
  in `main_test.dart`, `play_screen_test.dart`, `home_screen_test.dart` and `online_lobby_screen_test.dart`: they went
  through the AI 1v1 card, the 이어하기 row or the card name "온라인 1v1". They were rewritten for the arcade, or their
  one line was changed (the two exception files list).
- **Reviewer:** run 1 CHANGES_REQUESTED (4 Major, 5 Minor), run 2 APPROVE with one Minor, fixed. The fixes added 11
  view-model tests (the battle's outcome; the AI level and floor rules handed to the battle).
- **Power loss:** at about 19:50 the laptop lost power during a test run. Afterwards the branch, `index.lock`, the
  diffs and the line endings were checked; nothing was half-written.
- **Other checks:** `ownership_guard.py --check-diff` ok (46 paths, run by the reviewer on the uncommitted tree; the
  commits passed `--check-staged` in the hook). The design-token rules of `test/design_tokens_test.dart` now also
  check the 9 new arcade screen and widget files. Server `pytest` was not run because `server/` did not change.
- **Coverage:** from PR #91's CI comment on its final head `12d44d5` (2026-11-25 16:05 KST, [run](https://github.com/snuhcs-course/swpp-2026-project-team-04/actions/runs/45563577016)): `flutter analyze` clean, `flutter test` 4773 passed, 10 skipped, 0 failed; Model 99.4% (884 / 889), ViewModel 98.5% (2503 / 2540),
  Service 95.7% (5316 / 5552), View 98.0% (14640 / 14940), total 97.5%, all four targets met; server pytest 278 passed, 98% (target 90%). Not in
  the coverage numbers: `chair_hold_stage_test.dart`, `online_battle_session_test.dart`, `chair_hold_test.dart` and `settings_screen_test.dart` (timed out). Filled 2026-12-03 (A23).
- **Shortfalls:** section 8 (hold stages) is not done: `codex/iter5-hold-chair` is not on origin yet. Until then the
  map's hold stages do nothing, so a player stops at STAGE 3 in the app.
- **Manual check:** on the Galaxy S26+ (spec 12), checked on 2026-11-24 on `9b59537` (the `b03ca98` entry below; the boss match through R2 and the 2F fever seen at the last phone check, the `7362fb4` entry's Manual check): 1F from the start to the boss once (with the
  hold stages, after section 8), the 2F first stage's fever from 15 s, and the map's stars and locks.

### Test cases added or changed in this step
| Layer | File | What it covers |
|---|---|---|
| Model | `test/models/matchup_test.dart` (new) | `Opponent.arcade`: record name "STAGE n · 캐릭터" and "STAGE n Rk · 캐릭터", character, pace, stage, round; other opponents unchanged; `isArcadeName` |
| ViewModel | `test/viewmodels/arcade_viewmodel_test.dart` (new) | progress per account, a failed read, a late answer dropped, refresh, sign-out; `record` keeps the most stars, a failed store keeps the progress; boss run; stage request; `finishBattle` for every fight and boss case and outside the arcade; `rulesOf`, `botOf`, `battleOf`; `ArcadeWords` |
| View | `test/screens/arcade_screen_test.dart` (new) | header only while reading; 17 of 72 stars; the bar; first scroll (STAGE 8 in the middle, STAGE 1 at the end, all cleared at the top); the sheet; cell taps (fight, hold hook, boss, locked); back from a stage reads again and opens the stage asked for; tap targets and labels |
| View | `test/screens/arcade_flow_test.dart` (new) | fight won by KO, lost, draw; 다시 도전, 아케이드로, back, 다음 스테이지; boss R1 lost, break then R2 lost, both won with the next floor open, 4F with 5F and the map at the top, R1부터 다시, R2 without R1; leave, replay |
| View | `test/screens/arcade_boss_screen_test.dart` (new) | intro: owner, rounds, star conditions lit by the best, 자세 잡기 to R1, back; break: score, R2 next, no rest timer, 자세 잡기 to R2, 그만하기 and back; tap targets |
| View | `test/widgets/arcade_map_test.dart` (new) | `ArcadeMapLayout` numbers, places, cell sizes, first scroll; a new account, STAGE 8 with 3F and 4F locked, 5F from the start, grey locked floors, taps, the user idling or celebrating, floor tags, HOLD and BOSS tags |
| View | `test/widgets/arcade_parts_test.dart` (new) | every glyph draws; star fill; face crop; white outline; mirrored figures; buttons; star goals and result stars; score line; title band; round pip; stripes; pedestal |
| View | `test/widgets/arcade_stage_sheet_test.dart` (new) | STAGE 8's sheet, 1F without a rule chip, stars lit by the best, 닫기 and 도전, route name |
| View | `test/widgets/arcade_result_frame_test.dart` (new) | the fail frame, the lost stand, a stand of its own, a short screen scrolls |
| View | `test/widgets/arcade_play_card_test.dart` (new) | the two cards' size, taps, arrow colors, labels |
| View | `test/screens/play_screen_test.dart` (updated) | two cards, no AI 1v1 or 이어하기, the PlayX pictures, the online card's fixed GYM마우스, the arcade card opens the arcade |
| View | `test/screens/versus_screen_test.dart` (updated) | an arcade stage: STAGE n, 아케이드로, the character with AI LV n, 자세 세팅 시작, leaving to the map; a bot outside the arcade unchanged |
| View | `test/screens/battle_screen_test.dart` (updated) | the stage's character on its floor's gym named by the character; the boss round on the stage and the camera; leaving ends the boss run; the end opens the arcade's clear and keeps stars; nothing added outside the arcade |
| View | `test/screens/result_screen_test.dart` (updated) | an arcade report: no scene, the record's name, 홈으로 and back to the map, 다시 대결 replays a fight or opens the boss intro, a past arcade record opens the arcade |
| View | `test/widgets/battle_stage_test.dart`, `battle_arena_test.dart` (updated) | the ROUND chip, fever and before the start; the floor picture over the grid and under the fever; passed through the arena; none online |
| View | `test/widgets/result_report_test.dart`, `exit_game_button_test.dart` (updated) | an arcade bot's name in the report; the 아케이드로 label |
| Design | `test/theme/app_theme_test.dart`, `test/design_tokens_test.dart` (updated) | the arcade's color and text tokens; the new files use tokens only |
| App flow | `test/main_test.dart` (updated) | 게임 시작 → 아케이드 → STAGE 1's sheet → versus → leaving returns to the map; STAGE 2 once STAGE 1 has a star; the matching page by its route; back steps; the online sheet's best |
| View | `test/screens/home_screen_test.dart`, `online_lobby_screen_test.dart` (updated) | the play page reads home's view model; the online card's new name |

### Acceptance criteria → tests (spec 12; the local task.md left the step's criteria to the spec)
- 게임 시작: two cards, the arcade card opens the arcade, no AI 1v1, online as before → 'shows the two cards and the rules, no AI 1v1 and no again row (P16 spec 3, 13.1)', 'the arcade card opens the arcade', 'the online card asks for the exercise, then opens the lobby'
- 홈: first progress, STAGE 8, all cleared → 'a new account: only STAGE 1 is open, and it is the one to play', 'STAGE 8: 1 to 7 with their stars, 3F and 4F locked (spec 12)', 'all 24 cleared: no bar, 72 stars, at the top with 5F'
- 홈: taps, star total, first scroll → 'cells: a played fight opens its sheet again, a boss its intro, a hold the hold screen; a locked one nothing (spec 4)', 'STAGE 8: 17 of 72 stars, and the bar with the stage to play (design ArcMap cur)', 'it opens with the stage to play about the middle of the map (spec 4)'
- 대결 판: versus, values handed, win, loss, 다시 도전, 다음 스테이지 → 'the header says STAGE n and the exit 아케이드로', 'the stage's character fights on its floor's gym, named by its character', 'rulesOf: the stage's floor's rules; outside the arcade the default', 'botOf: the stage's AI level; outside the arcade the chosen level', 'won by KO: 클리어!, the stars got, the next stage's card, and the stars kept', 'lost: 실패 with the score and no star; no star is kept', '다시 도전 opens the versus again over the map', '다음 스테이지 opens the next stage over the map: a fight's sheet, a hold's screen'
- 보스 매치: R1 lost, break and 그만하기, R2 lost, both won, 4F → 'R1 lost ends it: R1 패배, R2 locked, no stars', '그만하기 and back end the match: the map, no stars', 'R1 won: the break; R2 lost: R2 패배 with R1 checked', 'both won: n층 클리어!, the rounds, the next floor open; {n+1}층으로 opens its first stage', '4F: 4층 클리어! with 5F 공사중, and the map at the top (spec 1.6)'
- Online regression → 'without them, as online, neither is there', 'outside the arcade nothing is added to the stage', 'a bot outside the arcade keeps "AI" and 게임 나가기', and the full suite
- Phone check → (above): done on 2026-11-24, on `9b59537` and at the last phone check on `21fc291` (the boss
  match through R2 and the 2F fever; the `7362fb4` entry's Manual check)

#### 2026-11-23 · code at commit `8b975cf`, merged with A4 in `6074bf4` · step P16 `codex/iter5-ai-opponents`, section 8 and the results on A4's frame
After the first push the user chose not to wait for A5. A4 (`codex/iter5-hold-plank`, PR #90) was merged in
(`f9d1eba`, then `6074bf4` for A4's four follow-up commits), and:
- **Section 8, hold stages:** a hold cell opens A4's `HoldStageScreen` with the arcade's store, account and the
  user's character; its 다음 스테이지 reads the progress again and opens the next stage on the map.
- **Chair stages (5, 11, 17, 23) as high plank until A5:** only the way in changes (`ArcadeFlow.holdScreen`); the
  stage data, star seconds included, stay. A4's briefing still says "의자 자세" over the plank figure. Remove with A5.
- **Results on A4's frame (spec 6):** the fight and boss results use A4's `ArcadeResultFrame`; P16's interim frame
  (`lib/widgets/arcade_result_frame.dart`) and its test are deleted.
- **Boss screens scroll (reviewer run 3):** the intro and the break fill the view and scroll on short phones and
  with large text.

I ran the commands from the Plan in `gymrats_app/` on Windows, on `6074bf4`, without coverage. Coverage comes from
the PR's CI comment, "Tests and coverage (GitHub Actions)".

| Component | Frameworks | Target | Actual | Date | Command / Report |
|---|---|---|---|---|---|
| Model | flutter_test | 90% | 99.4% (884 / 889) (PR #91 CI, final head `12d44d5`) | 11/23 | CI comment "Tests and coverage (GitHub Actions)" |
| ViewModel | flutter_test, fakes | 90% | 98.5% (2503 / 2540) (PR #91 CI, final head `12d44d5`) | 11/23 | same CI comment |
| Service | flutter_test, fakes | 85% | 95.7% (5316 / 5552) (PR #91 CI, final head `12d44d5`) (no P16 service) | 11/23 | same CI comment |
| View | flutter_test (widget) | 75% | 98.0% (14640 / 14940) (PR #91 CI, final head `12d44d5`) | 11/23 | same CI comment |
| API server | pytest, pytest-django, pytest-cov | 90% | not run: `server/` unchanged | 11/23 | – |

- **Tests:** `flutter test` 4250 passed, 0 failed, 10 skipped (the same 10 as on `main`). `flutter analyze` found
  no issues.
- **Count change since `c8d6044`:** P16's new test files now hold 131 tests (128 before): `arcade_flow_test.dart` +3
  (hold stages), `arcade_screen_test.dart` +3 (a hold's 다음 스테이지, a hold left, the app's own way into a hold),
  `arcade_boss_screen_test.dart` +2 (a short phone, large text), `arcade_parts_test.dart` -1 (the removed result
  stars), `arcade_result_frame_test.dart` -4 (deleted with its frame). A4's tests come with the merges.
  `test/design_tokens_test.dart` now also checks A4's five `lib/screens/hold_stage_*.dart` files; they already pass
  (an exception, user decision 2026-11-23).
- **Bugs the tests found:** at 360 x 640 and with 1.3x text the boss screens' buttons were cut off (reviewer run 3).
  The new tests failed first, and also showed the break's score line overflowing at 1.3x; it now scales down.
- **Reviewer:** run 3 CHANGES_REQUESTED (1 Major, 4 Minor), run 4 APPROVE with 3 Minor. The character test now checks
  a chosen character, and A4's follow-up commits were merged; the third is below.
- **Known, in A4's files (not changed here):** with 1.3x text on 360 x 780, the label of A4's dark button
  (`HoldDarkButton`) overflows by 28 px with "R1부터 다시" and "다음 스테이지" (12 px on 320 x 640), and the frame's star
  row (three 92-wide columns) overflows by 20 px on a 320-wide phone. Found by the reviewer's own layout check and
  reported for A4's branch; once it is fixed there, a P16 test at these sizes on `ArcadeResultScreen` can guard it.
- **Other checks:** `ownership_guard.py --check-diff` ok (105 paths, after `6074bf4`). Server `pytest` was not run
  because `server/` did not change.
- **Coverage:** from PR #91's CI comment on its final head `12d44d5` (2026-11-25 16:05 KST, [run](https://github.com/snuhcs-course/swpp-2026-project-team-04/actions/runs/45563577016)): `flutter analyze` clean, `flutter test` 4773 passed, 10 skipped, 0 failed; Model 99.4% (884 / 889), ViewModel 98.5% (2503 / 2540),
  Service 95.7% (5316 / 5552), View 98.0% (14640 / 14940), total 97.5%, all four targets met; server pytest 278 passed, 98% (target 90%). Not in
  the coverage numbers: `chair_hold_stage_test.dart`, `online_battle_session_test.dart`, `chair_hold_test.dart` and `settings_screen_test.dart` (timed out). Filled 2026-12-03 (A23).
- **Manual check:** on the Galaxy S26+ (spec 12), checked on 2026-11-24 on `9b59537` (the `b03ca98` entry below; the boss match through R2 and the 2F fever seen at the last phone check, the `7362fb4` entry's Manual check): 1F from STAGE 1 to the boss with STAGE 3 on
  A4's screen and its stars on the map, a chair stage opening as high plank (the briefing says "의자 자세"), the 2F
  first stage's fever from 15 s, the map's stars and locks, and the boss screens with large text.

### Test cases added or changed in this phase
| Layer | File | What it covers |
|---|---|---|
| View | `test/screens/arcade_screen_test.dart` (updated) | a hold's 다음 스테이지 reads the progress again and opens the next stage; a hold left stays on the map; the app's own way into a hold: A4's screen for the stage with the arcade's store, account and the chosen character |
| View | `test/screens/arcade_flow_test.dart` (updated) | a plank stage opens A4's screen as it is; a chair stage runs as a high plank with its data unchanged; every chair stage and no plank stage takes the fallback; the results in A4's frame, each star read on its own |
| View | `test/screens/arcade_boss_screen_test.dart` (updated) | the intro and the break at 360 x 640 and with 1.3x text: no overflow, the buttons reachable |
| View | `test/widgets/arcade_parts_test.dart` (updated) | the result stars' test removed with them |
| View | `test/widgets/arcade_result_frame_test.dart` (deleted) | deleted with the interim frame (spec 6: A4's frame) |
| Design | `test/design_tokens_test.dart` (updated) | A4's five hold screens added to the checked files; the interim frame removed |

### Acceptance criteria → tests (spec 8 and 6)
- A hold cell opens A4's screen with the arcade's store and account → 'the app's own way into a hold: A4's screen for
  the stage, with the arcade's store, account and the user's character', 'a plank stage opens A4's screen as it is,
  with the arcade's store and account'
- A hold's 다음 스테이지 opens the next stage; leaving stays on the map → 'a hold's 다음 스테이지 reads the progress
  again and opens the stage after it (spec 8)', 'a hold left by 아케이드로 or mid-stage stays on the map'
- Chair stages as high plank until A5 → 'until A5, a chair stage runs as a high plank; its data stay', 'every chair
  stage takes the fallback, no plank stage does'
- Fight and boss results on A4's frame → 'won by KO: 클리어!, the stars got, the next stage's card, and the stars
  kept', 'lost: 실패 with the score and no star; no star is kept' (both find `ArcadeResultFrame`)
- Boss screens on small phones and large text → 'fits $label without overflow, scrolling to its buttons' (run for
  "a short phone" and "a large text size")
- Phone check → (above): done on 2026-11-24, on `9b59537` and at the last phone check on `21fc291` (the boss
  match through R2 and the 2F fever; the `7362fb4` entry's Manual check)

#### 2026-11-24 · code at commit `b03ca98`, merged with A5 in `0deb979` · step P16 `codex/iter5-ai-opponents`, the chair stages on A5
A5 (`codex/iter5-hold-chair`, PR #92) came up with A4's newer commits in it, including A4's fix for the two result
overflows (`f78ac2b`). It was merged in (`0deb979`; the three notes kept every step's section), and:
- **Chair stages on the chair pose:** the high-plank stand-in for STAGE 5, 11, 17 and 23 is removed. A4's screen now
  judges each stage's own pose (`HoldPoses.of(stage.pose)`: A5's chair pose or A4's high plank).
- **The results on small screens:** a new test runs the five arcade results (fight cleared and failed, boss failed in
  R2, floor cleared, 4F cleared) on a 320 x 640 phone and with 1.3x text on 360 x 780, and reaches every button.

I ran the commands from the Plan in `gymrats_app/` on Windows, without coverage. Coverage comes from the PR's CI
comment, "Tests and coverage (GitHub Actions)".

| Component | Frameworks | Target | Actual | Date | Command / Report |
|---|---|---|---|---|---|
| Model | flutter_test | 90% | 99.4% (884 / 889) (PR #91 CI, final head `12d44d5`) | 11/24 | CI comment "Tests and coverage (GitHub Actions)" |
| ViewModel | flutter_test, fakes | 90% | 98.5% (2503 / 2540) (PR #91 CI, final head `12d44d5`) | 11/24 | same CI comment |
| Service | flutter_test, fakes | 85% | 95.7% (5316 / 5552) (PR #91 CI, final head `12d44d5`) (no P16 service) | 11/24 | same CI comment |
| View | flutter_test (widget) | 75% | 98.0% (14640 / 14940) (PR #91 CI, final head `12d44d5`) | 11/24 | same CI comment |
| API server | pytest, pytest-django, pytest-cov | 90% | not run: `server/` unchanged | 11/24 | – |

- **Tests:** `flutter test` 4312 passed, 0 failed, 10 skipped (the same 10 as on `main`). `flutter analyze` found
  no issues.
- **Count change since `8b975cf`:** P16's new test files now hold 142 tests (131 before): the new
  `arcade_result_screen_test.dart` 10, `arcade_screen_test.dart` +1 (a chair stage on the chair pose). In
  `arcade_flow_test.dart` the two stand-in tests were replaced by two that check no hold stage gets a stand-in. A5's
  tests come with the merge.
- **The new test against the old frame:** with A4's result files from before `f78ac2b` put back for one run (then
  restored), 7 of the 10 result tests failed with overflows of 28, 20 and 12 px; all pass on the merged tree.
- **Reviewer:** run 5 APPROVE with one Minor (progress.md still described the stand-in; updated). It checked that no A2–A5 file is changed and that the merge kept every line of both sides of the three notes.
- **Other checks:** `ownership_guard.py --check-diff` ok (109 paths). Server `pytest` was not run because `server/`
  did not change.
- **Coverage:** from PR #91's CI comment on its final head `12d44d5` (2026-11-25 16:05 KST, [run](https://github.com/snuhcs-course/swpp-2026-project-team-04/actions/runs/45563577016)): `flutter analyze` clean, `flutter test` 4773 passed, 10 skipped, 0 failed; Model 99.4% (884 / 889), ViewModel 98.5% (2503 / 2540),
  Service 95.7% (5316 / 5552), View 98.0% (14640 / 14940), total 97.5%, all four targets met; server pytest 278 passed, 98% (target 90%). Not in
  the coverage numbers: `chair_hold_stage_test.dart`, `online_battle_session_test.dart`, `chair_hold_test.dart` and `settings_screen_test.dart` (timed out). Filled 2026-12-03 (A23).
- **Manual check (2026-11-24, Galaxy S26+ SM-S947N, One UI 9.0, Android 17; the build of `9b59537`, an account new
  to the arcade):**
  - Worked: 게임 시작's two cards; the arcade home; a fight stage's flow (the stage info, the opponent's intro, the
    floor's background, the clear, the report, back home); the fail screen and 다시 도전; the hold stages opening
    (STAGE 3 on the high plank, STAGE 5 on the chair pose) and opening the next cell; the home's star total and each
    cell's stars; the 2F floor shown on the home's map (its first stage still locked).
  - Not seen: winning the boss match through R2 to "1층 클리어!", and the 2F first stage's fever at 15 s. Both
    seen at the last phone check (the `7362fb4` entry's Manual check).
  - To fix: on the boss match's break, the words of "자세 잡기" nearly ran out of the button. Fixed in the next
    entry.

### Test cases added or changed in this phase
| Layer | File | What it covers |
|---|---|---|
| View | `test/screens/arcade_result_screen_test.dart` (new) | the five arcade results on a 320 x 640 phone and with 1.3x text: no overflow, every button reachable |
| View | `test/screens/arcade_screen_test.dart` (updated) | a chair stage opens the hold screen with the chair pose (A5), not a stand-in |
| View | `test/screens/arcade_flow_test.dart` (updated) | a chair stage opens A4's screen as it is; no hold stage gets a stand-in view model |

### Acceptance criteria → tests (spec 8 with A5)
- Chair stages on the chair pose → 'a chair stage opens the hold screen with the chair pose (A5), not a stand-in',
  'a chair stage opens A4's screen as it is too, which judges the chair pose (A5)', 'no hold stage gets a stand-in
  view model: each runs its own pose'
- Results on small phones and large text → '$name fits ${size.width.toInt()} x ${size.height.toInt()} with
  ${scale}x text, every button reachable' (5 results x 2 sizes)
- Phone check → (above): done on 2026-11-24, on `9b59537` and at the last phone check on `21fc291` (the boss
  match through R2 and the 2F fever; the `7362fb4` entry's Manual check)

#### 2026-11-24 · code at commit `fcacca1` · step P16 `codex/iter5-ai-opponents`, the phone check and the boss button
The phone check on `9b59537` (the entry before) found that on the boss match's break the words of "자세 잡기" nearly ran
out of the button. In the design (`P16Boss` break) the button spans the screen's content, as on the intro; P16's
break made it as wide as its words, so the corners of the slanted words reached 2.4 px past its edge. Fixed:
- **The break's 자세 잡기** spans the content like the intro's: 320 wide on the design's 360 phone, 58 high, the words
  at 19.
- **The arcade's ink button (`ArcadeDarkButton`):** on a narrow button or with large text its words shrink to fit
  instead of being cut off with "…", with at least 4 of room on each side for the slant. Where they fit, nothing
  changes.
- **The other buttons** of the boss intro, the break and the floor cleared (자세 잡기, 그만하기, 2층으로, 리포트 보기)
  were checked the same way: all inside. The floor cleared's buttons are A4's (`ArcadeResultFrame`) and were only
  checked, not changed.

I ran the commands from the Plan in `gymrats_app/` on Windows, without coverage. Coverage comes from the PR's CI
comment, "Tests and coverage (GitHub Actions)".

| Component | Frameworks | Target | Actual | Date | Command / Report |
|---|---|---|---|---|---|
| Model | flutter_test | 90% | 99.4% (884 / 889) (PR #91 CI, final head `12d44d5`) | 11/24 | CI comment "Tests and coverage (GitHub Actions)" |
| ViewModel | flutter_test, fakes | 90% | 98.5% (2503 / 2540) (PR #91 CI, final head `12d44d5`) | 11/24 | same CI comment |
| Service | flutter_test, fakes | 85% | 95.7% (5316 / 5552) (PR #91 CI, final head `12d44d5`) (no P16 service) | 11/24 | same CI comment |
| View | flutter_test (widget) | 75% | 98.0% (14640 / 14940) (PR #91 CI, final head `12d44d5`) | 11/24 | same CI comment |
| API server | pytest, pytest-django, pytest-cov | 90% | not run: `server/` unchanged | 11/24 | – |

- **Tests:** `flutter test` 4319 passed, 0 failed, 10 skipped (the same 10 as on `main`). `flutter analyze` found
  no issues.
- **Count change since `b03ca98`:** P16's new test files now hold 149 tests (142 before): `arcade_boss_screen_test.dart`
  +5 (the words inside every button at four sizes, the break's button like the intro's), `arcade_parts_test.dart` +2
  (the ink button's words at their size, and shrunk on a narrow button).
- **The new tests against the old code:** with the two code files from `9b59537` put back for one run (then
  restored), 6 of the 7 new tests failed: the four sizes (자세 잡기 on the break painted 2.4 px left of its 127-wide
  button), the break's button width (127, not 320) and the narrow button ("다음 스테이지" cut off). The seventh, the
  words at their size where they fit, passes on both: it guards that the fix changes nothing there.
- **Reviewer:** run 6 APPROVE with one Minor: a new test checked only the words' top corners, which lean away from the edge; it now checks all four against the button's round shape and fails when the room for the slant is taken out. It checked that no A2–A5 file is changed, that the map's and the sheet's ink buttons are unaffected, and that A4's buttons on the floor cleared pass unchanged.
- **Other checks:** `ownership_guard.py --check-diff` ok (109 paths). Server `pytest` was not run because `server/`
  did not change.
- **Coverage:** from PR #91's CI comment on its final head `12d44d5` (2026-11-25 16:05 KST, [run](https://github.com/snuhcs-course/swpp-2026-project-team-04/actions/runs/45563577016)): `flutter analyze` clean, `flutter test` 4773 passed, 10 skipped, 0 failed; Model 99.4% (884 / 889), ViewModel 98.5% (2503 / 2540),
  Service 95.7% (5316 / 5552), View 98.0% (14640 / 14940), total 97.5%, all four targets met; server pytest 278 passed, 98% (target 90%). Not in
  the coverage numbers: `chair_hold_stage_test.dart`, `online_battle_session_test.dart`, `chair_hold_test.dart` and `settings_screen_test.dart` (timed out). Filled 2026-12-03 (A23).
- **Manual check:** at the last phone check (the `7362fb4` entry's Manual check), the break "1라운드 승리!" had its
  자세 잡기 words inside the button. A large text size is not in the results (the tests at four sizes cover it).

### Test cases added or changed in this phase
| Layer | File | What it covers |
|---|---|---|
| View | `test/screens/arcade_boss_screen_test.dart` (updated) | the words of every button on the boss intro, the break and the floor cleared stay inside the button, slant and round corners included, at 360 x 780 and 320 x 640 with 1.0x and 1.3x text; the break's 자세 잡기 spans the content like the intro's, 58 high, its words at full size |
| View | `test/widgets/arcade_parts_test.dart` (updated) | the ink button keeps its words at their size where they fit, and shrinks them on a narrow button without cutting them off |

### Acceptance criteria → tests (the phone check's fix)
- "자세 잡기" inside its button with the default and 1.3x text, the design's shape kept → 'on $where every button keeps
  its words inside it: the intro, the break and the floor cleared' (4 sizes), "the break's 자세 잡기 is the intro's
  button: as wide as the screen's content, 58 high, its words at full size"
- Shrinks only on a narrow screen or with large text → 'the dark button keeps its words at their own size where they
  fit', 'on a narrow button the dark button shrinks its words to fit inside it, never cutting them off'
- The other buttons of the boss intro, the break and 1층 클리어 → the first test above (그만하기, 2층으로, 리포트 보기)
- Phone check of the fix → (above): the words inside the button at the last phone check

#### 2026-11-24 · code at commits `359ea18` and `5553521`, with A5 merged in `2ab24c3` · step P16 `codex/iter5-ai-opponents`, the hold stages' music
The A5 session finished the hold effects on A4 (`3ffed5f`: the battle's music on a hold stage, the owner's bubble
after GO, the effects and sound of the first and second stars, a second warning's "실패!" for 1.5 s and the fail
screen's reason chip) and A5 (`4767873`: the chair pose's start bubble), and merged them into
`codex/iter5-hold-chair` (`fafb0d4`). `git merge origin/codex/iter5-hold-chair` (`2ab24c3`): the app code merged
without a conflict; this file and the Prompt Log had content conflicts (both sides added entries at their ends),
resolved by keeping every entry (A5's entry above P16's here, the P16 prompts above A5's in the log).

Commands, in `gymrats_app/` on Windows, without coverage (this PC's rule): `flutter analyze`, `flutter test`.

- **The music check (the user's item 2), traced in the code against a fight stage:**
  - A fight: the map, the stage sheet and the versus screen play nothing, so what plays goes on (the menu track from
    home); the battle (`BattleSounds.musicFor`) plays the setup track through the setup and the 3·2·1, the battle
    track (fever at the end) and, when it ends, the win or lose jingle; the battle closes on a result, so the jingle
    goes on through the arcade's result and the report, which play nothing; back on the map nothing new plays, and
    home's `SoundCues` brings the menu track back.
  - A hold (`HoldStageScreen._playMusic`): the briefing plays nothing; the setup track through the setup and the
    3·2·1; the battle track while holding; the jingle when the time runs out. On a second warning the jingle starts
    with the warning, and the result asks for the same jingle again, which `BackgroundMusicService.play` drops (the
    same cue as the last one); the stars, and so the jingle, are fixed at that warning (`HoldStageViewModel` sets
    them with `ending`; `_finish` keeps them). 아케이드로 and 다음 스테이지 close on a result, so the jingle goes on;
    leaving in the setup, the 3·2·1 or the hold brings the menu track back, as leaving a battle does. A hold's
    다음 스테이지 opens a fight's sheet or the boss intro (no two hold stages are next to each other).
  - No jingle plays twice. Each change is the music service's usual cross-fade, the old track fading out over 0.6 s
    while the new one fades in (`BackgroundMusicService.fade`), as on any screen change; both screens use the app's
    one music service (`SoundServices.shared`), so no track loops on beside another.
  - **One difference, fixed here:** a hold closed on its briefing, before any track of its own (opened from the map
    after a result, or after 다시 하기), asked for the menu track as it closed (`HoldStageScreen.dispose`: no result
    on screen), so after a jingle the menu came back on the map, where a fight's sheet and versus screen play nothing
    and the silence after its jingle stays. The hold screen is A4's, so `359ea18` changes the arcade's side:
    `ArcadeFlow.holdScreen` gives the screen the app's sound with its music in `ArcadeHoldMusic`
    (`lib/widgets/arcade_hold_music.dart`), which passes every cue on except that menu track when no setup or battle
    track was asked for since the stage opened or since its last jingle. Left in the setup, the 3·2·1 or the hold,
    the menu still comes back (A4's rule, as for a battle).
  - **A4's, reported, not changed:** in a second warning's 1.5 s moment the phase is still the hold, so back or the
    leave button still opens the leave dialog, and leaving there skips the result and keeps no star; a fight closes
    its dialog when it ends. With `ArcadeHoldMusic` the jingle goes on there instead of the menu track.
- **Tests:** `flutter test` 4357 passed, 0 failed, 10 skipped (2026-11-24, `5553521`; the same skips as
  above). `flutter analyze` found no issues. New: 8 tests in `arcade_hold_music_test.dart`, 1 in
  `arcade_screen_test.dart`, 1 in `design_tokens_test.dart` (`5553521`: the new file on its list); 1 changed (the
  app's way into a hold also checks the sound it gets). A4's and A5's new
  tests came with the merge (their entries above).
- **Old-code check:** with `ArcadeHoldMusic` taken out of `ArcadeFlow.holdScreen`, the two arcade-screen tests fail
  (closing the briefing after a jingle asked for `[win, menu]`); the unit tests need the new class.
- **The phone check's record:** "2F opening" in the entry above was the 2F floor shown on the home's map, its first
  stage still locked (the user, 2026-11-24); corrected there.
- **Other checks:** `ownership_guard.py --check-diff` OK (111 paths).
- **Review:** local reviewer run 7 CHANGES_REQUESTED (these notes said the order matched, that tracks never play
  together and that the map stays silent after any result, and the difference was left in the code), so the notes
  were corrected and the difference fixed; run 8 APPROVE (3 Minor: wording in the local progress file, fixed; the
  new file added to `design_tokens_test.dart`'s list in `5553521`; origin/main's #93 not yet in the A2–P16 stack,
  left to the user).
- **Coverage:** from PR #91's CI comment on its final head `12d44d5` (2026-11-25 16:05 KST, [run](https://github.com/snuhcs-course/swpp-2026-project-team-04/actions/runs/45563577016)): `flutter analyze` clean, `flutter test` 4773 passed, 10 skipped, 0 failed; Model 99.4% (884 / 889), ViewModel 98.5% (2503 / 2540),
  Service 95.7% (5316 / 5552), View 98.0% (14640 / 14940), total 97.5%, all four targets met; server pytest 278 passed, 98% (target 90%). Not in
  the coverage numbers: `chair_hold_stage_test.dart`, `online_battle_session_test.dart`, `chair_hold_test.dart` and `settings_screen_test.dart` (timed out). Filled 2026-12-03 (A23).
- **Shortfalls:** coverage is not measured on this PC (the CI comment is pending). The whole way from the map through
  a hold's result back to the map is tested in parts (the wrapper's order, the briefing closed on the map, A4's
  tests of the hold screen's cues), not in one widget test, because the hold's camera setup is A4's and the arcade's
  way in takes no stand-in view model. The phone check below.
- **Manual check:** at the last phone check (the `7362fb4` entry's Manual check), from the app's audio in the screen
  recording, STAGE 3 from the arcade: the setup track, then the battle track right after GO, a short sound right
  after ★1 and ★2, the whistle at the first warning, at the second warning the battle track stopped and the jingle
  started, at the 30 s clear the jingle (about 4 s). After a jingle the result, the map and the
  next stage's briefing played nothing, as traced above (a follow-up asks whether the map should start a track
  again). STAGE 5 was not tried; a hold closed on its briefing after a jingle and leaving mid-stage are not in
  the results (the tests above).

### Test cases added or changed in this phase
| Layer | File | What it covers |
|---|---|---|
| View | `test/widgets/arcade_hold_music_test.dart` | 'passes the hold screen's cues on: the setup, the hold, the jingle', 'left in the setup, the 3·2·1 or the hold, the menu comes back, as when a battle is left before its result', 'closed on its briefing before anything started: what plays goes on, as a fight's sheet and versus screen play nothing', 'closed on its briefing after a jingle (다시 하기, then back): the silence after the jingle stays, as after a fight', 'left in the second warning's moment, after its jingle started: the jingle goes on', 'played again after a jingle, then left mid-stage: the menu comes back', 'stop goes to the app's music; dispose leaves the app's music alone', 'around keeps the set's switches, voice and effects and wraps its music' |
| Design | `test/design_tokens_test.dart` (updated) | `lib/widgets/arcade_hold_music.dart` uses only design tokens |
| View | `test/screens/arcade_screen_test.dart` (updated) | 'closed on its briefing after a jingle, the map stays silent, as after backing out of a fight's versus screen' (new); 'the app's own way into a hold: …' also checks the wrapped music and the app's effects, voice and switches |

### Acceptance criteria → tests (the user's item 2)
- A hold's tracks from the map change in a fight's order → 'closed on its briefing after a jingle, the map stays
  silent, as after backing out of a fight's versus screen', 'closed on its briefing after a jingle (다시 하기, then
  back): the silence after the jingle stays, as after a fight', 'passes the hold screen's cues on: the setup, the
  hold, the jingle', and A4's 'the battle's music at the battle's moments'
- Left before a result, the menu comes back → 'left in the setup, the 3·2·1 or the hold, the menu comes back, as when
  a battle is left before its result', A4's 'leaving before a result brings the menu music back'
- No jingle twice → A4's 'a second warning with no star plays the lose jingle at once', 'a clear ended by warnings
  plays the win jingle at once', and `background_music_test.dart` 'the same cue on every state update plays the track
  once'
- The arcade's hold gets the app's sound → 'the app's own way into a hold: A4's screen for the stage, with the
  arcade's store, account and the user's character'

#### 2026-11-24 · code at commits `359ea18` and `5553521` (P16 unchanged), with `main` merged in `c92006c` and A5 in `670aecf` · step P16 `codex/iter5-ai-opponents`: `main` and A4's leave dialog fix merged in
At the user's word (2026-11-24, the Prompt Log), A2 and A3 merged `origin/main` `69b0520` (#86, #93 Google sign-in,
#94), A4 merged `main` and then A2 and A3 with its leave dialog fix (`94f6416`), and A5 merged `main` and then A4
(`b6e90d7`). My first fetch found none of the four branches with `main` and no dialog fix in A5, so nothing was merged
until A5's push. Then, in the order the user gave (the pre-commit guard leaves `main`'s files out of a merge's check
only when its second parent is `origin/main`):
- `git merge origin/main` (`c92006c`): one conflict, in `gymrats_app/lib/main.dart`, at two places where #93 and P16
  each added a line (the imports `viewmodels/social_signup_viewmodel.dart` and `widgets/gym_background_art.dart`;
  `GymRatsApp`'s `arcadeStore` and `googleSignIn`). Both kept, so against `main` the file differs only by P16's
  arcade lines and the art's warm-up call; every Google sign-in line of #93 is there.
  `test/screens/online_lobby_screen_test.dart` merged without a conflict: #86's new group '다시 매칭 after a cancel
  (P12)' and P16's card name '온라인 대결' are both in it.
- `git merge origin/codex/iter5-hold-chair` (`670aecf`): the app code merged without a conflict (A4's
  `hold_stage_screen.dart` and its test); this file had a content conflict where A5's two new entries met P16's
  (both kept, A5's first; the only lines dropped are A4's and A5's own, which their branches changed). The AI notes
  and the Prompt Log merged without a conflict.
- **A4's leave dialog fix against the hold music:** the dialog now closes when a stage is over (a second warning's
  moment or the result), does not open then, and back does nothing in that moment. `_playMusic` and `dispose` are
  unchanged, so the music trace in the entry above stands, and the dialog item reported there is fixed on A4's
  branch. No in-app path closes the screen in that moment now (back returns in `_back`, the leave button in
  `_askToLeave`). If the screen were disposed there, `ArcadeHoldMusic` would drop the menu cue ('left in the second
  warning's moment, after its jingle started: the jingle goes on', a unit test of the wrapper's cues).

Commands, in `gymrats_app/` on Windows, without coverage (this PC's rule): `flutter pub get` (#93 added a package),
`flutter analyze`, `flutter test`.

- **Tests:** `flutter test` 4486 passed, 0 failed, 10 skipped (2026-11-24, `670aecf`; the same skips as above).
  `flutter analyze` found no issues. 4357 before: 126 came from `main` and 3 from A4's dialog fix (the same numbers as in A5's entry above). No P16 test was added or changed.
- **Other checks:** `ownership_guard.py --check-staged` OK in both merge commits' hook (`c92006c`: 111 paths
  against `origin/main`; `670aecf`: 5 paths, the notes and A4's two inherited files); `--check-diff` OK (111 paths);
  the diff against `codex/iter5-hold-chair` (PR #91's base) still lists 48 files. Server `pytest` was not run:
  `server/` is `main`'s.
- **Review:** local reviewer run 9 APPROVE: both merges rebuilt and checked against their parents (nothing of #93 or
  P16 lost, the notes' lines dropped only where hold-chair itself changed them), P16's 45 code files' changes the
  same as at run 8, the 48-file list unchanged; analyze clean, 231 targeted tests passed. Its 4 Minors were fixed
  before the commit: #93's tests named by their file (`auth_flow_test.dart`); the dialog sentence said more than the
  code; PR #91's body (updated after the push); the AI notes' P16 evidence and this line.
- **Coverage:** from PR #91's CI comment on its final head `12d44d5` (2026-11-25 16:05 KST, [run](https://github.com/snuhcs-course/swpp-2026-project-team-04/actions/runs/45563577016)): `flutter analyze` clean, `flutter test` 4773 passed, 10 skipped, 0 failed; Model 99.4% (884 / 889), ViewModel 98.5% (2503 / 2540),
  Service 95.7% (5316 / 5552), View 98.0% (14640 / 14940), total 97.5%, all four targets met; server pytest 278 passed, 98% (target 90%). Not in
  the coverage numbers: `chair_hold_stage_test.dart`, `online_battle_session_test.dart`, `chair_hold_test.dart` and `settings_screen_test.dart` (timed out). Filled 2026-12-03 (A23).
- **Shortfalls:** coverage is not measured on this PC (the CI comment is pending). The merged `main.dart` is checked
  here only by tests (#93's `test/auth_flow_test.dart` and P16's app-flow tests in `main_test.dart`, both on the
  merged file), and the app's start with the arcade was seen at the last phone check (below; Google sign-in was not).
- **Manual check:** at the last phone check (the `7362fb4` entry's Manual check): the app started with the arcade
  screens, the boss match through R2 to 1층 클리어!, the 2F fever from 0:15, the fixed 자세 잡기 button and STAGE
  3's music from the arcade worked; Google sign-in (main #93) was not seen (the button did nothing: an environment
  issue, not code, as written there).

#### 2026-11-24 · code at commit `7362fb4` (one new P16 test file), with `main` `18b9259` merged in `18ea16c` and A5 `b9b5a45` in `03cac86` · step P16 `codex/iter5-ai-opponents`: `main`'s friend battles and A4's hidden leave button merged in
At the user's word (2026-11-24, the Prompt Log), A4 hides the leave button once a hold stage is over (`d56e1f5`) and
A5 merged it (`b9b5a45`). The message said `origin/main` was still `69b0520`; the fetch showed `18b9259` (#95, friend
battles), so, as the message said for that case, `origin/main` was merged first:
- `git merge origin/main` (`18ea16c`): five files conflicted, each where #95 and P16 changed the same lines.
  - `lib/main.dart`: five places where each side added lines next to the other's (`arcadeStore` and
    `friendRepository`, their fields, `_arcade` and the friends' fields, their disposal, the `/arcade` and `/friends`
    routes). All kept; against `main` the file differs only by P16's arcade lines.
  - `lib/screens/play_screen.dart`: P16's two cards (온라인 대결, 아케이드) with #95's 친구와의 대전 row under them,
    the place P16 spec 13.1 left empty for the friend battles. #95 also dropped the footer line "30초 · 점수 높은 쪽
    승리" (P16's note of 2026-11-23 had left that line to a later step); kept dropped. The AI 1v1 card, its route and
    the exercise list it used stay gone (P16 spec 3).
  - `test/screens/play_screen_test.dart`: 'shows the two cards and the rules, no AI 1v1 and no again row (P16 spec 3,
    13.1)' also finds 친구와의 대전 and no footer line; the online card's test taps 온라인 대결 and keeps #95's check
    that no mode is asked first; #95's AI card test is dropped (no AI 1v1); the tap-target test names all three
    entries; #95's 'it sits under the two cards and opens the friends page' measures against `ArcadePlayCard` instead
    of the removed `BattleModeCard`.
  - `test/screens/home_screen_test.dart`: both sides' checks kept (P16's read of the latest battle and #95's friend
    row; in the second, `lastMatch.opponentName` and `lastSetup.exercise`).
  - `test/main_test.dart`: P16's side (the online sheet's best); #95 had only dropped the play-again line there,
    which P16 had dropped too. `online_lobby_screen_test.dart` merged without a conflict.
- `git merge origin/codex/iter5-hold-chair` (`03cac86`): A4's `hold_stage_screen.dart`, `hold_stage_play.dart` and
  `hold_stage_screen_test.dart` and A5's `chair_hold_stage_test.dart` merged without a conflict; this file's
  conflict kept both sides, A5's entry first.
- **A4's hidden leave button with `ArcadeHoldMusic`:** the screen passes no leave action once the stage is over (a
  second warning's moment or the result); its music calls (`_playMusic`, `dispose`) are unchanged. The new
  `test/screens/arcade_hold_stage_test.dart` runs A4's screen with the sounds `ArcadeFlow.holdScreen` gives it, on a
  scripted setup and pose reader: after a second warning, with no star and after a star, the button is gone from the
  screen and to a screen reader for the whole moment and on the result; the lose or win jingle starts with the moment
  and stays; 아케이드로 or 다음 스테이지 brings no menu track. Before the end the button is there, and leaving from
  it brings the menu track back.
- **Found, not changed (for the user):** #95's invite alert hides only on named routes
  (`FriendInviteRouteWatch.busyRoutes`: the online lobby and battle, matching, versus, setup, battle). The arcade's
  fights and boss rounds open the named versus and battle routes, so the alert stays hidden there. The hold stages
  (`ArcadeFlow.openHold`), the boss intro (`ArcadeBossScreen.route`) and the break after R1 (`afterBattle`) open
  unnamed routes, so the alert can show over them (`FriendInviteRouteWatch.hides` is false there, checked in a
  throwaway test that is not committed). Accepting an invite there opens the online battle over the hold stage,
  whose camera and clock go on under it (the reviewer's reading of the code; not tried). `busyRoutes` is in #95's
  `friends_screen.dart`, outside P16.

Commands, in `gymrats_app/` on Windows, without coverage (this PC's rule): `flutter pub get`, `flutter analyze`,
`flutter test`.

- **Tests:** `flutter test` 4645 passed, 0 failed, 10 skipped; 159 more than at `670aecf`: 4 in the new P16 file, the rest from #95 and A4's and A5's leave-button tests, less #95's AI card test, dropped here (2026-11-24, `7362fb4`; the same skips as above). `flutter analyze` found no issues.
- **Other checks:** `ownership_guard.py --check-staged` OK in both merge commits' hook (`18ea16c`: 111 paths against
  `origin/main`; `03cac86`: 7 paths, the notes, three of A4's files and A5's `chair_hold_stage_test.dart`) and for the test commit;
  `--check-diff` OK (112 paths). The diff against `codex/iter5-hold-chair` (PR #91's base) now lists 77 files: P16's
  49 and 28 of #95's, which A2–A5 do not have yet. Server `pytest` was not run: `server/` is `main`'s.
- **Review:** local reviewer run 10 CHANGES_REQUESTED: both merges rebuilt (`merge-tree`) with exactly the five
  conflicts above, nothing of #95 or P16 lost beyond P16's intended removals, #95's other 27 files byte-equal to
  `18b9259`, A4's and A5's four files byte-equal to `b9b5a45`; the new test checked as meaningful; the invite alert
  item confirmed from the code; full suite 4645 / 0 / 10 in its own run. Its Major (this entry had no test-case
  table and no acceptance criteria → tests) and Minor (A5's test called one of A4's) were fixed; run 11 APPROVE (2 Minors, fixed: a test named without its group, the local progress file's review
  rows).
- **Coverage:** from PR #91's CI comment on its final head `12d44d5` (2026-11-25 16:05 KST, [run](https://github.com/snuhcs-course/swpp-2026-project-team-04/actions/runs/45563577016)): `flutter analyze` clean, `flutter test` 4773 passed, 10 skipped, 0 failed; Model 99.4% (884 / 889), ViewModel 98.5% (2503 / 2540),
  Service 95.7% (5316 / 5552), View 98.0% (14640 / 14940), total 97.5%, all four targets met; server pytest 278 passed, 98% (target 90%). Not in
  the coverage numbers: `chair_hold_stage_test.dart`, `online_battle_session_test.dart`, `chair_hold_test.dart` and `settings_screen_test.dart` (timed out). Filled 2026-12-03 (A23).
- **Shortfalls:** coverage is not measured on this PC (the CI comment is pending). 게임 시작 with 친구와의 대전 under
  the arcade cards is checked by widget tests at 412x915, 360x640 and 360x780 at 2.0x text, and was seen on the phone
  at the last phone check (below); the invite alert over the arcade's unnamed routes was open then (fixed in the next
  entry).
- **Manual check: the last phone check, done 2026-11-24 22:21–22:25** by the user on the Galaxy S26+ (SM-S947N)
  with the build of `21fc291` (this entry's code), made in a separate copy of the repo, the phone off the laptop,
  checked on a screen recording. The user's message is in the Prompt Log.
  - Worked: the app's start; 게임 시작 with the 친구와의 대전 row under the two cards (main #95); the arcade home;
    STAGE 3 (hold): its clear, its fail, 다시 도전 and 아케이드로; the boss match: R1 (push-ups) won by KO, the
    break "1라운드 승리!" with its 자세 잡기 words inside the button (`fcacca1`), R2 (squats) won by KO, then
    "1층 클리어!" with "2층으로" and "리포트 보기"; 2층으로 opened 2F's first stage (STAGE 7), its fever
    started at 0:15, and a loss there showed the fail screen. The leave button gone once a hold stage is over
    (A4 `d56e1f5`): seen at the second warning (A4's effects entry above, with STAGE 3's other results).
  - The sounds, from the app's audio in the recording: in the boss match and the 2F stage the battle track went
    on to the end, and the jingle played on a KO and on a loss. STAGE 3's are in A4's effects entry and the
    hold music entry above.
  - Not seen: Google sign-in (main #93); the button did nothing. Per 박진영 (P7, Google sign-in), this PC's debug SHA-1 is not
    registered for Google sign-in, so it is written down as an environment issue, not code, and checked again
    with the login screen's redesign (P8).
  - Follow-ups after the merge (no code changed now; listed in the local progress file): the silence after a
    jingle on the result, the map and the next stage's briefing (about 16 s from the boss clear to the setup of
    2F's first stage; home has the menu track when the app starts); the win jingle cut without a fade on
    entering "1층 클리어!" (about 3 s heard of about 4 s); R1's KO button says "결과 보기" but opens the break;
    plain hold and break screens and a weak floor-cleared staging; the arcade bots' level (push-ups about 5%
    easier, squats about 5% harder); the hold bubbles' time and the standing-up reason (A4).

### Test cases added or changed in this phase
| Layer | File | What it covers |
|---|---|---|
| View | `test/screens/arcade_hold_stage_test.dart` (new) | 'the arcade's hold screen is A4's, its music in an ArcadeHoldMusic'; in the group 'a second warning from the arcade: A4's hidden leave button with the arcade's music': 'with no star: no leave button for the whole moment, the lose jingle from its start, and no menu track at the map after 아케이드로' and 'after a star: no leave button for the whole moment, the win jingle from its start, and no menu track at the map after 다음 스테이지'; 'before the end the leave button is there, and leaving from the arcade brings the menu track back' |
| View | `test/screens/play_screen_test.dart` (updated in the merge) | 'shows the two cards and the rules, no AI 1v1 and no again row (P16 spec 3, 13.1)' also finds 친구와의 대전 and its line, and no "30초 · 점수 높은 쪽 승리"; 'the online card asks for the exercise, then opens the lobby' taps 온라인 대결 and keeps #95's check that 메인 매치 is not asked; 'every button is big enough and has a name' names 온라인 대결, 아케이드 and the friend row; #95's group '친구와의 대전 row (P9)' as on `main`, its 'it sits under the two cards and opens the friends page' measured against `ArcadePlayCard`; #95's 'the AI card opens the AI 1v1 page on the same view model' dropped (no AI 1v1, P16 spec 3) |
| View | `test/screens/home_screen_test.dart` (updated in the merge) | '게임 시작 opens the play page on home's profile' also finds 친구와의 대전 (#95); in the group 'coming back to home loads it again': 'and the play page reads the battle saved meanwhile' checks both the latest battle's opponent (P16) and the last setup's exercise (#95) |

### Acceptance criteria → tests (the user's items 1 and 2)
- 게임 시작 keeps P16's two cards and gets #95's 친구와의 대전 under them, with no AI 1v1, 이어하기 or footer line →
  'shows the two cards and the rules, no AI 1v1 and no again row (P16 spec 3, 13.1)', 'it sits under the two cards
  and opens the friends page', 'fits a short phone without overflow, scrolling if it must', 'fits a large text size
  without overflow, scrolling if it must', 'every button is big enough and has a name'
- The online battle is unchanged → 'the online card asks for the exercise, then opens the lobby' and
  `online_lobby_screen_test.dart` as on `main`
- On a hold stage from the arcade, the leave button is gone once the stage is over, and `ArcadeHoldMusic` still plays
  the battle's order → the two tests in 'a second warning from the arcade: A4's hidden leave button with the
  arcade's music', 'the arcade's hold screen is A4's, its music in an ArcadeHoldMusic'
- Before the end the button still works with the arcade's music → 'before the end the leave button is there, and
  leaving from the arcade brings the menu track back'

#### 2026-11-24 · code at commits `c02a9ff` and `d3159cf` (a comment) · step P16 `codex/iter5-ai-opponents`: a friend's invite waits over the arcade's stage screens
At the user's word (2026-11-24, the Prompt Log), the item found in the entry above is a real bug: a friend's invite
could show over an arcade stage, and 수락 would open the online battle while a hold stage's camera and clock went on.
The fix, as the user set it:
- **Route names (`lib/main.dart`):** `GymRatsApp.arcadeSheetRoute` (a fight's sheet), `arcadeHoldRoute`,
  `arcadeBossRoute` (a boss match's intro), `arcadeBreakRoute` (the break between its rounds) and `arcadeResultRoute`
  (a stage's result). A fight itself already opens the named `/versus` and `/battle`. The names are set where the
  routes are opened: `ArcadeStageSheet.show` (a new optional `routeName`, given by `ArcadeScreen`),
  `ArcadeFlow.openHold`, `ArcadeBossScreen.route` (the intro or the break, by whether R1 is given) and
  `ArcadeFlow.afterBattle` (the break now opens through `ArcadeBossScreen.route`, the result with its name). Nothing
  else about these routes changed.
- **#95's `busyRoutes` (`lib/screens/friends_screen.dart`, P9's file):** the five names added, no other line of #95
  changed. Act first and report after (team rule): written down in the local exceptions list, and in PR #91's
  Exceptions with this push; the owner's and the PM's approval are pending.
- The arcade's map (`/arcade`) is not in the list, so the invite shows there as on home.
- **Also hidden, as #95's rule has it:** the alert hides while a busy route is anywhere below, so it also waits on
  the report opened from an arcade result (리포트 보기) and on 피드백 or 코치 opened from that report. After an AI
  1v1 the report replaces `/battle`, so it is not hidden there. Not tested on its own.

Commands, in `gymrats_app/` on Windows, without coverage (this PC's rule): `flutter analyze`, `flutter test`.

- **Tests:** `flutter test` 4657 passed, 0 failed, 10 skipped; 12 more than at `7362fb4`: the 7 new tests and 5 of #95's for the new names (2026-11-24, `c02a9ff`; the same skips as above). `flutter analyze` found no issues; `dart format`
  left the six changed code files as they were.
- **Checked against the old code:** with the five names taken out of `busyRoutes` again, the 7 new tests fail (4 of 4
  in `arcade_flow_test.dart`, 3 of 3 in `main_test.dart`), and all pass with them.
- **#95's own tests:** `friends_screen_test.dart` runs 'hidden while $route is open, back after it' for every name in
  `busyRoutes`, so it now also checks `/arcade/sheet`, `/arcade/hold`, `/arcade/boss`, `/arcade/break` and
  `/arcade/result` (5 more tests, all passing; the file is not changed).
- **Other checks:** `ownership_guard.py --check-paths` OK for the commit's eight paths, with the local exception for
  `friends_screen.dart`; `--check-staged` OK in the commit's hook (8 paths); `--check-diff` OK (113 paths, `friends_screen.dart` now among them). PR #91's diff against its base still lists 77 files: P16's 50 and 27 of #95's that P16 does not change.
- **Review:** local reviewer run 12 APPROVE: only route names changed (`isMap` still matches `/arcade` alone;
  `toMap`, `replay`, `leave`, `next` and the boss rounds' `/battle` unchanged; the sheet with no name as before), no
  online, A2–A5 or other #95 file in the commit, the 7 tests fail on a route with no other busy name; analyze clean,
  4657 / 0 / 10 in its own run, `--check-diff` 113. Its 5 Minors were fixed before the push: PR #91's body
  (Exceptions, the fixed item, the file count line) and the local Exceptions list; the new names in the design doc
  changes; `main.dart`'s comment named only `ArcadeFlow` as the opener (`d3159cf`); the report opened from an arcade
  result (above); two counts in this entry.
- **Coverage:** from PR #91's CI comment on its final head `12d44d5` (2026-11-25 16:05 KST, [run](https://github.com/snuhcs-course/swpp-2026-project-team-04/actions/runs/45563577016)): `flutter analyze` clean, `flutter test` 4773 passed, 10 skipped, 0 failed; Model 99.4% (884 / 889), ViewModel 98.5% (2503 / 2540),
  Service 95.7% (5316 / 5552), View 98.0% (14640 / 14940), total 97.5%, all four targets met; server pytest 278 passed, 98% (target 90%). Not in
  the coverage numbers: `chair_hold_stage_test.dart`, `online_battle_session_test.dart`, `chair_hold_test.dart` and `settings_screen_test.dart` (timed out). Filled 2026-12-03 (A23).
- **Shortfalls:** coverage is not measured on this PC. The fix is checked by widget tests, not on a phone: the last
  phone check used `21fc291`, from before it (Manual check below).
- **Manual check:** not on the phone. The fix is not in the last phone check's build (`21fc291`), and an invite
  needs a second account and device, so it was left this time (user, 2026-11-24). Checked instead by the 4 tests
  in `arcade_flow_test.dart` and the 3 in `main_test.dart` (the real app), listed below.

### Test cases added or changed in this phase
| Layer | File | What it covers |
|---|---|---|
| View | `test/screens/arcade_flow_test.dart` (updated) | new group 'a friend's invite waits over the arcade's stage screens, as over a battle (#95's FriendInviteRouteWatch)': 'the map lets it show; a fight's sheet, then its versus screen, hide it', 'a hold stage hides it; back on its briefing lets it show again', 'a boss match's intro hides it, and so does the break after R1; 그만하기 lets it show again', 'a stage's result hides it, a fight's and a boss match's; 아케이드로 lets it show again' (each also checks the top route's name) |
| App flow | `test/main_test.dart` (updated) | new group 'a friend's invite on the arcade (#95's alert)', with the app's own alert and a friend's push-up invite: 'it shows on the arcade's map as on home, and waits while a fight's sheet is open', 'it waits while a hold stage is open, and shows again on the map', 'it waits while a boss match's intro is open' |

### Acceptance criteria → tests (the user's item 1)
- No invite over an arcade stage (sheet, hold stage, boss intro, break, result) → the four tests of 'a friend's
  invite waits over the arcade's stage screens, as over a battle (#95's FriendInviteRouteWatch)', 'it waits while a
  hold stage is open, and shows again on the map', 'it waits while a boss match's intro is open', and #95's 'hidden
  while $route is open, back after it' for the five names
- The invite still shows on the arcade's map, as now → 'it shows on the arcade's map as on home, and waits while a
  fight's sheet is open', 'the map lets it show; a fight's sheet, then its versus screen, hide it'

#### 2026-11-25 · code unchanged since `d3159cf` (notes only) · step P16 `codex/iter5-ai-opponents`, with A4's and A5's parts: the last phone check and the CI coverage
The user's results of the last phone check (2026-11-24 22:21–22:25, Galaxy S26+, the build of `21fc291`, the phone
off the laptop, checked on a screen recording; the message of 2026-11-24 in the Prompt Log) are written into the
TODO spots of the entries above: P16's in the `7362fb4` entry's Manual check (and the earlier P16 spots point there),
A4's in its effects entry, A5's in its start bubble's entry. A2–A5 take no more commits after their Codex reviews (the
user, 2026-11-24), so A4's and A5's parts are recorded on this branch; `codex/iter5-hold-chair` was not merged again
(no new commit). In short:
- **P16:** the app's start, 게임 시작 with 친구와의 대전, the arcade home, STAGE 3's clear, fail, 다시 도전 and 아케이드로,
  the boss match through R2 to 1층 클리어! (the break's 자세 잡기 inside its button), 2F's STAGE 7 with the fever at
  0:15 and its fail screen worked; in the boss match and on 2F the battle track went on to the end and the jingle
  played on a KO and on a loss. Google sign-in was not seen: the button did nothing, which per 박진영 (P7, Google sign-in) is this PC's
  debug SHA-1 not being registered (an environment issue, not code; checked again with the login screen's redesign,
  P8).
- **The invite fix (`c02a9ff`):** not in that build, and an invite needs a second account and device, so it was not
  tried on the phone (user, 2026-11-24); the 4 tests in `arcade_flow_test.dart` and the 3 in `main_test.dart` (the
  real app) check it instead.
- **A4:** the plank's clear with three stars and the cheers, two warnings with "실패!" and the leave button gone, the
  fail screen's two reasons, the sounds in order; the bubbles seen for about 1.2 s and 1 s; standing up read "무릎 떼요";
  the clear ended by warnings after a star stands on the tests.
- **A5:** the chair pose was not tried; its judging stands on the check of 02:52 (`e17e332`), the two-line start bubble
  on the tests; the console numbers of spec 7 and reviewer A5 run 4's slow rise could not be seen (the phone was off
  the laptop, so no console).
- **Follow-ups after the merge** (no code changed now; in the local progress file): the hold bubbles' time (the start
  bubble counted from when GO! is gone), the arcade bots' level (push-ups about 5% easier, squats about 5% harder),
  plain hold and break screens and a weak floor-cleared staging, R1's KO button "결과 보기" that opens the break, the
  standing-up reason, the silence after a jingle on the result, the map and the next stage's briefing (about 16 s from
  the boss clear to 2F's first setup; home has the menu track at the app's start), and the win jingle cut without a
  fade on entering "1층 클리어!" (about 3 s heard of about 4 s).
- **Coverage:** #89's (A2) and #88's (A3) CI comments are copied into A2's and A3's entries above: on `dc5947b` and
  `c1f5f5f`, every layer above its target (Model 99.4% / 99.3%, ViewModel 98.3%, Service 97.5% / 97.4%, View 98.1%).
  #90 (A4), #92 (A5) and #91 (P16) have no CI comment: their bases are the stage branches below them, not `main`, and
  `tests.yml` runs only on pull requests to and pushes to `main`. Not run by hand (the user, 2026-11-24); each
  entry's coverage line says so and stays a TODO until its PR targets `main`.

Commands, in `gymrats_app/` on Windows, without coverage (this PC's rule): `flutter analyze`, `flutter test`.

- **Tests:** `flutter analyze` found no issues. `flutter test` 4657 passed, 0 failed, 10 skipped (2026-11-25, on `d3159cf`'s code; the same 10 skips as above). No test or code file changed.
- **Review:** local reviewer run 13, APPROVE (notes only). It checked each result against the user's message, the
  CI numbers against the two comments, the cited tests, and the Prompt Log against the export. Its 5 Minors were
  fixed before the commit: three additions not in the message (two parentheticals; 박진영's step is P7, not P9);
  three lines that still said "not yet on a phone"; the AI notes' wording (where the CI numbers went, the
  placeholder body's 38 s, the review count); TODOs for the user's decision on A5's two shortfalls; and PR #91's
  body, updated after the push.
- **Coverage:** from PR #91's CI comment on its final head `12d44d5` (2026-11-25 16:05 KST, [run](https://github.com/snuhcs-course/swpp-2026-project-team-04/actions/runs/45563577016)): `flutter analyze` clean, `flutter test` 4773 passed, 10 skipped, 0 failed; Model 99.4% (884 / 889), ViewModel 98.5% (2503 / 2540),
  Service 95.7% (5316 / 5552), View 98.0% (14640 / 14940), total 97.5%, all four targets met; server pytest 278 passed, 98% (target 90%). Not in
  the coverage numbers: `chair_hold_stage_test.dart`, `online_battle_session_test.dart`, `chair_hold_test.dart` and `settings_screen_test.dart` (timed out). Filled 2026-12-03 (A23).
- **Shortfalls:** coverage for A4, A5 and P16 came later from CI on `main` (filled 2026-12-03 above). Not seen on the phone: Google sign-in (the
  environment; again with P8's login screen), the invite fix (the tests instead), the chair pose and the console
  numbers (A5; closed: 콘솔로 재지 않음(사용자 확인 12/3)).

#### 2026-11-25 · code at commit `fbfef4c` · step P16 `codex/iter5-ai-opponents`: the stage asked for opens once its stars are kept (PR #91's Codex review)
PR #91's Codex review on `f27a7e8` (P2, `lib/screens/arcade_screen.dart` L78–79): a cleared fight or boss match
keeps its stars without waiting (`ArcadeViewModel.finishBattle` → `record`, not awaited); 다음 스테이지 or
"{n}층으로" asks for the next stage (`ArcadeFlow.next`) and goes back to the map, whose `didPopNext` started
`refresh()` without waiting and took the request on the next frame. If the save had not ended, the stage was still
locked, `_open` did nothing and the request was gone. Checked in the code (the user's item 1, 2026-11-25), it can
happen, and the store's order adds a second case: A2's `recordStage` reads and then writes, and a read is not ordered
with it, so a `refresh` begun while the stars were kept could be answered with the progress before them; answered
after the save, it put that older progress back (its read number was still the newest).

The fix, as the user set it (P16's own files; A2–A5 unchanged):
- **`ArcadeViewModel`:** `saving` while a play's stars are kept; `record` tells its listeners when the save ends,
  kept or failed, and drops a read begun meanwhile; `takeOpenRequest()` takes the stage asked for once the progress
  shows it open, keeps it while it is locked and a save goes on, and drops it when it is locked with nothing being
  kept (the save failed), so it never waits on its own; `hasRequest`.
- **`ArcadeScreen`:** back from a stage it waits for `refresh()` and then looks at the request, and again on each
  change while it waits. A waiting request is dropped when another page or a dialog goes over the map, when the map
  is not the current page by the time it looks, and when the map is gone, so it never opens later on its own. It
  waits from the moment the map is back, so a page opened during that read drops it as well.
- **Found, not changed (for the user):** a hold stage's 다음 스테이지 (`_playHold`) has the same window. A4's
  `HoldStageViewModel._finish` keeps the stars without waiting, straight to the store, so the arcade's view model
  neither waits for nor hears that save, and `_playHold`'s `refresh` can read before the write. A fix is either in
  A4's file or a P16-side store wrapper passed through `ArcadeFlow.openHold`.

Commands, in `gymrats_app/` on Windows, without coverage (this PC's rule): `flutter analyze`, `flutter test`.

- **Tests:** `flutter test` 4670 passed, 0 failed, 10 skipped (4657 at `f27a7e8`, plus the 13 new tests) (2026-11-25, on `fbfef4c`; the same 10 skips as above). `flutter analyze` found no issues.
- **New tests:** 8 in `test/screens/arcade_flow_test.dart` with a store whose saves end late (`_SlowSaveStore`), 5 in
  `test/viewmodels/arcade_viewmodel_test.dart`.
- **Checked against the old code:** on the screen before the fix, 'a fight's 다음 스테이지 waits for the save, then
  opens the next stage' and 'a boss match's 2층으로 waits the same way' fail (no sheet after the save). Without the
  `_reads` step at a save's end, 'a read begun while the stars are kept, answered after them, does not bring back the
  progress before them (PR #91 review)' fails. Each drop, taken out alone, fails its own test: the map gone ('leaving
  the map while the save goes on drops it: the next visit opens nothing on its own'), a page over it ('a page opened and closed again before the save ends
  drops it too'), not the current page ('a page over the map while the progress is still being read drops it: nothing opens
  over that page'). With the wait starting only after the read, 'a page opened and closed while the progress is
  still being read drops it too' fails.
- **Other checks:** `ownership_guard.py --check-diff` OK (113 paths).
- **Review:** local reviewer runs 14 and 15. Run 14, CHANGES_REQUESTED: (Major) a request still waiting when the map was left (popped during the save) stayed asked for, and a later visit opened STAGE 8's sheet by itself on a lost stage's 아케이드로; now dropped in `dispose`, with the test 'leaving the map while the save goes on drops it: the next visit opens nothing on its own'. Its Minors: the drops were not pinned one by one (two tests added) and a comment named `_playHold` as the safe pattern (reworded). Run 15, APPROVE, with 3 Minors: the hold stage's window (above, for the user); a page opened and closed during the read right after coming back was not dropped (the wait now starts before the read, with the test 'a page opened and closed while the progress is still being read drops it too'); the doc comments of `request` and `takeRequest` (fixed).
- **Coverage:** from PR #91's CI comment on its final head `12d44d5` (2026-11-25 16:05 KST, [run](https://github.com/snuhcs-course/swpp-2026-project-team-04/actions/runs/45563577016)): `flutter analyze` clean, `flutter test` 4773 passed, 10 skipped, 0 failed; Model 99.4% (884 / 889), ViewModel 98.5% (2503 / 2540),
  Service 95.7% (5316 / 5552), View 98.0% (14640 / 14940), total 97.5%, all four targets met; server pytest 278 passed, 98% (target 90%). Not in
  the coverage numbers: `chair_hold_stage_test.dart`, `online_battle_session_test.dart`, `chair_hold_test.dart` and `settings_screen_test.dart` (timed out). Filled 2026-12-03 (A23).
- **Shortfalls:** the race needs a save slower than the tap, which the tests force with a fake store; it was not tried
  on a phone. The hold stage's window above is open.
- **Manual check:** none for this fix (a slow save cannot be made on demand on the phone).

### Test cases added or changed in this phase
| Layer | File | What it covers |
|---|---|---|
| ViewModel | `test/viewmodels/arcade_viewmodel_test.dart` (updated) | group 'record': 'saving while the stars are kept; the end is heard, kept or failed (PR #91 review)', 'a read begun while the stars are kept, answered after them, does not bring back the progress before them (PR #91 review)'; new group 'the stage asked for, taken once it is open (PR #91 review)': open taken at once, locked while kept then taken, locked with nothing kept or after a failed save dropped |
| View | `test/screens/arcade_flow_test.dart` (updated) | new group 'the stage asked for while its stars are still being kept (PR #91 review)': a fight's 다음 스테이지 and a boss match's 2층으로 open after a late save; a failed save drops it; a page over the map, a page opened and closed, a page while the progress is read, a page opened and closed during that read, and leaving the map each drop it |

### Acceptance criteria → tests (the user's items 2 and 3)
- The stage asked for opens once the progress shows it open, after a late save → 'a fight's 다음 스테이지 waits for
  the save, then opens the next stage', 'a boss match's 2층으로 waits the same way', 'locked while the stars are kept:
  still asked for, and taken once they are'
- A failed save drops it (no endless wait) → 'a save that fails drops it: the map stays, and a later read opens
  nothing', 'locked with nothing being kept, or after a failed save: dropped'
- A read during the save does not undo it → 'a read begun while the stars are kept, answered after them, does not
  bring back the progress before them (PR #91 review)'
- It never opens later out of place → 'another page over the map meanwhile drops it: nothing opens over that page or
  back on the map', 'a page opened and closed again before the save ends drops it too', 'a page over the map while
  the progress is still being read drops it: nothing opens over that page', 'a page opened and closed while the
  progress is still being read drops it too', 'leaving the map while the save goes on
  drops it: the next visit opens nothing on its own'

#### 2026-11-25 · code at commit `5b09d87` · step P16 `codex/iter5-ai-opponents`: a hold stage's 다음 스테이지 waits for its stars too
The entry above left one window open: a hold stage's 다음 스테이지 (`_playHold`). A4's `HoldStageViewModel._finish`
keeps the stars without waiting, straight to the store it is given, so the arcade's view model neither waited for nor
heard that save, and `_playHold`'s `refresh` could read before the write and `_open` did nothing. The user's decision
(2026-11-25): fix it in P16 only, A4's files read only, with the fight's rules.
- **`ArcadeViewModel.holdStore`:** a wrapper of the arcade's store. Reads and writes go to the store; a stage's stars
  go through the same path as `record` (`saving`, the progress after them, a read begun meanwhile dropped). A failed
  save still fails for A4's screen, which catches it; another account's save is only kept and does not count as this
  account's.
- **`ArcadeFlow.holdStore(context)`** gives it, and `ArcadeFlow.openHold` hands it to A4's screen as its store.
- **`ArcadeScreen._playHold`:** 다음 스테이지 asks for the stage after the hold and takes a fight's path back
  (`_backFromStage`): it opens once the progress shows it open, and is dropped by the same rules.
- No hold stage opens a new floor: the holds are 3, 5, 9, 11, 15, 17, 21 and 23, and each floor ends with its boss
  (6, 12, 18, 24). The nearest case, hold 5 → boss 6's intro, is tested.

Commands, in `gymrats_app/` on Windows, without coverage (this PC's rule): `flutter analyze`, `flutter test`.

- **Tests:** `flutter test` 4680 passed, 0 failed, 10 skipped (4670 at `70a1d2a`, plus the 10 new tests) (2026-11-25, on `5b09d87`; the same 10 skips as above). `flutter analyze` found no issues.
- **New tests:** 6 in `test/screens/arcade_screen_test.dart` (a stand-in hold that keeps its stars through
  `ArcadeFlow.holdStore` without waiting, as A4 does, with a store whose saves end late), the wiring test changed, 4 in
  `test/viewmodels/arcade_viewmodel_test.dart`.
- **Checked against the old code:** with the store handed over as before and the old `_playHold`, 'it waits for the
  save, then opens the stage after it', 'before a boss match it opens the boss's intro the same way' and 'a hold
  left from its own page, as A4's is: the stage after it opens once, after the save' fail. Without the drop when the
  map goes, 'leaving the map meanwhile drops it: the next visit opens nothing on its own' fails; 'a page over the map
  meanwhile drops it' fails with both cover drops taken out (each alone is pinned by the fight tests above).
- **Other checks:** `ownership_guard.py --check-diff` OK (113 paths). A slip: `dart format lib` reformatted two files of
  other steps (`lib/widgets/character_motion.dart`, `player_avatar.dart`); restored with `git checkout --` at once, and
  the reviewer confirmed them unchanged.
- **Review:** local reviewer run 16, APPROVE. Its 4 Minors were fixed before the commit: no test left the hold from a
  page of its own, so the map's two runs back (the page's close and `_playHold`) were not exercised (test added; it
  fails on the old `_playHold`); another account's save bumped this account's reads and `saving` (guarded, with a
  test); the `_saving` doc; the local progress file.
- **Coverage:** from PR #91's CI comment on its final head `12d44d5` (2026-11-25 16:05 KST, [run](https://github.com/snuhcs-course/swpp-2026-project-team-04/actions/runs/45563577016)): `flutter analyze` clean, `flutter test` 4773 passed, 10 skipped, 0 failed; Model 99.4% (884 / 889), ViewModel 98.5% (2503 / 2540),
  Service 95.7% (5316 / 5552), View 98.0% (14640 / 14940), total 97.5%, all four targets met; server pytest 278 passed, 98% (target 90%). Not in
  the coverage numbers: `chair_hold_stage_test.dart`, `online_battle_session_test.dart`, `chair_hold_test.dart` and `settings_screen_test.dart` (timed out). Filled 2026-12-03 (A23).
- **Shortfalls:** a slow save is forced by fakes only; A4's real screen is not driven to 다음 스테이지 in a test (its
  wiring test checks that it gets `holdStore` and that a save through it is seen).
- **Manual check:** none for this fix (a slow save cannot be made on demand on the phone).

### Test cases added or changed in this phase
| Layer | File | What it covers |
|---|---|---|
| ViewModel | `test/viewmodels/arcade_viewmodel_test.dart` (updated) | new group "holdStore, the store of A4's hold screens (PR #91 review)": reads and writes are the arcade's store's; a stage's stars kept as `record` keeps them (saving, the progress after, heard); a failed save still fails for the screen; another account's stars kept, not shown, not counted |
| View | `test/screens/arcade_screen_test.dart` (updated) | new group "a hold's 다음 스테이지 while its stars are still being kept (PR #91 review)": it waits for the save, then opens the stage after it; left from its own page it opens once; before a boss match the intro; a failed save, a page over the map and leaving the map drop it; the wiring test expects `arcade.holdStore` and a save seen through it |

### Acceptance criteria → tests (the user's items 1 and 2)
- Hold clear → 다음 스테이지 after a late save opens the next stage → 'it waits for the save, then opens the stage
  after it', 'a hold left from its own page, as A4's is: the stage after it opens once, after the save', 'before a
  boss match it opens the boss's intro the same way' (no hold opens a new floor)
- The same drops as a fight's → 'a save that fails drops it: the map stays', 'a page over the map meanwhile drops
  it', 'leaving the map meanwhile drops it: the next visit opens nothing on its own'
- A4's files only read; its screen gets the wrapped store → the wiring test 'the app's own way into a hold: A4's
  screen for the stage, with the arcade's store, account and the user's character'

#### 2026-11-25 · code at commit `c91a8f3`, `origin/main` merged in `def1c5e` · step P8 `codex/iter5-auth-screens` (Redesign the sign-in and sign-up screens, team order #5)
P8 redesigns the login screen and the first sign-up (nickname) step on top of P7's Google sign-in (#93). It follows
the design hand-off's spec `p8/SPEC.md` v1 (2026-11-25, not committed) and its `.dc.html` sources:
- **First screen (LoginB look d1):** the GYMMOUSE logo, the group photo of the six characters on a three-step
  podium, "Google로 시작하기" and the "아이디로 로그인" link.
- **States (LoginS):** L1 is a spinner in the Google button with the button and the link greyed. C2 is a grey line
  "로그인을 취소했어요". F1 is an error box over the button, with the button saying "Google로 다시 시도". An expired
  session shows in the same box, with the button left as "Google로 시작하기" (the user's decision).
- **Id sheet:** the app's id and password with `LoginViewModel`'s checks and messages, the lime 로그인 button, and
  the link to the id sign-up screen (unchanged).
- **Nickname step:** a count that stops at 12/12, input cut at 12 after a Korean letter is finished, the help or
  error line, an F1 box, and the lime 시작하기 button.
- **Group photo:** the six 18 s loops of `ChL.dc.html` (`motions.d1`) are converted number for number into the app's
  character engine (the home rig's form). The faces, the thumb and RepBot's back glove that the app lacked are added
  as a draw patch. The photo's clock stops while it is covered or the app is in the background. With the device's
  animations off it draws the design's still moment.
- **View model:** `LoginState` gets two fields with defaults, `cancelledWith` and `failedWith`, so the screen can
  tell a cancel and a Google failure apart. Messages and behavior are unchanged.
- **Line breaks:** the login screens' Korean breaks only at spaces (word joiners in the drawn text only). When the
  words need two lines, the break is balanced ("Google로 / 로그인하는 중…").

The branch starts at `origin/main` `18b9259`; the code is four commits, `68597e4`, `5e5c8aa`, `e1b88b1` and
`c91a8f3`. Before the push, `main` had moved to `9757854` (#96 telemetry, #89 A2), and I merged it in (`def1c5e`; it
touches none of P8's code, only these notes). I ran these in `gymrats_app/` on Windows on `def1c5e`, without coverage
(this PC's rule):

```sh
flutter pub get
flutter analyze
flutter test
flutter test test/widgets/auth_cast_test.dart test/widgets/auth_form_test.dart test/screens/login_screen_test.dart test/screens/auth_screens_test.dart test/screens/social_signup_screen_test.dart test/viewmodels/login_viewmodel_test.dart test/models/character_rig_test.dart test/theme/app_theme_test.dart test/design_tokens_test.dart test/auth_flow_test.dart test/demo/auth_history_demo_test.dart
```

No server, Google account, camera or secure storage is needed:
- **Auth fakes:** `ScriptedAuthRepository`, `InMemoryAuthRepository` and `FakeSocialSignIn` from
  `test/support/auth_fakes.dart`. The nickname test adds a subclass that holds the account's creation.
- **Golden values:** `test/widgets/auth_cast_golden.json` holds values from the design's own JavaScript.

| Component | Frameworks | Target | Actual | Date | Command / Report |
|---|---|---|---|---|---|
| Model | flutter_test | 90% | 99.4% (886 / 891) (PR #97 CI, final head `c7e72d2`) (per layer; the comment has no per-file numbers) | 11/25 | CI comment "Tests and coverage (GitHub Actions)" on the P8 PR |
| ViewModel | flutter_test, fakes | 90% | 98.5% (2506 / 2543) (PR #97 CI, final head `c7e72d2`) (per layer; the comment has no per-file numbers) | 11/25 | same CI comment |
| Service | flutter_test, fakes | 85% | not changed by P8 | 11/25 | same CI comment |
| View | flutter_test (widget) | 75% | 98.0% (15419 / 15727) (PR #97 CI, final head `c7e72d2`) | 11/25 | same CI comment |
| API server | pytest, pytest-django, pytest-cov | 90% | not changed by P8 | 11/25 | same CI comment |

- **Tests:** `flutter test` passed 4340, failed 0 and skipped 10 (2026-11-25, `def1c5e`), and `flutter analyze`
  found no issues. Before the merge, the code's tree passed 4134/0/10. The 10 skipped tests are the ones already skipped on `main` (a live server smoke
  test and 9 known push-up judge errors), untouched.
- **The step's files:** the eleven files in the second command passed 267 tests:
  - new: auth_cast 22, auth_form 19, login_screen 15
  - changed: auth_screens 18, social_signup_screen 13, login_viewmodel 17, character_rig 34, app_theme + design_tokens 108
  - flows: auth_flow + auth_history_demo 21
- **Ownership:** `ownership_guard.py --check-staged` was OK on each commit, and `--check-diff` on `def1c5e` was OK
  (P8 · 20 paths against `origin/main`).
- **Against the design (group photo):** the first screen was drawn at 0 s to 7 s in a throwaway test (not committed)
  and compared by eye with `shots/cast_timeline_0-7s.png` and `shots/state_base.png`. The poses, faces, the thumb,
  the sparks, the seal's heart, the places and the podium match.
- **Against the design (states):** each state was captured with the app's fonts at 360 × 780 and at 320 × 640 with
  text 1.3 and compared with the `shots/state_*.png` files. Base, L1, C2, F1, the id sheet and its error, and the
  nickname step's base, empty error and busy match. The user checked all 27 images (2026-11-25).
- **Fixed after the user's check:** at 320 × 640 with text 1.3, "Google로 로그인하는 중…" and "Google 로그인에
  실패했어요." broke inside a word. They now break as "Google로 / 로그인하는 중…" and "Google 로그인에 / 실패했어요."
- **Not covered by a test:** with the device's bold text on, `AuthWords` measures its lines in bold, as they are
  drawn (reviewer run 3). The test font's bold and regular letters are equally wide, so a test could not fail.
- **Known differences, kept by the user's decision (2026-11-25):**
  - The nickname field has no placeholder.
  - The id sheet is about 16 px taller than LoginS: the close button and the sign-up link keep the app's 48 px tap
    area.
  - The links' underline sits at Flutter's default distance, not CSS's 3 px.
  - At 320 × 640 with text 1.3 the F1 box covers the lower part of the bottom row's characters. Nothing overflows.
- **Out-of-step files, act first and report after (the user's decision, 2026-11-25):**
  - `lib/models/character_rig.dart`: a rig color may be `#RRGGBBAA`, for ChL's half-clear blush.
  - `test/auth_flow_test.dart` (P7) and `test/demo/auth_history_demo_test.dart`: they now open the id sheet first
    and use the new words; the flows and their expectations are the same.
- **Coverage:** from PR #97's CI comment on its final head `c7e72d2` (2026-11-25 16:44 KST, [run](https://github.com/snuhcs-course/swpp-2026-project-team-04/actions/runs/45568840453)): `flutter analyze` clean, `flutter test` 4849 passed, 10 skipped, 0 failed; Model 99.4% (886 / 891), ViewModel 98.5% (2506 / 2543),
  Service 95.7% (5316 / 5552), View 98.0% (15419 / 15727), total 97.6%, all four targets met; server pytest 278 passed, 98% (target 90%). Not in
  the coverage numbers: `settings_screen_test.dart`, `chair_hold_stage_test.dart`, `online_battle_session_test.dart` and `chair_hold_test.dart` (timed out). Filled 2026-12-03 (A23). The comment gives layers only, not P8's files.
- **Phone check, done 2026-11-25** by the user (Galaxy S26+, a release build of the pushed branch, the cable out, two
  screen recordings of 31 s and 59 s; the user's message is in the Prompt Log):
  - **First screen:** the logo right under the status bar, the group photo, the Google button and the link sit as
    in the design. The characters move and change faces, and go on moving after a return from the recent apps.
  - **L1:** while Google's account picker was up, the turning ring, "Google로 로그인하는 중…" and the greyed button
    and link were as designed.
  - **C2:** closing the account picker showed "로그인을 취소했어요" over the button; a new tap cleared it.
  - **Id sheet:**
    - It opened from the link, three times, and the characters behind it kept moving.
    - With the keyboard up, the fields, the 로그인 button and the sign-up link stayed visible.
    - A wrong password showed the busy button (pale lime, spinner), then "아이디 또는 비밀번호가 맞지 않아요.";
      typing again cleared it.
    - "처음이신가요? 회원가입" opened the id sign-up screen, and back returned to the sheet.
    - The right password went home.
  - **Not seen on the phone:**
    - F1 and the nickname step: the build is signed with a debug key whose SHA-1 is not yet registered in the team's
      Google Cloud (asked of 박진영). Picking an account made the plugin report a cancel, so C2 showed. To check
      again after the registration; until then the widget tests above cover them.
    - The one-a-second start and the 18 s loop: not caught in the recordings; left to `auth_cast_test`.
  - **Fixed after the phone check (`dd08911`):** after a wrong password, closing the sheet made Samsung Pass offer
    to save the login. The sheet's autofill group committed when it closed. It now cancels on close, and the screen
    asks to save only after a login that worked (`TextInput.finishAutofillContext()`). New test in
    `auth_screens_test.dart`: 'the password manager is asked to save only after a login that worked, never when the
    sheet closes'. It fails without the fix ([true] instead of [false]). `flutter analyze` on the two files found no
    issues, and auth_screens, login_screen, auth_flow and auth_history_demo passed 55 tests (the user's call: no
    reviewer run for this fix).

### Test cases added or changed in this step
| Layer | File | What it covers |
|---|---|---|
| View | `test/widgets/auth_cast_test.dart` (new) | **Data:** the six places, scales, flips, teams and clocks of LoginB; the podium, the planes, the shadows; every loop is 18 s and holds each pose 6 s; every face and flag a loop uses has shapes; malformed data rejected.<br>**Golden:** each of the six matches ChL's own `RIGX.vals` at every sampled time (pose numbers, expression, hop and rock, flags and what they show, sparks and hearts).<br>**Timing:** one more character changes pose each second from 1 s to 6 s; animations off draws LoginB's `ft` moment.<br>**Stage:** one picture with the cast label; the clock starts at 0 and runs, never ticks with animations off, stops in the background and under an opaque screen and goes on after, not under a sheet; the band's scale. |
| View | `test/widgets/auth_form_test.dart` (new) | **Text:** `keepWordsWhole` (joiners only inside words, nothing lost, a decomposed letter kept whole); with joiners a narrow line breaks at a space where the plain sentence breaks inside a word; `authLines` (fits, balanced two lines, three lines or one word left to wrap); `AuthWords` finds and reads as written; `splitFirstSentence`.<br>**Parts:** the error box (bold first sentence, grey rest, amber mark, announced); the cancel line and field error announced; the Google button (G, busy spinner, grey words, no taps); the lime button (arrow, busy pale with spinner, no taps); the spinner turns and stands still with animations off; links (underlined, lighter when off, 48 high); round buttons (48 tap area); input fields (named, 17 text, spaced dots); every glyph draws. |
| View | `test/screens/login_screen_test.dart` (new) | **First screen:** logo, line, photo, Google and the link in order; no fields, no sign-up link; Google signs in; no Google service shows only the link; tap sizes.<br>**States:** L1 (spinner, words, no taps on the button or link); C2 (line over the button, announced, gone on a new tap or when the sheet opens); F1 (box over the button, bold and grey sentences, "Google로 다시 시도", gone on a new tap); each failure's words; the expired box with "Google로 시작하기".<br>**Sizes:** 360 × 780 and 320 × 640 with text 1.3, every state and the sheet with errors fit, a note never reaching the lowest row's feet; at the design's size the box covers the bottom step and the photo keeps its size. |
| View | `test/screens/auth_screens_test.dart` (updated) | **Id sheet:** opens from the link; X, back and outside close it and keep the text; field errors under the fields; the wrong-credentials line over the button; a network failure; busy; closed while logging in, a wrong password shows nowhere; the sign-up link; a login closes the sheet as the app does; the keyboard; the password manager saves only after a login that worked (`dd08911`).<br>**Google:** a new Google account opens the nickname step; (a) after a Google failure the sheet has no error; (b) a wrong password then closing leaves nothing; (c) the expired box goes when the sheet opens and closes.<br>**Unchanged:** the id sign-up screen's tests. |
| View | `test/screens/social_signup_screen_test.dart` (updated) | **Layout:** back, 회원가입, the photo, the nickname with count and help, the lime 시작하기, and only the design's words; back creates nothing.<br>**Input:** the count follows and stops at 12, a 13th letter is not taken; the cut waits for composition.<br>**States:** 시작하기 creates the account; the empty error replaces the help line; busy (pale, spinner, "계정을 만드는 중…", one request); a server failure's F1 box; the expired provider login.<br>**Sizes:** 360 × 780 and 320 × 640 with text 1.3, and the keyboard up. |
| ViewModel | `test/viewmodels/login_viewmodel_test.dart` (updated) | cancel told apart until the next try; the id form clears the cancel note; every Google failure sets `failedWith`; wrong credentials and the expired session do not |
| Model | `test/models/character_rig_test.dart` (updated) | `#RRGGBB` opaque, `#RRGGBBAA` with its alpha last (`#FF000080` is half red), other lengths rejected |
| Design | `test/theme/app_theme_test.dart`, `test/design_tokens_test.dart` (updated) | the Auth colors and text styles; the new screen and widget files use only tokens |
| App flow | `test/auth_flow_test.dart`, `test/demo/auth_history_demo_test.dart` (updated) | the same flows through the id sheet and the new words |

### Acceptance criteria → tests (the P8 spec, section 9; the local task.md left the step's criteria to the spec)
- 9-1 First screen → login_screen_test: 'the logo and its line, the group photo, Google and the id link; no fields and
  no sign-up link', 'Google로 시작하기 signs in with Google'
- 9-2 States → login_screen_test: 'L1: …', 'C2: backing out shows the grey line, …', 'C2: opening the id sheet clears
  it', 'F1: the box over the button, …', 'an expired session shows in the box, …'
- 9-3 First sign-up → auth_screens_test 'a new provider account opens the nickname step'; social_signup_screen_test
  'an empty nickname: …', 'while it creates the account: …', 'a server failure shows the F1 box over the button',
  'the count follows the text and stops at 12; a 13th letter is not taken'
- 9-4 Id sheet → auth_screens_test: 'the link opens it: …', 'X, back and a tap outside each close it, …', 'a wrong id
  or password shows one line over the button, …', 'the sign-up link opens the id sign-up screen', 'a login closes the
  sheet with the screen, as the app does', '(a) …', '(b) …', '(c) …'
- 9-5 Group photo → auth_cast_test: 'each second from 1 s to 6 s, exactly one more changes pose', 'animations off:
  never ticks', 'stops while another screen covers it, then goes on', 'stops while the app is in the background, then
  goes on', and the six golden tests
- 9-6 Overflow → login_screen_test and social_signup_screen_test: the '… text 1.3: …' tests at both sizes
- 9-7 Existing screens → the full `flutter test` above (home, battle and victory character tests unchanged and
  passing; the id sign-up screen's tests unchanged); character_rig_test's color test

#### 2026-11-26 · code at commits `4a1266d`, `c146864`, `d6c917e` and `cd7677e` · step A7 `feat/iter5-defeat-pose` (PvP 패배 포즈 추가 및 무승부 표시 수정, a separate task in the PM's merge plan)
A7 changes what the battle report plays when it opens after a PvP battle (online 1v1 and friend battles; both reach
`ResultScreen` through `onlineBattleResult`). Before it, only a win had a cut-in; a loss and a draw showed the same
frustration on a white stand, so a draw looked like a loss. It follows the design hand-off's `ldfx/SPEC.md` v2
(2026-11-26, not committed) and its mockup `LdA.dc.html` ("거울 컷인"), whose values are used as they are:
- **Loss:** a red panel (`AppColors.danger`) with white rain shuts down from the top. My character drops in and
  frustrates (the W5 `frustrate` motion) at 2.2 times under the band 패배, which comes in from the left and sags.
  The panel and the character then shrink onto the seat's white stand: the same end look as before.
- **Draw:** a lime half and a pink half meet on a slant. My character and the opponent hop in and bump fists (a
  spark, a shake), then spring back into the battle stage's guard pose under the band 무승부. The opponent leaves to
  the right and mine sits on a lime and pink stand. No frustration and no 패배 appear anywhere.
- **Unchanged:** the win's scenes (KO, time, opponent left), the sounds, the report's titles, the skip on a tap,
  and reduced motion showing only the end look (now the loss's or the draw's).
- **The opponent's character:** the online result now keeps it (`characterId: session.opponent?.character`), and
  the result screen passes the battle's opponent to the scene in one argument. Without one the scene draws the
  default character, or RepBot for a bot, as the stages do.
- **AI 1v1 too:** the result screen plays the scene for every battle just played except an arcade one
  (`result_screen.dart` L274, L380). A non-arcade bot battle (reached from an old bot report's 다시 대결) now gets
  the same loss and draw scenes; in a draw the opponent is RepBot, as on its stage (reviewer run 3).

The branch starts at `origin/main` `cc0df4f`; `main` had not moved at the push. I ran these in `gymrats_app/` on
Windows, without coverage (this PC's rule):

```sh
flutter pub get
flutter analyze
flutter test
flutter test test/widgets/victory_defeat_scene_test.dart test/widgets/victory_pvp_outcome_test.dart test/widgets/victory_scene_test.dart test/widgets/victory_overlay_test.dart test/widgets/victory_seat_test.dart test/widgets/victory_motion_test.dart test/screens/result_screen_test.dart test/services/game/online_battle_result_test.dart test/design_tokens_test.dart test/demo/result_scene_demo_test.dart
```

No server, camera or device is needed:
- **Fakes:** a finished `OnlineBattleSession` set up by hand (no socket), `MemoryCharacterStore` for my character.
- **Golden values:** `test/widgets/victory_defeat_golden.json` holds values from the design's own JavaScript. A node
  script ran `LdA.dc.html`'s `renderVals()` with `toFixed` made exact (the design rounds positions to 0.1 px for CSS,
  coarser than the test's 0.01). The times are SPEC 6's and the times inside every stretch and next to every switch.
  The test file's header has the method; the script stays outside the repo (the user's decision).

| Component | Frameworks | Target | Actual | Date | Command / Report |
|---|---|---|---|---|---|
| Model | flutter_test | 90% | not changed by A7 | 11/26 | CI comment "Tests and coverage (GitHub Actions)" on the A7 PR |
| ViewModel | flutter_test, fakes | 90% | not changed by A7 | 11/26 | same CI comment |
| Service | flutter_test, fakes | 85% | 95.8% (5318/5554); `online_battle_result.dart` 100% (28/28) | 11/26 | same CI comment, `6abda70` |
| View | flutter_test (widget) | 75% | 98.1% (15813/16122); A7's view files 99.7% (1023/1026) | 11/26 | same CI comment, `6abda70` |
| API server | pytest, pytest-django, pytest-cov | 90% | not changed by A7 | 11/26 | same CI comment |

- **Tests:** `flutter analyze` found no issues. The full `flutter test` on the code (the reviewer's second run, the
  same tree as the commits) passed 4903, failed 0 and skipped 10. The 10 skipped are the ones already skipped on
  `main` (a live server smoke test and 9 known push-up judge errors), untouched.
- **Timing tests that failed once in a full run:**
  - My first full run (before the last test was added) passed 4900, skipped 10 and failed 1:
    `online_battle_integration_test.dart` 'both phones show the same score, …'.
  - One of the reviewer's runs failed 2: `voice_guidance_test.dart` 'a line the engine never finishes gives way
    after maxUtterance' and `online_battle_integration_test.dart` 'server deduplicates verdicts, …'.
  - All three are timing tests in files A7 does not touch. Alone they passed: the integration file 3/3 times
    (74 tests), both files together 97/97. The next full run passed them.
- **The step's files:** the ten files in the last command passed 307 tests on `cd7677e`:
  - new: victory_defeat_scene 19, victory_pvp_outcome 15, result_scene_demo 3
  - changed: victory_scene 22, victory_overlay 25, victory_seat 17, result_screen 88, online_battle_result 9,
    design_tokens 83
  - unchanged, run with them: victory_motion 26 (the W5 rig data and motions)
- **Ownership:** `ownership_guard.py --check-staged` was OK on each commit, and `--check-worktree` was OK with 18
  paths before the commits.
- **Golden checks:**
  - Each loss sample is compared for all five characters (40 times each) and each draw sample (43 times) for all
    five. The compared values are the stand, the panel shapes and insets, the rain, the figure or both fighters
    (feet, scale, facing, pose, frustration clock), the spark, the shake and the band.
  - The reviewer ran the extraction again on `LdA.dc.html`: byte-identical output, within 5e-7 of the committed file.
  - Three deliberate mistakes in `victory_defeat.dart` each made the golden test fail (the band's sag ease, the
    frustration starting at 149 ms, the shake rate 0.34), and were undone.
- **Against the design (by eye):** a throwaway widget test (not committed) drew the result screen at LdAFrames'
  twelve times with the app's fonts into one sheet. Compared with `shots/LdAFrames.png`, every frame matches: the
  shutter, the fall, the landing with the band, the sag, the shrink, the seat; the halves, the hops, the fists and
  spark, the guard with 무승부, the opponent leaving, the half and half stand.
- **The draw's skip:** the reviewer's first run found no test that taps through a draw (SPEC 7.5). The test
  'draw (A7): a tap anywhere jumps to its end look and ends it once, …' was added, with the same for a loss. It fails
  when the draw's skip button is hidden.
- **Changed existing tests (old loss and draw only):** W5's "a loss and a draw are the same frustration, 760 ms
  (물렁범 820 ms), no panel or band" was pinned in victory_scene_test, victory_overlay_test, victory_seat_test and
  one result_screen_test test. Those expectations now check A7's scenes. No win expectation changed. The W5 golden's
  loss samples (`victory_golden.json` `lose`) are no longer read; its `loseStill` still checks the loss's end look.
- **Decisions kept as the design (the user, 2026-11-26):** 물렁범's frustration (820 ms) stops at 760 ms and then
  shows its end pose; the draw's two characters move as the stage's idle from 880 to 1500 ms.
- **Out-of-step files (PM approved 2026-11-26, except the last):**
  - `lib/screens/result_screen.dart` (P15): one argument line, `opponent: widget.result?.matchup.opponent,`.
  - `test/screens/result_screen_test.dart`: the one test that pinned the old scene, and a new opponent test.
  - `lib/services/game/online_battle_result.dart` and its test: the opponent's character.
  - `test/design_tokens_test.dart`: one line for `victory_defeat.dart` (act first and report after).
- **Coverage**, from PR #101's CI comment "Tests and coverage (GitHub Actions)" on `6abda70`
  ([comment](https://github.com/snuhcs-course/swpp-2026-project-team-04/pull/101#issuecomment-7182715489), [run](https://github.com/snuhcs-course/swpp-2026-project-team-04/actions/runs/45754485036); not measured on this PC):
  - Layers: Model 99.4% (886/891), ViewModel 98.5% (2506/2543), Service 95.8% (5318/5554), View 98.1%
    (15813/16122), Other 95.8%, total 97.6% (25065/25676); every target met. The CI run's own `flutter test`:
    4903 passed, 10 skipped, 0 failed. Server `pytest` 278 passed, 98%.
  - Left out of the numbers by the CI (they timed out in the per-file coverage run, but ran in `flutter test`):
    `online_battle_session_test`, `chair_hold_test`, `settings_screen_test`, `chair_hold_stage_test`, none of
    them A7's.
  - A7's files, merged by line from the run's lcov parts (downloaded with `gh run download`):
    `victory_defeat.dart` 100% (232/232), `victory_scene.dart` 99.6% (253/254), `victory_overlay.dart` 99.4%
    (331/333), `result_screen.dart` 100% (207/207), `online_battle_result.dart` 100% (28/28); together 99.7%
    (1051/1054). The lines not hit: `victory_scene.dart` L904, the rig reader's error for a non-number (as
    before A7), and `victory_overlay.dart` L406–407, the switch arm for a shrink holding a win's panel, which no
    scene builds. The demo (excluded from the targets) is 92.6% (75/81).
- **Phone check, done 2026-11-26** by the user (SM S947N, a release build of `lib/demo/result_scene_demo.dart`,
  the cable out): the five results, character pairs, reduced motion and the tap skip all looked as expected.
  Four recordings are in [the PR's comment](https://github.com/snuhcs-course/swpp-2026-project-team-04/pull/101#issuecomment-7183978350) (Win, Loss, Draw, Draw with reduced motion; not in the
  repo):
  - Win (KO): unchanged from `main`.
  - Loss: the red cut-in with rain, the frustration at 2.2 times, the band 패배, the white seat.
  - Draw: both characters bump fists, then the guard pose, the band 무승부, the lime and pink seat; no LOSE text
    and no frustration.
  - Draw with reduced motion: the end pose only.

### Test cases added or changed in this step
| Layer | File | What it covers |
|---|---|---|
| View | `test/widgets/victory_defeat_scene_test.dart` (new) | **Golden:** every loss sample for the five characters and every draw sample, as listed above; the golden has SPEC 6's times.<br>**Loss:** the panel is `AppColors.danger`, stripes and rain white; the frustration at 2.2 times on the big feet line after landing, its clock from 150 ms; 물렁범 stops at 760 ms and ends on its end pose; the band 패배 from the left (a win's from the right, its turn the rig's).<br>**Draw:** every 5 ms never the frustration, 패배, a hit or knocked-out pose, the band 무승부, the opponent the one given; lime and pink halves with the design's stripes; the stage's idle 880–1500 ms on one clock, not before or after, the end still.<br>**Other screens:** 412 × 915: the halves meet in the middle, the big scene scaled, the shutter, the shrink and the end follow the seat. |
| View | `test/widgets/victory_pvp_outcome_test.dart` (new) | **PM acceptance**, for a server-ended draw, win and loss: the stage shows only DRAW, WIN! or LOSE and the matching poses (a draw: both in guard throughout); the report plays the draw, time-win or loss scene with the opponent, titled 무승부, 승리 or 패배, every 50 ms never the wrong motion or band, then the seat; the 기록보관소 row "푸쉬업 · 무승부/승리/패배" (a draw has no 패); the report opened from it shows only the end look and the title.<br>**Fit (SPEC 7.8):** loss and draw at 360 × 780 with text 1.3, 320 × 640, 320 × 640 with text 1.3: no exception while playing or after, the seat inside the screen. |
| View | `test/widgets/victory_overlay_test.dart` (updated) | **A7:** a loss: the red cut-in (red pixels where the report was), the band 패배, 2.2 times, the end at 2000 ms on the white stand; a draw: lime and pink pixels, both fighters bumping fists, every 10 ms no frustration or 패배, the end in guard on the lime and pink stand; the opponent drawn as the stages draw it (its own, RepBot for a bot without one, else the default); a tap skips a loss and a draw to the end look once; reduced motion for a win, a loss and a draw; the painter repaints for a new opponent and paints every result at the A7 times.<br>**Unchanged:** every win test. |
| View | `test/widgets/victory_scene_test.dart` (updated) | a loss ends on W5's end look (`loseStill`); a win 2100 ms, a loss and a draw 2000 ms; bands 패배 and 무승부, no confetti but a win's; the win tests unchanged |
| View | `test/widgets/victory_seat_test.dart` (updated) | the draw's seat: my character alone in guard at the seat's feet, on the lime and pink stand; win and loss seats unchanged |
| View | `test/screens/result_screen_test.dart` (updated) | a loss and a draw play A7's cut-in with their band, no confetti, and end on the seat at 2000 ms (was: no cut-in, 760/820 ms); the scene gets the battle's opponent, and a draw draws them beside my character |
| Service | `test/services/game/online_battle_result_test.dart` (updated) | the online result carries the opponent's character; none without an opponent |
| Design | `test/design_tokens_test.dart` (updated) | `victory_defeat.dart` uses only tokens |
| Demo | `test/demo/result_scene_demo_test.dart` (new) | a draw against 펭뚱이 with 곰탱이 plays both and ends on the seat, back returns to the picker; 애니메이션 줄이기 opens on the end look; the made-up battle for each result, RepBot as a bot, an opponent not known |

### Acceptance criteria → tests (SPEC 7; the PM's criteria are 7.9)
- 7.1 Result decision → victory_scene_test 'a win by KO, by time or by the opponent leaving; a loss; a draw'
  (unchanged); victory_defeat_scene_test golden loss vs draw; victory_pvp_outcome_test '<outcome>: the report plays
  the <scene> scene with the opponent, …'
- 7.2 Loss → victory_defeat_scene_test 'its panel is AppColors.danger, …', 'frustrates at 2.2 times on the big feet
  line, after landing', 'ends where W5's loss did: …', 'its band is 패배 and comes from the left; …';
  victory_overlay_test 'a loss: the red cut-in over the report, …'
- 7.3 Draw → victory_defeat_scene_test 'never shows the frustration, 패배, a knocked-out or hit pose; …';
  victory_overlay_test 'a draw: lime and pink halves, …'; result_screen_test 'the scene gets the battle's opponent:
  a draw draws them beside my character (A7)'; victory_seat_test 'draw: …'
- 7.4 No opponent → victory_overlay_test 'the draw's opponent is drawn as the stages draw it: …';
  online_battle_result_test 'carries the opponent's character, …'
- 7.5 Skip and reduced motion → victory_overlay_test 'lose (A7): a tap anywhere jumps to its end look …', 'draw (A7):
  …', '<result>: with reduced motion only the end look shows, from the start' (koWin, lose, draw)
- 7.6 Golden → victory_defeat_scene_test '<id>: a loss matches the design at every golden time', '<id>: a draw
  matches the design at every golden time', 'has SPEC 6's times and the times between, for every character'
- 7.7 Existing screens → the full `flutter test` above (win, report, home, stage and character tests pass; only the
  old loss/draw expectations changed, as listed)
- 7.8 Overflow → victory_pvp_outcome_test 'the scene fits (SPEC 7.8)' group
- 7.9 PM acceptance → victory_pvp_outcome_test 'PM acceptance (A7): an online battle the server ended' group (draw,
  win, loss)
- 7.10 Online opponent → online_battle_result_test 'carries the opponent's character, as the stage drew it, …'

#### 2026-11-27 · code at commit `eb91408` (a comment fixed in `091ee2c`) · step A8 `feat/iter5-hold-character` (local step, PM approved 2026-11-27, due 11/29): the user's character holds along on hold stages
A8 puts the user's character on the empty left of a hold stage, beside the gym owner. It follows the design hand-off's
spec `hold-character/SPEC.md` v1 (2026-11-26, not committed) and its source `HoldMe.dc.html` (props `dir=a`,
`act=pop`, `lie=a`):
- **The character:** GYM마우스 and 그루 hold a rig high plank (home's push-up `up`, sagging to its `down` on a
  warning). 곰탱이's plank and 펭뚱이's and 물렁범's lying pose are three new drawings. All five hold the chair pose
  as a rig (hold, arms up `up`, hips up `rise`). It stands on the owner's floor line (y 346), breathes, and strains
  with grit, shake lines and sweat from 1.35 s after the second star.
- **A star:** the character crouches, hops 16 px and lands with dust. A star flies from its body to the bar mark
  and lands at 0.9 s, when the bar star lights and pops. The owner smiles from 0.7 s, and the cheer shows from
  0.8 s to 2.4 s (was 0 to 1 s). Judging, the star sound, saving and the result are unchanged.
- **A warning:** the plank sags, the chair pose's hips rise, the drawings tip or flatten, over 180 ms with a jolt,
  and they come back in 180 ms when the time runs again. A warning in a star's moment ends that moment; the star
  still flies and lights the bar.
- **The owner's bubbles:** the start words, "삐익!", the cheer and "실패!" all end at the owner's
  `holdBigBubbleRight`, 148 down. The big bubble's padding is 5, 22 and 7.
- **Reduced motion:** each moment's pose and face only. A chair star shows the arms up with `win` for 1.6 s (the
  user's decision), the bar star lights at once, and the cheer shows at once for 1.6 s.
- **Where the time is kept:** on the screen. `_Stage` in `hold_stage_play.dart` runs a ticker and feeds a pure
  `HoldMeTimeline`. The view model is unchanged but for `HoldTiming.cheer` (1 s → 2.4 s), since a teammate's P13 edits
  it.

The branch started at `origin/main` `cc0df4f`. Once the PM had approved the step (2026-11-27) and A7 (#101) and P14
(#100) were in `main`, it was rebased on `main` `38726e8`; the hashes here are the rebased ones. The code is eleven
commits, `189144c` to `eb91408`: `a27b5ac` and `f9c3dae` fix reviewer run 1's findings, `0403faa` run 2's and
`eb91408` run 3's. I ran these in `gymrats_app/` on Windows, without coverage (this PC's rule):

```sh
flutter pub get
flutter analyze
flutter test
flutter test test/widgets/hold_me_rig_test.dart test/widgets/hold_me_scene_test.dart test/widgets/hold_me_figure_test.dart test/screens/hold_stage_play_test.dart test/screens/hold_stage_screen_test.dart test/screens/arcade_hold_stage_test.dart test/viewmodels/hold_stage_viewmodel_test.dart test/services/pose/chair_hold_stage_test.dart test/design_tokens_test.dart
```

No camera, ML Kit or device is needed:
- **The stage test** drives `HoldStagePlay` with view model states by hand and pumps the time.
- **The screen tests** use the existing scripted setup and pose reader (`_Driver`).
- **Golden values:** `test/widgets/hold_me_golden.json` holds the values from the mockup's own JavaScript, as the
  test file's header says.

| Component | Frameworks | Target | Actual | Date | Command / Report |
|---|---|---|---|---|---|
| Model | flutter_test | 90% | not changed by A8 | 11/27 | – |
| ViewModel | flutter_test, fakes | 90% | not changed by A8 (only its test's cheer time) | 11/27 | – |
| Service | flutter_test, fakes | 85% | 95.9% (5506/5742), CI on `c1aa3c9` (`hold_judge.dart`: constants only, 99.0%) | 11/27 | CI comment "Tests and coverage (GitHub Actions)" on PR #104 |
| View | flutter_test (widget) | 75% | 98.1% (16967/17297), same run | 11/27 | same CI comment |
| API server | pytest, pytest-django, pytest-cov | 90% | not changed by A8 | 11/27 | – |

- **Tests:** `flutter test` passed 5088, failed 0 and skipped 10 (2026-11-27, on `eb91408`, with `main`'s A7 and P14
  tests), and `flutter analyze` found no issues. The 10 skipped tests are the ones already skipped on `main`,
  untouched. Before the rebase, on the old base: `f04a85e`'s code passed 4977/0/10, `f9c3dae`'s 4986/0/10 and
  `0403faa`'s 4987/0/10 (my runs and the reviewer's).
- **The first full run** failed 3: `chair_hold_stage_test.dart`'s 'the two-line start bubble and "좋아!" fit …' at
  three sizes looked for "좋아!" 0.2 s after the star, the old 1 s cheer. The plan had missed this A5 file. With the
  user's approval (2026-11-27) it waits for `HoldTiming.cheerBubble` first; its expectations are unchanged.
- **The step's files:** the nine files in the second command passed 313 tests:
  - new: hold_me_rig 24, hold_me_scene 33, hold_me_figure 24, hold_stage_play 43
  - changed: hold_stage_screen 49, hold_stage_viewmodel 34, chair_hold_stage 14, design_tokens 88 (A7's line in
    too)
  - unchanged: arcade_hold_stage 4
- **Ownership:** `ownership_guard.py --check-staged` was OK on each commit, and `--check-diff` was OK (A8 · 17 code
  paths against `origin/main`; 20 with these notes, after the rebase).
- **Against the design:**
  - **The golden test** compares every moment of `hold_me_golden.json` for five characters in two poses: box, move,
    shadow, face, rig pose, the drawings' turns, effects, the flight and the bar stars. The file has the bundle's
    moments (go, hold, strain, 15 star times, ★2 at 0/900/1100 ms, 6 warning times). It adds star 220, 460, 620,
    1200 and 1225 ms and warning 45, 90 and 135 ms with the rig's values. For that, the mockup's `renderVals()` was
    run in node after it reproduced five bundle moments exactly.
  - **Deliberate mutations** were each caught, then restored: four in the scene (hop 15, flight bend −45, arms down
    at 1300, rise 0.5) and five in the stage (bubble top 172, bar lit at once, smile and bubble at once, big bubble
    top padding 8).
  - **Reviewer run 1's tests:** four new stage tests fail on `f04a85e`'s stage code and pass on the fix: the cheer
    and the whistle keep their elements past the star's landing, the owner keeps its element from the setup to the
    3·2·1, and reduced motion's second star keeps its look for 1.6 s. Reviewer run 2's test fails on `f9c3dae`'s
    stage code: a stage under a disabled `TickerMode` (a covering screen) stands still, even as the play changes.
    Reviewer run 3's test fails on `0403faa`'s stage code: a star that comes while the stage is covered, just after
    the setup, starts at its beginning (the old code drew it 2 s before, twice as tall).
  - **A render by eye:** a throwaway test (not committed) drew 5 characters × 7 moments per pose. They match
    `shots/plank_all.png` and `shots/chair_all.png`, with 물렁범's rig showing no teeth as in the mockup.
- **Fixed after reviewer run 1 (`a27b5ac`, `f9c3dae`):**
  - **The bubbles popped in twice:** the flying star was an unkeyed child of the stage. When it went at 0.9 s, the
    cheer (or a warning's whistle) took its element, and its pop-in started over. When the character first showed,
    the owner's element was replaced, so its breathing restarted. Every child of the stage now has its own key.
  - **Reduced motion's second star:** its look gave way to the strain at 1.35 s while the cheer still showed. SPEC 7
    keeps `win` while that bubble shows, so with reduced motion both stars keep their look for 1.6 s.
  - **The clock's cost:** the parts that do not move with the clock (gym, HUD, bands) are built once per change of
    the play, and the clock did not tick while setting up (until `0403faa`, which keeps it ticking and only skips the
    rebuild).
  - **Tests:** the golden's cheer timeline (36 rows) and the bubbles' right ends now drive a stage test, and every
    character's box at the top of its hop, and the drawings' shapes, stay on the 360 × 390 stage.
- **Fixed after reviewer run 2 (`0403faa`; run 2 approved with two Minors):** the stage muted its clock while
  setting up and unmuted it on every change of the play, which overrode `TickerMode`: a screen covering the stage
  would not stop its clock. The clock now keeps its time on every tick and leaves the stage unbuilt while setting
  up; its muting stays with `TickerMode`.
- **Fixed after reviewer run 3 (`eb91408`; run 3 approved with three Minors):** the stage recorded a star or a
  warning at the clock's latest tick but drew at its last rebuild, which stands still while setting up. A tick in the
  setup followed by a covered screen and a star made the star's age −2 s. The stage is now drawn at the time it
  records. The other two Minors: the rebase on A7 (above), and the stale sentence on the setup's clock (above).
- **Existing tests changed to the new timing (SPEC 9.13; none weakened):**
  - `hold_stage_screen_test.dart`:
    - 'the bar fills toward the third star, its marks light' (lit at 0.9 s)
    - 'the first and second stars: the good sound at once, then a smile, a lime cheer and a pop, once each (A8 spec
      5, 6)' (renamed from '… a lime cheer, a smile, a pop and the good sound, once each')
    - 'the cheer ends at the owner on every floor' (+ top 148)
    - '"잘한다!" fits …' ×3
    - 'a warning takes the cheer's place'
  - `hold_stage_viewmodel_test.dart`: 'the first two stars are cheered for 2.4 s (HoldTiming.cheer, A8 spec 6), the
    third is not' (was '… for 1 s …').
  - `chair_hold_stage_test.dart`: 'the two-line start bubble and "좋아!" fit …' ×3 (one wait line).
- **Out-of-step files, act first and report after:**
  - `test/design_tokens_test.dart`: five lines adding the new `hold_me_*` files (approved by the user 2026-11-26 and
    the PM 2026-11-27; A7's `victory_defeat.dart` line, merged with #101, is kept).
  - `test/services/pose/chair_hold_stage_test.dart` (A5): the wait line above (approved by the user and the PM,
    2026-11-27).
- **Coverage:** PR #104's CI comment on `c1aa3c9`
  ([comment](https://github.com/snuhcs-course/swpp-2026-project-team-04/pull/104#issuecomment-7199799975),
  [run](https://github.com/snuhcs-course/swpp-2026-project-team-04/actions/runs/45869074877)):
  - **Layers:** Model 99.4% (886/891), ViewModel 98.6% (2552/2589), Service 95.9% (5506/5742), View 98.1%
    (16967/17297), total 97.7% (26453/27085); every target met. The CI run's own `flutter test`: 5088 passed, 10
    skipped, 0 failed; server `pytest` 279 passed, 98%.
  - **Not in the numbers:** four test files timed out in the per-file coverage run (they ran in `flutter test`).
    One is A8's changed `chair_hold_stage_test.dart`; the others are `settings_screen_test.dart`,
    `online_battle_session_test.dart` and `chair_hold_test.dart`.
  - **A8's files,** merged by line from the run's lcov parts:
    - `hold_me_figure.dart` 100% (164/164)
    - `hold_me_scene.dart` 98.0% (201/205)
    - `hold_me_rig.dart` 97.7% (172/176)
    - `hold_stage_play.dart` 97.4% (485/498)
    - `hold_judge.dart` 99.0% (102/103)
    - The two data files are constant strings, with no lines to count.
  - **Not hit, A8's lines:**
    - `hold_me_rig.dart` L285–287 (the line-join reader: the data gives no join) and L481 (a wrong JSON type).
    - `hold_me_scene.dart` L74–79 (`HoldMeMoment.hashCode` and `toString`, used only when a test fails).
    - `hold_stage_play.dart` L233 (a new timeline when the same stage widget gets another stage, which no flow
      does).
  - **Not hit, older lines:** the other 12 in `hold_stage_play.dart` and `hold_judge.dart` L217 predate A8.
- **Phone check:** not done on a real phone yet: the camera pose setup was not possible (the user's decision,
  2026-11-27). The screen values were checked against the golden taken from the mockup's JavaScript and by the
  widget tests. The real-phone check comes with the app build after the merge.

### Test cases added or changed in this step
| Layer | File | What it covers |
|---|---|---|
| View | `test/widgets/hold_me_rig_test.dart` (new) | **Data:** versions, box, feet, the floor line at the owner's feet; the ten places (scale, left, top, rig or drawing); the home flags (gBack, pa); RepBot and an unknown character hold as GYM마우스.<br>**Key poses:** GYM마우스 and 그루 hold and sag as home's push-up up and down, 펭뚱이 and 물렁범 sit as home's squat down; every rig pose blends (same keys and steps).<br>**Drawings:** arms and head axes; 37, 22 and 37 shapes in order; faces with the teeth nested in atk; the team lime; the effect art; malformed data rejected. |
| View | `test/widgets/hold_me_scene_test.dart` (new) | **Golden:** every moment of ten cases against the mockup.<br>**Flight:** it leaves the body at 220 ms and lands on the mark at 900; none with reduced motion.<br>**Timeline:** go in the 3·2·1 and the entry; a star's 1.6 s; ★2 gives way to the strain at 1.35 s; no grit before ★2; stars before the first look; a warning's age and the 180 ms way back; a warning in a star's moment ends it.<br>**Reduced motion:** the chair's arms up with `win`, plank and lying hold with `win`, warning at once, still strain, the cheer windows.<br>**Live:** breathing, shake and sweat cycles; the way back from a warning; the arms' easing; the W5 blend helper; the bar star's lit and pop windows. |
| View | `test/widgets/hold_me_figure_test.dart` (new) | **Painting:** who draws each character (rig painter or drawing); the shadow; grit's teeth (rig, but not 물렁범; the lying drawings); each face's own shapes; the team lime.<br>**Moves:** the box about the feet; the arm and head turns; 곰탱이's tip and the flattening.<br>**Effects:** drops in opacity layers, shake lines, rays, dust; the flight's trail and star.<br>**Coverage of cases:** all moments on a real canvas; the figure's size and no semantics; repaint rules. |
| View | `test/screens/hold_stage_play_test.dart` (new) | **The character:** its place in the ten cases; absent while setting up; idle before the time runs; RepBot as GYM마우스; drawn bottom to top; it breathes on the stage's clock.<br>**Kept elements:** the cheer and the whistle past the star's landing, the owner from the setup to the 3·2·1; a covered stage (`TickerMode` off) stands still and goes on after; a star while covered just after the setup starts at its beginning.<br>**The mockup's cheer timeline:** the bubble, its words, the owner's face and the first bar star at its 36 times; the bubbles' right ends.<br>**A star:** the pop, the flight, the bar star dark to 899 ms and lit and popping at 900; it lands on the mark; stars earned before the stage appeared.<br>**The cheer:** smile at 699/700 ms, bubble at 799/800 and 2399/2400; "잘한다!".<br>**Bubbles:** four owners × four bubbles at the owner's right end and 148 with their styles; the paddings.<br>**Moments:** no grit before ★2, grit from 1.35 s; the sag, the whistle and the way back; "실패!" in the new place; a warning in a star's moment; reduced motion, the second star's look for 1.6 s too; the fits at 360 × 780 and 320 × 640, and every character on the stage at the top of its hop. |
| View | `test/screens/hold_stage_screen_test.dart` (updated) | the seven timing tests above |
| ViewModel | `test/viewmodels/hold_stage_viewmodel_test.dart` (updated) | the cheer kept 2.4 s (2399 ms there, 2400 ms gone) |
| Service | `test/services/pose/chair_hold_stage_test.dart` (updated) | the chair fit test waits for the cheer |
| Design | `test/design_tokens_test.dart` (updated) | the new `hold_me_*` files use only tokens |

### Acceptance criteria → tests (the A8 spec, section 9; the step is not in the local task.md)
- 9.1 Places → hold_me_rig_test 'where each character stands (A8 spec 3, 9.1)' group; hold_stage_play_test 'the
  character on the stage (A8 spec 3, 9.1)' group; hold_me_figure_test 'who draws each character (A8 spec 9.1)'
- 9.2 Key poses → hold_me_rig_test 'key poses (A8 spec 1, 9.2)' group
- 9.3 Star motion → hold_me_scene_test 'every moment of the mockup (A8 spec 8, 9.3, 9.8)' group, 'the flight to the
  bar (A8 spec 4, 5)' group
- 9.4 Bar star → hold_stage_play_test 'the character pops, the star flies, the bar star lights and pops as it lands
  at 0.9 s'; hold_stage_screen_test 'the first and second stars: the good sound at once, …' (sound and reading at
  once), 'a clear by two warnings lights the stars held' (result stars unchanged)
- 9.5 Cheer → hold_stage_play_test 'the bubble from 0.8 s to 2.4 s, the smile from 0.7 s', 'the second star's says
  "잘한다!"', 'the bubble, its words, the owner's face and the first bar star at every sampled time from the star',
  'the cheer stays one bubble, popped in once, past the landing at 0.9 s'; hold_stage_viewmodel_test 'the first two
  stars are cheered for 2.4 s …'
- 9.6 Bubble places → hold_stage_play_test '<owner>: every bubble ends at the owner, 148 down' ×4, 'the big bubble's
  padding is 5, 22 and 7; …'
- 9.7 Strain → hold_stage_play_test 'no grit before the second star; grit 1.35 s after it, to the end';
  hold_me_scene_test 'no grit before the second star'
- 9.8 Warning → hold_stage_play_test 'the sag and the whistle; back to the hold in 180 ms', 'a second warning with no
  star: …'; hold_me_scene_test golden warning times
- 9.9 Warning in a star → hold_stage_play_test 'a warning in a star's moment: …'; hold_me_scene_test 'a warning in a
  star's moment ends it for good; …'
- 9.10 ★3 → hold_stage_screen_test 'a clear: time, stars, the next stage, and its buttons' (unchanged);
  hold_me_scene_test 'the stars before the first look have no moment, and the third none at all'
- 9.11 Reduced motion → hold_stage_play_test 'reduced motion (A8 spec 7, 9.11)' group; hold_me_scene_test 'reduced
  motion (A8 spec 7, 9.11; user 2026-11-26)' group
- 9.12 Fits → hold_stage_play_test 'fits (A8 spec 9.12)' group ('stage 3: every character stays on the 360 × 390
  stage, …', 'stage 5: …', and the three sizes); hold_stage_screen_test '"잘한다!" fits …'
- 9.13 Existing tests → the full `flutter test` above; the changed tests are listed above

#### 2026-11-27 · code at commits `c7157ef` and `d68cfd9` (the reviewer's two test fixes) · step A9 `feat/iter5-coach-voice` (코치 대화 · 캐릭터 어미 다듬기, a separate task approved by the PM 2026-11-27)
A9 fixes how the characters end their sentences in the talk after a battle (`lib/services/feedback/coach_script.dart`,
from iteration 4's A10 and A11). Each character has an ending (GYM마우스 찍, 그루 깡, 곰탱이 곰, 펭뚱이 펭, 물렁범 범).
Before, the script glued it to the end of any sentence, which gave lines like "뭐로 할까깡?", "잘했어범!" and
"리포트로 돌아갈게찍.". It follows the hand-off `coach-voice/SPEC.md` v1.1 (2026-11-27, not committed):
- **The rule:** the ending comes only right after a sentence ending in '다', and '!' follows it. Questions (…까?,
  …나?), suggestions (…자), promises (…게) and …어 take no ending, and a line has it at most once.
- **One way in:** `CoachVoice.exclaim(saying)` (L249–255) asserts that `saying` ends in '다' and returns `saying`
  + ending + '!'. Every line in `coach_script.dart` now gets the ending through it. `CoachVoice.ending` stays readable
  because the result card's line (`result_cards.dart`, P15's) still reads it (the PM's decision, 2026-11-27).
- **Nine lines rewritten** (SPEC 2), e.g. 그루's question "다음 판 미션, 뭐로 할까깡?" → "다음 판 미션을 정할
  차례다깡! 뭐로 할까?". The eight lines that already followed the rule say the same words. The marked runs stay
  where they were.

The branch starts at `origin/main` `38726e8` (A7 #101 and P14 #100 in). I ran these in `gymrats_app/` on Windows,
without coverage (this PC's rule):

```sh
flutter pub get
flutter analyze
flutter test
flutter test test/services/feedback/coach_script_test.dart test/viewmodels/coach_viewmodel_test.dart test/screens/coach_screen_test.dart
```

No server, camera or device is needed: the talk is built from made-up form reports (`test/support/goal_fixtures.dart`)
and `MemoryGoalStore`.

| Component | Frameworks | Target | Actual | Date | Command / Report |
|---|---|---|---|---|---|
| Model | flutter_test | 90% | not changed by A9 | 11/27 | CI comment "Tests and coverage (GitHub Actions)" on the A9 PR |
| ViewModel | flutter_test, fakes | 90% | not changed by A9 | 11/27 | same CI comment |
| Service | flutter_test, fakes | 85% | 95.9% (5505/5739); `coach_script.dart` 100% (367/367) | 11/27 | same CI comment, `1a707b6` |
| View | flutter_test (widget) | 75% | not changed by A9 | 11/27 | same CI comment |
| API server | pytest, pytest-django, pytest-cov | 90% | not changed by A9 | 11/27 | same CI comment |

- **Tests:** `flutter analyze` found no issues. The full `flutter test` passed 4963, failed 0 and skipped 10 on the
  code of `c7157ef`, and the same again on `d68cfd9` after the reviewer's test fixes. The 10 skipped are the ones already skipped on `main` (a live server smoke test and 9
  known push-up judge errors), untouched.
- **The step's files:** the three files in the last command passed 118 tests on `c7157ef`: coach_script 72 (68 before, 4
  new), coach_viewmodel 26, coach_screen 20 (unchanged). On `origin/main` `38726e8` the same files passed 114.
- **Review:** the reviewer's run 1 on `c7157ef` approved with four Minor points. Two changed the tests in `d68cfd9`:
  the branch check now runs for each character, and the recall test expects the whole line again (as before
  A9). The two files passed again (72, 26).
- **Mutations:** four deliberate mistakes in `coach_script.dart`, each undone (the file compared identical after):
  the old end line "…돌아갈게{e}." (the rule test and the table test failed), "수고했다범!" typed by hand (the rule
  test: GYM마우스 said 다범!), the ending twice in the pace line (the rule test: 2 > 1), and the old reached question
  "다음 미션은 뭐로 할까{e}?" (the rule and table tests).
- **Overflow (SPEC 4):** `coach_screen_test.dart` is unchanged and passes: every page at 360×780, 393×852, 320×640
  with 1.3× text and 360×780 with 2× text (capped at 1.5×), and the four-line check for every character. Before the
  code, a throwaway measurement (app fonts, bold, all five endings, not committed) gave at most 3 lines at 360 and
  1× and at most 4 at 320 and 1.3× or 360 and 1.5× for every new line, one line more than before at most. No
  sentence had to be shortened, and no coach widget changed.
- **Changed existing tests:** 12 tests (14 expectations) in `coach_script_test.dart` that expected the old lines
  (four on the question, the two answers with the end, the slowed pace, the good point ×2, the recall, the voice test
  now checks the new rule, the W11 step test now uses `exclaim`); 5 lines in `coach_viewmodel_test.dart` (L299, L395, L425, L467 now the whole recall line, L521). The two
  `.ending` checks of the voice test stay (it is still public). No other test changed.
- **Out-of-step file:** `test/viewmodels/coach_viewmodel_test.dart`, only the 5 lines above, outside the two files the
  PM approved (act first and report after, 2026-11-27).
- **Coverage**, from PR #105's CI comment "Tests and coverage (GitHub Actions)" on `1a707b6`
  ([comment](https://github.com/snuhcs-course/swpp-2026-project-team-04/pull/105#issuecomment-7201542714), [run](https://github.com/snuhcs-course/swpp-2026-project-team-04/actions/runs/45881177254); not measured on this PC):
  - Layers: Model 99.4% (886/891), ViewModel 98.6% (2552/2589), Service 95.9% (5505/5739), View 98.1%
    (16345/16666), Other 95.8%, total 97.7% (25830/26451); every target met. The CI run's own `flutter test`:
    4963 passed, 10 skipped, 0 failed. Server `pytest` 279 passed, 98%.
  - Left out of the numbers by the CI (they timed out in the per-file coverage run, but ran in `flutter test`):
    `chair_hold_stage_test`, `settings_screen_test`, `online_battle_session_test`, `chair_hold_test`, none of
    them A9's.
  - A9's file, merged by line from the run's lcov parts (downloaded with `gh run download`): `coach_script.dart`
    100% (367/367).
- **Phone check:** not checked on a device yet (the user's decision, 11-27): it is checked at the team meeting
  after the merge (11/29). The wording and the overflow are covered by the tests above. No demo can open the talk:
  `lib/demo/battle_demo.dart` routes only the result and the next battle, not `/coach` (reviewer run 2).
- **Rebase onto `main` (11/27):** A8 (#104, `037b58e`) merged first, and its notes conflicted with A9's in the three
  personal notes files; no code file conflicted. The branch was rebased onto `037b58e`, keeping both A8's and A9's
  sections. The commits are now `07aee1a` (was `c7157ef`), `1434cd2` (`d68cfd9`), `0274949` (`bc36d8c`), `14b5067`
  (`1a707b6`) and `122f0ad` (`5937c1b`), with the same A9 code. On `122f0ad`: `flutter analyze` found no issues; the
  full `flutter test` passed 5092, failed 0 and skipped 10 (129 more than before: the tests that came with #104). The
  coverage above is from before the rebase; the run on the rebased head is in PR #105's CI comment.
- **The last line (the PM's request, 11/27):** A10 (송현우) changes the buttons at the talk's end to [돌아가기] and
  [상세 리포트로 →], so `CoachScript.end` now says "오늘 이야기는 여기까지다{e}! 자세한 건 상세 리포트에서 볼 수
  있어." (was "… 리포트로 돌아갈게."). The first sentence is still made by `exclaim`; no widget or button changed
  (they are A10's). Tests: three expectations in `coach_script_test.dart` now expect the new line: '6, the answer to
  사양할래, and 7, the end', 'the ending follows "~다" before "!" only, never a question or a promise (A9 spec 1)' and
  row 9 of 'the nine changed lines, word for word, for every character, with the marked runs where they were (spec
  2)'. `coach_viewmodel_test.dart` L299 checks only the line's start and did not change. The rule test and the
  unchanged `coach_screen_test.dart` overflow tests pass, so the line was not shortened. `flutter analyze` found no
  issues; the three files passed 118 (72, 26, 20); the full `flutter test` passed 5092, failed 0 and skipped 10 on
  `bef1d1b`. The local reviewer was skipped for this change (the user's decision); Codex reviews it on the PR.

### Test cases added or changed in this step
| Layer | File | What it covers |
|---|---|---|
| Service | `test/services/feedback/coach_script_test.dart` (updated) | **New (A9):** `exclaim` puts each character's ending and '!' after a saying in '다'; it asserts on a question, a suggestion, a promise, …어, a closed sentence and an empty one; every line of 21 talks × 5 characters (talk, question, each answer, the end) has the ending only right after '다' and right before '!', at most once, never before '?', and no other character's ending, and each character says all 34 branches; the nine changed lines word for word for all five characters with their marked runs, 그루's question as the spec writes it, 이었 after a final consonant.<br>**Updated:** the 12 tests (14 expectations) that expected the old lines |
| ViewModel | `test/viewmodels/coach_viewmodel_test.dart` (updated) | the 5 lines that expected the old answer, end, recall and question |

### Acceptance criteria → tests (SPEC 5)
- 5.1 The rule on every branch → coach_script_test 'every line of every branch, for every character: the ending only
  right after "다" and right before "!", at most once, never before "?", and no other character's ending'
- 5.2 The nine lines → coach_script_test 'the nine changed lines, word for word, for every character, with the marked
  runs where they were (spec 2)'
- 5.3 The function fails on other sayings → coach_script_test 'exclaim fails on a saying that does not end in "~다": a
  question, a suggestion, a promise, "~어", or one already closed'; 'exclaim puts each character's ending and "!"
  after a saying in "~다"'
- 5.4 Old tests → the 12 updated coach_script_test tests and the 5 coach_viewmodel_test lines above; the full
  `flutter test`
- 5.5 Overflow → coach_screen_test 'every page fits <size> without an overflow; every choice is above the dialog box
  and can be tapped' (4 sizes) and 'every line of a squat and a push-up battle, for every character', 'the check of
  the last goal (A11 spec 6), reached and missed, of each kind, for every character' (unchanged)

#### 2026-11-27 · code at commits `c133c40` to `a5af8c1` (seven commits) · step A11 `feat/iter5-friend-battle-ui` (친구와의 대전 개편, an Unexpected task approved by the PM 2026-11-27, due 12/1)
A11 redraws the friend battle flow in the style of the two cards above it on 게임 시작 (SPEC v2, the local design hand-off for A11 (kept outside the repo), not committed). The features stay the same: friend requests, invites, accept and decline, the minute, pairing. The changes:
- **게임 시작:** 친구와의 대전 is a card down to the screen's bottom:
  - 그루 against 곰탱이 on a sky panel, scaled by `s = min(h/152, (w−128)/190, 1.3)` (the user's decision), so the name keeps at least 128.
  - The two-line name, an arrow chip, and an orange "수락 대기!" sticker while a request or an invite waits.
  - 규칙 보기 is gone, and the two card names are Do Hyeon 30, centered.
- **The friends page:**
  - The groups come in a new order: invites (each a card with the inviter's character, the time left and its bar), requests to me, friends (a lime 대결), the requests I sent, then 친구 추가 (my code, the code field).
  - 대결 opens the online battle's exercise sheet, with the profile 게임 시작 passed.
- **The alert:** it shows the inviter's character, "{nickname}님이" over the exercise line, the time left, and a bar along the bottom.
- **The waiting room:** a friend battle no longer uses the radar. It waits on MATCH FOUND's board, with the minute on a ring, in five states (CHALLENGE, MATCHING, DECLINED, TIME OUT, CLOSED).
- **Time left:** all three places count from the server's `expires_at` (`BattleInvite.secondsLeftAt`). An invite hides at 0 by the phone's clock only if it had time left when this phone first saw it (the user's decision).
- **The server:** the invite takes an optional `character` (`invalid_character` for a malformed one) and returns it in every reply; migration `0006`. An older app's body still works.

The branch starts at `origin/main` `819e4ca`. I ran these on Windows, without client coverage (this PC's rule):

```sh
cd gymrats_app
flutter pub get
flutter analyze
flutter test
flutter test test/viewmodels/friends_viewmodel_test.dart test/services/friends/friend_repository_test.dart test/screens/friends_screen_test.dart test/screens/online_lobby_screen_test.dart test/screens/play_screen_test.dart test/widgets/friend_battle_card_test.dart test/widgets/friend_invite_parts_test.dart test/widgets/friend_wait_view_test.dart test/widgets/arcade_play_card_test.dart test/theme/app_theme_test.dart test/design_tokens_test.dart test/main_test.dart test/screens/home_screen_test.dart
cd ../server
.venv/Scripts/python -m pytest -q --cov=accounts --cov=matches --cov=gymrats
```

No server, camera or device is needed:
- The client tests use `InMemoryFriendRepository` with a test clock, `FakeUserRepository`, an `ApiClient` on `MockClient`, and fake battle sessions.
- The server tests use an in-memory SQLite database.

| Component | Frameworks | Target | Actual | Date | Command / Report |
|---|---|---|---|---|---|
| Model | flutter_test | 90% | 99.4% (886/891) | 11/27 | CI comment "Tests and coverage (GitHub Actions)" on PR #107, `cdd58fc` |
| ViewModel | flutter_test, fakes | 90% | 98.6% (2627/2664); `friends_viewmodel.dart` 100% (303/303) | 11/27 | same CI comment |
| Service | flutter_test, MockClient, fakes | 85% | 97.6% (5612/5750); `friend_repository.dart` 100% (194/194) | 11/27 | same CI comment |
| View | flutter_test (widget) | 75% | 98.2% (17541/17865) | 11/27 | same CI comment |
| API server | pytest, pytest-django, pytest-cov | 90% | 98% (`friends_views.py` 100%, `0006` 100%) | 11/27 | `.venv/Scripts/python -m pytest --cov=accounts --cov=matches --cov=gymrats` |

- **Tests on `a5af8c1`:**
  - `flutter analyze` found no issues.
  - The full `flutter test` passed 5205, failed 0 and skipped 10. The 10 are the ones already skipped on `main`: a live server smoke test and 9 known push-up judge errors.
  - Each of the six commits before it also passed `flutter analyze` on its own, in a throwaway worktree.
- **The step's files:**
  - friends_viewmodel 84, friend_repository 21, app_theme 44, play_screen 31, friend_battle_card 13, arcade_play_card 4, friends_screen 64, friend_invite_parts 9, online_lobby_screen 47, friend_wait_view 14, design_tokens, main_test and home_screen_test.
  - The 13 files in the second command passed 517.
  - Server: `test_friends.py` 105 (88 before, 17 new); the whole server suite 296 (279 on `819e4ca`). `makemigrations --check` found nothing missing.
- **Earlier full runs on the working tree:**
  - Run 1: 5194 passed, 10 skipped, 4 failed. The 4 were finders for the old one-line texts in two files outside A11's scope; they were fixed (below).
  - Run 2: 5198 passed, 10 skipped, 1 failed: `test/services/online/online_battle_integration_test.dart` 'a knee push-up earns zero on both phones even in fever' (L1314, expected 1, got 0).
    - That test runs a real local battle server under the full run's load. A11 changes nothing in `lib/services/online`, `test/services/online`, `server/lib` or `server/bin`.
    - The file passed alone 3 times out of 3 (74/74), and the run on `a5af8c1` passed it.
    - If CI fails on that test only, it is run again (the user's decision).
- **Review:** the `reviewer` subagent ran three times.
  - Run 1: CHANGES_REQUESTED, with 2 Major points (the design-doc notes; three styles changed beyond color and weight in the views) and 2 Minor points (an invite at 0 dropped on arrival; the code field's name for a screen reader). All four were handled.
  - Run 2: APPROVE, with 1 Minor point (a test's name); fixed.
  - Run 3: APPROVE on the user's closing changes (the label, the device-clock rule).
- **Changed existing tests (SPEC 9.11):**
  - `play_screen_test.dart`:
    - The two description lines and 규칙 보기 (present → absent).
    - '규칙 보기 opens the rules' → 'no 규칙 보기 link: nothing here opens the rules (A11 spec 3)'.
    - The overflow tests' target and the semantics label.
    - The dot tests became sticker tests.
    - The online card's GYM마우스 test is scoped to that card.
    - The friend-card group got a reduced-motion setUp.
  - `friends_screen_test.dart`:
    - A file-level reduced-motion setUp: the cards' and the alert's characters idle without end, and a page cannot settle under a running ticker. The busyRoutes and accept test bodies are unchanged.
    - The old sheet title → `ExerciseSheet` and its subtitle; the old invite line → the card; the alert's one-line sentence → its two lines (3 tests).
    - The old field label → the '친구 추가' group label.
    - `open()` now provides a `UserRepository`.
  - `online_lobby_screen_test.dart`: the two one-line titles → two lines, the DECLINED title, and 매칭 취소 → 신청 취소.
  - `friends_viewmodel_test.dart`: the fake's `invite` signature.
- **Out-of-step files:**
  - `test/theme/app_theme_test.dart` (L628 26 → 30, plus the new tokens) and `test/design_tokens_test.dart` (the three new widget files): approved by the user before the edit.
  - `test/main_test.dart` L256 and `test/screens/home_screen_test.dart` L380 (finders only): act first and report after (SPEC 0), then approved by the user.
- **Coverage**, from PR #107's CI comment "Tests and coverage (GitHub Actions)" on `cdd58fc`
  ([comment](https://github.com/snuhcs-course/swpp-2026-project-team-04/pull/107#issuecomment-7217666963), [run](https://github.com/snuhcs-course/swpp-2026-project-team-04/actions/runs/45992774304); not measured on this PC):
  - Layers: Model 99.4% (886/891), ViewModel 98.6% (2627/2664), Service 97.6% (5612/5750), View 98.2% (17541/17865), Other 96.1%, total 98.1% (27265/27793); every target met.
  - These are the CI's numbers on `cdd58fc`, not measured again afterwards (the user's decision, so that a commit, its CI run and a note fix do not repeat): `47f9f92` added notes only, and the commit after it removed the two dead arms below (3 lines of `online_lobby_screen.dart`, no test change).
  - The CI run's own `flutter test`: 5205 passed, 10 skipped, 0 failed, the integration test that failed once locally included. Server `pytest` 296 passed, 98%.
  - Left out of the numbers by the CI (they timed out in the per-file coverage run, but ran in `flutter test`): `online_battle_session_test`, `chair_hold_test`, neither of them A11's.
  - A11's files, merged by line from the run's lcov parts (downloaded with `gh run download`): `play_screen.dart` 100% (50/50), `friend_battle_card.dart` 100% (72/72), `friends_viewmodel.dart` 100% (303/303), `friend_repository.dart` 100% (194/194), `friends_screen.dart` 99.1% (328/331), `friend_invite_parts.dart` 99.4% (158/159), `friend_wait_view.dart` 99.3% (267/269), `arcade_play_card.dart` 95.1% (117/123), `online_lobby_screen.dart` 95.1% (234/246), `app_theme.dart` 99.8% (399/400); together 98.8% (2122/2147).
  - The lines missed in A11's code are three painters' `shouldRepaint` (`arcade_play_card.dart` L195–201, `friend_invite_parts.dart` L116, `friend_wait_view.dart` L354–356) and two arms of the radar's title for friend battles (`online_lobby_screen.dart` L478–480), which no longer run: a friend battle now always shows its own waiting room. Those two arms were removed in the commit after `47f9f92`. The others were missed before A11.
- **The dead arms removed (the commit after `47f9f92`, the user's request):** the radar's title in `online_lobby_screen.dart` lost its two friend-battle arms; the main match's title, `'실시간 상대를 찾는 중'`, is the same, and no path reaches the radar with a friend battle. On that tree: `flutter analyze` found no issues; `online_lobby_screen_test`, `matching_screen_test` and `friend_wait_view_test` passed 90; the full `flutter test` passed 5205, failed 0 and skipped 10. The reviewer's run 4 approved with no findings.
- **Phone check:** Two-phone check (SPEC 11) is deferred to the team meeting on Sat 11/28, after merge.
  - If the server deploy (SPEC 13 steps 1–2) is done by then, the invite check of SPEC 13 step 3 is done at the same time.
  - Until then, the server's character field is checked only by the local pytest, and the old server's reply (no field, GYM마우스) only by the repository tests.

### Test cases added or changed in this step
| Layer | File | What it covers |
|---|---|---|
| Server | `server/tests/test_friends.py` (updated) | an invite with a character, without one (an older app's body, still accepted), a null one, the longest one, ten malformed ones (400 `invalid_character`, no invite), the shape check before the friendship check, the field in every invite reply |
| Service | `test/services/friends/friend_repository_test.dart` (updated) | the invite sends my character only in the avatar id shape; an older server's reply without one, a null and a number read as ""; the in-memory repository keeps it; `secondsLeftAt` rounds up and cuts to 0..60; `withStatus` keeps the character |
| ViewModel | `test/viewmodels/friends_viewmodel_test.dart` (updated) | the friends page counts from `expires_at`, ticks only while invites are listed, drops at 0 an invite first seen with time left (a normal clock and one 10 s ahead), keeps one first seen at 0 (a clock over a minute ahead) until the server's list drops it; the profile given, read, read again, kept on a failed read, one read at a time; the wait sends my character, counts 60 until the invite is made, `endedBy` declined / expired (server and device clock) / other; the alert counts down, goes at 0 and is not offered again, shows one first seen at 0 until the server's list drops it, lets the server judge an accept at 0, does not tick while hidden; the three count the same seconds from one `expires_at` |
| Design | `test/theme/app_theme_test.dart` (updated) | `arcadeCardName` 30; `FriendColors`; every `FriendText` style's family, size and weight, the number-font styles and the "?"'s stroke |
| Design | `test/design_tokens_test.dart` (updated) | the three new widget files use only tokens |
| View | `test/widgets/arcade_play_card_test.dart` (updated) | the two names Do Hyeon 30, centered in the name room |
| View | `test/widgets/friend_battle_card_test.dart` (new) | the scale formula; the least height when measured; the panel width and the drawing at the panel's bottom center at four sizes; the name and the arrow chip's place; one button (the sticker too); the sticker only while waiting, its place and look at any text size; its shake as the mission sticker's and its rest with reduced motion; what a screen reader hears |
| View | `test/widgets/friend_invite_parts_test.dart` (new) | `friendClock`; the character drawn or GYM마우스; the alert's sentence; the bar's share; 거절 and 수락 (1 : 1.6, off while busy); the figure on its disc; a long nickname; the error card's frame |
| View | `test/widgets/friend_wait_view_test.dart` (new) | each state's band and title; the setup words the same as the matching screen's; waiting (✕ pill, ring, seconds, "?", setup card), the "?"'s look, the circle; joining (‹, VS, the inviter mirrored); declined (gray, ✕, faded "?", both buttons); expired (0, empty ring); closed without retry; seconds cut to 60; idle motion; no overflow in every state at three sizes |
| View | `test/screens/play_screen_test.dart` (updated) | no 규칙 보기; the card 12 under the two cards down to the bottom margin (360×780, 412×915); 그루 against 곰탱이 with VS, the name, a sky arrow; the sticker only while something waits, with its screen-reader sentence; the profile as the route argument; the panel 190, 150, 242 wide at 360×780, 320×640, 412×915 with the name unshrunk; overflow at 360×780 ×1.3 and 320×640 |
| View | `test/screens/friends_screen_test.dart` (updated) | the five groups in order; the invite card; the countdown and the card leaving at 0; 0:00 and an empty bar with a clock over a minute ahead; GYM마우스 for no or an unknown character; both buttons off while answering; the friend row; my code; the sheet's profile (given, read, read again after a battle, kept on a failed read, none: a notice); the code field's screen-reader name; the idle motion; overflow; the alert's content, frame, countdown, leaving at 0, 0:00 with a fast clock until the server's list drops it, screen reader, overflow |
| View | `test/screens/online_lobby_screen_test.dart` (updated) | inviting (CHALLENGE, the title, me and "?", the ring at 60, the setup card, my character sent); the number and the ring following `expires_at`; accepted (MATCHING, VS, the inviter's character); declined; TIME OUT; CLOSED with the end's words; 친구 목록으로; back while waiting still asks; overflow; the main match keeps the radar |
| App flow | `test/main_test.dart`, `test/screens/home_screen_test.dart` (updated) | the finders for the alert's second line and the card's two-line name only |

### Acceptance criteria → tests (SPEC 9; the step is not in the local task.md)
- 9.1 게임 시작 → play_screen_test 'shows the two cards and the friend card, no AI 1v1, no again row and no rules link (P16 spec 3, 13.1; A11 spec 3)', 'at 360 x 780 the card starts 12 under the two cards and runs to the page's bottom margin (A11 spec 3)', 'its picture: 그루 against 곰탱이 on discs with VS, the two-line name and a sky arrow (A11 spec 3)'; arcade_play_card_test 'the names are Do Hyeon 30, centered in the name room (A11 spec 3)'
- The scale (the user's answer 1) → friend_battle_card_test 'min(height / 152, (width − 128) / 190, 1.3)'; play_screen_test 'at 320 x 640 the panel is 150.0 wide, the name keeps its room and its size' (and the 360 × 780, 412 × 915 cases)
- 9.2 The sticker → play_screen_test 'a sticker for a friend request, gone after coming back', 'a sticker for a battle invite'; friend_battle_card_test 'the sticker shakes as the 미션 sticker does, every 2.5 s', 'it holds still with reduced motion, at its 6° rest'
- 9.3 The friends page → friends_screen_test 'five groups in order: invites, requests to me, friends, requests I sent, then my code and the code field (spec 4)', 'an invite card: the inviter's character on the pink panel, the nickname, 1:00, the exercise pill, a full bar and both buttons (spec 4)', 'the time left counts down from expires_at every second, and at 0 the card leaves the page (spec 4, 9.3)'
- 9.4 The exercise sheet → friends_screen_test '대결 asks for the exercise on the online battle's sheet, then opens the waiting room (A11 spec 1)'
- 9.5 The waiting room → online_lobby_screen_test 'inviting: CHALLENGE, 신청 취소, the two-line title, me on lime, "?" for the friend and the minute on the ring (spec 5)', 'accepted: MATCHING, 나가기, VS, and the inviter's character facing me instead of "?" (spec 5)', 'declined: …', 'a minute without an answer: TIME OUT, 0 and an empty ring (spec 5)', 'ended otherwise: CLOSED with the end's own words; the invited side has only 친구 목록으로 (spec 5)'; `endedBy` → friends_viewmodel_test 'declined → declined', 'the server says expired → expired', 'the device clock says the minute is over (server not reached) → expired, though the invite still reads pending', 'cancelled, not paired in time, or not sent → other'
- 9.6 The main match → online_lobby_screen_test 'the main match keeps the radar, not the friend waiting room (A11 spec 9.6)'
- 9.7 The alert → friends_screen_test 'the inviter's character, "{nickname}님이", the exercise line, the time left, its bar and both buttons (spec 6)', 'it counts down each second, and at 0 it goes and the invite is not offered again (spec 6, 9.7)'; the busyRoutes and accept tests unchanged
- 9.8 The character and old apps → test_friends.py 'test_an_invite_without_a_character_is_kept_empty_and_still_accepted', 'test_a_malformed_character_is_refused'; friend_repository_test 'reads the inviter's character; an older server's reply without one reads as ""'; friends_screen_test 'no character, or one that cannot be picked: GYM마우스 (spec 7)'
- 9.9 One count → friends_viewmodel_test 'the alert, the friends page and the waiting room count the same seconds from one expires_at (A11 spec 9.9)'; online_lobby_screen_test 'the number and the ring follow the invite's expires_at every second (spec 5, 9.9)'
- The device-clock rule (the user's decision) → friends_viewmodel_test 'a normal clock: the card leaves when the count reaches 0 (user, 2026-11-27)', 'a clock over a minute ahead: an invite at 0 from the first sight stays listed at 0 while the server lists it, and goes with the next read that does not (user, 2026-11-27)', and the alert's two; friends_screen_test 'a phone clock over a minute ahead: …' (page and alert)
- 9.10 Overflow → play_screen_test 'fits 360 x 780 at 1.3 times the text without overflow, scrolling if it must', 'fits a small phone, 320 x 640 without overflow, scrolling if it must'; friends_screen_test 'nothing overflows at …', 'it fits …'; online_lobby_screen_test 'it fits …'; friend_wait_view_test 'no overflow at …'
- 9.11 Old tests → the list above; the full `flutter test`

#### 2026-11-28 · code at commits `bd53b8f` to `3dc2c2c` (five commits, on `origin/main` `2e59012`) · step A12 `feat/iter5-tutorial` (튜토리얼 개편 · 그림, 문구, 화면 틀, an Unexpected task approved by the PM 2026-11-28)
A12 redraws the tutorial (`HelpScreen`: the game page, 11 push-up pages, 10 squat pages) from the confirmed 22-page design (SPEC v1.1, the local design hand-off for A12, kept outside the repo). The page order, the judging and P17's telemetry are unchanged (the PM's conditions): `tutorial_viewmodel.dart`, its test and `tutorial_page.dart` are identical to `origin/main`. The changes:
- **Words:** no page names RepBot or the bot; the welcome, push-up intro, squat setup, average, fail, combo, fever and report lines are new and one line each; the KO page is told by its title alone.
- **Frame:** hand-drawn tabs (a tab bar of two tabs with their selected state, a button with its position for TalkBack, 48-high targets), the picture filling a 2-edge card, the design's dots and 이전; 다음 stays the shared `AccentButton`.
- **People:** ink silhouettes from joint positions, ported from the design's engine (`tutorial_person.dart`); page 1 repeats a push-up (2 s) or a squat with the hands held (2.4 s); page 2 shows the setup's camera with the app's own guides.
- **Battle pages:** stills of the real battle screen built from the stage's own parts (`tutorial_game_shot.dart`): on a phone with the marks made large (battle, combo, fever, KO) or in a bubble over the person at the grade's depth (the grades). No 인정! pill; the real reject signs (무릎 떼기, 더 앉기, 더 깊게) and frame colors (the user's decisions).
- **Game page:** an online battle playing on a loop beside the arcade map at stage 8 (`tutorial_welcome.dart`). **Report page:** 물렁범 mid-talk in the coach's dialog over a pace card.
- **Reduced motion:** every moving picture holds a still; nothing in the pictures takes a tap; the pictures keep their own text size.
- **Removed:** the RepBot mannequin (`tutorial_rep_bot.dart` and its test).

The branch was made from `origin/main` `32d2106` and rebased before the push onto `375a9b7` (P11 #108), then onto `2e59012` (#109, the rankings follow-up, merged meanwhile); `git range-diff` shows the five patches unchanged both times. I ran these on Windows:

```sh
cd gymrats_app
flutter pub get
flutter analyze
flutter test
flutter test test/screens/help_screen_test.dart test/widgets/help_rules_test.dart test/widgets/help_pictures_test.dart test/widgets/tutorial_person_test.dart test/widgets/tutorial_setup_scenes_test.dart test/widgets/tutorial_game_shot_test.dart test/widgets/tutorial_draft_test.dart test/widgets/tutorial_welcome_test.dart test/design_tokens_test.dart test/screens/settings_screen_test.dart test/widgets/game_panel_fonts_test.dart test/viewmodels/tutorial_viewmodel_test.dart
# coverage: each test file alone with flutter test --coverage --coverage-path=<part>, merged by line,
# then the per-layer table (the local harness's per-file and per-layer scripts)
```

No server, camera or device is needed: the tests draw the pictures with fixed values, use `FakeAccessibilityFeatures` for reduced motion, and the telemetry tests use the in-memory `Telemetry`.

| Component | Frameworks | Target | Actual | Date | Command / Report |
|---|---|---|---|---|---|
| Model | flutter_test | 90% | 99.4% (886/891) | 11/28 | `coverage_per_file.py` + `coverage_by_layer.py` on `f03bedd` (the same patches on `375a9b7`; this PC) |
| ViewModel | flutter_test, fakes | 90% | 98.6% (2692/2729); `tutorial_viewmodel.dart` 100% (unchanged) | 11/28 | same |
| Service | flutter_test, MockClient, fakes | 85% | 97.8% (5666/5796) | 11/28 | same |
| View | flutter_test (widget) | 75% | 98.3% (19081/19417); A12's nine files 99.4% (1502/1511) | 11/28 | same |
| API server | pytest, pytest-django, pytest-cov | 90% | not changed, not run | 11/28 | — |

- **Tests on `3dc2c2c` (the head's code):**
  - `flutter analyze` found no issues.
  - The full `flutter test`: 5398 passed, 0 failed, 11 skipped (the two more than on `f03bedd` are #109's: its `main_test.dart` test and its design-token row).
  - On `f03bedd` (the same five patches on `375a9b7`), the full `flutter test` on a quiet machine: 5396 passed, 0 failed, 11 skipped. Ten are the ones skipped on `main` (a live server smoke test and nine known push-up judge errors); the eleventh is my local capture tool, a test file kept out of the repo that skips itself.
  - The 12 files in the second command passed 241.
  - An earlier full run, while the reviewer's tests and the session export ran alongside: 5394 passed, 11 skipped, 2 failed, both P10's real-server tests (`test/services/online/skill_matching_test.dart` 'the player can KO the simulated player', a TimeoutException; `test/services/online/online_battle_integration_test.dart` 'two real Flutter sessions match, exchange avatar pose and use server result'). A12 changes nothing under `lib/services`, `test/services` or `server/`; the two files alone passed 102/102 twice (once one other case of the integration file failed, under the same load), and the quiet full run above passed them.
- **Coverage** (the user asked for it on this PC this time), measured on `f03bedd` before the second rebase (#109 changed two server files and two tests, none of A12's code): `coverage_per_file.py` ran the 253 test files one at a time (about 50 minutes). Three timed out and are left out of the numbers, none of them A12's: `test/screens/social_signup_screen_test.dart`, `test/services/online/online_battle_session_test.dart`, `test/services/online/simulated_player_test.dart`.
  - Layers: Model 99.4% (886/891), ViewModel 98.6% (2692/2729), Service 97.8% (5666/5796), View 98.3% (19081/19417), Other 98.2% (54/55), total 98.2% (28379/28888); every target met.
  - A12's files: `help_screen.dart` 99.5% (182/183), `help_pictures.dart` 100% (42/42), `help_rules.dart` 100% (49/49), `tutorial_person.dart` 99.7% (358/359), `tutorial_figure_painters.dart` 100% (99/99), `tutorial_setup_scenes.dart` 100% (189/189), `tutorial_game_shot.dart` 99.6% (222/223), `tutorial_draft.dart` 98.7% (236/239), `tutorial_welcome.dart` 97.7% (125/128); together 99.4% (1502/1511).
  - The nine lines missed: the tab's screen-reader tap action (`help_screen.dart` L359; the tests check the action is there, not its call), three painters' `shouldRepaint` (`tutorial_draft.dart` L355, L543, L764), four no-op callbacks of buttons drawn as pictures (`tutorial_game_shot.dart` L610, `tutorial_welcome.dart` L287, L376, L456), and the solver's fully straight arm (`tutorial_person.dart` L375).
- **Review:** the `reviewer` subagent ran ten times, once or more per phase (SPEC 8) and once after each rebase:
  - Phase 1: run 1 CHANGES_REQUESTED (Major: TalkBack did not hear the tabs as tabs, since Android has no tab role in Flutter 3.47; 3 Minor), run 2 APPROVE.
  - Phase 2: run 3 APPROVE with 4 Minor (the wall stripes' slant, the camera box's corners, two weak tests), all fixed.
  - Phase 3: run 4 CHANGES_REQUESTED (Major: the game screen at the phone's and bubble's outer edge, not inside their borders; the combo mark upright at full width), run 5 APPROVE.
  - Phase 4: run 6 CHANGES_REQUESTED (Major: the screenshots' screen under the frame's edge; no room over the arcade header; the clip drew the stills' values), run 7 APPROVE.
  - Phase 5 and the whole task: run 8 APPROVE. After the rebase onto `375a9b7`: run 9 APPROVE. After the rebase onto `2e59012`: run 10 APPROVE (no findings; the 13 related files with `main_test.dart` 268 passed).
- **Changed existing tests (SPEC 7.9):**
  - `help_screen_test.dart`: `show` and the telemetry group's `showWith` hold motion still (the pictures loop); the KO page has no body line; the tabs are found by their semantics (no `SegmentedButton`); the overflow test runs at text scale (360×780 ×1.3, 320×640 added).
  - `help_rules_test.dart`: the game page's, combo's and fever's words; 'every page has a title and a body, the grades with their points' → 'every page has a title and a body but the KO page, told by its title alone; the grades with their points'; the squat setup's title.
  - `help_pictures_test.dart`: nine RepBot and stage-copy tests replaced by the new pictures' tests; named by `labelOf` instead of the title.
  - `tutorial_rep_bot_test.dart`: deleted with the mannequin.
- **Shared test files (not A12's own; the user's decisions 5 and 6, act first and report after):**
  - `test/design_tokens_test.dart`: the `tutorial_rep_bot.dart` line removed, the six new `tutorial_*.dart` files added.
  - `test/screens/settings_screen_test.dart`: '게임 규칙 다시 보기 opens the rules' turns on reduced motion (+5 lines), since the game page now loops and `pumpAndSettle` would not return.
  - `test/widgets/game_panel_fonts_test.dart`: reduced motion (+7 lines) and the four labels it looks for ('EXCELLENT +15', 'GOOD +10', 'AVERAGE +5', 'FAIL 0점' no longer exist) → 'EXCELLENT', 'GOOD', 'AVERAGE', '무릎 떼기'. Its name still says "and its points": renaming is outside the allowed change.
- **Phone check:** at the team meeting on 11/28, after the merge, on a real phone: the small text on the pictures and the knee push-up's reject scene (무릎 떼기), plus SPEC 10's items (the clip's loop, the map not cut, the people's loop, the setup's guide, the coach scene, large text, TalkBack on the tabs).

### Test cases added or changed in this step
| Layer | File | What it covers |
|---|---|---|
| View | `test/widgets/help_rules_test.dart` (updated) | the 22 pages as the design's table, 11 and 10 pages; no RepBot or 봇; KO without a body; the numbers from the rules |
| View | `test/screens/help_screen_test.dart` (updated) | 게임 규칙, skip and back rules, 완료 and the hint, counters; the tabs' semantics (tab, tab bar, selected, button, position) and 48-high targets; the drawn pill and card; the picture 316×248 / 316×326; dots and 이전; pictures keep their text size; no overflow at 412×915, 360×740, 360×780 ×1.3 and 320×640; P17 telemetry (unchanged tests) |
| View | `test/widgets/help_pictures_test.dart` (updated) | each page's picture kind and screen-reader name (the design's labels, the particles fitted); the setup guides; no file names the mannequin |
| View | `test/widgets/tutorial_person_test.dart` (new) | the joints equal the design engine's numbers; the push-up's shoulder lowers; the knee on the floor; the squat's hips lower and hands meet at the chest; the loop in 0..1; placement; the outlines; the camera's line heights |
| View | `test/widgets/tutorial_setup_scenes_test.dart` (new) | page 1's person loops (2000 / 2400 ms) and holds still under reduced motion; the 1:1 tag; page 2's guides (white, green), the person aside; painters' repaint; the mirrored person |
| View | `test/widgets/tutorial_game_shot_test.dart` (new) | the design's table per step (scores, clock, grade, points from the rules); signs and frames; the camera person; the drawn shot (bands, chip, star, frame, lines, 2 HIT, fever, K.O., no 인정!); poses, feet and star per step; the welcome clip's timeline and still |
| View | `test/widgets/tutorial_draft_test.dart` (new) | way a's marks, way b's pose and window, way d's card, name, line and ending; the places as designed; the labels' particles (푸시업을, 스쿼트를, 물렁범이) |
| View | `test/widgets/tutorial_welcome_test.dart` (new) | the two screenshots and tags; the clip's shoulder line, green frame, GOOD, loop and still; the arcade shot's stage 8, 17/72, header, 도전, no ticks or taps |
| Design | `test/design_tokens_test.dart` (updated) | the six new widget files use only tokens; the mannequin's line removed |
| View | `test/screens/settings_screen_test.dart`, `test/widgets/game_panel_fonts_test.dart` (updated) | reduced motion where they open the tutorial; the font test's grade labels |

### Acceptance criteria → tests (SPEC 7; the step is not in the local task.md)
- 7.1 Words → help_rules_test 'the 22 pages say what the A12 design says (TutX PAGES)', 'no page names RepBot or the bot (RepBot is one arcade character now)', 'every page has a title and a body but the KO page, told by its title alone; the grades with their points'
- 7.2 Frame → help_screen_test '다음 turns through the game page, every push-up page, then every squat page', 'after sign-up: no back arrow; 건너뛰기 calls onStart', 'after sign-up: the last page has 완료 and its hint instead of 건너뛰기; it calls onStart', 'from home: no 건너뛰기, and back returns home'; the tabs → 'a screen reader hears the two tabs as tabs of one tab bar, with which is chosen; each takes taps 48 high or more'
- 7.3 Picture kinds and names → help_pictures_test 'every page draws without errors and is named for a screen reader', 'the battle, combo, fever and KO pages are way a: the game screen on a phone and its marks made large', 'the grade pages are way b: the person at the grade's depth and the game screen in a bubble', 'the game page shows the online battle playing and the arcade map; the report pages a character talking'
- 7.4 Game scenes → tutorial_game_shot_test 'scores, counts, clock and grade per step', 'the reject signs and the camera frame (as the real game, user 2026-11-28)', and the group 'the shot draws the app's own battle screen'
- 7.5 People → tutorial_person_test 'a push-up: the further down, the lower the shoulder; the hand stays planted', 'a knee push-up: the knee is on the floor and the feet are up', 'a squat: the further down, the lower the hips; the hands meet in front of the chest, the fist held', 'the loop: push-up 2000 ms, squat 2400 ms, always from 0 to 1'
- 7.6 Clip → tutorial_welcome_test 'as time runs the shoulder line goes down; at the bottom the frame turns green and GOOD comes up; then it loops', 'with reduced motion it is one still, just after the blow' (no 인정! pill, the user's decision 2)
- 7.7 Overflow → help_screen_test 'every page fits …' (360×780 at ×1.3 and 320×640, all 22 pages)
- 7.8 Removed → help_pictures_test 'nothing draws the RepBot mannequin any more: its file is gone and no app file names it'; design_tokens_test
- 7.9 Existing tests → `tutorial_viewmodel_test.dart` unchanged and passing; the changed ones listed above
- The PM's conditions → `git diff origin/main...HEAD` is empty for `tutorial_viewmodel.dart`, its test, `tutorial_page.dart`, `lib/services/`, `battle_rules.dart`, `game_score.dart`; help_screen_test's group '튜토리얼 텔레메트리 (P17)' passes unchanged

#### 2026-11-28 · code at the commit after `0490bc6` (PR #110) · step A12 `feat/iter5-tutorial`, the Codex follow-up
Codex's review of `0490bc6` (PR #110, two P2 threads on `gymrats_app/lib/widgets/tutorial_game_shot.dart`) found that the game page's still for reduced motion (`TutorialGameScene.welcomeStillMs`) sat at t=960, 10 ms after the push-up's bottom, where the GOOD band is at 6% opacity and 0.21× its size. 960 was an error in the design (SPEC v1.1 and the design's default); the designer fixed SPEC 4 (v1.2) and the design's default to 1150 on 11/28. The still follows: 0.2 s after the blow, GOOD at full opacity and size, the star up at its full size, the frame and the shoulder line still green. I ran these on Windows:

```sh
cd gymrats_app
flutter analyze
flutter test test/screens/help_screen_test.dart test/widgets/help_rules_test.dart test/widgets/help_pictures_test.dart test/widgets/tutorial_person_test.dart test/widgets/tutorial_setup_scenes_test.dart test/widgets/tutorial_game_shot_test.dart test/widgets/tutorial_draft_test.dart test/widgets/tutorial_welcome_test.dart test/design_tokens_test.dart test/screens/settings_screen_test.dart test/widgets/game_panel_fonts_test.dart test/viewmodels/tutorial_viewmodel_test.dart
flutter test
```

- `flutter analyze` found no issues.
- The 12 A12-related files: 242 passed (one more than on `f03bedd`: #109's design-token row).
- The full `flutter test`: 5398 passed, 0 failed, 11 skipped.
- **Coverage:** not measured again on this PC; the change is one constant, its comment and test assertions. The CI comment on `0490bc6` (GitHub Actions run 46110105549, one test file at a time in four shards): Model 99.4% (886/891), ViewModel 98.6% (2692/2729), Service 97.8% (5666/5796), View 98.3% (18686/19017), server 98% (367 passed); every target met. CI posts the same for the new head.
- **Review:** reviewer run 11 APPROVE with no findings: every value at t=1150 equals the design's script; the new checks fail at 960 and pass at 1150; nothing else reads the still's time. The still holds the score and rep counters mid-bump (about 1.16× and 1.30×), as the design does at 1150.

| Layer | File | What it covers |
|---|---|---|
| View | `test/widgets/tutorial_game_shot_test.dart` (updated) | 'the still for reduced motion is just after the blow': the still at 1150 ms; GOOD at full opacity and size; the star at full opacity and its full size (0.9); the attack |
| View | `test/widgets/tutorial_welcome_test.dart` (updated) | 'with reduced motion it is one still, just after the blow': GOOD on screen at full opacity and size |

#### 2026-11-28 · code at the commit after `11c81d6` (PR #110) · step A12 `feat/iter5-tutorial`, the second Codex follow-up
Codex's review of `11c81d6` (PR #110, one P2 thread on `gymrats_app/lib/widgets/tutorial_game_shot.dart`) found that the KO scene's bar stopped at x=280, about 83%, though the scene is a knockout (share 1). The tutorial reuses the battle stage's own bar, which fills up to the fighters' meeting point (`meetX − 27`); the design's KO (`TutGame`) fills it to the end (`limeW` 306, no edge line) with the fighters at 220. The user decided (11/28) to fill only the KO scene to the end: its frame gets a point past the bar's end (the stage's right edge) as the meeting point, which the stage keeps inside the bar, and the fighters keep their own place (220). The other scenes stay as the real game draws them. The real game's bar at a knockout looks the same (about 83%) and is outside A12; the PR notes it for its owner. I ran these on Windows:

```sh
cd gymrats_app
flutter analyze
flutter test test/screens/help_screen_test.dart test/widgets/help_rules_test.dart test/widgets/help_pictures_test.dart test/widgets/tutorial_person_test.dart test/widgets/tutorial_setup_scenes_test.dart test/widgets/tutorial_game_shot_test.dart test/widgets/tutorial_draft_test.dart test/widgets/tutorial_welcome_test.dart test/design_tokens_test.dart test/screens/settings_screen_test.dart test/widgets/game_panel_fonts_test.dart test/viewmodels/tutorial_viewmodel_test.dart
flutter test
```

- `flutter analyze` found no issues.
- The 12 A12-related files: 242 passed. The new checks fail on `11c81d6`'s code (the lime 253 wide, not 306) and pass now.
- The full `flutter test`: 5398 passed, 0 failed, 11 skipped.
- **Coverage:** not measured again on this PC; the change is the frame's meeting point on a knockout (one line) and test checks. CI posts the per-layer numbers for the new head (on `0490bc6`: Model 99.4%, ViewModel 98.6%, Service 97.8%, View 98.3%, server 98%).
- **Review:** reviewer run 12 APPROVE: only the bar and the stage's zoom origin (zoom 1) read the frame's meeting point; the fighters, star, banner, chip and scores and the other scenes are unchanged. Two Minor points, both fixed: the first version copied the stage bar's private size (333), now a point past the bar's end that the stage clamps; the test now also checks the edge line lies outside the bar's clipped inside.

| Layer | File | What it covers |
|---|---|---|
| View | `test/widgets/tutorial_game_shot_test.dart` (updated) | 'KO: K.O. over the stage, the opponent down, the bar all the user's': the bar's lime drawn across its whole inside (306), its edge line outside the clipped inside, the fighters either side of 220 |

#### 2026-11-28 · code at commits `9269f48` to `c4a38b7` (eight commits, on `origin/main` `5e607fb`) · step A13 `feat/iter5-ranking-tutorial` (튜토리얼 게임 소개 2장 + 주간 랭킹 화면 개편, an Unexpected task approved by the PM 2026-11-28 17:49, due 11/30)
A13 adds a second tutorial page about the game, '온라인 대결과 아케이드', and redraws the weekly rankings screen (P11) in the game's look, from the local design hand-off (SPEC v1.0, kept outside the repo). No server, API, points or reload timing changed. The changes:
- **Tutorial page 2:** `TutorialStep.modes` after the welcome page (22 → 23 pages); its picture `TutorialModes` (`tutorial_modes.dart`): an online battle card with the four points read from `RankingPoints`, and the arcade card with four exercise icons drawn by A12's person engine. The two game pages read '게임 소개 2장 중 n장' with two dots. P17's telemetry code is unchanged; `pages_total` is 23 and `last_page` is one more from page 3 on.
- **Rankings model:** `ranking_standing.dart`, pure functions with the clock passed in: the week's name ('11월 4주차'), the time left, the week's progress, my card's goal line ('3위까지 3점', '2위보다 4점 앞섬', '50위까지 n점', '대결하면 순위에 올라요'), and the words over the list.
- **Rankings parts and screen:** a '?' that opens the points rules, the ink week banner, the scope and exercise tabs on one line, my card with my character, the slanted-rank rows, and cards for no friends and an empty week. The view model gets getters only; its loading and reloading are unchanged.
- **Theme:** a `RankingText` extension in `app_theme.dart` (owner's approval, A11).

The branch was made on A12's branch (PR #110) before #110 merged, then rebased onto `origin/main` `5e607fb` (after #110's merge `eda5256`) with no conflict. I ran these on Windows:

```sh
cd gymrats_app
flutter pub get
flutter analyze
flutter test
flutter test test/models/tutorial_page_test.dart test/viewmodels/tutorial_viewmodel_test.dart test/widgets/help_rules_test.dart test/widgets/help_pictures_test.dart test/screens/help_screen_test.dart test/widgets/tutorial_modes_test.dart test/models/ranking_standing_test.dart test/viewmodels/weekly_rankings_viewmodel_test.dart test/screens/weekly_rankings_screen_test.dart test/widgets/weekly_rankings_banner_test.dart test/widgets/weekly_rankings_tabs_test.dart test/widgets/weekly_rankings_my_card_test.dart test/widgets/weekly_rankings_row_test.dart test/widgets/weekly_rankings_empty_card_test.dart test/widgets/weekly_rankings_rules_sheet_test.dart test/theme/app_theme_test.dart test/design_tokens_test.dart
# coverage: each test file alone (coverage_per_file.py), merged by line, then coverage_by_layer.py
```

No server, camera or device is needed: the rankings tests use `InMemoryRankingsRepository` and small failing or never-answering fakes, `MemoryCharacterStore` for my character, `ScriptedAuthRepository` for my account name, and a clock passed to the view model.

| Component | Frameworks | Target | Actual | Date | Command / Report |
|---|---|---|---|---|---|
| Model | flutter_test | 90% | 99.5% (1022/1027); `ranking_standing.dart` 100% (80/80), `tutorial_page.dart` 100% (7/7) | 11/28 | `coverage_per_file.py` + `coverage_by_layer.py` on `c4a38b7` (this PC) |
| ViewModel | flutter_test, fakes | 90% | 98.8% (3063/3101); `weekly_rankings_viewmodel.dart` 100% (108/108), `tutorial_viewmodel.dart` 100% (41/41) | 11/28 | same |
| Service | flutter_test, MockClient, fakes | 85% | 97.8% (5796/5928) (A13 changes no service) | 11/28 | same |
| View | flutter_test (widget) | 75% | 98.3% (20446/20809); A13's View files 97.9% (1030/1052) | 11/28 | same |
| API server | pytest, pytest-django, pytest-cov | 90% | not changed, not run | 11/28 | — |

- **Tests on `c4a38b7`:**
  - `flutter analyze` found no issues.
  - The full `flutter test`: 5585 passed, 0 failed, 10 skipped (the ones skipped on `main`: a live server smoke test and nine known push-up judge errors).
  - The 17 files in the second command passed 356.
- **Coverage** (the user asked for it on this PC this time, as for A12): `coverage_per_file.py` ran the 265 test files one at a time (about an hour). Four timed out and are left out of the numbers, none of them A13's: `test/ai_eval/ai_eval_test.dart`, `test/screens/social_signup_screen_test.dart`, `test/services/online/online_battle_session_test.dart`, `test/services/online/simulated_player_test.dart`. All four ran without a failure in the full `flutter test`.
  - Layers: Model 99.5% (1022/1027), ViewModel 98.8% (3063/3101), Service 97.8% (5796/5928), View 98.3% (20446/20809), Other 98.2% (54/55), total 98.3% (30381/30920); every target met.
  - A13's files: `ranking_standing.dart` 100% (80/80), `tutorial_page.dart` 100% (7/7), `weekly_rankings_viewmodel.dart` 100% (108/108), `tutorial_viewmodel.dart` 100% (41/41), `weekly_rankings_screen.dart` 99.2% (122/123), `help_screen.dart` 99.5% (181/182), `help_pictures.dart` 100% (44/44), `help_rules.dart` 100% (50/50), `tutorial_modes.dart` 94.5% (205/217), `weekly_rankings_banner.dart` 96.2% (50/52), `weekly_rankings_tabs.dart` 98.4% (60/61), `weekly_rankings_my_card.dart` 100% (133/133), `weekly_rankings_row.dart` 100% (88/88), `weekly_rankings_empty_card.dart` 89.1% (41/46), `weekly_rankings_rules_sheet.dart` 100% (56/56), `app_theme.dart` 99.5% (436/438); together 98.6% (1702/1726).
  - The lines missed: painters' and clippers' `shouldRepaint`/`shouldReclip` (`tutorial_modes.dart` L229–232, L657–659; `weekly_rankings_banner.dart` L194–195; `weekly_rankings_empty_card.dart` L166–170), the baseline box's update when its value changes (`tutorial_modes.dart` L739–752; the picture never changes it), the empty card's const constructor line (L14), the back button's `maybePop` (`weekly_rankings_screen.dart` L252), the tab's screen-reader tap action (`weekly_rankings_tabs.dart` L186; the tests check the action is there, not its call; `help_screen.dart` L358 is the same, from A12), and two older styles in `app_theme.dart` (L591, L1516, not A13's).
- **Review:** the `reviewer` subagent ran three times:
  - Phase 가 (new files only): run 1 CHANGES_REQUESTED. Major: the fills (tab halves, my card's panel, the rank cells, the goal bar) painted over the ink edge at the rounded corners. Minor: constants holding token values. Run 2 APPROVE after both fixes.
  - Phase 나+다 (wiring and the screen): run 3 APPROVE with two Minor findings, both fixed. My card's name choice moved from the screen to `WeeklyRankingsViewModel.myName`, with a unit test. The scroll test now checks that the list's own area stays under 'TOP 50'.
- **Changed existing tests (SPEC 5.7):**
  - `tutorial_viewmodel_test.dart` (P17): only the page count (22 → 23, 21 → 22 without Average), the indexes and positions ((1, 2), (2, 2), push-ups from 2, squats from 13), the page after the first (`TutorialPage.modes`), and one `pages_total` 23 check.
  - `tutorial_page_test.dart`, `help_rules_test.dart`, `help_pictures_test.dart`, `help_screen_test.dart` (A12's): the step list, the 23 pages' words, the modes page without a body, one more 다음 where a test meant the first push-up page, the second game page's board, the dots' sentence, and the tab finder (page 2's picture also writes '푸시업').
  - `weekly_rankings_screen_test.dart` (P11): the data and reload tests keep their checks; only their finders changed (tabs found inside the tab row, points without '점'), and they now set up `CharacterViewModel`. These tests are: the friends tab reads once, squats in each scope, back from the background in a new week, a failed read and 다시 시도, and the week label. The old-look tests now check the new look: `SegmentedButton` is now one tab row, '(나)' is now the 나 mark, the `Card` list is now 46-high rows, and my row under the list is now my card. The 1.6× small-phone test is kept.
- **Phone check (Woohyun Song, 2026-11-28, after the merge):** Galaxy S26+ (SM-S947N), Android 17, release build of `980a565` (the follow-up below, which holds all of A13 from `1f54fad`). Every item of SPEC 8 passed:
  - **Tutorial page 2:** the picture is not cut; the four point cells and the icon names can be read.
  - **Rankings:**
    - The banner's time left matches the real time.
    - The '?' sheet opens and closes.
    - Changing the tabs changes my card and the list.
    - My character is the one chosen now.
    - The friends tab shows as many friends as I have, and '친구 추가하러 가기' goes to the '친구와의 대전' screen.
  - **Text size:** neither screen overflows with a large system text size.

### Test cases added or changed in this step
| Layer | File | What it covers |
|---|---|---|
| Model | `test/models/ranking_standing_test.dart` (new) | the week's name (11.23 → '11월 4주차', 11.30 → '11월 5주차'), the time left in its four ranges and when it is over, progress at 0 and 1, the record line; my standing: unranked, no friends, first, behind (ties included), outside the list, the 50th-row tie; the list's title and note |
| Model | `test/models/tutorial_page_test.dart` (updated) | the step order with modes; `TutorialPage.modes` |
| ViewModel | `test/viewmodels/weekly_rankings_viewmodel_test.dart` (updated, new group) | the getters before a read, the week by the injected clock and at its ends, my row (global from the server, friends among the rows), standing and goal lines, my name (row → account → 나), my record, no friends, the list's words |
| ViewModel | `test/viewmodels/tutorial_viewmodel_test.dart` (updated) | 23 pages, positions (1, 2) and (2, 2), the exercise pages' positions unchanged, `pages_total` 23 |
| View | `test/screens/weekly_rankings_screen_test.dart` (updated) | spinner under the banner, tabs and ?; the banner's week, dates, time left and progress; the minute redraw; the ? sheet; the list under TOP 50 with ties; rank cell colors; my card (character, scope, rank, points, goal); friends; outside the top; before my first battle (account name, no note); 나 without an account; empty week; no friends → 친구와의 대전; nobody played; error and 다시 시도; a row's sentence; the 1.6× small phone; only the rows scroll; no stretch; rows 46 high 5 apart; tabs on one line; squats in each scope; the reload after the background; six states at 360×780 ×1.3 and 320×640 |
| View | `test/widgets/weekly_rankings_banner_test.dart`, `weekly_rankings_tabs_test.dart`, `weekly_rankings_my_card_test.dart`, `weekly_rankings_row_test.dart`, `weekly_rankings_empty_card_test.dart`, `weekly_rankings_rules_sheet_test.dart` (new) | each part's look and sizes from the designs, edges drawn over clipped fills, tab semantics (tab, tab bar, button, position, 48-high targets), the rules' points from `RankingPoints`, sentences for screen readers, the text-size cap (1.3×) and shrinking cells, narrow phones and large text |
| View | `test/widgets/tutorial_modes_test.dart` (new) | the 316×326 board, the points from `RankingPoints` with KO on lime, the screen reader's sentence, the characters, the icons (the design's four calls, clocks on the holds only, everyone on the floor line, the chair pose about the squat's height, clear of the clock, no wall), words at the design's sizes |
| View | `test/screens/help_screen_test.dart`, `test/widgets/help_rules_test.dart`, `test/widgets/help_pictures_test.dart` (updated) | page 2's title alone, 게임 소개, two dots with the second on, its sentence and picture; the 23 pages' words; the taller board for both game pages |
| Design | `test/theme/app_theme_test.dart` (updated), `test/design_tokens_test.dart` (updated) | the `RankingText` styles' families, sizes and weights; the seven new widget files use only tokens |

### Acceptance criteria → tests (SPEC 5; the step is not in the local task.md)
- 5.1 Page order → tutorial_viewmodel_test 'the two game pages, then every push-up page, then every squat page, in battle order', 'counts pages per exercise, as "푸시업 3 / 11" does', 'opening records the start with the page count, once'
- 5.2 Page 2 → help_screen_test 'page 2 about the game: its title alone, 게임 소개, two dots with the second on, and the modes picture'; help_pictures_test 'game page 2 shows the online battle and arcade picture, named as the A13 design names it, on the taller board'; tutorial_modes_test 'the four points are the ranking's, KO on lime'
- 5.3 Icons → tutorial_modes_test 'the chair pose is about the squat's height (within 10%)', 'the plank and chair people keep off the clock', 'each tile draws a floor line and no wall'
- 5.4 View model words → weekly_rankings_viewmodel_test group "the screen's words (A13 spec 3.6)"; ranking_standing_test (week names, time left, progress, goal lines)
- 5.5 Screen → weekly_rankings_screen_test '? opens the points rules; 확인 closes them', 'the banner names the week, its dates, the time left and how far it has gone', 'my card: my character, the scope, my rank, points and the goal toward the row above', 'my row is lime with its rank on ink; the first is orange', 'friends without a battle this week: – rows and the note', 'friends with only me: no goal, and a card that opens the friends page', 'outside the top: my rank in my card, the goal at the last row, and the note says how to get listed', 'an empty week says so in a card, without a list name', 'a failed read offers to try again; the banner and tabs stay', 'squats show their own ranking in each scope'
- 5.6 Overflow → weekly_rankings_screen_test group 'no state overflows' (six states × two sizes), 'fifty rows and a large text size fit a small phone'; help_screen_test 'every page fits …'
- 5.7 Existing tests → listed above; the data and reload tests pass with their checks unchanged
- 5.8 Tokens → design_tokens_test

#### 2026-11-28 · code at commit `980a565` (on `origin/main` `1f54fad`, after PR #113 merged) · step A13 follow-up `feat/iter5-tutorial-tab-edge`: the tutorial tabs' ink edge at the round ends
On a Galaxy S26+ release build of `main`, the tutorial's 푸시업/스쿼트 pill (`_ExerciseTabs` in `gymrats_app/lib/screens/help_screen.dart`, from A12) showed a broken ink edge at its round ends. The edge was drawn in the `Container`'s `decoration`, and the two halves were a square `Row` inset by the border. Clipping the bordered pill (`Clip.antiAlias`) let the halves' square corners cover the inner curve of the edge. The fix copies the rankings tabs (`weekly_rankings_tabs.dart`): the fill and the stadium shape stay in `decoration`, the 2 ink edge moves to `foregroundDecoration`, the padding of 2 is now explicit, and the halves are clipped by `ClipPath(ShapeBorderClipper(StadiumBorder()))`. The height (46), the tap height (`kMinInteractiveDimension`), the split, the text and the semantics are unchanged. The bug fix starts with a test that fails before it: the new test fails on the old code (checked by stashing the fix) and passes on `980a565`. I ran these on Windows:

```sh
cd gymrats_app
flutter analyze
flutter test test/screens/help_screen_test.dart test/design_tokens_test.dart
flutter test
```

- `flutter analyze` found no issues.
- The two related files: 131 passed, 0 failed.
- The full `flutter test`: 5588 passed, 0 failed, 10 skipped, the same tests as before and none of this change's: `public_wss_smoke_test.dart` (runs only with `RUN_PUBLIC_BATTLE_SMOKE`) and 9 recordings in `pushup_error_cases_test.dart` (known judge errors, each with its reason in `knownErrors`), as listed in A2's entry.
- **Coverage:** not measured on this PC (the local rule; it hangs). The change is in one View file, and the new test runs every new line. From the PR #115 CI comment "Tests and coverage (GitHub Actions)" on `e798f52` (2026-11-28 22:04 KST, [run 46146515982](https://github.com/snuhcs-course/swpp-2026-project-team-04/actions/runs/46146515982), [comment](https://github.com/snuhcs-course/swpp-2026-project-team-04/pull/115#issuecomment-7239677228); one test file at a time in four shards; `e798f52` has the same code as `980a565`):

  | Component | Frameworks | Target | Actual | Date | Command / Report |
  |---|---|---|---|---|---|
  | Model | flutter_test | 90% | 99.5% (1022/1027) | 11/28 | CI `coverage_per_file.sh` + `coverage_by_layer.py` |
  | ViewModel | flutter_test, fakes | 90% | 98.8% (3063/3101) | 11/28 | same |
  | Service | flutter_test, MockClient, fakes | 85% | 96.4% (5716/5928) | 11/28 | same |
  | View | flutter_test (widget) | 75% | 98.2% (20015/20372) | 11/28 | same |
  | API server | pytest, pytest-django, pytest-cov | 90% | 98% (367 passed; `server/` unchanged) | 11/28 | CI `pytest --cov=accounts --cov=matches --cov=gymrats` |

  Every target is met; total 97.9% (30458/31097). CI's `flutter test` gave 5588 passed, 10 skipped, 0 failed. CI left three files out of the coverage numbers after a 240 s timeout, none of them this change's: `online_battle_session_test.dart`, `background_music_test.dart`, `simulated_player_test.dart`. They ran in its `flutter test`.
- **Review:** reviewer run 4 APPROVE. Minor 1: the test did not pin that the edge is drawn inside the pill (`strokeAlign`), so a stroke moved outward would still pass. Fixed with `BorderSide.strokeAlignInside`. Minor 2: these notes were still missing before the push. Fixed here.
- **Phone check (Woohyun Song, 2026-11-28):** Galaxy S26+ (SM-S947N), Android 17, release build of `980a565` built in `C:\dev\swpp-arcade-art`. The tutorial's 푸시업/스쿼트 tabs keep their ink edge whole and round at both ends in all three states: the game pages (neither chosen), 푸시업 chosen, and 스쿼트 chosen. The same build passed A13's own phone check (SPEC 8, above).

| Layer | File | What it covers |
|---|---|---|
| View | `test/screens/help_screen_test.dart` (updated) | 'the tabs are drawn as the design's pill: 46 high with a 2 ink edge, the chosen half lime and bold, none chosen on the game page' now reads the edge from `foregroundDecoration`; new 'the tabs' ink edge is drawn over the halves, which are clipped to the round pill inside it': a white fill with no edge, the 2 ink edge on top and drawn inside, a `StadiumBorder` clip exactly 2 inside the pill, both halves inside the clip |

Acceptance criteria → tests (the user's bug report; the step is not in the local task.md):
- The ink edge stays whole at the round ends → 'the tabs' ink edge is drawn over the halves, which are clipped to the round pill inside it'; the phone check above
- Height, text, weights and the chosen half are unchanged → 'the tabs are drawn as the design's pill: 46 high with a 2 ink edge, the chosen half lime and bold, none chosen on the game page'
- Taps and screen-reader tabs are unchanged → 'the tabs jump to an exercise and follow the page', 'a screen reader hears the two tabs as tabs of one tab bar, with which is chosen; each takes taps 48 high or more' (unchanged, passing)
- Tokens only → design_tokens_test

#### 2026-11-29 · code at commits `868e0aa` to `dc17bd7` (six commits, on `origin/main` `de436d5`) · step A15 `feat/iter5-score-ladder` (온라인 대결 점수 변동 · 순위 사다리, an Unexpected task approved by the PM 2026-11-29, due 12/1)
After a ranked online battle (not a friend battle), the report's win, loss or draw cut-in holds its big moment 1.2 s longer when the weekly ranking after the battle is confirmed by 0.88 s. The ranking rows come in, my row climbs past the players it passed, and it shrinks into a rank chip that stays on the report's seat. The values come from the design `SpScene.dc.html` `v="E"`. Under the PM's condition every rank shown is the server's, and nothing waits for a ranking: a ranking confirmed later shows only the chip, and one never confirmed leaves nothing. I ran these on Windows:

```sh
cd gymrats_app
flutter analyze
flutter test
flutter test test/models/ranking_ladder_test.dart test/viewmodels/ranking_ladder_viewmodel_test.dart test/widgets/victory_ladder_test.dart test/services/game/online_battle_result_ranked_test.dart test/screens/score_ladder_wiring_test.dart test/demo/result_scene_demo_test.dart test/theme/app_theme_test.dart test/design_tokens_test.dart
```

No server, camera or device is needed:
- The rankings come from `InMemoryRankingsRepository` and small fakes in the test files. These fakes answer in order, fail, never answer, or confirm only from the nth read.
- The ladder view model gets an injected clock with `fake_async`.
- The battle screen runs on `FakeCameraService`, `FakePoseEstimator` and `FakeRepJudge`, with a session whose server messages are set by hand.

- **Tests on `dc17bd7`:**
  - `flutter analyze` found no issues.
  - The full `flutter test`: 5781 passed, 0 failed, 11 skipped. Ten are the ones skipped on `main` (a live server smoke test and nine known push-up judge errors); the eleventh is a local, untracked capture tool, so CI shows 10.
  - The eight files in the last command: 342 passed.
- **Golden values:** the expected values come from the design's own `renderVals()`, run with node and never committed. The method is in the headers of `ranking_ladder_test.dart` and `victory_ladder_test.dart`.
  - `ranking_ladder_test.dart` checks the rows, slots, ranks and rank cell for 8 cases × 5 results.
  - `victory_ladder_golden.json` (265 KB) covers:
    - the ladder frames for base, mid, enter, big, solo and king (KO and loss) and top (KO), at SPEC 8.4's times and next to every switch;
    - the still look;
    - the held scene of all five results, and the same scene without the hold;
    - the late chip's curve.
- **Coverage:** not measured on this PC (the local rule). The numbers come from the PR #122 CI comment "Tests and coverage (GitHub Actions)" on `53f5b90` (2026-11-29 03:48 KST, [run 46176525062](https://github.com/snuhcs-course/swpp-2026-project-team-04/actions/runs/46176525062), [comment](https://github.com/snuhcs-course/swpp-2026-project-team-04/pull/122#issuecomment-7244068328)). CI measures one test file at a time in four shards; its app code is the same as `dc17bd7` (`53f5b90` changed only two test-file comments and the notes).

  | Component | Frameworks | Target | Actual | Date | Command / Report |
  |---|---|---|---|---|---|
  | Model | flutter_test | 90% | 99.5% (1106/1111) | 11/29 | CI `coverage_per_file.sh` + `coverage_by_layer.py` |
  | ViewModel | flutter_test, fakes | 90% | 98.8% (3138/3176) | 11/29 | same |
  | Service | flutter_test, MockClient, fakes | 85% | 97.4% (5773/5926) | 11/29 | same |
  | View | flutter_test (widget) | 75% | 98.3% (20387/20745) | 11/29 | same |
  | API server | pytest, pytest-django, pytest-cov | 90% | 98% (429 passed; `server/` unchanged) | 11/29 | CI `pytest --cov=accounts --cov=matches --cov=gymrats` |

  - Every target is met; the total is 98.2% (31059/31640).
  - CI's `flutter test` gave 5781 passed, 10 skipped, 0 failed.
  - CI left five files out of the coverage numbers after a 240 s timeout, none of them this change's: `simulated_player_test.dart`, `iter5_pose_evaluation_test.dart`, `arcade_star_judge_test.dart`, `sound_services_test.dart` and `online_battle_session_test.dart`. They ran in its `flutter test`.
- **Review:** the `reviewer` subagent ran eight times, once or more per phase.
  - 가 (pure model):
    - Run 1: CHANGES_REQUESTED. Major: no "Design doc changes" block. Minor: no three-character rank cell test, a comment about the outside row, no equal-lowest-rows case.
    - Run 2: APPROVE.
  - 나 (view model):
    - Run 1: APPROVE with two Minors. A getter fixed the path for good; the ladder was rebuilt on every read. Both fixed with an explicit `decide()`.
    - Run 2: APPROVE with two small Minors, both fixed.
  - 다 (scene, ladder, chip):
    - Run 1: CHANGES_REQUESTED. Major: the widget built its own text styles (`fontFamily`). Minor: points baseline, cell width, no chip wider than 140, the narrow seat.
    - Run 2: CHANGES_REQUESTED. Sizes were still changed in the widget with `apply(fontSizeFactor:)`.
    - Run 3: APPROVE, after the user chose named theme styles in A13's `RankingText`.
  - 라 (wiring, demo): run 1 APPROVE with one Minor, a ranked battle without the ranking before. That test was added.
- **Changed existing tests:** none of other people's.
  - `test/theme/app_theme_test.dart` and `test/design_tokens_test.dart` got rows added only; existing rows unchanged.
  - My A7 demo test got new tests. Its three old tests are untouched; the new picker chips sit below 리포트 열기, so the old layout stays.
  - The existing victory, defeat, result screen, online battle and preparation tests pass unchanged.
- **Phone check:** after the merge (SPEC 9). The demo cases on the Galaxy S26+ (`flutter run -d <device-id> --release -t lib/demo/result_scene_demo.dart`), a real two-phone online battle, and a large system text size: 확인하지 않음(사용자 확인 12/3).

![A15 score ladder scenes](../../images/testing/a15-score-ladder-sheet.png)

*Scenes rendered from the branch HEAD's widgets by a temporary widget test (not committed, not phone photos): `ResultScreen` with `VictoryOverlay` at 360×780, device pixel ratio 3, the app's fonts loaded, GYM마우스 against 펭뚱이, using the demo's `ScoreLadderCase` data.* (The two "base · KO win · end" scenes also carry a made-up form report, so the character card and '상세 리포트 보기' show.)

### Test cases added or changed in this step
| Layer | File | What it covers |
|---|---|---|
| Model | `test/models/ranking_ladder_test.dart` (new) | the design's picks for 8 cases × 5 results (rows, from/to slots, rank texts, rank cell 40/46/58 and 19/17/15); every rank is the server's (others' after rank from after, before rank from the same id in before or else unchanged; mine from both `me`s); passing 4+ shows the nearest two and 20 → 15; ties (1, 1, 3) with mine above; 1,204 with commas; 322 points; first battle from the bottom; alone – → 1; outside the list (last row, dots, mine; equal lowest rows); equal to the 50th but cut from the list; a three-character rank; an empty list; the paths confirmed / late / none (friend battle, no before, 0 points; two battles more; no row of mine); `chipOf`; `rankText` |
| ViewModel | `test/viewmodels/ranking_ladder_viewmodel_test.dart` (new) | reads at once and stops once confirmed; a ranking without the battle is not taken and is read again at 0.4, 1, 2 and 4 s, then stops; no answer after 6 s; a failed read is read again; confirmed after 0.88 s gives only the chip, before 0.88 s the ladder; getters do not choose the path, `decide()` does, once; nothing waits (the report opens while reading); dispose turns timers off and drops the answer; one read however often `load` is called; no reads for a friend battle, no before or 0 points; `fetchBefore` (global ranking, null on failure, no row before the first battle); `pointsOf` as the server; `of(BattleResult)` |
| View | `test/widgets/victory_ladder_test.dart` + `victory_ladder_golden.json` (new) | the ladder frames, still look, held scene (5 results, with and without the hold) and late chip curve against the design; end times 3.3/3.2 s with the hold and 2.1/2.0 s without; the held clock; on screen: a confirmed ranking plays the ladder and ends at 3.3 s with the chip and its sentence; a tap before 0.88 s; late (no rank drawn, then only the chip, at once or 0.3 s after the seat shows); never confirmed; reduced motion; no ladder no chip; the chip at the seat's top within 140 × 26; big, king and the first-place tie fit 360 × 780 ×1.3 and 320 × 640; a chip wider than 140 is scaled down; the ladder is skipped by screen readers; the rank cell draws its digits at the cell's size; the first-place cell |
| Service | `test/services/game/online_battle_result_ranked_test.dart` (new) | a battle that is not a friend battle is ranked and carries the ranking before; without it none; a friend battle is not ranked; no result, no ranking |
| View | `test/screens/score_ladder_wiring_test.dart` (new) | the battle screen reads the global ranking once when `match.start` sets the start; none for a friend battle; the ranking goes with the result; the result opens at once when the ranking fails or never comes; without the app's rankings nothing is read; the result screen makes the ladder only for a ranked battle and gives the same one to the scene and the seat; a ranked battle without the before plays as before (no read, the old end, no chip); no Provider or a null one plays as before |
| View (demo) | `test/demo/result_scene_demo_test.dart` (updated) | 순위 경우: base plays the ladder and keeps the chip; late has no ladder; none is a friend battle; `battleOf` with a case; every case's made-up server answers with its ranking after |
| Design | `test/theme/app_theme_test.dart` (updated), `test/design_tokens_test.dart` (updated) | the six new `RankingText` styles' families, sizes and weights; `victory_ladder.dart` uses only tokens |

### Acceptance criteria → tests (SPEC 8; the step is not in the local task.md)
- 8.1 Picks → ranking_ladder_test group 'RankingLadder.of matches the design', 'passing four or more shows the two nearest and the real ranks', 'equal points share a rank (1, 1, 3) and mine stands above', 'ranks of 1,000 and more get commas and the widest cell', 'three-digit points stay as they are', 'still outside the list: its last row, the dots and mine'
- 8.2 Paths and server ranks → ranking_ladder_test group 'RankingLadder.pathOf', group "every rank shown is the server's"; victory_ladder_test 'late: the scene as before, no rank drawn until the ranking is confirmed, then only the chip', 'never confirmed: nothing is left'
- 8.3 Reading and reading again → ranking_ladder_viewmodel_test 'does not take a ranking without the battle and reads it again at 0.4, 1, 2 and 4 seconds, then stops', 'takes no answer after 6 seconds', 'the report opens while the ranking is read: nothing waits', 'closing the report turns the timers off and drops the answer'
- 8.4 Golden → victory_ladder_test group 'the ladder matches the design', 'the still look is the chip alone', group 'the held scene matches the design'
- 8.5 Scene → victory_ladder_test group "the scene's times", 'a tap before 0.88 s skips to the end look with the chip', 'reduced motion: the end look with the chip at once'
- 8.6 Unranked results unchanged → score_ladder_wiring_test 'a battle that is not ranked gets no ladder and reads nothing', 'a friend battle reads no ranking and is not ranked', 'with no RankingsRepository Provider a ranked battle plays as before'; the existing victory and report tests unchanged and passing
- 8.7 Overflow → victory_ladder_test '… fits 360 x 780, text x1.3', '… fits 320 x 640', 'a chip wider than 140 is made smaller to fit'
- 8.8 Screen reader → victory_ladder_test 'chipLabel reads rank, week and battle in one sentence', 'the ladder is decoration: screen readers skip it'
- 8.9 Tokens → design_tokens_test; app_theme_test
- Wiring (user, 2026-11-29) → score_ladder_wiring_test 'reads the global ranking once, when match.start sets the start', 'the result opens at once when the ranking fails', '… never comes'; online_battle_result_ranked_test

#### 2026-11-29 · code at commits `a2560a3` and `221401d` (on PR #122 `53f5b90`) · step A15 `feat/iter5-score-ladder`, the Codex follow-up
Codex's review of `53f5b90` (PR #122, two P2 threads on `gymrats_app/lib/models/ranking_ladder.dart`) found two problems. The user decided to fix both in this PR.
- **Starting slots (`a2560a3`):** another player may play while my battle runs. Their row's start compared their points after it with mine before it, so it could start on the wrong side of my row. Rows now start by their points in the ranking before (by their points now when they were not in it) and end by their points now. Row picking is unchanged. With the same points before and after, every start is the design's: the design table and the golden pass unchanged.
- **The week reset (`221401d`):** a battle across Monday 00:00 KST has a ranking before from last week and one after from the new week. `RankingSnapshot` now keeps the ranking's `weekStart`. Across two weeks there is no ladder and nothing of last week is used. The chip shows once the new week has the battle (`after.me.battles == 1`), as on the late path. Rankings of the same week, or of a week not known, work as before.

I ran these on Windows:

```sh
cd gymrats_app
flutter analyze
flutter test test/models/ranking_ladder_test.dart test/viewmodels/ranking_ladder_viewmodel_test.dart test/widgets/victory_ladder_test.dart
flutter test
```

- `flutter analyze` found no issues.
- The three related files: 179 passed, 0 failed.
- The full `flutter test`: 5793 passed, 0 failed, 11 skipped (the same skips as above).
- **Coverage:** from the PR #122 CI comment "Tests and coverage (GitHub Actions)" on `9cdf5c0` (2026-11-29 04:32 KST, [run 46180389371](https://github.com/snuhcs-course/swpp-2026-project-team-04/actions/runs/46180389371), [comment](https://github.com/snuhcs-course/swpp-2026-project-team-04/pull/122#issuecomment-7244068328); its app code is the same as `221401d`, with one test comment changed).

  | Component | Frameworks | Target | Actual | Date | Command / Report |
  |---|---|---|---|---|---|
  | Model | flutter_test | 90% | 99.6% (1121/1126) | 11/29 | CI `coverage_per_file.sh` + `coverage_by_layer.py` |
  | ViewModel | flutter_test, fakes | 90% | 98.8% (3139/3177) | 11/29 | same |
  | Service | flutter_test, MockClient, fakes | 85% | 97.4% (5773/5926) | 11/29 | same |
  | View | flutter_test (widget) | 75% | 98.3% (20387/20745) | 11/29 | same |
  | API server | pytest, pytest-django, pytest-cov | 90% | 98% (429 passed; `server/` unchanged) | 11/29 | CI `pytest --cov=accounts --cov=matches --cov=gymrats` |

  - Every target is met; the total is 98.2% (31075/31656).
  - CI's `flutter test` gave 5793 passed, 10 skipped, 0 failed.
  - CI left out the same five timed-out files as on `53f5b90`, none of them this change's.
- **Review:** the `reviewer` subagent checked each fix. Starting slots: APPROVE with one Minor (no direct test of the first battle or a newcomer), and two tests were added. The week reset: APPROVE with two Minors (a doc line named the wrong check; no test of the new week without the battle yet), both fixed.

| Layer | File | What it covers |
|---|---|---|
| Model | `test/models/ranking_ladder_test.dart` (updated) | a player who played during my battle starts where the ranking before had them; my first battle with rows that moved; a newcomer among rows that moved; across a week reset: the new week's first battle is late (never the ladder) with the new week's chip, one battle more than last week is not this battle, the new week without the battle yet confirms nothing, no row last week is still late, the same week gives the ladder, a week not known counts as the same |
| ViewModel | `test/viewmodels/ranking_ladder_viewmodel_test.dart` (updated) | across a week reset only the chip with the new week's values, no ladder, no more reads; `snapshotOf` keeps the week |
| View | `test/widgets/victory_ladder_test.dart` (updated) | across a week reset on screen: no ladder and nothing of last week, the scene ends without the hold, then only the chip '주간 랭킹 7위, 이번 주 10점, 이번 판 10점' |

Acceptance criteria → tests (the user's decision on the two Codex findings):
- Rows start by their points before, end by their points now → 'a player who played during my battle starts where the ranking before had them', 'my first battle: rows above me start in the order before', 'a newcomer starts by its points now among rows that moved'; unchanged results → the design table and golden tests, unmodified
- Across a week reset only the chip, no ladder, nothing of last week → "the new week's first battle: late, never the ladder", "across a week reset: only the chip, with the new week's values", "across a week reset: no ladder and nothing of last week, then only the chip with the new week's values"

#### 2026-12-01 · code at commits `e3a1153` to `051165b` (four commits, on `origin/main` `cb78a50`) · step A19 `feat/iter5-pushup-wording` ('푸시업' 표기 통일, an Unexpected task approved by the PM 2026-12-01, first numbered A17; due 12/2)
The app wrote push-ups two ways: '푸쉬업' on most screens (the exercise name `koreanName` and the 운동일지 chips) and '푸시업' on others (tutorial, rules, voice cues). Every spelling in `lib/`, the tests and the README screen guide is now '푸시업'. A push-up goal saved on the phone before the change keeps its old title in storage and reads as '푸시업' (`FeedbackGoal.fromJson`). Records under `docs/` and the recorded `test/ai_eval/cases` notes keep the spelling they were written with. Screen behavior, server values and scoring are unchanged. I ran these on Windows:

```sh
cd gymrats_app
flutter analyze
flutter test
flutter test test/wording/pushup_wording_test.dart test/services/feedback/goal_store_test.dart
git grep -n "푸쉬업"            # from the repo root
```

No server, camera or device is needed: the wording test reads the files under `lib/`, and the goal test uses `FlutterSecureStorage.setMockInitialValues`.

- **Tests on `051165b`:**
  - `flutter analyze` found no issues.
  - The full `flutter test`: 5864 passed, 0 failed, 10 skipped (the ones skipped on `main`: a live server smoke test and nine known push-up judge errors). The same full run passed at each commit (`e3a1153`: 5862; `5295538` and after: 5864).
  - The two files in the last command: 13 passed.
  - The saved-title test failed before the fix ("Actual: '푸쉬업 6회 인정받기'"). The `lib/` scan and the `koreanName` test both failed when the old spelling was put back in `exercise_type_korean.dart` for a moment.
- **`git grep -n "푸쉬업"`:** nothing in `gymrats_app/lib`, `gymrats_app/test` (outside `test/ai_eval/cases`) or `README.md`. It remains in 20 files under `docs/` (89 lines: prompt logs, AI notes, testing notes) and in one `test/ai_eval/cases/SWH` recording note, as the spec says.
- **Changed existing tests:** in `e3a1153`, 34 test files had only the expected word changed (131 lines). Every removed line, with the spelling swapped, is the same as the added line (131 of 131), so no assertion, finder or count changed. Fifteen changed files belong to other steps (5 in `lib/`, 10 tests; P13, P14, P15 송현우; P9, P10 박진영): spelling only, under the local A19 step's `only` lines (PM 승인 12/1 (상우), 표기만).
- **Coverage:** not measured on this PC (the local rule). The numbers come from the PR #130 CI comment "Tests and coverage (GitHub Actions)" on `d96afea` (2026-12-01 05:21 KST, [run 46502455620](https://github.com/snuhcs-course/swpp-2026-project-team-04/actions/runs/46502455620), [comment](https://github.com/snuhcs-course/swpp-2026-project-team-04/pull/130#issuecomment-7290787182)); its app code is the same as `051165b` (the later commits change only the notes).

  | Component | Frameworks | Target | Actual | Date | Command / Report |
  |---|---|---|---|---|---|
  | Model | flutter_test | 90% | 99.6% (1124/1129) | 12/01 | CI `coverage_per_file.sh` + `coverage_by_layer.py` |
  | ViewModel | flutter_test, fakes | 90% | 98.8% (3203/3241) | 12/01 | same |
  | Service | flutter_test, MockClient, fakes | 85% | 97.4% (5798/5955) | 12/01 | same |
  | View | flutter_test (widget) | 75% | 98.3% (20542/20901) | 12/01 | same |
  | API server | pytest, pytest-django, pytest-cov | 90% | 98% (430 passed; `server/` unchanged) | 12/01 | CI `pytest --cov=accounts --cov=matches --cov=gymrats` |

  - Every target is met; the total is 98.2% (31318/31905).
  - CI's `flutter test` gave 5864 passed, 10 skipped, 0 failed.
  - CI left five files out of the coverage numbers after a 240 s timeout, none of them this change's: `online_battle_session_test.dart`, `simulated_player_test.dart`, `iter5_pose_evaluation_test.dart`, `arcade_star_judge_test.dart` and `sound_services_test.dart`. They ran in its `flutter test`.
- **Review:** the `reviewer` subagent ran twice. Run 1 (`5295538`): APPROVE with two Minors: a dated comment in `weekly_rankings_tabs.dart` that the find-and-replace made wrong, and a guard test that checked only the first and last syllables of the search word. Both fixed (`7ecc3b7`, `051165b`). Run 2: APPROVE, no findings.
- **Phone check (Galaxy S26+, release build from this branch, 2026-12-01, Woohyun Song):** '푸시업' on the 게임 시작 exercise sheet, the weekly ranking tab, the 상대 찾기 pill, the arcade stage info and boss intro, the 운동일지 chips, personal best and match rows, the past and detailed reports, and the MATCH FOUND screen ('푸시업 · 30초' on an arcade push-up stage). The battle stage header is left out: it never shows the exercise name (no battle stage widget uses `koreanName`). The coach talk and the goal card with a goal saved before the change were not checked on the phone; they are covered by the tests (the saved title by the goal store test above).

### Test cases added or changed in this step
| Layer | File | What it covers |
|---|---|---|
| Design | `test/wording/pushup_wording_test.dart` (new) | no Dart file under `lib/` holds the old spelling (searched from code points, so the test file does not hold it); `ExerciseType.pushUp.koreanName` is '푸시업'; the search word is the old spelling (its middle syllable decoded from its jamo) |
| Service | `test/services/feedback/goal_store_test.dart` (updated) | a push-up goal saved as '푸쉬업 6회 인정받기' reads as '푸시업 6회 인정받기' with every other field the same; other saved titles read as saved; the fixture title spelled '푸시업' |
| Model, ViewModel, View, App flow | 33 other test files (updated) | the expected word only: `main_test`, `screens/` (ai_setup, arcade_boss, arcade_flow, arcade, feedback, feedback_stats, friends, history, hold_stage, matching, online_lobby, play, result, versus, weekly_rankings), `services/feedback/coach_script_test`, `utils/korean_josa_test`, `viewmodels/` (arcade, history), `widgets/` (arcade_map, archive_cards, archive_match_row, battle_mode_card, battle_stage_hud, coach_graphics, exercise_sheet, feedback_stats_cards, feedback_stats_filters, match_record_card, result_report, victory_seat, weekly_rankings_tabs) |

### Acceptance criteria → tests (SPEC 4 and 6; the step is not in the local task.md)
- No '푸쉬업' in `lib/` → pushup_wording_test 'no Dart file under lib/ spells push-ups the earlier way'
- The name on screen is '푸시업' → pushup_wording_test 'the push-up name on screen is 푸시업'; the updated screen and widget tests
- A saved '푸쉬업 6회 인정받기' reads as '푸시업 6회 인정받기' → goal_store_test 'a push-up goal saved with the earlier spelling reads as 푸시업 (A19)'; other titles unchanged → 'other saved titles read as they were saved'
- `flutter analyze` and `flutter test` pass → the results above

#### 2026-12-01 · code at commits `1db4ef7` to `d46a2a5` (twelve commits and two merges of `origin/main`, branched from `cb78a50`, merged up to `6646db1`) · step A18 `feat/iter5-ui-refresh` (UI 개선, an Unexpected task begun as act first, report after on 12/1 and approved by the PM 12/1 and 12/1 18:00; first numbered A16; due 12/3)
The UI refresh from the design canvas "GymRats 메인 메뉴 시안", in six parts (SPEC v1.0) and three more after the phone check (SPEC 12):
- **Idle motions of the parts:** GYM마우스, 그루, 곰탱이 and 펭뚱이 now move their parts while they stand idle. Each has a `select` motion where it stands alone (캐릭터 선택, the matching radar) and a `stage` motion on the battle stage, MATCH FOUND and the result scene. 물렁범 and RepBot keep their W3 motion. The attack, hit and KO poses are unchanged.
- **캐릭터 선택:** redrawn as a hero select. Since SPEC 12.1 the picks are 60 × 76 face cards and the short ink tick under the stage is gone.
- **매칭 대기:** the chosen character stands in the middle of the search radar, in place of the nickname's first letter.
- **운동일지:** redrawn in the app's arcade look, with the same data, sums and filters. SPEC 12.2 changed its header to '03 / ARCHIVE'. SPEC 12.3 added a line under the 운동량 card naming its pictures.
- **The body weight sentence (SPEC 12.4):** 운동일지, the match report and the hold report now share one sentence from `bodyWeightSentence`: '입력한 체중 70 kg으로 계산했어요' or '체중이 입력되지 않아 65 kg으로 추정했어요'. The reports show it once under 운동 분석, in place of a weight note on each row. Weight values, sums, the estimate check and the row names are unchanged.
- **Tutorial:** page 2 has the arcade's new line and tile colours.

Server, API, storage and scoring are unchanged. I ran these on Windows:

```sh
cd gymrats_app
flutter analyze
flutter test
flutter test test/widgets/character_idle_rig_test.dart test/widgets/character_figure_test.dart test/widgets/battle_fx_motion_test.dart test/widgets/battle_stage_test.dart test/screens/versus_screen_test.dart test/widgets/victory_defeat_scene_test.dart test/widgets/victory_overlay_test.dart test/widgets/tutorial_game_shot_test.dart test/screens/character_select_screen_test.dart test/viewmodels/character_select_viewmodel_test.dart test/screens/matching_screen_test.dart test/screens/online_lobby_screen_test.dart test/screens/history_screen_test.dart test/widgets/archive_cards_test.dart test/widgets/archive_chart_test.dart test/widgets/archive_match_row_test.dart test/widgets/body_weight_note_test.dart test/screens/feedback_screen_test.dart test/screens/hold_report_screen_test.dart test/widgets/tutorial_modes_test.dart test/widgets/battle_arena_test.dart test/main_test.dart test/theme/app_theme_test.dart test/design_tokens_test.dart
```

No server, camera or device is needed:
- The character stores are `MemoryCharacterStore` and a slow-read store in the test file.
- The page's reports, holds and profile come from the fakes in `test/support/` (`FakeStatsUserRepository`, the form report fixtures).
- The idle motions are checked against `test/widgets/character_idle_rig_golden.json`, a copy of the design bundle's `idle_golden.json`.

- **Tests on `d46a2a5`:**
  - `flutter analyze` found no issues.
  - The full `flutter test`: 5983 passed, 0 failed, 11 skipped. Ten are the ones skipped on `main` (a live server smoke test and nine known push-up judge errors). The eleventh is a local, untracked capture tool, so CI shows 10.
  - The 24 files in the last command: 1004 passed.
  - Earlier full runs that passed:
    - SPEC v1.0: `099316b` 5929, `11e4ca7` 5930, `3aae97e` and `6236deb` 5941.
    - The merges: `bf8c862` 5946, `953b977` 5970.
    - SPEC 12: `b70fd8e` 5971, `0641fd5` 5972, `9ec28e6` 5980.
  - Two commits did not pass the full run:
    - `7be3cf3` (the drawing places) still failed the old 캐릭터 선택 overlap tests, which the next commit `099316b` replaced.
    - `32681f2` (below).
  - `1db4ef7` has no recorded full pass: two tests failed in a run made while I was still editing, and both passed when run alone.
  - `1b14e8c` has no recorded full run either; only `tutorial_modes_test` ran on it (14 passed).
- **Golden values:**
  - The design's own idle data was computed at six times for each of four characters × two motions (48 cases × 7 chains), and the app matches it within 0.01.
  - In every frame, 10 ms apart, each eye stays at or under y 56 of the box.
- **Merges of `origin/main`:**
  - `bf8c862` (A19 #130, '푸쉬업' → '푸시업'): four test and widget files conflicted. Each was resolved to A18's side with A19's spelling, and against the commit before it each differs only by that spelling (2, 11, 7 and 6 lines).
  - `953b977` (#129, the clothing tip): no conflict. `design_tokens_test.dart` keeps both sides' lines.
  - `git grep -n "푸쉬업" -- gymrats_app/lib gymrats_app/test ":!gymrats_app/test/ai_eval"` is empty. The one recording note under `test/ai_eval/cases` stays, as A19 left it.
- **Coverage:** not measured on this PC (the local rule). The numbers come from the PR #131 CI comment "Tests and coverage (GitHub Actions)" on `27ae2a8` (2026-12-01 20:12 KST, [run 46629755072](https://github.com/snuhcs-course/swpp-2026-project-team-04/actions/runs/46629755072), [comment](https://github.com/snuhcs-course/swpp-2026-project-team-04/pull/131#issuecomment-7309143881); the comment now shows `1af7581`, and this run's version is in its edit history). Its app code is the same as `d46a2a5`; `27ae2a8` adds only the notes.

  | Component | Frameworks | Target | Actual | Date | Command / Report |
  |---|---|---|---|---|---|
  | Model | flutter_test | 90% | 99.6% (1124/1129) | 12/01 | CI `coverage_per_file.sh` + `coverage_by_layer.py` |
  | ViewModel | flutter_test, fakes | 90% | 98.8% (3211/3249) | 12/01 | same |
  | Service | flutter_test, MockClient, fakes | 85% | 97.7% (5825/5965) | 12/01 | same |
  | View | flutter_test (widget) | 75% | 98.3% (21122/21491) | 12/01 | same |
  | API server | pytest, pytest-django, pytest-cov | 90% | 98% (430 passed; `server/` unchanged) | 12/01 | CI `pytest --cov=accounts --cov=matches --cov=gymrats` |

  - Every target is met; the total is 98.2% (31991/32582).
  - CI's `flutter test` gave 5983 passed, 10 skipped, 0 failed.
  - The run's first attempt failed one test outside this change, `test/services/online/online_battle_integration_test.dart` "a ready player's setup time stands still and runs again when they are no longer ready (2026-11-29)". That test runs a real server timer, and the time left differed by 1 ms (2688 expected, 2687 actual). A18 changes nothing under `services/online`, that test or `server/`. A rerun of the job passed with no change.
  - CI left five files out of the coverage numbers after a 240 s timeout, none of them this change's: `online_battle_session_test.dart`, `simulated_player_test.dart`, `social_signup_screen_test.dart`, `arcade_progress_store_test.dart` and `iter5_pose_evaluation_test.dart`. They ran in its `flutter test`.
- **Review:** the `reviewer` subagent reviewed every phase, 15 runs in all; every phase ended with APPROVE.
  - 가 (idle data):
    - Run 1: CHANGES_REQUESTED. Major: no Design doc changes entry. Minor: a whole-picture `global` move would be dropped silently; no `motionFor` check for RepBot.
    - Run 2: APPROVE.
  - 나 (drawing places): APPROVE with four Minors, all fixed. They included an image-diff test of the victory painter and exact `same(rest)` checks.
  - 다 (캐릭터 선택): three runs.
    - Run 1: CHANGES_REQUESTED. Major: unused imports. Minor: the tick 1.5 off, a name tag that could be cut on 320, no page heading for screen readers, the shared grid instead of the design's 24 px / 7%.
    - Run 2: CHANGES_REQUESTED. Major: the Design doc changes entry was incomplete.
    - Run 3: APPROVE.
  - 라 (matching): APPROVE with four Minors, all fixed. 바 (tutorial): APPROVE with one Minor, fixed.
  - 마 (운동일지): two runs.
    - Run 1: CHANGES_REQUESTED. Two Majors: the summary's split by exercise was no longer heard, and a hold row's title was cut at 360. Minors (logged as five, six points): an overflow at 320 × 2.0, the stars as grey text, the gaps, dead code, two stale test names, and page states that were not cards.
    - Run 2: APPROVE with two Minors, both fixed.
  - SPEC 12:
    - 아 (cards): APPROVE with two Minors, both fixed.
    - 자 (header): APPROVE with one Minor, fixed.
    - 차 (the sentence): run 1 CHANGES_REQUESTED, Major: no Design doc changes entry for the new file; two Minors. Run 2: APPROVE with one Minor, fixed.
    - 카 (legend): APPROVE with five Minors, all fixed. One of them put the sentence in its own screen-reader node after the card's rows.
- **One commit went in with a failing new test:** `32681f2`. My command chain checked the exit code of `tail`, not of the test. It was fixed in the next commit, `1b14e8c`, which compares the colour by `toARGB32()`.
- **Changed existing tests:** only the parts bound to the old look or the old weight words. Their meaning is kept.
  - Look: Material chips became shape decorations, the line chart became bars, the cell sizes changed, and the radar avatar became the character.
  - Weight words: the per-row '체중 … kg 기준 (추정)' in `feedback_screen_test`, `hold_report_screen_test` and `archive_cards_test` became the one sentence. The tests still check the entered and default cases and the one-decimal display (72.5).
  - Owners:
    - Other steps' tests changed under the A18 exception lines: P13 송현우's history and archive tests and P14 송현우's report test (PM approved 12/1 and 12/1 18:00); A4's hold report test.
    - Two tests outside any step were approved by the user as act first, report after: `battle_arena_test.dart` (one idle value) and `main_test.dart` (the 캐릭터 선택 save test's tap finds the cell by its label).
  - `feedback_screen_test` finds the 운동일지 tabs as `Tab` widgets. The new pill keeps the words in `Tab`, so that test needed no change for the tabs.
- **Phone check (Galaxy S26+, release builds, 2026-12-01, Woohyun Song):**
  - Build `953b977`: the idle motions, the matching radar, the arcade, the tutorial and 운동일지 were checked. This check led to SPEC 12's three fixes.
  - Build `d46a2a5`:
    - the 캐릭터 선택 cards (no short line, the picked card and its tag, not over the button);
    - '03 / ARCHIVE';
    - the 운동량 legend and weight sentence, with one legend item on the 버티기 range and both lines hidden in a period without records;
    - the sentence once under 운동 분석 on the match report and the hold report;
    - a large system text size.

    All were fine. Those screens from the first build that SPEC 12 did not change were not checked again: the idle motions, the matching radar, the arcade, the tutorial and the rest of 운동일지.
  - Not checked on the phone:
    - The stage demo (`lib/demo/battle_demo.dart`) was not run. The attack, hit and KO poses are covered by the tests (`battle_fx_motion_test`, `battle_stage_test`, `character_figure_test`).
    - The sentence without an entered weight ('체중이 입력되지 않아 65 kg으로 추정했어요') is covered by the tests only.

### Test cases added or changed in this step
| Layer | File | What it covers |
|---|---|---|
| View | `test/widgets/character_idle_rig_test.dart` + `character_idle_rig_golden.json` (new) | the standard rig reads the design's data (four characters, both motions, `checkKeyPoses`); 물렁범, RepBot and unknown ids have none and `motionFor` maps an unknown id to the default; the one-two only in `select`; 48 golden cases × 7 chains within 0.01; every eye at or under y 56 in every 10 ms frame; `parse` refuses malformed data and a whole-picture `global` move |
| View | `test/widgets/character_figure_test.dart`, `battle_fx_motion_test.dart`, `battle_stage_test.dart`, `victory_defeat_scene_test.dart`, `victory_overlay_test.dart`, `tutorial_game_shot_test.dart`, `test/screens/versus_screen_test.dart` (updated) | `CharacterIdleFigure` makes the `select` motion for the four, the W3 motion for 물렁범, the rest pose with reduced motion; in the idle pose the stage draws each fighter's `stage` frame (opponent offset), the attack, hit, danger sway and KO as before; MATCH FOUND, the victory scene and the tutorial stills pass the parts on |
| View | `test/screens/character_select_screen_test.dart` (updated) | the hero select's layout and type from the design; 60 × 76 face cards 5 apart from 598, the line at 588, no ink tick, the button at 710; each card's face crop (× 0.66 × 60/56 × 1.16, face at (28, 31)); the picked card lime and raised with its tag; the loading line in the tag's row and the button still at 710; fits 320 × 640 at 1.0/1.3 and 360 × 780 at 1.3/2.0, also while loading |
| ViewModel | `test/viewmodels/character_select_viewmodel_test.dart` (updated) | `captionOf` removed with the caption line |
| View | `test/screens/matching_screen_test.dart`, `test/screens/online_lobby_screen_test.dart` (updated) | the account's character stands in the radar (the design's glow, disc and feet); GYM마우스 without one; reduced motion; the lobby passes its character to the radar |
| View | `test/screens/history_screen_test.dart`, `test/widgets/archive_cards_test.dart`, `archive_chart_test.dart`, `archive_match_row_test.dart` (updated) | the arcade look: tabs, period pill, chips, summary card (its split heard), bar charts and pictograms, bests, hold rows with drawn stars, rows that fit 320 at 2.0; '03 / ARCHIVE' over a pale ARCHIVE at 78; the 운동량 legend (two items, one on 버티기, 20 × 20 tiles, 8 under the card and 5 between, not heard, breaks at 2× on 320) and the weight sentence in both cases, both hidden in a period without records; filters, load more, reports and retry as before |
| View | `test/widgets/body_weight_note_test.dart` (new) | `bodyWeightSentence`: entered 70 → '입력한 체중 70 kg으로 계산했어요', 70.5 and 72.46 → one decimal, 72.04 → 72; none entered → '체중이 입력되지 않아 65 kg으로 추정했어요' for both reports' defaults; `BodyWeightNote` grey 12/16 and heard |
| View | `test/screens/feedback_screen_test.dart`, `test/screens/hold_report_screen_test.dart` (updated) | no per-row weight words; the sentence once inside 운동 분석, under its last row, lined up with the rows; entered 80 and 72.5 and the default 65 |
| View | `test/widgets/tutorial_modes_test.dart` (updated) | the arcade's new line and two-line note, the hold tiles amber, the near arm's edge colour, the screen reader's sentence |
| View | `test/widgets/battle_arena_test.dart`, `test/main_test.dart` (updated, act first, report after) | the arena's idle value is the stage frame; the 캐릭터 선택 save test taps the cell by its label |
| Design | `test/theme/app_theme_test.dart`, `test/design_tokens_test.dart` (updated) | the new `CharacterText` and `LogText` styles; the new files use only tokens |

### Acceptance criteria → tests (SPEC 7 and 12.6; the step is in the local task.md)
- 7.1 Golden → character_idle_rig_test group "the design's values (idle_golden.json)"
- 7.2 Data → 'every character of it has both motions, and they pass …', '물렁범, RepBot and an unknown id have none', 'every eye stays at or under y 56 of the box in every frame, …'
- 7.3 Drawing places → character_figure_test 'a character with an idle motion of its parts makes its …', '물렁범 keeps the W3 motion: …', 'holds still when the device asks for less motion: …'; battle_fx_motion_test group 'the idle motions of the parts (A18 spec 2)'; battle_stage_test 'in the idle pose each character draws its frame of the …'
- 7.4 and 12.6-1 캐릭터 선택 → character_select_screen_test 'a tapped cell changes the preview, the number and the name, …', '이 캐릭터로 하기 saves the pick for the account and goes back', 'the layout and type follow the design (Ui12CharFinal; its cards Ui12CharSel v c)', "each card shows its character's face, …", 'opened while the saved character is still read, …', 'fits a … phone at …× text: …', 'while the saved character is read on a 320 x 640 phone at 1.3× text, …'; no caption line → character_select_screen_test "shows the account's character large, its number and name, …" (the old caption is not found) and the updated character_select_viewmodel_test (`captionOf` removed)
- 7.5 매칭 대기 → matching_screen_test "the account's character stands in the middle of the radar …", 'the character shows at once, before the name is loaded and …'; the online lobby test's radar assertion
- 7.6 and 12.6-2 운동일지 → history_screen_test 'the header says 03 / ARCHIVE, …'; archive_cards_test '운동량 under its card: …', '운동량 legend on a 320 phone inside the page's 20 sides at …', '버티기: calories only, no lifted weight or endurance', 'nothing on this phone in the period: …'; the archive row and chart tests
- 12.6-3 Reports → feedback_screen_test '운동 분석 shows counted reps, calories and lifted weight on the assumed 65 kg …', 'with a body weight, the estimates use it and say so', 'an entered weight with a decimal is named as entered, …'; hold_report_screen_test '운동 분석 without earlier holds: …', 'a given body weight is named'
- 12.6-4 The function → body_weight_note_test group 'bodyWeightSentence (A18 spec 12.4)'
- 12.6-5 Old weight words → the updated expectations above (entered and default cases, one decimal kept)
- 7.7 Tutorial → tutorial_modes_test 'the hold tiles are amber, the rep tiles white (A18 spec 6)' and the wording tests
- 7.8 Tokens → design_tokens_test; app_theme_test
- 7.9 Full run → the results above

#### 2026-12-01 · code at commit `1af7581` (on PR #131 `27ae2a8`) · step A18 `feat/iter5-ui-refresh`, the bar chart's average label and the PR's screenshots
The PR's screenshots are rendered from the branch's widgets by code, not taken on the phone (the user's decision). Rendering 운동일지 showed a defect that the tests and both phone checks had missed. The 경기별 점수 chart drew the newest bar's value (240) on top of its '평균 266' label.
- **Why:** the design `Ui12LogA_All` puts '평균 N' over the dashed mean line at the right, 18 above it. Its example has only two bars, so that place is empty. With more bars the newest one stands at the right end, and when its value is near the mean the two labels overlap. That is common with steady scores.
- **The fix:** the user decided to fix it in this PR. `ArchiveBarPainter.meanLabelRect` keeps the design's place when nothing is in the way. Otherwise the label goes under the line at the right, then over or under it at the left, always inside the chart. If none of these is clear, it stays at the design's place.

I ran these on Windows:

```sh
cd gymrats_app
flutter analyze
flutter test
flutter test test/widgets/archive_chart_test.dart
```

- **Tests on `1af7581`:**
  - `flutter analyze` found no issues.
  - The full `flutter test`: 5989 passed, 0 failed, 11 skipped (the same skips as above).
  - `archive_chart_test.dart`: 18 passed.
  - The drawn test fails when the function always returns the design's place: the label box (258.8, 73.3)–(302, 90.3) lies on the '240' box. The base-line test fails without the base-line rule.
- **Coverage:** not measured on this PC. The numbers come from the PR #131 CI comment "Tests and coverage (GitHub Actions)" on `1af7581` (2026-12-01 21:02 KST, [run 46639112431](https://github.com/snuhcs-course/swpp-2026-project-team-04/actions/runs/46639112431), [comment](https://github.com/snuhcs-course/swpp-2026-project-team-04/pull/131#issuecomment-7309143881)).

  | Component | Frameworks | Target | Actual | Date | Command / Report |
  |---|---|---|---|---|---|
  | Model | flutter_test | 90% | 99.6% (1124/1129) | 12/01 | CI `coverage_per_file.sh` + `coverage_by_layer.py` |
  | ViewModel | flutter_test, fakes | 90% | 98.8% (3211/3249) | 12/01 | same |
  | Service | flutter_test, MockClient, fakes | 85% | 97.7% (5825/5965) | 12/01 | same |
  | View | flutter_test (widget) | 75% | 98.3% (21142/21511) | 12/01 | same |
  | API server | pytest, pytest-django, pytest-cov | 90% | 98% (430 passed; `server/` unchanged) | 12/01 | CI `pytest --cov=accounts --cov=matches --cov=gymrats` |

  - Every target is met; the total is 98.2% (32011/32602).
  - CI's `flutter test` gave 5989 passed, 10 skipped, 0 failed, on the first attempt.
  - The same five files as on `27ae2a8` timed out of the coverage numbers, and they ran in its `flutter test`.
- **Review:** the `reviewer` subagent returned APPROVE with two Minors.
  - The base-line half of the "inside the chart" rule was untested. A test was added.
  - The notes and the PR's numbers had to follow the new HEAD. This entry does that.
- **Screenshots:** the seven screens of the PR body, rendered from the widgets at `1af7581` by a temporary widget test kept outside the repo. They are not phone photos.
  - Rendering: 360 × 780 at pixel ratio 3, scaled to 540 wide, with the app's fonts and light theme.
  - Data: made up, with a body weight of 70 kg. The renders have no status bar.
  - On the hold report, the 변화 chart's '평균 21' sits on '18.2'. That chart is P13's `ArchiveTrendPainter`, which A18 did not change, so it is left as it is.

![캐릭터 선택](../../images/testing/a18-ui-refresh/01-character-select.png) ![매칭 대기](../../images/testing/a18-ui-refresh/02-matching.png) ![운동일지 전체](../../images/testing/a18-ui-refresh/03-archive-all.png) ![운동일지 경기](../../images/testing/a18-ui-refresh/04-archive-matches.png) ![상세 리포트 운동 분석](../../images/testing/a18-ui-refresh/05-match-report.png) ![버티기 리포트 운동 분석](../../images/testing/a18-ui-refresh/06-hold-report.png) ![튜토리얼 게임 소개 2장](../../images/testing/a18-ui-refresh/07-tutorial-modes.png)

*From the left: 캐릭터 선택, 매칭 대기 (online search), 운동일지 전체 (운동량 with the legend and the weight sentence, and 경기별 점수 with the fixed label), 운동일지 경기, the match report's 운동 분석, the hold report's 운동 분석, 튜토리얼 게임 소개 2장.*

| Layer | File | What it covers |
|---|---|---|
| View | `test/widgets/archive_chart_test.dart` (updated) | '평균 N' at the design's place when clear; else under the line at the right, then over and under it at the left; the design's place when none is clear; never above the chart's top or under its base line; drawn with the app's styles: 150, 185, 490, 240 (평균 266) with no overlap, and the design's two bars keep the design's place |

Acceptance criteria → tests (the user's decision to fix the overlap):
- '평균 N' covers no bar and no value → '"평균 N" keeps clear of the bars and their values' group: 'drawn: the newest value near the mean (150, 185, 490, 240: 평균 266) no longer sits on "평균 N"', 'a value on that place moves it under the line at the right; …'
- The design's place is kept when clear → 'with nothing in the way it sits where the design puts it', "drawn: the design's two bars keep the design's place"
- It stays inside the chart → 'a place under the base line is not taken: …', 'a place outside the chart is not taken: …'

#### 2026-12-02 · code at commits `2f74e05` to `cc9861f` (seven commits, on `origin/main` `cd5f3f9`) · step A20 PR 1 `feat/iter5-report-redesign` (리포트 다시 그리기: 게임 리포트, 상세 리포트, 아케이드 버티기 결과 버튼; an Unexpected task approved by the PM 2026-12-01, due 12/4)
The game report and the detailed report are redrawn from the confirmed designs (`RpF0`, `RpF1B` and their boards), and the arcade hold result's report link becomes a full-width button (SPEC 2, 2.1, 3). The PM split the work in two PRs, both A20; this is PR 1. The form analysis screen (SPEC 4) and the hold report (SPEC 5) are PR 2. Calculations, the server, the storage, the scoring rules and the features are unchanged; only the look, the charts' form and the coach line's sentence change.

Commands, in `gymrats_app/` on Windows, without coverage (this PC's rule):

```sh
cd gymrats_app
flutter pub get
flutter analyze
flutter test
flutter test test/widgets/report_parts_test.dart test/widgets/report_charts_test.dart \
  test/services/feedback/report_coach_line_test.dart test/widgets/result_cards_test.dart \
  test/widgets/result_report_test.dart test/screens/result_screen_test.dart \
  test/screens/feedback_screen_test.dart test/screens/hold_stage_screen_test.dart \
  test/viewmodels/feedback_viewmodel_test.dart test/services/feedback/report_metrics_test.dart \
  test/theme/app_theme_test.dart test/design_tokens_test.dart
```

- **Tests on `cc9861f`:**
  - `flutter analyze` found no issues.
  - The full `flutter test`: 6057 passed, 0 failed, 10 skipped (the suite's usual skips; none in this change).
  - Every commit passed `flutter analyze` and the full suite before it was made: `2f74e05` 6005, `4a90f02` 6015, `13f0d1d` 6019, `62d9b39` 6030, `722114f` 6053, `f8f9ef5` 6053, `cc9861f` 6057 passed (0 failed, 10 skipped each). One earlier run on `4a90f02` had one failure that did not repeat on the next full run.
  - No fake was added. The tests use the existing `InMemoryFormReportStore`, `FakeUserRepository` and `FakeFeedbackStatsSource`; no network, server, camera or ML Kit.
- **Coverage:** not measured on this PC. The numbers come from the PR #132 CI comment "Tests and coverage (GitHub Actions)" on `628f5e1` (2026-12-02 03:57 KST, [run 46716968305](https://github.com/snuhcs-course/swpp-2026-project-team-04/actions/runs/46716968305), [comment](https://github.com/snuhcs-course/swpp-2026-project-team-04/pull/132#issuecomment-7321259173)). Its app code is the same as `cc9861f`; `628f5e1` adds only the notes and the screenshots.

  | Component | Frameworks | Target | Actual | Date | Command / Report |
  |---|---|---|---|---|---|
  | Model | flutter_test | 90% | 99.6% (1124/1129) | 12/02 | CI `coverage_per_file.sh` + `coverage_by_layer.py` |
  | ViewModel | flutter_test, fakes | 90% | 98.8% (3211/3249) | 12/02 | same |
  | Service | flutter_test, MockClient, fakes | 85% | 97.7% (5862/6002) | 12/02 | same |
  | View | flutter_test (widget) | 75% | 98.3% (21497/21864) | 12/02 | same |
  | API server | pytest, pytest-django, pytest-cov | 90% | 98% (430 passed; `server/` unchanged) | 12/02 | CI `pytest --cov=accounts --cov=matches --cov=gymrats` |

  - Every target is met; the total is 98.2% (32416/33004).
  - CI's `flutter test` gave 6057 passed, 10 skipped, 0 failed; every required check passed.
  - CI left five files out of the coverage numbers after a 240 s timeout, none of them this change's: `iter5_pose_evaluation_test.dart`, `online_battle_session_test.dart`, `social_signup_screen_test.dart`, `arcade_progress_store_test.dart` and `simulated_player_test.dart`. They ran in its `flutter test`.
  - The run on `3a3678a` was cancelled by the next push; its partial numbers are not used.
- **Review:** the `reviewer` subagent reviewed four phases in two reviewers.
  - Phase 1 (`2f74e05`, shared parts and text styles): run 1 CHANGES_REQUESTED. Major: no Design doc changes entry; the head band cut the date at 320 × 1.3. Minor: a section title's line wrapped at 320 × 1.3, the head band's spacing, the face 2 off, the ink arrow's gap, test gaps. Fixed in `13f0d1d`; run 2 APPROVE.
  - Phase 2 (`4a90f02`, the coach line rules and the highlight kinds): APPROVE with two Minors (the 'REPORT' title at 320 × 1.3 had no test; the screen chose the coach's voice), both fixed in `cc9861f`.
  - Phases 3–4 (`62d9b39`, `722114f`, `f8f9ef5`, the game report and the detailed report): run 1 CHANGES_REQUESTED. Major: seven trend dates overlapped at 320 (the painter cannot throw, so the overflow test could not see it); the top tick did not follow SPEC 3.6 and was not approved. Minor: the colour test let any colour sit on an ink band; the preview card grew when its chips came; decisions missing in the notes. All fixed in `cc9861f`; run 2 (a new reviewer, as the first could not report while its own background run waited) APPROVE with two Minors on the notes (two decision lines out of date, fixed; the first battle's chip row drops once when the read ends, recorded as a decision).
- **Phone check (Woohyun Song, 2026-12-02):** the SPEC 7 items of PR 1 (the list given after the code: a squat battle's game report and detailed report, the way into the form analysis screen, a push-up battle, an arcade hold stage's result button, a past battle from 운동일지, 운동일지's section titles, a large text size). The user reported no problem. The device and build were not named in the report.
- **Found in the screenshots:** a badge line broke inside a word ('없 / 이'). The badge cards now keep words whole as the coach lines do (`f8f9ef5`).
- **Changed existing tests:** only the parts bound to the old look; what they checked (values, words, behaviour) is kept.
  - P14/P15 송현우's tests, under the A20 exception lines (PM approval 12/1): `feedback_screen_test` (the pentagon, the tabs and the average bars are gone, so those checks became the bar rows, the legend and the changes; the date once; the coach line read from its pieces), `result_report_test` (the reps under the scores; the cards' order; the design's report now scrolls; the colour test lets only lime on an ink band), `result_cards_test` (the best chip, the one-row story card, the preview card in place of the link), `result_screen_test` (the reps sentence, the best chip, the story card's line), `feedback_viewmodel_test` (the coach line's expected values follow the new rule), `report_metrics_test` (the highlight kinds added).
  - My own `hold_stage_screen_test` (the link's label, tap and height kept; the full-width white button added).
- **Screenshots:** rendered from the branch's widgets at `cc9861f` by a temporary widget test kept outside the repo (360 wide at pixel ratio 1.5 = 540 px, the app's fonts and light theme, made-up data with a body weight of 70 kg). They are not phone photos and have no status bar. The arcade hold result was drawn again in `628f5e1`: the first capture left out the `Scaffold` that paints the screen's background, so the PNG was transparent there and showed black on GitHub. Every saved PNG is now checked to have no transparent pixel.

![게임 리포트](../../images/testing/a20-report-redesign/game-report.png) ![상세 리포트 위](../../images/testing/a20-report-redesign/detailed-report-top.png) ![상세 리포트 아래](../../images/testing/a20-report-redesign/detailed-report-bottom.png) ![아케이드 버티기 결과](../../images/testing/a20-report-redesign/arcade-hold-result.png)

*From the left: the game report, the detailed report (top and bottom), the arcade hold result.*

| Layer | File | What it covers |
|---|---|---|
| View | `test/widgets/report_parts_test.dart` (new) | signed values with units; the section title (Black Han Sans 22, its line on one line); change chips; the four grade pills (부족 at warning 18 %); stat tiles and tile rows; badge cards (reached and not, keep-all); the ink head band (back pops; date and 'REPORT' whole at 320 × 1.3 in the app's fonts); the score panel (bar width, '—' and no bar, the chip lime or white, none without a mean); the coach bubble; the three wide buttons |
| View | `test/widgets/report_charts_test.dart` (new) | the part rows (fill, colour by grade, mean mark, change words and sentences, hatch when not measured); the legend; the trend chart (top tick by SPEC 3.6, x positions, dots, only the first and this battle written, '평균 N' placement, seven names at 280 × 1.3 not touching); the table (head row, this battle's column) |
| Service | `test/services/feedback/report_coach_line_test.dart` (new) | the design's example; every first sentence (an issue, all counted from 5, else); every 부족 part for squat and push-up; accuracy left out; nothing 부족; weight order; the five endings and an unknown id |
| Service | `test/services/feedback/report_metrics_test.dart` (updated) | each highlight's kind |
| ViewModel | `test/viewmodels/feedback_viewmodel_test.dart` (updated) | the coach line is the rule's pieces; the voice is the played character's, else the mouse |
| View | `test/widgets/result_cards_test.dart`, `test/widgets/result_report_test.dart` (updated) | the score row (60/26/36, 11 squares, the reps under the scores, 인정 only without 무효); the one-row story card and its line with 이/가; the preview card (values, units, chips, '—', opens the report, chips' room while reading, fits 320 × 1.3); the best chip in the latest battles' card or its own card; the cards 12 apart; scrolling and overflow at 320 × 1.3 / 2.0 |
| View | `test/screens/result_screen_test.dart` (updated) | the preview card has the detailed report's own numbers and changes, opens it, is left out without a form report; the chips' room while comparing |
| View | `test/screens/feedback_screen_test.dart` (updated) | the ink head with the date once; the score bar; the section titles; 자세 분석's rows, legend, mean marks and changes, no tabs; the pace section and its icons; 운동 분석's cards and the weight sentence; badge cards; 변화's chart and table; the coach's face, voice and ink button; 320 × 1.3 and 360 × 1.3 / 2.0 |
| View | `test/screens/hold_stage_screen_test.dart` (updated) | the report button is full width and white |
| Design | `test/theme/app_theme_test.dart`, `test/design_tokens_test.dart` (updated) | the eight new styles; the two new files use only tokens |

### Acceptance criteria → tests (SPEC 6, PR 1's part; the step is in the local task.md)
- 6.1 Game report → result_report_test 'the reps go under the scores: …', 'rejected reps not known: only the counted ones', 'under the scores, 12 apart: …', 'a best without the latest battles: its own small card'; result_cards_test 'DETAIL REPORT, the three numbers …', 'without earlier battles: no chips', 'without a form score: "—" and its chip left out', 'the face, "물렁범이 할 말이 4개 있어요" and the two buttons'; result_screen_test 'a battle with a form report: the detailed report's own numbers, and the card opens that report', 'without a form report: no card'
- 6.2 Head → feedback_screen_test 'the date once in the ink head, the form score on its bar and the battle line', 'without a form score: "—" and no bar'; report_parts_test 'score panel (SPEC 3.1)' group
- 6.3 자세 분석 → feedback_screen_test '자세 분석 with earlier battles: …', "each part's pill says …", 'without earlier battles: no legend, mean marks, changes or chips; …'; report_charts_test 'a part of the form as a row (SPEC 3.2)' group
- 6.4 Pace → feedback_screen_test '이번 경기 유형 is its own section: …', 'the pace icon: late', 'the pace icon: steady', 'a round cut short by a KO names its own thirds'
- 6.5 운동 분석 → feedback_screen_test '운동 분석: counted reps, calories and lifted weight …', 'with a body weight, the estimates use it and say so'
- 6.6 Highlights → feedback_screen_test 'highlights as badge cards: …'; report_metrics_test 'highlights: a clean first third, …'
- 6.7 변화 → feedback_screen_test '변화: the chart, then the table …'; report_charts_test 'the trend chart (SPEC 3.6)' group, 'seven names at 280 wide with 1.3x text: …'
- 6.8 코치 한마디 → report_coach_line_test (all); feedback_viewmodel_test "the coach's voice is the played character's; …"; feedback_screen_test "the coach is the played character's face and voice; …", 'the way into the detail is an ink button, announced as one'
- 6.13 Arcade hold result → hold_stage_screen_test 'a clear links to its report; the report opens on top with …' (tap and report kept), 'a fail links to its report too, under its reasons' (full width, white)
- 6.14 Sizes → result_report_test 'at 1.3x on a 320x640 phone nothing overflows', feedback_screen_test '… at 1.3x text on a 320 x 780 phone: …', report_parts_test "at 320 wide with text at 1.3x, in the app's fonts (SPEC 1)" group
- 6.15 → design_tokens_test 'lib/widgets/report_parts.dart uses only design tokens', '… report_charts.dart …'; `flutter analyze` and `flutter test` above

#### 2026-12-02 · code at commits `ec67316` to `0ae8a4d` (thirteen code commits, a merge of PR 1's branch at `38d9b34`, and `main` merged at `f3720c9` after PR 1 merged as `1663bdb`) · step A20 PR 2 `feat/iter5-report-redesign-2` (리포트 다시 그리기: 자세 분석 화면, 버티기 리포트, and two follow-ups to the detailed report from the phone check; the same Unexpected task, local step A20.2)
The form analysis screen (SPEC 4) and the hold report (SPEC 5) are redrawn from the confirmed designs (`RpF2`, `Rp9A`–`Rp12E`, `RpPA`, `RpH`). PR 1 (#132) did the game report and the detailed report. The server, the storage and the game's scoring rules are unchanged; the new values only read what the report already keeps (each counted rep's bottom hip or elbow angle from the stored samples, each rep's depth in time order).

After the user's phone check on 12/2, two decisions of the user changed the detailed report (PR 1's screen), acted on first and reported to the PM and the file's owner after:
- **A part an exercise never measures gets no row** (`06431eb`): a squat always showed 좌우 균형 as 측정 안 됨, because only a push-up's arms are compared. A part the exercise has but did not measure in a round keeps its hatched bar.
- **Tempo is out of the form score and the report** (`3e6fcde`): it scored the mean descent from 0.25 s to 0.6 s, but a squat's descent is timed over the middle half of the way down only, so every squat round on the phone was 부족 and the coach always said to sit down slowly; the game also rewards quick reps. The form score keeps its rule, the weighted mean of the parts measured, so the other parts share it. Each rep's descent is still recorded and stored, and the analyzer still names a fast descent. The score is worked out from the record each time it is shown, so every earlier battle follows the new rule too. Example, run through the code before (`927777d`) and after (`3e6fcde`): a squat record of 20 reps, all counted and all inside the 30 s round (12 in the first half, 8 in the second; depths 1.25 and 1.0 by turns; each 0.34 s down, not under the analyzer's 0.3 s for a fast descent). Its parts are accuracy 1.000, depth 0.833 and late hold 0.667, and before also tempo 0.257. Before: (0.30 × 1.000 + 0.25 × 0.833 + 0.20 × 0.667 + 0.10 × 0.257) / 0.85 = 0.785 → 79. After: (0.30 × 1.000 + 0.25 × 0.833 + 0.20 × 0.667) / 0.75 = 0.856 → 86. Its coach line goes from '20번 모두 인정받았다찍! 다음엔 내려갈 때 조금만 더 천천히 앉아 보자.' to '20번 모두 인정받았다찍! 이 자세 그대로 다음 판도 가 보자.' (A round with a turned-down rep says only that issue, so its line does not change.)

Commands, in `gymrats_app/` on Windows, without coverage (this PC's rule):

```sh
cd gymrats_app
flutter pub get
flutter analyze
flutter test
flutter test test/services/feedback/rep_bottom_angles_test.dart test/widgets/report_figures_test.dart \
  test/widgets/report_charts_test.dart test/screens/feedback_screen_test.dart \
  test/viewmodels/feedback_viewmodel_test.dart test/services/feedback/report_coach_line_test.dart \
  test/services/feedback/hold_metrics_test.dart test/screens/hold_report_screen_test.dart \
  test/widgets/feedback_charts_test.dart test/widgets/feedback_parts_test.dart \
  test/services/feedback/report_metrics_test.dart test/design_tokens_test.dart
```

- **Tests on `0ae8a4d`** (`c0fa3b2`, the fix for the Codex review on PR #133, plus a comment on its known limit; `main` merged in at `f3720c9`):
  - `flutter analyze` found no issues.
  - The full `flutter test`: 6090 passed, 0 failed, 10 skipped (the suite's usual skips; none in this change).
  - Each commit was run in full before it was made: `ec67316` 6066, `088c14f` 6065, `d26992e` 6076, `93e4e60` 6080, `8d7efe4` 6082, `0696a67` 6082, `eec2806` 6083, `06431eb` 6085, `3e6fcde` 6086, `7d3fb3a` 6086, `f3720c9` 6086 (the merge of `main`, no file changed), `c0fa3b2` 6090, `0ae8a4d` 6090 passed (0 failed, 10 skipped each). `4339e02`'s run had 6070 passed and 1 failed: the online battle timer test, which passed 3 of 3 when run alone; no online file is in this change.
  - No fake was added. The tests use the existing `InMemoryHoldRecordStore`, `MemoryCharacterStore` and the report fixtures in `test/widgets/feedback_test_reports.dart`; no network, server, camera or ML Kit.
- **Coverage:** not measured on this PC. From PR #133's CI comment on its final head `8fb4709` (2026-12-02 15:40 KST, [run](https://github.com/snuhcs-course/swpp-2026-project-team-04/actions/runs/46823801914)): `flutter analyze` clean, `flutter test` 6090 passed, 10 skipped, 0 failed; Model 99.6% (1124 / 1129), ViewModel 98.8% (3225 / 3263),
  Service 97.7% (5920 / 6060), View 98.3% (21745 / 22130), total 98.2%, all four targets met; server pytest 430 passed, 98% (target 90%). Not in
  the coverage numbers: `simulated_player_test.dart`, `iter5_pose_evaluation_test.dart`, `social_signup_screen_test.dart`, `arcade_progress_store_test.dart` and `online_battle_session_test.dart` (timed out). Filled 2026-12-03 (A23). The reviewers' per-file runs on the changed files: `rep_bottom_angles.dart` 100%, `report_coach_line.dart` 100%, `feedback_viewmodel.dart` 100%, `hold_metrics.dart` 98.9%, `hold_report_screen.dart` 100% (99.7% before `8d7efe4`), `feedback_screen.dart` 99.8%, `report_parts.dart` 99.6%, `report_charts.dart` 97.0%, `report_figures.dart` 94.6% (its misses are `shouldRepaint` bodies).
- **Review:** the `reviewer` subagent reviewed the four phases in two runs and a re-review, then the notes and images, the 12/2 follow-ups with a re-review, and the branch before the push (each listed below).
  - Phases 5–6 (`ec67316`, `088c14f`, the bottom angles and the form analysis screen): CHANGES_REQUESTED. Major: no PR 2 Design doc changes entry; the left-arm sentence and the elbow's uneven sentence had no test (SPEC 6.11). Minor: the elbow figure's head rose above its box from about 125°; three radii repeated tokens; the note changed a line height; small differences from the boards (fill ends, gaps, baseline); two places ordered the reps. Fixed in `93e4e60`, except Oxanium 400, which the app does not bundle (700 and 800 only), so it would draw the same.
  - Phases 7–8 (`4339e02`, `d26992e`, the hold coach line and the hold report) with the 5–6 fixes: CHANGES_REQUESTED. Major: the first record's words and the rising and trophy badges had no test; no hold test at 320 × 1.3 (SPEC 6.12, 6.14). Minor: the score checked against the code instead of its formula, a check that could not fail, the star pill count, three differences from `RpH`, Design doc credits. All fixed in `8d7efe4`; `RpH`'s gaps, round held spans and the four-point chart's positions now match the board.
  - Re-review of `8d7efe4` and `0696a67` (on exported copies, while the screenshots ran in the worktree): APPROVE. Analyze clean and the full suite 6082/0/10 on both; `hold_report_screen.dart` at 100 % line coverage. Two Minors: no test pinned the held spans' round ends (added in `eec2806`), and two stale references in the local progress notes (fixed).
  - Notes and images (`eec2806`, `15d312c`): APPROVE; five Minors on the notes, fixed in `749a681`.
  - The 12/2 follow-ups (`06431eb`, `3e6fcde`, `de23a78`): CHANGES_REQUESTED. Major: the first score example said its coach line changed, but its record had two turned-down reps, so the line names that issue at both commits. Minor: two 'five axes' comments, the `appliesTo` sentence beyond the user's worded reason (asked; the user kept it), a checklist marked early. Fixed in `7d3fb3a` and `e376084`; re-review APPROVE (6086/0/10, the new example re-run at both commits).
  - The Codex fix (`c0fa3b2`, `de45948`): CHANGES_REQUESTED. Major: the same screen's arm-balance cards can still point another way than the means, and the notes called the finding fixed; Minor: the Prompt Log and the PR body behind. The user chose a known limit; `0ae8a4d` states it in `FormFeedback`'s comment, `02462bd` in the notes; re-review APPROVE (6090/0/10 on an export of `02462bd`).
  - Before the push (`f3720c9`, `29bdfef`): CHANGES_REQUESTED. Major: two prompts the user typed while the agent was working were missing from the Prompt Log (the extractor does not read them); added by hand. Minor: these review lines and the AI notes' commit count. The merge changed no file; analyze clean and 6086/0/10 on an export of `29bdfef`.
- **Codex review on PR #133 (automatic, on `efee8b1`):** one P2 finding: the elbow section's left-right sentence is the analyzer's verdict over every working sample, while the arms' means beside it come from the counted reps' bottom angles, so the two could disagree (a sentence naming the left arm beside a smaller right mean, or beside '—'). Real. Fixed in `c0fa3b2` for the sentence beside the means: it stays the analyzer's (as SPEC 4.5 says, and as the 잘한 점 card and the detailed report's 좌우 균형 use) but is said only when the means as shown agree with it; else it is left out, as when the analyzer cannot tell. Deriving it from the means, as the finding suggested, would have contradicted that card instead. **Known limit (the user's decision, 12/2):** the reviewer showed that the same screen's 고칠 점 '좌우 불균형' row and 잘한 점 '양팔 균형' card, which use the analyzer's whole-movement verdict, can still point another way than the bottom-angle means in a rare round (e.g. '왼팔을 더 굽혔어요' beside '왼팔 평균 90° | 오른팔 평균 60°'). Closing it would change an existing calculation or SPEC 4.5, so it stays as it is and is stated here, in the PR and in the reply to the review.
- **Found in the screenshots:** the angle notes broke inside a word at 360 ('앉을수 / 록', '깊 / 이'). The notes and the good points' lines now keep words whole as the badges do (`0696a67`).
- **Changed existing tests:** only the parts bound to the old look; what they checked (values, words, behaviour) is kept.
  - P13/P14 송현우's tests, under the A20.2 exception lines (PM approval 12/1): `hold_report_screen_test` (the score panel's 'HOLD SCORE'; tile labels read '유지율 92%, 우수' in the shared tile's order with the same values and grades; '오늘' is '이번' as the chart's last name; `_Row` is gone, so the weight sentence is checked under the tile row; badges found by their labels; the coach line from its pieces; the held spans read from the painter's round boxes), `hold_metrics_test` (the coach line in the character's voice; the highlight kinds), `feedback_screen_test` (the depth, hip and elbow line charts became the bars and figures; the split rows' track by its key; the notes found with whole-word joiners), `feedback_viewmodel_test` (one test added for the reps' time order).
  - Under the A20.2 lines of 12/2 (the user's decisions, acted on first): `report_metrics_test` (the tempo test became 'no tempo'; the weighted-mean example is 61 by the new rule, 65 with tempo before; the test that the weights add up to one now lists the four weights, which add up to 0.9 and are divided by the ones measured; tests added for the parts an exercise has and for an earlier battle's score), `feedback_screen_test` (a squat shows no 좌우 균형 and no 템포 row; the hatched-bar test uses a push-up whose arms were not seen, as a squat has no such row now).
  - My own `feedback_charts_test` and `feedback_parts_test` lost the tests of the removed charts and panel; `report_charts_test` and `report_coach_line_test` no longer use 템포.
- **Phone check:** 사용자 폰 확인 통과 (Woohyun Song, 2026-12-02), on a build of `e376084`: the SPEC 7 items of PR 2 and the 12/2 follow-ups (the list given with the follow-ups' report: the form analysis screen for a squat and a push-up, the hold report from an arcade hold stage, 운동일지's past battles and holds, a large text size, and the detailed report without 템포 and, for a squat, without 좌우 균형). The device was not named in the report.
- **Screenshots:** rendered from the branch's widgets at `0696a67`'s code by a temporary widget test kept outside the repo (360 wide at pixel ratio 1.5 = 540 px, the app's fonts and light theme, made-up data close to the boards' numbers, body weight 70 kg, the seal as the picked character). They are not phone photos and have no status bar. Each long screen is cut at the grey gap nearest its middle. Every saved PNG was checked to have no transparent pixel, and each was looked at against its board.

![자세 분석 스쿼트 위](../../images/testing/a20-report-redesign/form-analysis-squat-top.png) ![자세 분석 스쿼트 아래](../../images/testing/a20-report-redesign/form-analysis-squat-bottom.png) ![자세 분석 푸시업 위](../../images/testing/a20-report-redesign/form-analysis-pushup-top.png) ![자세 분석 푸시업 아래](../../images/testing/a20-report-redesign/form-analysis-pushup-bottom.png) ![버티기 리포트 위](../../images/testing/a20-report-redesign/hold-report-top.png) ![버티기 리포트 아래](../../images/testing/a20-report-redesign/hold-report-bottom.png)

*From the left: the form analysis screen for a squat (top and bottom) and a push-up (top and bottom), the hold report (top and bottom).*

![상세 리포트 위 스쿼트](../../images/testing/a20-report-redesign/detailed-report-squat-top.png)

*The detailed report's top for a squat at `3e6fcde`, with PR 1's capture data: 자세 분석 has 깊이, 정확도 and 후반 유지력, no 템포 and no 좌우 균형 (compare PR 1's `detailed-report-top.png`). Rendered and checked as the others.*

| Layer | File | What it covers |
|---|---|---|
| Service | `test/services/feedback/rep_bottom_angles_test.dart` (new) | the analyzer's left-right verdict agrees with the shown means or is not said (both shown, the named arm the more bent, 'even' at most 15° apart, in whole degrees; an arm '—'); each rep's window (after the previous rep, up to and with its own); each counted rep's least hip angle, reps without a value left out; fewer than three: none; alike up to a 30° spread; the elbow from both arms' least values or one arm, each arm's mean (none under three); the view model's hip and elbow ranges and the deepest counted rep's place |
| Service | `test/services/feedback/report_metrics_test.dart` (updated) | tempo taken out: a rep's descent makes no part and leaves the score; the four weights, divided by the ones measured; the parts an exercise has (a squat no 좌우 균형); the weighted mean by the new rule; a battle kept from before 12/2 scored by the same rule in its mean and trend |
| Service | `test/services/feedback/report_coach_line_test.dart` (updated) | the hold report's four sentences (SPEC 5.6) with their marks; the characters' endings; the second sentence without a tempo branch |
| Service | `test/services/feedback/hold_metrics_test.dart` (updated) | the coach line in the character's voice; each highlight's kind |
| ViewModel | `test/viewmodels/feedback_viewmodel_test.dart` (updated) | the reps in time order with their depth and count; the deepest counted rep numbered by that order |
| View | `test/widgets/report_figures_test.dart` (new) | the hip figure's legs, torso, dotted reps, wedge and label against `Rp12E`; the elbow figure's hand, shoulder, elbow, dotted upper arms and label against `RpPA`; a wide mean angle shrinks the person so the head stays in the box; scaling to its width; the three numbers; the dotted legend |
| View | `test/widgets/report_charts_test.dart` (updated) | the 10초 구간 rows (green then amber, 1.1 headroom, the fill's round end, the legend); the depth bars (top tick by 0.5, the rep names, colours, mean line, label); the trend chart with seconds as doubles; three or four points from 70 |
| View | `test/screens/feedback_screen_test.dart` (updated) | a squat's 자세 분석 without 좌우 균형 and 템포; a push-up whose arms were not seen keeps 좌우 균형 as 측정 안 됨; the left-right sentence left out when the shown means disagree with it; 잘한 점 cards; 무효 사유 and the split rows; 깊이 / 앉은 깊이 bars, mean and deepest rep, the verdict; #59's report gets its bars; the hip figure, its verdicts at 30° and its spoken words; the elbow figure, each arm's mean, the three left-right sentences, the uneven sentence, one arm seen; nothing judged; 320 × 1.3 |
| View | `test/screens/hold_report_screen_test.dart` (updated) | the ink head, HOLD SCORE and its bar and chip; the time line (colours, each held span's round ends, the pause, star pills and their count, warning tick), its legend; the cards with grade pills; the most frequent warning; two exercise cards and the weight sentence; badges with shield, rising, trophy and the grey next star; the first record's words; 변화 with '이번', seconds and one decimal; the coach bubble with the picked character or the mouse; 360 × 1.3 / 2.0 and 320 × 1.3 |
| View | `test/widgets/feedback_charts_test.dart`, `test/widgets/feedback_parts_test.dart` (updated) | the removed charts' and panel's tests taken out |
| Design | `test/design_tokens_test.dart` (updated) | `report_figures.dart` uses only tokens |

### Acceptance criteria → tests (SPEC 6, PR 2's part; the step is in the local task.md)
- 6.9 자세 분석 화면 → feedback_screen_test '잘한 점 as cards: …', '무효 사유 counts each reason; the parts as rows, …', 'a push-up: 깊이 per shoulder width as a bar per rep, …', 'reps with a depth but no samples over time still get their bars: …', 'nothing judged and nothing seen: …'; report_charts_test '10초 구간 rows (SPEC 4.2)' and 'the depth bars (SPEC 4.3)' groups
- 6.10 엉덩이 각도 → rep_bottom_angles_test 'windows (SPEC 4.4)' and 'the hip (SPEC 4.4)' groups; feedback_screen_test 'a squat is titled 앉은 깊이 and shows its hip angle as the figure, …', 'hip angles that differ by more than 30°: …'; report_figures_test "the hip figure, against the design's drawing (Rp12E)"
- 6.11 팔꿈치 각도 → rep_bottom_angles_test 'the elbow (SPEC 4.5)' group and "the analyzer's left-right verdict beside the arms' means (PR #133 review)" group; feedback_screen_test "the left-right sentence is left out when the arms' shown means disagree with it (PR #133 review)"; feedback_screen_test 'the elbow line: …' (three sentences), 'elbow angles that differ by more than 30°: …', 'one arm seen: …'; report_figures_test "the elbow figure, against the design's drawing (RpPA)"
- 6.12 버티기 리포트 → hold_report_screen_test 'REPORT and the date once on ink, …', '자세 분석: the time line, …', 'A20 spec 5.2: …', "a star's pill stays inside the bar at its end", 'the legend: …', '운동 분석 without earlier holds: …', '성과 as badge cards: …', 'a first record with every star and no clean start has no badge: …', 'with earlier holds: …', 'the coach is the character picked now', "each held span rounds its own ends, as RpH's rx 6"; report_coach_line_test 'the hold report (SPEC 5.6)' group; hold_metrics_test "each reached line's kind, for its badge (A20 spec 5.4)"; 운동일지's `ArchiveSectionTitle` unchanged (no archive file in this change) → archive_cards_test 'a section is white; its title is a header with its detail'
- 6.14 Sizes → feedback_screen_test '${exercise.name} at ${scale}x text on a ${width.round()} x 780 phone: nothing overflows on the report or the detail' (push-up and squat at 320 × 1.3, 360 × 1.3 and 2.0); hold_report_screen_test 'fits a ${width.round()} x 780 phone at ${scale}x text' (320 × 1.3, 360 × 1.3 and 2.0)
- 6.15 → design_tokens_test '$path uses only design tokens' for `lib/widgets/report_figures.dart`; `flutter analyze` and `flutter test` above
- 12/2 decision, no row for a part an exercise never measures → feedback_screen_test "each part's pill says 우수 · 표준 · 부족; a squat has no 좌우 균형 row and no part is 템포 (12/2, the user)", 'a push-up whose arms were not seen: 좌우 균형 stays, 측정 안 됨 on a hatched bar', 'a part not measured is a hatched bar with no fill, not a bar at 0'; report_metrics_test 'which axes an exercise has: a squat no 좌우 균형 (12/2)'
- 12/2 decision, tempo out of the report and the form score → report_metrics_test "no tempo (taken out 12/2): a rep's descent makes no axis and does not move the score", 'is the weighted mean of the axes, out of 100', "the weights stay 0.30, 0.25, 0.20 and 0.15 (tempo's 0.10 taken out 12/2); the score divides by the measured ones", 'a battle kept from before 12/2 is scored by the same rule when shown again: …'; report_coach_line_test "24 counted, none turned down, depth 부족 (the design's example had tempo, taken out 12/2)", 'the largest weight wins: depth, then late hold, then balance (tempo taken out 12/2)'

#### 2026-12-03 · code at commits `cfe1dd4` to `1937245` (four code commits, on `origin/main` `7070e24`) · step A23 `feat/iter5-coach-previous` (이야기 듣기 '이전'; assigned by the PM 12/2, scope corrected 12/3)
The coach talk ('이야기 듣기') only went forward. The PM's first wording was a back button to the game report; the PM corrected it on 12/3 at 0:59: '이전' shows the character's line just before, '다음' keeps its behaviour, and '이전' cannot be pressed on the first line. Spec: the local `a23-a24/SPEC.md` v1.1, sections 0–3 and 8–11, with the designs `A23R3f`, `A23R3`, `A23R3q`, `A23R3qa`, `A23R3e`. The server, the API, the storage format, the score rules and the goal saving rules are unchanged.

- **View model** (`cfe1dd4`): `CoachViewModel.back()` goes to the page before, shown whole (a typing line stops); from the question to the last line of the talk, also when the talk opened at the question; from the end to the page it ended on. A goal already picked (or 사양할래) stays, so its question keeps the choices shut, shows the next mark, goes on to its answer and saves nothing again. After 건너뛰기 from the question, the end goes back to the question with its choices open. `CoachState.canGoBack` and `canGoNext` tell the screen which buttons can be pressed.
- **Screen** (`24b724e`, `db93ca5`, `1937245`): ‹ and › beside the dots (40 circles; grey `border` edge and `inactive` arrow when off), 14 under the box, 18 from the dots, the hint 4 under them; a 52 × 52 ‹ at the left of the end row, 8 apart. The end buttons have 8 at their sides so 상세 리포트로 fits whole at 360 wide (found in the screenshots, `db93ca5`).
- **The user's decision 12/3:** ‹ and › are drawn at 40 but tap in 48 squares, which do not reach the dialog box; 건너뛰기 keeps its 44 pill but taps in 48. The coach screen tests check `meetsGuideline(androidTapTargetGuideline)` on every kind of page (사용자 결정 12/3).
- **Own choice:** `CoachStage.onBack` is optional (null leaves both ‹ off), so `test/widgets/coach_parts_test.dart`, which builds a stage and is outside A23's files, needs no change.

Commands, in `gymrats_app/` on Windows, without coverage (this PC's rule):

```sh
cd gymrats_app
flutter pub get
flutter analyze
flutter test
flutter test test/viewmodels/coach_viewmodel_test.dart test/screens/coach_screen_test.dart \
  test/widgets/coach_parts_test.dart test/screens/result_screen_test.dart test/design_tokens_test.dart
```

- **Tests on `1937245`** (`2007fde` adds one assertion; `coach_screen_test` 32 / 0 on it):
  - `flutter analyze` found no issues.
  - The full `flutter test`: 6114 passed, 0 failed, 10 skipped (the suite's usual skips; none in this change). This PC also has an ignored local capture tool from A12 (`test/widgets/tutorial_zzdebug_test.dart`, never committed) that adds one more skip to a local run; it is not counted here.
  - Before the first two commits (both changes in the tree) the full suite was 6113 / 0 / 10, and the five files above 293 / 0. Before `db93ca5`, `coach_screen_test` (31 passed); before `1937245`, `coach_screen_test`, `coach_parts_test` and `design_tokens_test` (156 passed).
  - No fake was added. The view model test counts goal writes with its existing `_Store` (a `MemoryGoalStore`, one counter added); no network, server, camera or ML Kit.
- **Coverage:** not measured on this PC. From PR #135's CI comment "Tests and coverage (GitHub Actions)" on `bde8050` (2026-12-03 03:56 KST, [run 46942150104](https://github.com/snuhcs-course/swpp-2026-project-team-04/actions/runs/46942150104), [comment](https://github.com/snuhcs-course/swpp-2026-project-team-04/pull/135#issuecomment-7355377408)): `flutter analyze` clean, `flutter test` 6139 passed, 10 skipped, 0 failed; Model 99.6% (1124 / 1129), ViewModel 98.8% (3234 / 3272), Service 97.7% (5931 / 6071), View 98.3% (21815 / 22198), total 98.2%, all four targets met; server pytest 430 passed, 98% (target 90%; server unchanged). Not in the coverage numbers: `simulated_player_test.dart`, `iter5_pose_evaluation_test.dart`, `social_signup_screen_test.dart`, `arcade_progress_store_test.dart` and `online_battle_session_test.dart` (timed out; none is this PR's). `bde8050` holds all of this step's code, the phone-check fixes included; the commit after it changes only these notes. The automatic Codex review on `bde8050` finished with no findings.
- **Review:** the `reviewer` subagent reviewed the code (`cfe1dd4`, `24b724e`): APPROVE, two Minors, both fixed in `1937245`: the end row's ‹ kept an ink edge when it could not be pressed (now `border` and `inactive`, with a test), and a test comment claimed more than its tap showed. A second review of `db93ca5` to `64e93de` (the fixes, the TODOs, these notes and the images): CHANGES_REQUESTED. Major: this entry named the spec by a folder path that the post-push word check flags (now `a23-a24/SPEC.md`); Minor: the stage-without-`onBack` test did not assert that it reached the end (`2007fde`). It checked every copied CI value against the five PRs' comments and every cited test name. Its full run had three online timing tests fail (`battle_telemetry_test`, `online_battle_session_test`, `online_battle_integration_test`, none in this change); alone they passed 114 / 114.
- **Found in the screenshots:** the icons drew as squares (the capture had not loaded the icon font; a capture fix only), and 상세 리포트로 had 84 of the 113 it needs beside the new ‹ and shrank to 74 % (`db93ca5`, with a test that it fits whole at 360).
- **Changed existing tests:** one assertion in my own `coach_screen_test`: '다음' is now the name of the dialog box and of ›, so the test checks the box's '다음' inside the box. The dialog box, 건너뛰기, choosing, end button and reduced motion tests pass unchanged.
- **Phone check:** 사용자 폰 확인 통과 (Woohyun Song, 2026-12-03 about 2:34, Galaxy S26+, a release build, the cable out): SPEC 8 items 1–6 all as described. The minor problems the user found during the check were fixed after it (the entry below).
- **Screenshots:** rendered from the branch's widgets at `1937245`'s code by a temporary capture test kept outside the repo (the real `CoachScreen` and `CoachViewModel` at 360 × 780, pixel ratio 3, shrunk to 540 wide; the app's fonts and the Material icon font, light theme; the design's squat battle with 18 counted, 물렁범; all opaque, each checked against its design).

![첫 대사](../../images/testing/a23-coach-previous/1-first-line.png) ![가운데 대사](../../images/testing/a23-coach-previous/2-middle-line.png) ![미션 질문](../../images/testing/a23-coach-previous/3-question.png) ![고른 뒤 돌아온 질문](../../images/testing/a23-coach-previous/4-question-after-choice.png) ![이야기가 끝난 뒤](../../images/testing/a23-coach-previous/5-end.png)

*From the left, as `A23R3f`, `A23R3`, `A23R3q`, `A23R3qa`, `A23R3e`: the first line (‹ off), a middle line (both on), the question before a choice (› off), the question after a choice reached with ‹ (choices shut, the next mark, 대화창을 누르면 다음으로), and the end with ‹ at the left.*

| Layer | File | What it covers |
|---|---|---|
| ViewModel | `test/viewmodels/coach_viewmodel_test.dart` (updated) | the first line (이전 does nothing); back to the first line shown whole, going on types again; back while typing; from the question to the last line, also when opened at the question; the open question's 다음 only while it types; back to an answered question (choices shut, the choice kept, 다음 to its answer, no second write or clear), also for 사양할래; after the end to the answer, or after 건너뛰기 to the open question where a goal can still be picked; 다음 while the end types; `canGoBack` and `canGoNext` on every page forward and back; before loading; reduced motion |
| View | `test/screens/coach_screen_test.dart` (updated) | ‹ off and › on at the first line, both on in the middle, names 이전 and 다음 with their enabled state and colours; 40 circles in 48 squares, 18, 14 and 4, no square on the box; ‹ shows the line before; › off on the open question once it is out; the answered question's next mark, hint and › to the answer; the end row's ‹ (52, 8 apart, 상세 리포트로 whole) bringing back the dots and 건너뛰기; a stage without `onBack`; the tap target guideline on every kind of page; 건너뛰기's 44 pill in a 48 tap area; every page going back fits at 360 × 780 at 1x and 1.5x text; the box's '다음' (one assertion updated) |

### Acceptance criteria → tests (SPEC 1–3; the step is in the local SPEC)
- 1.1 First line → coach_viewmodel_test 'the first line: 이전 does nothing; 다음 shows the line, then goes on'; coach_screen_test 'the first line: ‹ off, › on; the middle: both on; their names 이전 and 다음'
- 1.1 Second line to the end of the talk, shown whole; forward types again → coach_viewmodel_test 'the second line: back to the first, shown whole; going on types the next line again'; coach_screen_test '‹ shows the line before, whole'
- 1.1 While typing → coach_viewmodel_test 'while a line types, 이전 stops it and goes back'
- 1.1 At the question (also opened with 건너뛰기 on the result) → coach_viewmodel_test 'at the question: back to the last line of the talk, also when the talk opened at the question'
- 1.1 Back to the question after a choice (choices shut, ▼, › to the answer, no second save) → coach_viewmodel_test 'back to the question after a choice: …', '사양할래 stays too'; coach_screen_test 'back to the question after a choice: its choices shut, the next mark, 대화창을 누르면 다음으로; › goes to the answer'
- 1.1 After the end (the answer, or the open question after 건너뛰기) → coach_viewmodel_test 'after the end: back to the answer, not ended, shown whole', 'after 건너뛰기 from the question: back to the question, its choices open, a goal can still be picked'; coach_screen_test 'the end: ‹ at the left of the buttons, 52 square, 8 apart; it brings back the dots and 건너뛰기'
- 1.1 Reduced motion → coach_viewmodel_test 'reduced motion: the same, every page whole'
- 1.2 다음 unchanged; the open question's › off once out → coach_viewmodel_test 'the question before a choice: 다음 only while it types', 'while the end types, 다음 shows it whole; 이전 goes back'; coach_screen_test 'the question before a choice: › on while it types, off once it is out'; the existing typing, 건너뛰기 and ending tests
- 1.3 `canGoBack`, `canGoNext` → coach_viewmodel_test 'every page, forward and back: …', 'before loading neither does anything'
- 2 Sizes, colours, names, hint, end row → coach_screen_test 'the row: 40 circles in 48 squares, 18 from the dots, 14 under the box, the hint 4 under them; no square on the box', 'the first line: …', 'the end: …', 'a stage without onBack: both ‹ off and grey, also at the end'
- 2 / 3.2 360 × 780 and 1.5x text → coach_screen_test '360x780 at 1x text: every page going back fits, the hint on the screen', '360x780 at 1.5x text: …'; the existing 'every page fits …' tests
- The user's decision 12/3 (48 tap areas) → coach_screen_test 'every page meets the Android tap target guideline: ‹ ›, 건너뛰기 and the end row (the user's decision 12/3)', "건너뛰기: still a 44 pill, but 48 to tap (the user's decision 12/3)"
- 3.4–3.5 → no new file (`design_tokens_test` passes for the changed files); `flutter analyze` and `flutter test` above

#### 2026-12-03 · phone-check fixes at commits `a9d2398` to `dd688e1` (five fixes and one test commit, after `8b558ae`) · step A23 `feat/iter5-coach-previous` (the same PR; the user's three fixes after the phone check, 선조치 후보고 12/3)
The user found three minor problems during the phone check and asked for them in the A23 PR, each in its own commit. The server, the API, the storage format, the score rules and the goal saving rules are unchanged; `form_analyzer.dart` (박진영, 송현우) and the report screen's '-요' sentences are unchanged.

- **Pace card zeros** (`a9d2398`, `coach_graphics.dart`): a slice's count sat on the foot when it had no rep, and the '평소' dashes crossed it. Each count now sits on the higher of its bar and 3 over the dashes; a slice with no rep keeps a 3 high grey (`chartBar`) floor, never marked; the rep height shrinks until every count fits.
- **The coach's fixes in 반말** (`61d99df`, `coach_script.dart`, `report_coach_line.dart`): the coach talked in 반말 but read the analyzer's '-요' fix. `CoachFix` holds the coach's sentences per issue code (the user's seven; depth loss per exercise; the eleven turned-down reasons as 반말 versions of the analyzer's, proposed in the plan report), used by the talk's fix page and the detailed report's 코치 한마디. `CoachVoice.command` puts the ending after an order in '-라' as `exclaim` does after '-다': 끝말 규칙을 '-라' 명령형까지 넓힘(사용자 결정 12/3). A code missing from the table keeps the analyzer's fix.
  - kneesDown and hand_width differ from the analyzer's beyond their ending (the user's decisions 12/3): two sentences put the ending twice and, after '하나만 고치면 된다범!' in 코치 한마디, three times in a row, so each is one sentence: '무릎을 펴고 발끝으로 버티고, 힘들면 횟수를 줄여라범!' (`f60a863`) and '어깨에 부담이 가지 않게 손을 어깨너비보다 조금만 넓게 짚어라범!' (`dd688e1`, in place of the user's first two sentences). Every fix is now one order with the ending once, and the table holds one sentence per code.
- **변화 table names** (`0475155`, `report_charts.dart`): with six battles '자세 점수' and '경기 시간' broke mid-word. The name column grows to the widest name, up to 30 % of the table, and a name wider still shrinks a little on one line; the cells keep one shared width, so the columns line up. The table is `ReportTrendTable` in my A20 file, not `feedback_screen.dart`.
- **Changed existing tests:**
  - `coach_script_test`: three expectations of the '-요' fix now expect the coach's sentence.
  - The A9 ending rule test now allows '-라' and, in a fix of two sentences, one ending a sentence.
  - `test/screens/feedback_screen_test.dart` (P14 송현우's file; exception line): 'the coach line is how to fix the first issue' now ends with the coach's sentence, plus one line that pins it. The test still checks that the line names the issue and ends with how to fix it.
- **Tests on `0475155`:**
  - `flutter analyze` found no issues.
  - The full `flutter test`: 6138 passed, 0 failed, 10 skipped (plus the ignored local capture file's one).
  - The new table tests fail on the code before the fix (12 of 12).
  - `ddad0b3` adds the reviewer's Minor: a zero slice in the marked part stays grey. It fails with the guard taken out; `coach_graphics_test` 25 passed.
  - `f60a863` (kneesDown): `flutter analyze` clean; the feedback service tests, `feedback_screen_test`, `coach_screen_test` and `coach_viewmodel_test` 384 passed. Its three new or changed checks fail with the two sentences back.
  - On `dd688e1` (hand_width; the final code): `flutter analyze` found no issues; the full `flutter test`: 6139 passed, 0 failed, 10 skipped (plus the ignored local capture file's one).
- **Review:** the `reviewer` subagent: APPROVE, one Minor (no test kept the floor grey in the marked part), fixed in `ddad0b3`.
- **Phone re-check:** 사용자 폰 재확인 통과 (Woohyun Song, 2026-12-03 about 3:20, Galaxy S26+, the cable out, a build of `e72e552`): the pace card's 0 slice, the talk's fix line, 코치 한마디 (자세 분석 자세히 보기's '-요' sentences unchanged) and 변화 on one line. kneesDown's and hand_width's joined sentences came after that build (`f60a863`, `dd688e1`) and are checked by the tests only.
- **Screenshots:** rendered from the branch's widgets as before (360 wide, pixel ratio 3, shrunk to 540 wide, the app's fonts with the headline font, opaque). The pace page and the fix page come from a 10.8 s squat with nothing counted in the first 1.8 s and two too shallow; the report parts come from a push-up with depth loss and five earlier battles, 물렁범.

![0회인 칸](../../images/testing/a23-coach-previous/6-pace-zero.png) ![고칠 점 대사](../../images/testing/a23-coach-previous/7-coach-fix.png) ![변화 표](../../images/testing/a23-coach-previous/8-trend.png) ![코치 한마디](../../images/testing/a23-coach-previous/9-coach-line.png)

*From the left: the pace page with a 0 over the dashes and its grey floor; the fix page ('…앉아라범!'); 변화 with six battles, the names on one line; 코치 한마디 ('…내려가라범!').*

| Layer | File | What it covers |
|---|---|---|
| View | `test/widgets/coach_graphics_test.dart` (updated) | a zero slice: a 3 high grey floor, its 0 over the dashes; dashes a little over a bar lift its count, a bar over the dashes keeps it; at 1x, 1.3x and 1.5x text every count clear of the dashes and inside, zero floors grey also in the marked part; the placement rule |
| Service | `test/services/feedback/coach_script_test.dart` (updated) | `command` and its assertion; every analyzer code (read from its source) and every turned-down reason in the table, one order in '-라' per code without '요' or a second sentence; a code missing from the table keeps the fix, no fix says nothing; 5 characters × the seven issues on the talk's fix page; every turned-down reason in every voice as one sentence with the ending once, kneesDown word for word; the ending rule over every branch |
| Service | `test/services/feedback/report_coach_line_test.dart` (updated) | 5 characters × the seven issues in 코치 한마디: the user's sentences, no '-요', the ending after each sentence; kneesDown in every voice: one fix sentence, the ending twice in the whole line |
| View | `test/widgets/report_charts_test.dart` (updated) | 360 and 380 wide, 1x and 1.3x text, 2, 6 and 7 battles: each name on one line before the first cell, not shrunk at 1x, the columns centred alike |
| View | `test/screens/feedback_screen_test.dart` (updated, P14's file) | the coach line ends with the coach's sentence for the issue (kneesDown's joined sentence) |

### Acceptance criteria → tests (the user's phone-check fixes, 12/3)
- 1 The count never meets the dashes; a 0 keeps a 3 high grey floor → coach_graphics_test 'a slice with no rep: a 3 high grey floor, its 0 over the dashes', 'dashes a little over a bar lift its count; a bar over the dashes keeps its count on it', 'at ${scale}x text, high dashes and many reps: every count clear and inside', 'the rule: …'
- 2 The coach's sentences in 반말 with the ending, the talk and 코치 한마디 → coach_script_test "the seven issues on the talk's fix page, for every character: …", 'every turned-down reason, for every character: …'; report_coach_line_test 'the seven issues, for every character: …', 'knees on the floor, for every character: one fix sentence, the ending twice in the whole line'; feedback_screen_test 'the coach line is how to fix the first issue'
- 2 The ending after '-라' → coach_script_test `command puts each character's ending and "!" after an order in "~라", and fails on anything else`, 'every line of every branch, for every character: …'
- 2 Every existing code in the table; a missing code keeps the fix → coach_script_test "every issue code the analyzer gives has the coach's sentences, …", "a code not in the table keeps the analyzer's fix; no fix says nothing"
- 3 The names on one line, the columns aligned, at 360 × 780, 380 wide and 1.3x → report_charts_test "the trend table's names on one line (phone check 12/3)"

#### 2026-12-03 · code at commits `9271eb7`, `dce895b` and `fa4993f` (on `origin/main` `7070e24`) · step A24 `feat/iter5-tutorial-archive` (튜토리얼 운동일지 장, assigned by the PM 2026-12-02, due 12/4)
The tutorial gets a last page, after the squat report, about where the past battles are kept: '지난 판은 운동일지에서' / '홈에서 운동일지를 누르면 다시 볼 수 있어요.', over a picture of home with its 운동일지 row marked and the journal's 전체 and 경기 tabs (design `A24S`). The PM's card asked to put it in an existing page if possible; the user chose a new page after comparing drafts, so the report page keeps its picture and words. The server, the storage and the game's rules are unchanged.

- **The page:** a new `TutorialStep.archive` told for no exercise, appended after both exercises and counted as its own group (운동일지, one dot); the 게임 소개 pages stay 1 / 2 and 2 / 2. Its picture keeps the exercises' 316 × 248 board, so with the first run's hint its words stay above the dots at 360 × 780. The squat report now says 다음; 완료 and the first run's hint move to the new page.
- **The picture:** three phones of the game page's frame (`TutorialScreenshot`, now with a width value, 102 here; 130 by default), each the app's own screen drawn from fixed sample data, held still, untappable, with no store, network or Provider. Home's profile chip and title and the journal's header are private to their screens, so they are drawn with the same tokens (those files untouched). The frame's 12 corners and the game page's tags are the user's decision of 12/3 (원본과 다름, 게임 소개 1장의 부품을 따름).
- **Telemetry (P17):** `pages_total` is 24 from this build; the first 23 pages keep their `last_page` numbers; `completed` comes only from 완료 on the new last page, so closing on the squat report is now `skipped` with `last_page` 23.

Commands, in `gymrats_app/` on Windows:

```sh
cd gymrats_app
flutter pub get
flutter analyze
flutter test
flutter test test/models/tutorial_page_test.dart test/viewmodels/tutorial_viewmodel_test.dart \
  test/widgets/help_rules_test.dart test/widgets/help_pictures_test.dart \
  test/screens/help_screen_test.dart test/widgets/tutorial_archive_test.dart \
  test/widgets/tutorial_welcome_test.dart test/design_tokens_test.dart
# the changed files' coverage (this PC cannot run the whole suite with --coverage)
flutter test --coverage test/models/tutorial_page_test.dart test/viewmodels/tutorial_viewmodel_test.dart \
  test/widgets/help_rules_test.dart test/widgets/help_pictures_test.dart \
  test/screens/help_screen_test.dart test/widgets/tutorial_archive_test.dart test/widgets/tutorial_welcome_test.dart
```

- **Tests:**
  - `flutter analyze` found no issues.
  - The full `flutter test` on `dce895b`: 6112 passed, 0 failed, 10 skipped (the suite's usual skips; none in this change); `9271eb7` alone: 6102 passed, 0 failed, 10 skipped.
  - On `fa4993f` (one test that could not fail removed, review run 1): two full runs each had real-time failures in `test/services/online/online_battle_integration_test.dart` (P12's setup-time group, not changed here), the second 6108 passed, 3 failed, 10 skipped, one reading "Expected: 2400–2750, Actual: 2293" (a measured time outside its window). Another worktree's build ran on this PC at the time. That file alone: 84 passed, 0 failed. A third full run: 6111 passed, 0 failed, 10 skipped.
  - Reviewer subagent: run 1 CHANGES_REQUESTED on `dce895b` (a missing design-doc-changes record; a test that could not fail, removed in `fa4993f`), run 2 APPROVE on `fa4993f`.
  - No fake was added: the picture needs none, and the help screen's telemetry tests use the existing in-memory `Telemetry`.
- **Coverage of the changed files** (the run above, 2026-12-03): `tutorial_page.dart` 100%, `tutorial_viewmodel.dart` 100%, `help_rules.dart` 100%, `help_pictures.dart` 100%, `help_screen.dart` 99.5%, `tutorial_archive.dart` 99.0% (the empty tap callback's body and the switch's default), `tutorial_welcome.dart` 97.7% (unchanged lines). Per layer, not measured on this PC: from PR #136's last CI comment "Tests and coverage (GitHub Actions)" on its final head `740f043` (this step's code with `main` merged, A23 included; 2026-12-03 12:31 KST, [run 47025859246](https://github.com/snuhcs-course/swpp-2026-project-team-04/actions/runs/47025859246), [comment](https://github.com/snuhcs-course/swpp-2026-project-team-04/pull/136#issuecomment-7356690080)): `flutter analyze` clean, `flutter test` 6164 passed, 10 skipped, 0 failed; Model 99.6% (1124 / 1129), ViewModel 98.8% (3238 / 3276), Service 97.7% (5931 / 6071), View 98.3% (22036 / 22420), total 98.2%, all four targets met; server pytest 430 passed, 98% (target 90%; server unchanged). Not in the coverage numbers: `simulated_player_test.dart`, `iter5_pose_evaluation_test.dart`, `social_signup_screen_test.dart`, `arcade_progress_store_test.dart` and `online_battle_session_test.dart` (timed out; none is this step's). Filled in after the merge, with A25's PR #137.
- **Changed existing tests:** only where the 24th page changed what they expect; what they checked is kept.
  - P17 송현우's `tutorial_viewmodel_test`, under the A24 exception line (선조치 후보고): 23 pages became 24 (22 became 23 with Average off), the last page is the 운동일지 page, `positionOf(23)` is (1, 1), `pages_total` is 24; one case added (closing on the squat report is skipped at 23).
  - My own: `tutorial_page_test` (the step list ends with `archive`), `help_rules_test` (the last title, `sectionName` now takes the page, the design table has 24 rows), `help_screen_test` (the walk-through counts each page in its section; the label and dot checks look outside the picture, which has its own 운동일지 words and tab segments).
- **Phone check:** 사용자 폰 확인 통과 (Woohyun Song, 2026-12-03 about 2:55, Galaxy S26+, cable unplugged), on a build of the code at `fa4993f`: the tutorial from home's '?' to its last page, 다음 on the squat report page, 완료 on the 운동일지 page (SPEC 8's A24 items). The first run is checked by tests only, since the phone would need its app data cleared.
- **Screenshots:** rendered from the branch's widgets at `dce895b` by a temporary widget test kept outside the repo (360 × 780 at pixel ratio 1.5 = 540 × 1170 px, the app's fonts and light theme, the picture's fixed sample data). They are not phone photos and have no status bar. Every saved PNG was checked to have no transparent pixel, and each was looked at against its board (`A24S`, `A24Sf`, `A24N`): the page's words, one dot, both tabs off, 완료; the hint without 건너뛰기 on the first run; 스쿼트 10 / 10 with 다음. Not changed here: 완료 shows the app's arrow where the boards draw a check (the current last page does the same), and the home phone's 환경설정 row sits partly under the 홈 tag because no navigation bar is drawn.

![운동일지 장](../../images/testing/a24-tutorial-archive/01-archive-page.png) ![운동일지 장, 첫 실행](../../images/testing/a24-tutorial-archive/02-archive-page-first-run.png) ![스쿼트 리포트 장의 다음](../../images/testing/a24-tutorial-archive/03-squat-report-next.png)

*From the left: the 운동일지 page opened from home's '?', the same page on the first run, the squat report page now with 다음.*

| Layer | File | What it covers |
|---|---|---|
| Model | `test/models/tutorial_page_test.dart` (updated) | the steps end with `archive`; `TutorialPage.archive` has no exercise |
| ViewModel | `test/viewmodels/tutorial_viewmodel_test.dart` (updated) | 24 pages with the 운동일지 page last, push-up 11 and squat 10, 23 with Average off; the squat report no longer last; `positionOf` 1 / 2, 2 / 2 and 1 / 1; `pages_total` 24; 완료 completed on the last page; leaving on the squat report skipped at 23 |
| View | `test/widgets/help_rules_test.dart` (updated) | the 운동일지 page's title and line, its section name; the design table of 24 pages |
| View | `test/widgets/help_pictures_test.dart` (updated) | the 운동일지 picture, its screen-reader name, the 316 × 248 board |
| View | `test/screens/help_screen_test.dart` (updated) | the walk-through to the 운동일지 page; its label, one dot, neither tab chosen, 완료; a tab still jumps; the squat report's 다음 and 건너뛰기; the first run's hint on the last page alone; at 360 × 780 the words above the dot and no scrolling; telemetry skipped at 23 of 24 |
| View | `test/widgets/tutorial_archive_test.dart` (new) | three 102 × 216 phones of the game page's frame at (8, 6), (112, 6), (212, 6); the tags' colours and places; the arrow disc; the screen-reader name; no tickers, reduced motion, no taps; home's '?', hellohello, GYMMOUSE, the mouse and four rows; the 운동일지 row's mark box; the 전체 tab's cards; the 경기 tab's days from 어제 with '3기록', the sample opponents and three crowns |
| Design | `test/design_tokens_test.dart` (updated) | `tutorial_archive.dart` uses only tokens |

### Acceptance criteria → tests (SPEC 7; the step is not in the local task.md)
- 7.1 Page list → tutorial_viewmodel_test 'the two game pages, then every push-up page, then every squat page, in battle order, then the 운동일지 page (A24)', 'with Average turned off, push-ups have no average page either'
- 7.2 Numbers → tutorial_viewmodel_test 'counts pages per exercise, as "푸시업 3 / 11" does'; help_rules_test 'the 운동일지 page: named 운동일지 above its title, its own words (A24 spec 4)'; help_screen_test 'page 2 about the game: …', 'from home: 운동일지 above its title, one dot, neither tab chosen, the archive picture, and 완료'
- 7.3 Words → help_rules_test 'the 운동일지 page: …', 'the 24 pages say what the A12 design says (TutX PAGES), with the A13 page 2 and the A24 last page'
- 7.4 Screen → help_screen_test 'from home: 운동일지 above its title, …', 'the squat report is no longer last: 다음, and after sign-up 건너뛰기 without the hint', 'after sign-up the hint is on the 운동일지 page alone', 'at 360×780 after sign-up its words stay above the dots and the page does not scroll'
- 7.5 Picture → tutorial_archive_test "three phones of the game page's frame, 102 wide, at the design's places, drawn without errors and without a Provider", "the game page's tags: …", 'named for a screen reader as the design names it', '경기: 경기 chosen, the chips, three days from 어제 with the sample opponents, crowns where a best was raised'
- 7.6 Telemetry → tutorial_viewmodel_test 'opening records the start with the page count, once', '완료 on the last page is completed with that page', 'leaving on the squat report, now one before the last, is skipped at page 23 (A24)'; help_screen_test 'closing on the squat report, no longer last, is skipped at page 23 of 24 (A24)'
- 7.7 Tokens → design_tokens_test '$path uses only design tokens' for `lib/widgets/tutorial_archive.dart`
- 7.8 → `flutter analyze` and `flutter test` above

#### 2026-12-03 · code at commits `2b452da`, `e598ef3`, `2489a89` and `58af32c` (on `5df6144`) · step A24 `feat/iter5-tutorial-archive`, the four section chips (SPEC v1.2 4.1)
After the phone check the user changed the tutorial's top tabs '푸시업 | 스쿼트' into four chips, '게임 소개 | 푸시업 | 스쿼트 | 운동일지' (designs `A24TCp`, `A24TCa`). Why, in the user's words (12/3 2:55): "게임소개 | 푸시업 | 스쿼트 | 운동일지 이렇게 4개 탭으로 나누면 유저 입장에서도 스쿼트 튜토리얼 뒤에 내용이 있다는 걸 인지하기 쉽고 운동일지 튜토리얼을 바로 읽을 수 있을 거야": the push-up and squat pages look alike, so tapping 다음 quickly ran past the last page. 시안은 세 가지였다(S 지금 탭 모양 네 칸, C 칩 네 개, N 네 칸 + 장 수). The AI agent recommended S; the user chose C (SPEC 4.1's own sentence is quoted in the AI collaboration notes).

- **The chips:** the chosen one is the page's section (게임 소개 on both game pages); a chip turns to its section's first page; the chosen chip tapped again stays. 40 high, 12 aside, 20 corners, 15 with no letter spacing; the others white with a 1.5 gray edge and medium, the chosen lime with a 2 ink edge and bold; spread from 20 to 20 on the old 48 row, so the card under it does not move. A screen reader hears a tab bar '튜토리얼 묶음' of four tabs.
- **Large text (the user's rule, 12/3):** when the four would not fit, their words shrink by one shared factor, so all four keep one size and at least 6 between chips; the chips stay 40 high and take taps 48 high.
- **Where the rule lives:** `TutorialSection` and `HelpRules.sectionOf` / `sectionLabel` in `help_rules.dart`; the jump looks up the section's first page in the page list. P17 송현우's `tutorial_viewmodel.dart` gets nothing beyond the 운동일지 page's change. Telemetry unchanged (a chip jump records nothing, as the tabs did).

Commands, in `gymrats_app/` on Windows: as in the entry above; this change's tests are `flutter test test/screens/help_screen_test.dart test/widgets/help_rules_test.dart`.

- **Tests:**
  - `flutter analyze` found no issues.
  - The full `flutter test` on `2b452da`: 6114 passed, 0 failed, 10 skipped (run after the other worktree's full run had ended). On `58af32c`: 6115 passed, 0 failed, 10 skipped.
  - The help tests on `58af32c`: 160 passed, 0 failed.
  - Reviewer subagent: run 3 APPROVE on `2b452da` with three Minor findings, fixed in `e598ef3` and `2489a89`; run 4 CHANGES_REQUESTED on `2489a89` (a letter spacing set inside a screen, against Design Doc 2.5.1: the chips now take the journal tabs' `logTab`; a gap test that could not catch the earlier over-charged room, now 6 to 6.5), fixed in `58af32c`; run 5 APPROVE on `58af32c`.
- **Measured with the app's fonts** (a local render, 360 × 780): at text ×1.0 the four are drawn at 15 with 6.71 between them; at ×1.15, ×1.3 and ×2.0 all four at 15.17 with 6.00. A first version kept the label style's 0.5 letter spacing, and the four shrank to 14.34 at ×1.0; the chips now take `logTab`, the 운동일지 tabs' 15 with no spacing, as the designs.
- **Coverage of the changed files** (the reviewer's run on `2b452da`): `help_rules.dart` 100%, `help_screen.dart` 99.5% (the chip's screen-reader tap, checked to exist but not performed, as the tabs' before).
- **Changed existing tests** (my own `help_screen_test`): the tab tests became chip tests and keep what they checked (back from the squat's first page is the push-up's last; the chosen one stays; a jump lands on the section's first page); the pill and its clip were drawn no more, so their two tests went; counters named like a chip ('게임 소개', '운동일지') are found outside the chips.
- **Phone check:** 사용자 폰 확인 통과 (Woohyun Song, 2026-12-03 about 4:14, Galaxy S26+, cable unplugged), on a build of `58af32c`: turning the pages, the chosen chip follows; each chip goes to its section's first page; 다음 on the squat report and 완료 on the 운동일지 page; the labels on one line, not cut, with room between the chips (SPEC 8's A24 items).
- **Screenshots:** the five PNGs in `docs/images/testing/a24-tutorial-archive/` were rendered again at `58af32c`'s code (540 × 1170, no transparent pixel), and two added: the game page and push-up 4 / 11 with their chip on. Checked against `A24TCp` and `A24TCa`: four chips from 20 to 20, the section's chip lime, the card where it was. Not changed: 완료 keeps the app's arrow where `A24TCa` draws a check.

![게임 소개 칩](../../images/testing/a24-tutorial-archive/04-chips-game-page.png) ![푸시업 칩](../../images/testing/a24-tutorial-archive/05-chips-push-up-page.png) ![운동일지 칩](../../images/testing/a24-tutorial-archive/01-archive-page.png)

*From the left: 게임 소개 page 1, 푸시업 4 / 11, the 운동일지 page, each with its chip on.*

| Layer | File | What it covers |
|---|---|---|
| View | `test/widgets/help_rules_test.dart` (updated) | four sections in the chips' order; every page's section, Average on or off; each section one run of pages; the counter names the chip's section |
| View | `test/screens/help_screen_test.dart` (updated) | every page's chosen chip; a chip jumps to its section's first page, the chosen one stays; a tab bar '튜토리얼 묶음' of four tabs with '탭 4개 중 n번째', taps 48 high; the chips' sizes, colours, edges, weights and no letter spacing, spread from 20 to 20 on the 48 row; 15 where they fit; at text ×1.3 and ×2.0 one shared size, at least 6 apart, 40 high, taps 48; a chip jump records no telemetry |

### Acceptance criteria → tests (SPEC 7.4's chip lines and 4.1)
- Four chips, the page's section chosen → help_screen_test '다음 turns through the two game pages, every push-up page, every squat page, then the 운동일지 page'; help_rules_test "four sections, in the chips' order: …"
- A chip turns to its section's first page → help_screen_test 'the four chips jump to the first page of their section, and the chosen one follows the page (A24 spec 4.1)', "a chip there still jumps to its section's first page"
- At 360 × 780 and text ×1.3 one line, taps 48 or more → help_screen_test 'at 360×780 with text ×1.3 the four chips share one line: …' (and ×2.0)
- Screen reader → help_screen_test 'a screen reader hears the four chips as tabs of one tab bar named 튜토리얼 묶음, …'
- Telemetry unchanged → help_screen_test 'jumping by the chips records nothing (A24 spec 4.1)'

#### 2026-12-03 · code at commits `3ad7105` to `5e4f205` (four commits, on `origin/main` `7070e24`) · step A25 `feat/iter5-safety-notice` (안전 안내 '무리는 금물!' 다시 그리기, an Unexpected task proposed by Woohyun Song on 12/3 at 1:33, not assigned by the PM, act first and report after; 12/3 4:27 PM에게 카톡 보고, 명시적 승인 전에 PR을 엶)
The safety notice that opens over MATCH FOUND before the pose setup (`SafeWarningDialog`) had a grey stick figure with a star at the elbow and two lines of text that did not fit. It now draws the player's own character stopped in the middle of its home exercise, sweating by its face and shaking, and reads '무리는 금물!' / '숨이 차거나 아프면 바로 멈춰요.' with a lime '알겠어요'. When the notice opens and closes is unchanged: online it closes by itself after 5 s, in AI and arcade battles it waits for the button, back still asks whether to leave, and 환경설정's '매 경기 안전 안내' and the 'seen' record work as before. No server, storage or battle-flow change.

- **Why (12/3 1:33–1:38, Woohyun Song, on the phone during an online battle):** "게임 시작 전에 뜨는 안전문구의 그림이 우선 별로야. 그리고 아래 적혀있는 글씨들도 마음에 들지 않아", "그림을 우리 앱의 캐릭터가 쩔쩔매는 (힘들어하는) 모습으로 그리는 게 더 귀여울 거 같아". The notes on the old screen: the stick figure did not match the characters' drawing style; '무리해서 운동하면 몸을 다칠 수 있어요. 몸 상태를 살피며 플레이해 주세요.' broke inside a line on the phone; online, the seconds left showed twice ('확인 (2)' and '2초 뒤 자동으로 닫혀요').
- **Design (12/3 1:45–1:49):** the AI agent drew four sketches A–D on a design canvas (A: the character shaking at its home exercise, '무리는 금물!') and recommended B; the user (Woohyun Song) chose A at 1:49 with changes: no '끙…' text in the picture, the sweat drops only by the face, the line '$n초 뒤 자동으로 닫혀요' kept under the button (so no count on the button), a still picture, the button word '알겠어요'.
- **Decisions in this step:**
  - The picture box on phones wider than the design's 360 (사용자 결정 12/3): the box fills the dialog's inner width and is 150 high, the 248 × 150 scene sits in the middle, the floor line runs 16 in from the box's sides; on an inner width below 248 the scene and the box's height shrink by width / 248, so nothing is cut. Woohyun Song's phone (a Galaxy S26+, about 380 dp wide) gives a 268 wide box.
  - The AI and arcade line under the button is '알겠어요를 누르면 자세 세팅을 시작해요' (사용자 확인 12/3; was '확인을 누르면 자세 세팅을 시작할 수 있어요').
  - The app's home motion at the spec's moments (mouse and 그루 800 ms, 곰탱이 0, 펭뚱이 1300, 물렁범 600) draws the same five pictures as the originals; they were rendered side by side with the design's PNG before any code, so the spec's positions are used as they are.

I ran these on Windows:

```sh
cd gymrats_app
flutter analyze
flutter test
flutter test test/widgets/safe_warning_picture_test.dart test/widgets/safe_warning_dialog_test.dart \
  test/screens/versus_screen_test.dart test/screens/online_lobby_screen_test.dart test/design_tokens_test.dart
```

No server, camera or device is needed: the picture is painted from the app's own character rig, and the screens use the existing fakes (`MemoryCharacterStore`, the settings view model in memory).

- **Tests:**
  - `flutter analyze` found no issues.
  - The full `flutter test` on `96c2b37`: 6110 passed, 0 failed, 10 skipped (the ones skipped on `main`: a live server smoke test and nine known push-up judge errors).
  - The five files in the last command: 18 (new picture file), 21, 69, 55 and the token file's checks, all passed on `96c2b37` and again on `5e4f205` (the later two commits change one test file's checks and three comments).
- **Changed existing tests:**
  - `safe_warning_dialog_test.dart` (22 → 21 tests): the eight tests of the removed stick figure painter are gone (the picture's tests are in the new file); the words, the button and the countdown line are the new ones; the close, back, tap-outside and countdown tests check what they checked before. It now runs in the app's light theme (it used the dark one). New: the picture fills the card's inside with no padding, the character passed in is drawn, GYM마우스 without one, a 320 phone, the counting line on one line, and text scale 1.3 at 360 × 780.
  - `versus_screen_test.dart`: the opening test expects the new words and the picture's screen-reader name; the online countdown test expects '알겠어요' with the count under it; four more test names say 알겠어요. Two tests added: against RepBot the picture shows the user's chosen character (곰탱이), and online it shows the character the lobby gives for the user (물렁범), not the opponent's.
  - `online_lobby_screen_test.dart` (P9·P10, 박진영): 10 lines in 8 places (6 tests and 2 shared helpers). Each `expect(find.text('확인 (5)'), findsOneWidget)` now expects '5초 뒤 자동으로 닫혀요' (the warning is up and counting from 5) and each tap on '확인 (5)' taps '알겠어요'; one comment above them names 알겠어요; nothing else changed. Under the local A25 step's `only` line and an exception line (선조치 후보고 (A25 안전 안내, 12/3)).
- **Coverage:** not measured on this PC (the local rule). From PR #137's CI comment "Tests and coverage (GitHub Actions)" on `7b7e950` (the PM's merge of `main` into this branch; the commits after it change only these notes, so the code is the same as `7b7e950`; 2026-12-03 15:05 KST, [run 47044564601](https://github.com/snuhcs-course/swpp-2026-project-team-04/actions/runs/47044564601), [comment](https://github.com/snuhcs-course/swpp-2026-project-team-04/pull/137#issuecomment-7365963052)): `flutter analyze` clean, `flutter test` 6184 passed, 10 skipped, 0 failed; Model 99.6% (1124 / 1129), ViewModel 98.8% (3238 / 3276), Service 97.7% (5931 / 6071), View 98.3% (22097 / 22480), total 98.2%, all four targets met; server pytest 430 passed, 98% (target 90%; server unchanged). Not in the coverage numbers: `simulated_player_test.dart`, `iter5_pose_evaluation_test.dart`, `social_signup_screen_test.dart`, `arcade_progress_store_test.dart` and `online_battle_session_test.dart` (timed out; none is this PR's). The local full `flutter test` on the same code (my merge `de6998a`, identical to `7b7e950`): 6184 passed, 10 skipped, 0 failed, analyze clean.
- **Screenshots:** `docs/images/testing/a25-safety-notice/` 01 (online, 5 s), 02 (AI, 물렁범), 03 (the five characters' pictures), rendered from the branch's widgets by a capture test kept in the scratchpad (360 × 780, pixel ratio 3, the app's fonts and light theme), then 540 wide (the strip 1380); no transparent pixel.
- **Review:** the `reviewer` subagent ran on `3ad7105` and `96c2b37`: CHANGES_REQUESTED with two Majors (the local Design doc changes list was empty; the text-scale-2 test had lost its check that the message wraps past two lines, with no reason) and three Minors (three comments still naming 확인, a 'fits without scrolling' check that could not fail, the title → message gap unchecked). All fixed in `fb08da7` and `5e4f205` and the local harness. Run 2 on `5e4f205`: APPROVE; analyze clean; the five changed test files 278 passed, 0 failed (picture 18, dialog 21, versus 69, online lobby 55, design tokens 115); five Minors in these notes' wording, fixed.
- **Phone check (Galaxy S26+, release build of this branch at HEAD `12ce059` (app code as `5e4f205`), cable out, 2026-12-03 about 4:00, Woohyun Song): passed, all three items.**
  - Online (상대 찾기 → MATCH FOUND): the chosen character's still picture with the drops only by its face; '무리는 금물!' and the two-line message; '알겠어요' with no count; '5초 뒤 자동으로 닫혀요' counting down a second at a time and closing by itself; the picture box filling the dialog's width with the character in the middle.
  - AI battle: the line '알겠어요를 누르면 자세 세팅을 시작해요'; it stays until pressed, and pressing it starts the pose setup.
  - After changing the character, the notice's picture shows the new one.

### Test cases added or changed in this step
| Layer | File | What it covers |
|---|---|---|
| View | `test/widgets/safe_warning_picture_test.dart` (new) | each character's scene equals the spec's table; every character a person can pick has one; the sizes and the drop and shake shapes; a box point's place; the scene shrinks only below 248; the character drawn is the one asked for, or GYM마우스 for none, RepBot or an unknown id; the screen-reader name with the right particle; for each of the five, the sweat drops (fever) beside the character, the shakes (ink) and the floor; five different pictures; a 248 box is 248 × 150, light, round corners, one picture for a screen reader; it does not move (no frame callbacks, the same picture 2 s later, `shouldRepaint` only for another character); a 268 box (the scene in the middle at full size, the floor 16 in from the sides) and a 208 box (scene and height × 208 / 248, nothing cut); no width limit takes 248 |
| View | `test/widgets/safe_warning_dialog_test.dart` (updated) | the words, the lime 알겠어요 with its ink edge and 54 height, the order and gaps; the picture fills the card's inside; the character passed in; the close, back, tap-outside and countdown answers; online the line counts 5 → 1 and the button keeps its word; 360 × 640, 640 × 360 and 320 × 640; with the real fonts the lines at full size at three phone sizes, the counting line, text scale 1.3 (AI and online: no overflow, button at least 48) and 2 |
| View | `test/screens/versus_screen_test.dart` (updated) | the warning's words and picture over MATCH FOUND; the chosen character against RepBot and the lobby's character online; the online count under the button |
| View | `test/screens/online_lobby_screen_test.dart` (updated) | the warning's button and count found by the new words only |
| Design | `test/design_tokens_test.dart` (updated) | `lib/widgets/safe_warning_picture.dart` uses only design tokens |

### Acceptance criteria → tests (SPEC 4; the step is not in the local task.md)
- 4.1 The picture: five characters drawn, screen-reader names → safe_warning_picture_test '$id: drawn with its sweat by its face, its shakes and the floor', 'a screen reader names it with the right particle', 'different characters draw different pictures'; unknown → GYM마우스 → 'is the one asked for, or GYM마우스 for none, RepBot or an unknown id'; does not move → 'it does not move: no frames are asked for, and the picture stays the same'; the table → "are the SPEC's table, character by character"
- 4.2 The words → safe_warning_dialog_test 'the character picture, then 무리는 금물!, the message and a lime 알겠어요 with the next step under it', 'with autoClose the line under 알겠어요 counts down each second, the button shows no count, and it closes itself with true'
- 4.3 Behavior kept → safe_warning_dialog_test '알겠어요 closes it and answers true', 'back closes it and answers false', 'a tap outside keeps it open', '알겠어요 during the countdown answers once and stops it', 'back during the countdown answers false and stops it', 'removed some other way it answers null'
- 4.4 MATCH FOUND passes the user's character → versus_screen_test "against RepBot it draws the user's chosen character", "online it draws the user's character the lobby gives, not the opponent's"
- 4.5 Sizes → safe_warning_dialog_test 'at 360x780 and text scale 1.3 (AI) nothing overflows and 알겠어요 stays a large target', the same (online), 'on a 320 phone the picture shrinks to the card's inside'; safe_warning_picture_test '268 wide (a 380 phone): …', '208 wide (a 320 phone): …'
- 4.6 Old words in other tests → versus_screen_test 'opens over MATCH FOUND with the picture, the message and 알겠어요'; online_lobby_screen_test (10 lines)
- 4.7 → design_tokens_test '$path uses only design tokens' for the new file; `flutter analyze` and `flutter test` above
