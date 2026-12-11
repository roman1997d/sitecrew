# SiteCrew Trader

Mobile app for SiteCrew workers. Companies stay on the website.

The app talks to the existing SiteCrew API:

- sign in and worker registration
- feed, stories from companies you follow, likes, comments, saves, new posts
- open jobs, applications, find work, company profiles
- messages and alerts
- profile, availability, trade interests, verification, saved posts

## Run

```bash
cd mobile/sitecrew_trader
flutter pub get
flutter run
```

The default API is `https://sitecrew.uk`. For a local API:

```bash
# iOS simulator
flutter run --dart-define=API_BASE_URL=http://127.0.0.1:4000

# Android emulator
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:4000
```

Cleartext HTTP is allowed in debug builds so a local API works. Release builds should use HTTPS.
