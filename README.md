<p align="center">
  <img src="docs/images/readme/cover.png" alt="GymMouse characters face off in a gym" width="100%">
</p>

# GymMouse

**Turn push-ups and squats into 30-second character battles.**

GymMouse is an Android exercise game built by **SNU SWPP 2026 Team 4**. Prop up your phone, follow the pose guide, and start moving. Your phone tracks your form and turns scored reps into hits. Challenge a friend, play an online match, or take on the arcade at your own pace.

This branch, `iteration-5-demo`, holds the **Iteration 5 demo** video and the Iteration 5 code (`main` at `320f578`, pull requests up to #143 merged). The video was recorded on 2026-11-25, so features merged after that day are in the code but not in the video.

## See GymMouse in action

[Watch or download the Iteration 5 demo (2 min 28 s, 332 × 720 portrait)](demo-videos/iteration-5-demo-video.mp4)

<table>
  <tr>
    <td align="center" width="25%"><img src="docs/images/readme/character-select.png" alt="Choose from five playable characters" width="200"><br><sub>Choose your character</sub></td>
    <td align="center" width="25%"><img src="docs/images/readme/mode-select.png" alt="Start screen showing online, arcade, and friend modes" width="200"><br><sub>Pick a mode</sub></td>
    <td align="center" width="25%"><img src="docs/images/readme/battle.png" alt="Push-up battle with a scored rep and a knockout" width="200"><br><sub>Score hits and land a KO</sub></td>
    <td align="center" width="25%"><img src="docs/images/readme/game-report.png" alt="Post-match results with a link to the detailed form report" width="200"><br><sub>Review your match</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/images/readme/arcade-map.png" alt="Arcade map with stages, bosses, and stars" width="200"><br><sub>Climb the arcade</sub></td>
    <td align="center"><img src="docs/images/readme/arcade-challenge.png" alt="Arcade challenge with three star objectives" width="200"><br><sub>Take on stage objectives</sub></td>
    <td align="center"><img src="docs/images/readme/weekly-rankings.png" alt="Weekly rankings with exercise and friend filters" width="200"><br><sub>Check your weekly rank</sub></td>
    <td align="center"><img src="docs/images/readme/exercise-archive.png" alt="Exercise archive showing workout history and progress" width="200"><br><sub>Track your progress</sub></td>
  </tr>
</table>

<sub>Artwork by Team 4, based on the in-game screens.</sub>

## Play and improve

- **Online and friend battles.** Choose push-ups or squats. Search the main queue or send a friend an invite. If no live opponent is available in the main queue, you may face a simulated opponent modeled on past performance.
- **Arcade.** Work through 24 solo stages featuring push-ups, squats, high planks, and chair holds. Complete stage objectives to earn stars and face bosses.
- **Weekly rankings.** Earn points in main online matches. View global or friend rankings for push-ups and squats separately.
- **Reports and exercise archive.** Review your scores and form feedback, revisit past reports, and compare progress across workouts.

## Run the Android app

Use an Android phone with a front camera for gameplay. To build from source, install Flutter with Dart 3.13.4 or a compatible Dart 3.x SDK, the Android SDK, and JDK 17. Connect a phone with USB debugging enabled, then run:

```sh
git clone https://github.com/snuhcs-course/swpp-2026-project-team-04.git
cd swpp-2026-project-team-04
git checkout iteration-5-demo
cd gymrats_app
flutter pub get
flutter run
```

Grant camera permission when prompted and follow the pose guide. You can create an account with an ID and password. Google sign-in requires an Android build signed with a certificate registered for the project.

## How it works

- **Flutter app.** ML Kit finds pose landmarks on the phone. The app grades reps and creates form feedback. Camera frames stay on the phone.
- **Dart battle server.** The WebSocket server handles matching, shared match timing, scoring, and battle outcomes.
- **Django API.** The API handles account data, friends, match records, weekly rankings, and telemetry.

## Project documentation

- [Requirements](https://github.com/snuhcs-course/swpp-2026-project-team-04/wiki/Requirements-and-Specifications) · [Design](https://github.com/snuhcs-course/swpp-2026-project-team-04/wiki/Design-Documentation) · [Privacy policy](https://github.com/snuhcs-course/swpp-2026-project-team-04/wiki/Privacy-Policy)
- [Iteration 5 release report](docs/iteration-5/iteration-report.md) · [Testing evidence](docs/testing/iteration-5/summary.md) · [Demo archive](demo-videos/README.md)
- [Battle protocol](docs/iteration-2-protocol.md) · [Server setup](server/README.md) · [AI collaboration report](https://github.com/snuhcs-course/swpp-2026-project-team-04/wiki/AI-Collaboration-Report-%E2%80%93-Iteration-5)
