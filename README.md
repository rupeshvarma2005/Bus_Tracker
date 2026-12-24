# Live Bus Tracker (`on_track`)

A cross-platform Flutter application for live, crowdsourced bus tracking powered by Firebase Authentication and Cloud Firestore.

## Features

- **Authentication**: Email and password login/registration via Firebase Auth with automatic auth-state routing (`LoginScreen` / `MapScreen`).
- **Real-Time Bus Map**: Streams live coordinates from the Cloud Firestore `bus_locations` collection and renders bus markers on the map (default center: London, `51.505, -0.09`).
  - **Android / iOS**: Uses Google Maps (`google_maps_flutter`).
  - **Web**: Uses OpenStreetMap tiles (`flutter_map`).
- **Passenger & Driver Modes**: Toggle between viewing live buses (Passenger) and publishing locations (Driver):
  - Enables a GPS button to upload the device's current coordinates to `bus_locations/Bus_<uid>`.
  - Includes a 5-second simulated driver timer (`Bus_Simulated`) for testing movement updates.
- **Sign Out**: Logout action in the app bar returns to the login screen.

## Tech Stack

- **Framework / Language**: Flutter & Dart (`>=2.18.0 <3.0.0`)
- **Backend**: Firebase (`firebase_core`, `firebase_auth`, `cloud_firestore`)
- **Maps**: `google_maps_flutter` (mobile), `flutter_map` + `latlong2` (web)
- **Location**: `geolocator`
- **UI**: Material Design, `cupertino_icons`
- **Android**: Kotlin, Gradle `8.3`, Android Gradle Plugin `8.2.2`, `minSdk 21`

## Project Structure

```text
lib/
  main.dart          # App entry point, Firebase initialization, auth routing
  login_screen.dart  # Email/password login and registration screen
  map_screen.dart    # Live map, Firestore listener, GPS upload, driver toggle
android/             # Android project configuration (uses local.properties for Maps key)
ios/                 # iOS project configuration
web/                 # Web entry point and assets
test/                # Widget tests
```

## Firestore Data Format

Collection: `bus_locations`

| Field | Type | Description |
|---|---|---|
| `busId` | `String` | Bus identifier (e.g. `Bus_<uid>` or `Bus_Simulated`) |
| `lat` | `number` | Latitude |
| `lng` | `number` | Longitude |
| `timestamp` | `Timestamp` | Server timestamp of the last update |

## Local Setup

Sensitive config files are excluded from Git via `.gitignore`, so add them locally before running:

1. **Install dependencies**
   ```bash
   flutter pub get
   ```

2. **Add Firebase Android config**
   - Download `google-services.json` from your Firebase project console.
   - Place it at `android/app/google-services.json` (package name: `com.example.live_bus_tracker`).

3. **Add your Google Maps API key (Android)**
   - Open or create `android/local.properties` and add:
     ```properties
     MAPS_API_KEY=your_google_maps_api_key
     ```
   - `android/app/build.gradle` injects this value into `AndroidManifest.xml` via `manifestPlaceholders`.

4. **Run the app**
   ```bash
   flutter run
   ```
   To target a specific Android emulator:
   ```bash
   flutter emulators
   flutter emulators --launch <emulator_id>
   flutter run -d <device_id>
   ```

## Security Notes

- `android/app/google-services*.json`, `GoogleService-Info.plist`, `lib/firebase_options.dart`, `android/local.properties`, `.env*`, and keystores are ignored in `.gitignore`.
- Never commit API keys, service account JSON files, or signing keystores. Restrict Firebase and Google Maps API keys in the Google Cloud / Firebase Console (by package name/SHA-1 or HTTP referrer).

## Known Limitations

- The web build requires updating the Firebase packages (current `firebase_auth_web` / `firebase_core_web` versions are incompatible with Flutter 3.29) and configuring Firebase JS/Dart initialization in `web/index.html` / `lib/main.dart`.
- `test/widget_test.dart` still contains the default Flutter counter test and needs to be updated for `BusTrackerApp`.
