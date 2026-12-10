# ERIS Distribution

Arabic, offline-first Flutter app for managing security and cleaning
distributions across ERIS stations.

## Features

- Four independent morning/night security and cleaning sections.
- Local SQLite storage for stations, personnel, supervisors, and notes.
- Dashboard counts sourced from the local database.
- Arabic RTL interface, station/person search, and station-grouped reports.
- PDF print/save and PNG sharing for distribution reports.

The initial database contains the 22 stations defined in
`lib/core/constants.dart`. It does not create personnel records.

## Run

Install Flutter with Android support, then run:

```sh
flutter pub get
flutter analyze
flutter run
```

The app stores its database in the Android application documents directory;
no server connection is required.
