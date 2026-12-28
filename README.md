# Borno Learn

A Flutter learning app for students on unreliable internet. The goal: learning
does not stop when the connection does, and progress is never lost.

> In development. This README describes what is in the repository today.

## Run

Requires Flutter 3.47.7 (stable).

```sh
flutter pub get
flutter run
```

The app uses the provided API by default. To use another server:

```sh
flutter run --dart-define=API_BASE_URL=https://host/api/v1 --dart-define=WS_URL=wss://host/ws
```

## Check

```sh
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
```

## Structure

```
lib/
  app/        App widget, theme, navigation
  core/       Shared code: configuration, networking
  features/   One folder per feature
```
