# Medico

Flutter, MVVM, `provider`, `sqflite`. Single device, offline, stock counted in strips.

## Run

From this folder, with Flutter installed (Dart 3.5 or newer):

```bash
flutter create --org com.garima --project-name medico --platforms android .
flutter pub get
flutter analyze
flutter test
flutter run
```

`flutter create` adds the Android folder and keeps the files already here.

## Structure

```
lib/
  models/            plain data classes
  data/database/     SQLite schema
  data/repositories/ all database queries
  features/<name>/
    view_models/     state and rules (ChangeNotifier)
    views/           widgets only
```

View -> ViewModel -> Repository -> SQLite. Views never touch the database.

## Progress

- [x] Day 1: project setup, navigation, all tables, add/list/search medicines
- [ ] Day 1: scan test on real packs
- [ ] Day 2: add stock (manual and scan), stock table, filters
- [ ] Day 3: sell flow (earliest expiry first), patients, history
- [ ] Day 4: remove stock, movement history, notifications, dashboard
- [ ] Day 5: JSON export, validation, tests, APK
