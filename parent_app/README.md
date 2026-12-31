# Family Safety — Parent App (Flutter)

Phase 0 scaffold with dashboard UI and sample data.

## First run

Platform folders are not generated yet. From this folder run:

```bash
flutter create --platforms=android --project-name family_safety_parent .
flutter pub get
flutter run
```

Note: `flutter create .` may regenerate `lib/main.dart`. If it does, restore
it from git: `git checkout -- lib/main.dart`.

## Next steps

1. Create the Firebase project and run `flutterfire configure`.
2. Uncomment Firebase dependencies in `pubspec.yaml`.
3. Replace sample data in `lib/main.dart` with Firestore streams.
