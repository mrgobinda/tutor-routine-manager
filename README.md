# TutorRoutineManager

Offline-first tutor management app built with Flutter, `sqflite`, and Material 3. No ads, no accounts, and no preloaded sample data.

## Features

- **Today Dashboard & Calendar:** Daily schedule overview and monthly class view.
- **Batches & Students:** Batch-wise student rosters, attendance logs, class notes, and exam marks.
- **Fee Ledger:** Monthly fee tracking with partial payments and WhatsApp fee reminders.
- **Personal Reminders & Security:** Custom reminders and PIN lock.
- **Data Ownership:** Local SQLite storage, CSV export, and JSON backup/restore. See [PRIVACY.md](PRIVACY.md).

## Download (Android)

1. Open the [Latest Release](https://github.com/mrgobinda/tutor-routine-manager/releases/latest).
2. Download the `.apk` file under **Assets** and install it on your Android device.

## Run from Source

```bash
git clone [https://github.com/mrgobinda/tutor-routine-manager.git](https://github.com/mrgobinda/tutor-routine-manager.git)
cd tutor-routine-manager
flutter create --project-name tutor_routine_manager --platforms android,ios .
flutter pub get
flutter run
```

### Android (WhatsApp Links)

In `android/app/src/main/AndroidManifest.xml`, inside `<manifest>` (outside `<application>`):

```xml
<queries>
  <intent>
    <action android:name="android.intent.action.VIEW" />
    <data android:scheme="https" />
  </intent>
</queries>
```

Set `minSdkVersion 21` (default in recent Flutter).

### iOS

Add `https` under `LSApplicationQueriesSchemes` in `ios/Runner/Info.plist`.

## Storage

`sqflite` database `tutor_routine.db` with one table per collection (`batches`, `students`, `feePayments`, `attendanceLogs`, `batchNotes`, `examScores`, `reminders`, `beforeLeavingItems`, `settings`), where each row stores an `id` and JSON `data`.

## Copyright

All Rights Reserved. Source code is publicly visible for transparency; copying, modification, or redistribution is not permitted without explicit permission.
