# Mascott

A minimalist, monochrome daily focus and time-tracking app built with Flutter—designed for deep work, studying, reading, coding, or any daily habit.

## Features

- **Day & Night Monochrome Theme**: Warm alabaster (`#FAF9F6`) Day mode and deep obsidian (`#0A0A0B`) Night mode with a segmented Sun/Moon pill switcher and persistent preference storage.
- **Minimalist Home & Interactive Companion**:
  - **Today's Focus Summary**: Live daily total, goal progress bar, session count, and daily streak.
  - **Interactive Lottie Cat**: Tap the animated cat for a playful bounce and `"purr~"` reaction.
  - **iOS-Style Slide to Start**: Smooth shimmer slider that opens a custom *"What are you doing?"* bottom sheet to name and launch your session.
- **Distraction-Free Active Focus Mode**:
  - Floating bottom navigation hides automatically during active sessions.
  - **60fps Perimeter Progress Card**: Smooth, jitter-free independent fixed-width timer digits (`Fredoka` + `Mali`) with seamless round-to-round perimeter progress.
  - **Custom Live Notification**: Ongoing Android foreground notification with a live `Chronometer`, session status, and **Pause / Resume / Finish** actions.
- **Dashboard & Analytics**:
  - Configurable daily focus goal, current streak, 7-day total, and daily average.
  - Interactive monochrome 7-day activity bar chart.
  - Swipe-to-delete session history with Undo.
- **Battery-Optimized & Background-Safe**:
  - Elapsed time is computed from persisted wall-clock timestamps rather than background tick counters.
  - UI ticker suspends immediately when the app moves to the background (0% background CPU usage) and restores active/paused sessions seamlessly across process restarts.

## Downloads

Pre-built Android release artifacts are available on the [Releases](https://github.com/apandey-dev/mascott/releases) page:

| Artifact | Target Devices |
| :--- | :--- |
| `mascott-universal-release.apk` | All Android devices (universal) |
| `mascott-arm64-v8a-release.apk` | Modern 64-bit ARM devices (recommended for most phones) |
| `mascott-armeabi-v7a-release.apk` | Older 32-bit ARM devices |
| `mascott-x86_64-release.apk` | 64-bit x86 emulators / tablets |
| `mascott-release.aab` | Android App Bundle (Play Store format) |

## Architecture

```text
lib/
├── app/
│   └── app_shell.dart                  # Floating segmented navbar & tab transitions
├── core/
│   ├── services/live_focus_bridge.dart # Android live notification MethodChannel bridge
│   ├── theme/                          # Monochrome Day/Night palette & ThemeController
│   └── utils/duration_formatter.dart   # Clock, compact duration, and date formatting
├── features/tracker/
│   ├── data/tracker_repository.dart    # SharedPreferences JSON persistence
│   ├── domain/                         # StudySession, ActiveTimerState, TrackerStatsCalculator
│   └── presentation/                   # TrackerController, HomePage, DashboardPage, widgets
└── shared/widgets/                     # FloatingSegmentedNavBar, ThemeToggleButton
```

## Build Locally

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release
flutter build apk --release --split-per-abi
flutter build appbundle --release
```
