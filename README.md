# Borno Learn

A Flutter learning app for students on unreliable internet. Learning does not
stop when the connection does, and progress is not lost.

Built for the Borno Code Flutter Developer job task, on top of the provided
[API](https://jobs-task-api.bornocode.com/docs).

## Run

Requires Flutter 3.47.7 (stable).

```sh
flutter pub get
flutter run
```

To log in, create an account on the first screen, or use the demo student from
the API docs. Payments are the test payments of the API: no real money is used.

The app uses the provided API by default. To use another server:

```sh
flutter run --dart-define=API_BASE_URL=https://host/api/v1 --dart-define=WS_URL=wss://host/ws
```

Release build: `flutter build apk --release`. It is signed with the key in
`android/key.properties`, or with the debug key when that file is missing.

## What it does for a student

| Problem | What the app does |
|---|---|
| The internet drops | Courses, readings, notes and progress are read from the phone. Videos can be downloaded, and a stopped download continues where it was. |
| Work done offline gets lost | Every change is saved on the phone first and sent when the connection returns. |
| A call or a closed app interrupts a lesson | The position is saved every 10 seconds, on pause and on leaving. It also continues on another device. |
| "Where was I?" | Home starts with **Continue learning**. |
| The video stands still | Loading looks different from a pause, a slow connection is named, and the seek bar shows how much has arrived. |
| A quiz is cut off | Each answer is saved at once. The countdown follows the server's clock. |
| "I paid, but where is my course?" | The server's order decides, not the payment page. Before a new order the app looks for a paid one, so nobody pays twice. |
| Unclear errors | Offline, slow, wrong input and server trouble each have their own message and a next step. |

### Player gestures

| | Left | Middle | Right |
|---|---|---|---|
| Double tap | Back 10 s | Play or pause | Forward 10 s |
| Slide, normal view | Up: full screen | Up: full screen | Up: full screen |
| Slide, full screen | Brightness | Down: leave full screen | Volume |

A short guide explains them before the first video.

## How it works

Courses, lessons, notes and progress are always read from the database on the
phone, and sync keeps that database and the server in step. Only what cannot work
offline asks the server directly: login, streaming, starting or submitting a quiz,
and payment.

```mermaid
flowchart LR
  UI[Screens] -->|read, live| DB[(SQLite on the phone)]
  UI -->|save| DB
  DB -->|waiting changes| Sync
  Sync -->|/sync/push| API
  API -.->|sync.changed over WebSocket| Sync
  API -->|/sync/pull since the last cursor| Sync
  Sync --> DB
```

- **Downloads only when there is news.** The WebSocket event `sync.changed` says
  when to pull. It also reports the phone's own uploads. Those are recognised, so
  watching a video uploads progress without downloading anything. Without the
  socket, sync still runs when the app opens and when the connection returns.
- **Sending twice is safe.** Every change has its own id, so a lost answer does
  not apply it again.
- **Two devices, one note.** The server's text stays, and the student's text is
  kept as a new note.
- **One token refresh at a time.** The refresh token works only once, so requests
  that fail together share one refresh. Being offline never logs anyone out.
- **The lighter video is played.** The API offers MP4 and HLS. The app compares
  their bitrates and takes the one that needs less data.

## Structure

```
lib/
  app/        App widget, theme, navigation
  core/       Shared by all features: database, network, session, sync
  features/   One folder per feature, each with data, domain and presentation
  shared/     Small widgets and helpers
```

| Choice | Reason |
|---|---|
| Riverpod | State outside the widgets, easy to replace in tests |
| Drift (SQLite) | Typed queries that update the screen when the data changes, and migrations |
| Dio | Interceptors for the token and for debug logs |
| go_router | One place decides what is open before and after login |

`app_database.g.dart` is generated. After changing a table:

```sh
dart run build_runner build
```

## Check

```sh
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
```

GitHub Actions runs the same three on every pull request. Work happens on
`develop` and reaches `main` through a pull request.

Also tried by hand on two Android phones (Android 13 and 16) and an iPhone
simulator: no internet, 8 to 32 KB/s, the app killed during a video, a quiz and
a payment, and a 32-minute video.

## Known limits

- Courses cannot be browsed before login: every course endpoint of the API needs
  a token.
- Downloads run only while the app is open, are not encrypted, and there is no
  "Wi-Fi only" setting yet.
- If the app is killed during a video, up to 10 seconds of progress can be lost.
- On iPhone a paused video keeps loading. The video package has no setting for it.
- The app is in English only.
