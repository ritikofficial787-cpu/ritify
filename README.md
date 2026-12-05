<div align="center">

<img src="https://capsule-render.vercel.app/api?type=waving&color=gradient&customColorList=6,11,20&height=180&section=header&text=Ritify&fontSize=60&fontColor=ffffff&animation=fadeIn&desc=Stream.%20Search.%20Save%20Offline.&descAlignY=65&descSize=18" width="100%"/>

<img src="https://readme-typing-svg.demolab.com/?font=Fira+Code&size=20&pause=1000&color=1DB954&center=true&vCenter=true&width=700&lines=A+Flutter+music+player+built+for+YouTube+Music;Live+search+%7C+Streaming+%7C+Offline+library;Dark+%26+Light+themes+with+persistent+prefs;Built+with+AI-assisted+dev+%2B+reverse-engineered+APIs" alt="Typing SVG" />

<p>
  <img src="https://img.shields.io/badge/Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white" />
  <img src="https://img.shields.io/badge/Dart-0175C2?style=for-the-badge&logo=dart&logoColor=white" />
  <img src="https://img.shields.io/badge/Material%203-757575?style=for-the-badge&logo=materialdesign&logoColor=white" />
  <img src="https://img.shields.io/badge/platform-Android-3DDC84?style=for-the-badge&logo=android&logoColor=white" />
</p>

<p>
  <img src="https://img.shields.io/badge/Built%20with-AI%20Assisted%20Dev-blueviolet?style=for-the-badge&logo=openai&logoColor=white" />
  <img src="https://img.shields.io/badge/Powered%20by-Reverse%20Engineered%20API-orange?style=for-the-badge&logo=hackthebox&logoColor=white" />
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
    <td><img src="img1.jpeg" width="200"/></td>
    <td><img src="img2.jpeg" width="200"/></td>
    <td><img src="img3.jpeg" width="200"/></td>
    <td><img src="img%204.jpeg" width="200"/></td>
  </tr>
  <tr align="center">
    <td>Home / Discover</td>
    <td>Search</td>
    <td>Now Playing</td>
    <td>Library / Settings</td>
  </tr>
</table>
</div>

> Your repo already has `img1.jpeg`, `img2.jpeg`, `img3.jpeg` and `img 4.jpeg` in the root, so the paths above point straight at them.
>
> ⚠️ **Rename `img 4.jpeg` to `img4.jpeg`** (remove the space) if you can — spaces in filenames are a common source of broken image links on GitHub and in other tools. I've used `img%204.jpeg` (URL-encoded space) above as a workaround so it renders either way, but a plain rename is more reliable long-term.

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

## 🤖 AI-Assisted Development & Reverse Engineering

<div align="center">
<img src="https://readme-typing-svg.demolab.com/?font=Fira+Code&size=16&pause=800&color=FF8C00&center=true&vEenter=true&width=650&lines=No+official+YouTube+Music+API+%E2%80%94+so+we+reverse-engineered+it;AI+tools+helped+scaffold%2C+debug%2C+and+refine+the+Dart+client;Endpoints+%26+signatures+traced+from+the+official+web+client" alt="Typing SVG" />
</div>

- **Reverse-engineered API layer** — YouTube Music has no public developer API, so stream resolution, search, and home-feed data are obtained by replicating the requests the official web client makes (via `youtube_explode_dart` and custom request/response handling), then parsing the responses into app models.
- **AI-assisted development** — Large parts of this project (API client structure, error handling, UI boilerplate, and debugging of streaming edge cases) were built with help from AI coding tools, then reviewed and refined by hand.
- **Why this matters** — Because the integration isn't an official API, endpoints and response formats can change without notice (see [Notes & Third-Party Notices](#-notes--third-party-notices)). Contributions that keep the reverse-engineered layer resilient to upstream changes are especially welcome.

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

[**Download the latest APK**](https://github.com/ritikofficial787-cpu/ritify/releases/download/v1.0.0/app-release.apk)) <!-- replace # with your release link -->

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
