# WingLabs Mobile App

WingLabs is a Flutter learning app for aviation and physics. It has lessons, quizzes, project labs, an AI study assistant, an AI simulation game and downloadable certificates. The app talks to the WingLabs FastAPI backend.

**Platform:** Android (Flutter) | **Backend:** FastAPI + PostgreSQL | **AI:** Google Gemini

## Table of contents

1. [Features](#features)
2. [Tech stack](#tech-stack)
3. [Project structure](#project-structure)
4. [Backend](#backend)
5. [Getting started](#getting-started)
6. [Build the APK](#build-the-apk)
7. [Google sign-in (optional)](#google-sign-in-optional)
8. [Known limitations](#known-limitations)

## Features

- **Auth:** email and password sign up and login, forgot password, onboarding and splash screens. Google sign-in is built but hidden by default (see below).
- **Courses:** course list, course detail, lessons with text and "Listen to this lesson" (text to speech), leaderboard and achievements.
- **Study Lab:** AI powered study tools (chat, flashcards, concept map) served by the backend through Gemini.
- **Reverse Teaching:** the learner teaches the AI. It supports voice input and a Roman Urdu mode.
- **Quiz and Daily Puzzle:** practice questions and a daily puzzle with points and streaks.
- **Project Labs:** hands-on project challenges for each course.
- **Time Travel:** an interactive history of flight.
- **AI Simulation:** the WingLabs AI Simulation game, hosted on itch.io and shown inside the app in a WebView (landscape allowed on this screen only).
- **Certificates:** a certificate is generated when a course is completed, and can be downloaded and opened.
- **Profile:** edit profile, settings (theme) and about screen.

## Tech stack

- Flutter and Dart
- `http` for API calls, `shared_preferences` for local storage
- `webview_flutter` (AI Simulation), `flutter_tts` (listen to lessons), `speech_to_text` (voice input)
- `path_provider` and `open_filex` (certificate download)
- `google_sign_in` (optional Google login), `google_fonts`

## Project structure

```
lib/
  main.dart, app.dart        App entry and root widget
  core/
    api/                     api_config.dart (backend URL), api_client.dart, local_store.dart
    constants/               colors and strings
    routes/                  app_routes.dart
    theme/                   light and dark theme
    widgets/                 shared widgets
  features/
    auth/  courses/  home/  quiz/  puzzle/  projects/
    time_travel/  simulation/  certificates/  profile/
    activity/  onboarding/  splash/
```

## Backend

The app uses the live backend by default:

```
Base URL:  https://ryze-repo.onrender.com
API:       https://ryze-repo.onrender.com/api/v1
API docs:  https://ryze-repo.onrender.com/docs
```

The backend runs on a free hosting plan. It goes to sleep after about 15 minutes without requests, and the first request after that can take 30 to 60 seconds. Open the API docs link once before a demo to wake it up. The app timeout is set to 60 seconds (90 seconds for AI endpoints) for this reason.

To use a different backend (for example a local one), pass it at run time:

```
flutter run --dart-define=API_BASE=http://<your-pc-ip>:8000/api/v1
```

To run the app with dummy data and no backend:

```
flutter run --dart-define=USE_MOCK=true
```

## Getting started

Requirements: Flutter SDK, Android Studio (or the Android SDK) and a phone or emulator.

```
flutter pub get
flutter run
```

## Build the APK

```
flutter clean
flutter pub get
flutter build apk --release
```

The APK is created at:

```
build/app/outputs/flutter-apk/app-release.apk
```

Uninstall any older version from the phone before installing a new APK.

## Google sign-in (optional)

The "Continue with Google" button is hidden by default. To turn it on:

1. In Google Cloud Console, create an OAuth **Web** client and an **Android** client (package name and the SHA-1 of the keystore that signs the APK).
2. Set the same Web client ID as `GOOGLE_CLIENT_ID` in the backend environment.
3. Build the app with both flags:

```
flutter build apk --release --dart-define=SHOW_GOOGLE=true --dart-define=GOOGLE_CLIENT_ID=<web-client-id>
```

If the SHA-1 does not match the Android client, Google shows the error `[28444] Developer console is not set up correctly`.

## AI Simulation link

The simulation URL is set in `lib/features/simulation/simulation_screen.dart` (`SimulationScreen.url`). Change it there when a new build is uploaded to itch.io.

## Known limitations

- The backend is on a free plan. It sleeps after inactivity, and the first request can take 30 to 60 seconds.
- The free PostgreSQL database expires on **18 January 2027**. After that, create a new database, update `DATABASE_URL` on the server and run the seed script again.
- AI features use a free Gemini key with rate limits. Under heavy use the app can show "The AI service is busy". Retry after a minute.
- Google sign-in is disabled until the Google Cloud Android client is set up for the signing key.
- Only Android is tested.

## Notes

- Do not commit keys or passwords. The Gemini key, database URL and SMTP settings belong in the backend environment, not in the app.
- Only the simulation screen allows landscape. The rest of the app is portrait.
