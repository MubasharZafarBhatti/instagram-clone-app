# Instagram Clone — Flutter App

A full-stack Instagram-style social app built with Flutter. It includes authentication, a photo/video feed, stories, reels, messaging, search, profiles, and post creation.

The app talks to a Node.js/Express backend (included separately in `Instagram_Clone_Backend`) that stores data in MongoDB and media in Cloudinary.

## Features

### Authentication
- Register with username, email, and password
- Log in with email and password
- In-memory sessions expire after 12 hours. Sign in again after an app or server restart.
- Passwords are hashed on the server with bcrypt

### Home feed
- Scrolling feed of posts from people you follow
- Stories row with a full-screen story viewer
- Like and comment on posts
- Share posts through the messages flow
- Pull-to-refresh style feed loading
- Light and dark theme support (follows the system)

### Reels
- Vertical video reels
- Video playback with `video_player`
- Like, comment, and share actions

### Search
- Search users by username
- Open a user's profile
- Follow / unfollow

### Messages
- Chat list
- One-to-one conversations
- Send text messages
- Share a post into a chat

### Profile
- Profile photo, username, bio
- Posts grid
- Followers and following counts
- Edit profile (username, bio, profile image)
- Log out

### Create post
- Pick an image or video from the device
- Add a caption
- Upload to the backend (media is stored on Cloudinary)

### Post detail
- Full post view
- Comments list
- Like and comment actions

## Tech stack

| Layer | Technology |
|---|---|
| Framework | Flutter / Dart |
| HTTP client | `dio` |
| Session | In-memory bearer token |
| Media picking | `image_picker` |
| Video | `video_player`, `visibility_detector` |
| Backend | Node.js, Express, MongoDB, Cloudinary |
| API host | Configurable HTTPS server |

## Backend

- **Backend repository:** https://github.com/MubasharZafarBhatti/instagram_clone_backend/tree/privacy-update

Use fictional accounts on a test backend. Use the privacy-update backend branch. It verifies session tokens and chat membership. Use only fictional media because uploaded files can be accessible by URL.

## Getting started

### Requirements

- Flutter SDK with Dart 3.12 or newer
- Android Studio or VS Code with the Flutter extension
- An Android device/emulator or an iOS simulator

### Run

```bash
flutter pub get
flutter run --dart-define=API_BASE_URL=https://your-service.example/api
```

Replace the example with your HTTPS test server. The default address is intentionally invalid. URLs in a client build are visible, so never include credentials.

## Project structure

```
Instagram_Clone_App/
├── lib/
│   ├── main.dart                     # App entry, theme, bottom navigation
│   ├── Screens/
│   │   ├── auth_screen.dart          # Login / register
│   │   ├── home_screen.dart          # Feed + stories + story viewer
│   │   ├── reels_screen.dart
│   │   ├── messages_screen.dart
│   │   ├── search_screen.dart
│   │   ├── profile_screen.dart
│   │   ├── create_post_screen.dart
│   │   ├── post_detail_screen.dart
│   │   └── edit_profile_screen.dart
│   ├── services/
│   │   └── api_service.dart          # All HTTP calls to the backend
│   └── widgets/
│       ├── post_media_box.dart
│       ├── post_video_player.dart
│       ├── share_post_bottom_sheet.dart
│       ├── user_avatar.dart
│       └── video_thumbnail_box.dart
├── android/
├── ios/
├── web/
├── windows/
├── linux/
├── macos/
├── test/
└── pubspec.yaml
```

## Notes

- The Android application ID is currently `com.example.instagram_clone`. Change it to your own unique ID before publishing to Google Play.
- Story **viewing** is built into `home_screen.dart`. Story **upload** is not implemented in this version; the two empty placeholder files that existed in the original folder were removed from this clean copy.
- The Flutter app contains **no API keys or server secrets**. All sensitive credentials live in the backend's environment variables.
- A basic widget smoke test is included in `test/widget_test.dart`.
- Release signing is not configured. Follow the Flutter documentation to create your own keystore; never commit it.
