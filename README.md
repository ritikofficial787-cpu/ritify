# Ritify

Ritify is a Flutter music player supporting YouTube Music discovery, live song search and streaming, a local favorites library, and offline playback for audio files imported from device storage.

[Download APK](https://github.com/ritikofficial787-cpu/ritify/releases/download/v1.0.0/app-release.apk)

## Feature

- **Explore & Live Search**: Browse YouTube Music home recommendations ("Made for you") and search for songs, artists, and albums with debounced live search as you type.
- **Audio Streaming & Playback Queue**: Stream audio tracks with automatic stream resolution and caching, a persistent mini-player, a full-screen Now Playing view with seek controls, previous/next queue navigation, and automatic advancement to the next track.
- **Background Media Controls**: System and notification media controls powered by `audio_service`.
- **Favorites Library**: Save and manage favorite tracks locally.
- **Offline Audio Library**: Import audio files you own from device storage into the app's private storage for offline playback and management.
- **Appearance & Settings**: Switch between dark and light themes with persistent preferences.

## Technologies Used

- **Framework & Language**: Flutter, Dart (`^3.12.2`), Material 3
- **Audio & Media**: [`just_audio`](https://pub.dev/packages/just_audio), [`audio_service`](https://pub.dev/packages/audio_service)
- **Streaming & Networking**: [`youtube_explode_dart`](https://github.com/its-ashutosh-pathak/youtube_explode_dart) (pinned fork), [`http`](https://pub.dev/packages/http)
- **Storage & Files**: [`file_picker`](https://pub.dev/packages/file_picker), [`path_provider`](https://pub.dev/packages/path_provider), [`shared_preferences`](https://pub.dev/packages/shared_preferences)
- **Tooling & Icons**: [`cupertino_icons`](https://pub.dev/packages/cupertino_icons), [`flutter_lints`](https://pub.dev/packages/flutter_lints)

## Installation

### Prerequisites

- Flutter SDK (3.44 or later; Dart SDK `^3.12.2`)
- Platform toolchain for your target device (e.g., Android Studio / Android SDK for Android)

For Android builds, accept the Android SDK licenses:

```sh
flutter doctor --android-licenses
```

### Setup

1. Clone the repository:

   ```sh
   git clone https://github.com/ritikofficial787-cpu/ritify.git
   cd ritify
   ```

2. Install dependencies:

   ```sh
   flutter pub get
   ```

## How to Run

Run the app on a connected device or emulator:

```sh
flutter run
```

Run the test suite:

```sh
flutter test
```

## Notes & Third-Party Notices

- Imported offline audio is copied into the app's private storage and is not uploaded or downloaded from YouTube. App metadata is stored in platform preferences (`shared_preferences`).
- YouTube Music access and playback depend on YouTube's services and may change without notice. Use is subject to YouTube's terms and regional availability.
- See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) for third-party dependency license notices.

## Author

- **Ritik Singh**
- GitHub: [https://github.com/ritikofficial787-cpu](https://github.com/ritikofficial787-cpu)
