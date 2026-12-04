# P19 · Iteration 5 integration verification

Owner: Sangwoo-Hahn. Tested on 2026-12-04 KST against main `4d9866b2e1983fbbb709138f7e768632bd67d8e7`.

## Automated verification

[GitHub Actions](https://github.com/snuhcs-course/swpp-2026-project-team-04/actions/runs/47057535959) passed all seven jobs on the tested SHA. Flutter Analyze reported no issues. The Flutter suite passed 6,141 tests and skipped 10 (nine known push-up recordings and an opt-in smoke test that creates accounts and a match on the public server). Django passed 430 tests. Coverage exceeded the required thresholds in Model (99.6%), ViewModel (98.9%), Service (97.6%), View (98.3%) and Django (98%).

- Windows full Flutter run: 6,137 passed, 4 failed, 10 skipped. The four failures involved real-time battle tests (setup deadline, a draw, pose and result exchange, and depth-based grading).
- The serial rerun of the session, battle server, friend battle and battle telemetry test files passed 130/130, including those four cases and the maximum wait while both setup clocks are paused.
- Django on Windows passed 409 and failed 21 deployment-oriented backup and health-watch checks. Ubuntu 24.04 on WSL passed all 430 tests.
- The P18 pose boundary and replay tests passed 2/2. Across 48 recordings (350 labelled repetitions), both knee-push-up recordings scored zero, six incomplete-extension repetitions were counted, and 11/20 valid squats were counted. A passing replay test records judge behaviour and should not be interpreted as all reference labels matching.

## Deployed service and telemetry

Public HTTPS returned 200 on API and battle health endpoints. The public battle route returned 401 without authentication. These were read-only checks. The P17 summary command was run against the production database in SQLite query-only mode for events since 2026-11-30 00:00 KST.

| Flow | Results |
| --- | --- |
| Tutorial | 4 started, 4 completed |
| Pose setup | 31 started, 24 ready, 4 cancelled, 3 timed out |
| Matchmaking | 29 started, 19 found, 9 cancelled, 1 error. Median for found searches: 10.020 s |
| Battle | 16 finished: 5 time-up, 4 KO, 3 setup timeout, 3 user exit, 1 disconnect before start |

The tutorial, setup and matchmaking groups had no ends without starts. The aggregates include all traffic in the queried period and do not identify the alpha cohort or show app startup or crash rates.

## Android and physical-device acceptance

The debug APK built from the same SHA installed and displayed MainActivity on an Android emulator. The same main debug build was installed on a Galaxy S22 (SM-S901N, Android 13) and cold-started successfully. The phone already held an authenticated session.

| Physical-device scenario | Result |
| --- | --- |
| Sign in and return to the signed-in home screen | Existing authenticated session opened. Fresh and Google sign-in pending. |
| Main online match and a friend invite, pose setup, outcome and weekly ranking | Main push-up matchmaking reached the pre-match safety notice and camera permission, then entered the setup window. The ranking showed overall and friends tabs and switched exercises. The friend screen loaded its empty state and invite form. Two-player match and friend invitation acceptance pending. |
| Arcade or AI match, exercise archive and detailed report | Opened a prior AI push-up match in the exercise archive, then its game report and detailed form analysis. New physical-camera round pending. |
| Setup timeout or disconnect, and recovery to a usable screen | Let preparation expire on the S22. The cancellation screen identified the local player as unready and offered rematch and return-home actions. A successful rematch and a disconnect during play are still pending. |
| Confirm the expected P17 events from the physical-device flows | Pending |

## Dummy-input acceptance run

On 2026-12-04 KST the PM accepted dummy inputs in place of a new camera-driven match. The serial Flutter run below passed 348 tests on the same main runtime code.

- Account flows used the fake authentication repository and Google provider. Existing real authentication was also observed on the phone; a fresh attempt against Google OAuth was outside this run.
- Pose setup used fixed landmarks and readiness messages. The loopback battle server exercised both player setup timers, timeout and disconnect, and an online match through final scores and outcome with synthetic poses and submitted repetition events.
- Friend invitation and battle tests used test accounts and a loopback server. Arcade, result and archive widgets used fixture results or repositories. On the S22 the existing AI result reopened through the exercise archive and displayed the detailed form-analysis screen.
- Battle telemetry was exercised against synthetic games in the integration tests. The deployed aggregate above was independently verified read-only. No production match was scored with dummy reps.

Reproduce from the Flutter project directory:

```text
flutter test --no-pub --concurrency=1 --reporter expanded test/auth_flow_test.dart test/services/pose/setup_checker_test.dart test/services/online/online_battle_integration_test.dart test/services/online/friend_battle_test.dart test/services/online/battle_telemetry_test.dart test/screens/arcade_flow_test.dart test/screens/history_screen_test.dart test/screens/result_screen_test.dart
```

This verifies the core flows with dummy input alongside the recorded S22 checks. A new camera-driven scored match, fresh production Google sign-in and a two-phone friend invitation were outside this run.
