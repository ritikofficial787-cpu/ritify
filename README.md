<div align="center">

<img src="https://capsule-render.vercel.app/api?type=waving&color=gradient&customColorList=6,11,20&height=180&section=header&text=Ritify&fontSize=60&fontColor=ffffff&animation=fadeIn&desc=Stream.%20Search.%20Save%20Offline.&descAlignY=65&descSize=18" width="100%"/>

<img src="https://readme-typing-svg.demolab.com/?font=Fira+Code&size=20&pause=1000&color=1DB954&center=true&vCenter=true&width=600&lines=A+Flutter+music+player+built+for+YouTube+Music;Live+search+%7C+Streaming+%7C+Offline+library;Dark+%26+Light+themes+with+persistent+prefs" alt="Typing SVG" />

<p>
  <img src="https://img.shields.io/badge/Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white" />
  <img src="https://img.shields.io/badge/Dart-0175C2?style=for-the-badge&logo=dart&logoColor=white" />
  <img src="https://img.shields.io/badge/Material%203-757575?style=for-the-badge&logo=materialdesign&logoColor=white" />
  <img src="https://img.shields.io/badge/platform-Android-3DDC84?style=for-the-badge&logo=android&logoColor=white" />
</p>

<p>
  <img src="https://img.shields.io/github/stars/Ritik-Singh/ritify?style=social" />
  <img src="https://img.shields.io/github/last-commit/Ritik-Singh/ritify?color=1DB954" />
  <img src="https://img.shields.io/github/license/Ritik-Singh/ritify?color=blue" />
</p>

<a href="#-download">
  <img src="https://img.shields.io/badge/⬇ Download APK-1DB954?style=for-the-badge" />
</a>

</div>

---

## 📖 About

**Ritify** is a Flutter music player supporting YouTube Music discovery, live song search and streaming, a local favorites library, and offline playback for audio files imported from device storage.

## 📸 Screenshots

<div align="center">
<table>
  <tr>
    <td><img src="img1.png" width="200"/></td>
    <td><img src="img2.png" width="200"/></td>
    <td><img src="img3.png" width="200"/></td>
    <td><img src="img4.png" width="200"/></td>
  </tr>
  <tr align="center">
    <td>Home / Discover</td>
    <td>Search</td>
    <td>Now Playing</td>
    <td>Library / Settings</td>
  </tr>
</table>
</div>

> Place `img1.png`–`img4.png` in the repo root (or update the paths above to wherever you keep them, e.g. `screenshots/img1.png`).

## ✨ Features

- **Explore & Live Search** — Browse YouTube Music home recommendations ("Made for you") and search for songs, artists, and albums with debounced live search as you type.
- **Audio Streaming & Playback Queue** — Stream audio tracks with automatic stream resolution and caching, a persistent mini-player, a full-screen Now Playing view with seek controls, previous/next queue navigation, and automatic advancement to the next track.
- **Background Media Controls** — System and notification media controls powered by `audio_service`.
- **Offline Audio Library** — Import audio files you own from device storage into the app's private storage for offline playback and management.
- **Appearance & Settings** — Switch between dark and light themes with persistent preferences.

## 🛠️ Technologies Used

| Category | Packages |
|---|---|
| **Framework & Language** | Flutter, Dart (`^3.12.3`), Material 3 |
| **Audio & Media** | `just_audio`, `audio_service` |
| **Streaming & Networking** | `youtube_explode_dart`, `http` |
| **Storage & Files** | `path_provider`, `path`, `permission_handler` |
| **Tooling & Icons** | `cupertino_icons`, `flutter_lints` |

> ℹ️ Double-check the exact package names/versions against your `pubspec.yaml` — a couple of entries above were reconstructed from a screenshot and may need a small correction.

## ⚙️ Installation

### Prerequisites

- Flutter SDK (`3.x` or later; Dart SDK `^3.x.x`)
- A platform toolchain for your target device (e.g. Android Studio / Android SDK for Android)

For Android builds, accept the Android SDK licenses:

```bash
flutter doctor --android-licenses
```

### Setup

**1. Clone the repository**

```bash
git clone https://github.com/Ritik-Singh/ritify.git
cd ritify
```

**2. Install dependencies**

```bash
flutter pub get
```

## ▶️ How to Run

Run the app on a connected device or emulator:

```bash
flutter run
```

Run the test suite:

```bash
flutter test
```

## ⬇ Download

[**Download the latest APK**](https://github.com/ritikofficial787-cpu/ritify/releases/download/v1.0.0/app-release.apk) <!-- replace # with your release link -->

## 📜 Notes & Third-Party Notices

- Imported offline audio is copied into the app's private storage and is **not** uploaded or downloaded from YouTube. App metadata is stored in platform preferences.
- YouTube Music access and playback depend on YouTube's services and may change without notice. Use is subject to YouTube's terms and regional availability.
- See `THIRD_PARTY_NOTICES.md` for third-party dependency license notices.

## 👤 Author

**Ritik Singh**
GitHub: [@Ritik-Singh](https://github.com/Ritik-Singh)

<div align="center">
<img src="https://capsule-render.vercel.app/api?type=waving&color=gradient&customColorList=6,11,20&height=100&section=footer" width="100%"/>
</div>
