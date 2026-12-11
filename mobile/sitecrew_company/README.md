# SiteCrew Desk

Company dashboard for SiteCrew, built in Flutter. Workers stay in SiteCrew Trader. This desk is for company accounts: jobs, applicants, the hired crew, messages and the studio.

## Run

```bash
cd mobile/sitecrew_company
flutter pub get
flutter run
```

On the sign-in screen, **Preview the desk** opens a sample site (Harrow & Lime) so the layout can be reviewed without an account. Pull down on Today to reset that sample. The same sample opens from `http://localhost/?preview=1` when you run the web build.

Sign in with a company account to load the live board from `https://sitecrew.uk`.

```bash
flutter run --dart-define=API_BASE_URL=http://127.0.0.1:4000
```

Use `http://10.0.2.2:4000` from an Android emulator.
