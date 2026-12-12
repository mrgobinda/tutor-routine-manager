# TutorRoutineManager (Flutter + sqflite + Material 3)

Offline-first tutor app: Today dashboard, Calendar, Batches (students / attendance / notes & exams / marks),
fee ledger with partial payments + WhatsApp reminders, personal reminders, PIN lock, CSV export, JSON backup/restore.
No ads, no sample data.

## Run
```
cd tutor_routine_manager
flutter create --project-name tutor_routine_manager --platforms android,ios .   # adds platform folders, keeps lib/ & pubspec
flutter pub get
flutter run
```
### Android (WhatsApp links)
In `android/app/src/main/AndroidManifest.xml`, inside `<manifest>` (outside `<application>`):
```xml
<queries>
  <intent><action android:name="android.intent.action.VIEW"/><data android:scheme="https"/></intent>
</queries>
```
Set `minSdkVersion 21` (default in recent Flutter).
### iOS
Add to `ios/Runner/Info.plist`: `LSApplicationQueriesSchemes` → `https`.

## Storage
sqflite DB `tutor_routine.db`, one table per collection: batches, students, feePayments, attendanceLogs,
batchNotes, examScores, reminders, beforeLeavingItems, settings (each row: `id`, JSON `data`).
