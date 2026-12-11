# P18 replay after the squat label correction

Date: 2026-12-11. Code: main at `930ca3a` (app and judge code the same as the beta build `4d9866b`). Only three Hyunwoo squat label files changed (normal and chair `shallowSquat` ×5, not-standing `shallowSquat` ×6); see `../cases_iter4/README.md` ("Label correction 2026-12-11").

Command, from `gymrats_app/`:

```sh
flutter test --dart-define=P18_REPORT=true test/services/pose/iter5_pose_evaluation_test.dart
```

"Before" is the same command with the 2026-11-18 labels (it reproduces the 2026-11-28 tables in `docs/iteration-5/pose-evaluation.md`).

| Group | Labels | M1 | M2 | M3 | Incorrect with no event |
|---|---|---:|---:|---:|---:|
| nov18-pushUp | before | 9/10 (90.0%) | 21/30 (70.0%) | 11/30 (36.7%) | 0 |
| nov18-pushUp | after | 9/10 (90.0%) | 21/30 (70.0%) | 11/30 (36.7%) | 0 |
| nov18-squat | before | 11/20 (55.0%) | 20/20 (100.0%) | 10/20 (50.0%) | 7 |
| nov18-squat | after | 10/10 (100.0%) | 30/31 (96.8%) | 17/31 (54.8%) | 13 |
| frozen-pushUp | before | 52/63 (82.5%) | 158/207 (76.3%) | 88/207 (42.5%) | 0 |
| frozen-pushUp | after | 52/63 (82.5%) | 158/207 (76.3%) | 88/207 (42.5%) | 0 |

All 48 recordings, correct verdicts (M1 + M2 numerators):

- before: 271/350 (77.4%); M1 72/93 (77.4%), M2 199/257 (77.4%)
- after: 280/351 (79.8%); M1 71/83 (85.5%), M2 209/268 (78.0%)

The frozen set keeps its 90/90/80 targets and still misses all three.

## Hyunwoo squat clips (the shallow clip was already labelled S)

| Recording | Labels (2026-12-11) | Emitted verdicts |
|---|---|---|
| `20261118140831130646_squat_normal_gymrats` | S S S S S | V S S S |
| `20261118140847280825_squat_shallow_gymrats` | S S S S S | ∅ |
| `20261118140901505813_squat_not_standing_gymrats` | S S S S S S | S S S |
| `20261118140919140749_squat_chair_gymrats` | S S S S S | S |
