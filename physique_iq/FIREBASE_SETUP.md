# Firebase Setup Instructions for PhysiqueIQ

## Step 1: Create Firebase Project

1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Click "Create Project" or "Add Project"
3. Name it "PhysiqueIQ" (or your preferred name)
4. Enable Google Analytics (optional)
5. Wait for project creation

## Step 2: Register Android App

1. In Firebase Console, click the Android icon
2. Enter package name: `com.example.physique_iq`
3. Enter app nickname: "PhysiqueIQ Android"
4. Download `google-services.json`
5. Place it in: `android/app/google-services.json`

## Step 3: Register iOS App (if needed)

1. Click "Add app" → iOS
2. Enter bundle ID: `com.example.physiqueIq`
3. Download `GoogleService-Info.plist`
4. Place it in: `ios/Runner/GoogleService-Info.plist`

## Step 4: Enable Authentication

1. In Firebase Console → Authentication → Sign-in method
2. Enable "Google" provider:
   - Click Google
   - Toggle "Enable"
   - Add support email
   - Save
3. Enable "Email/Password" provider (optional)

## Step 5: Enable Firestore

1. In Firebase Console → Firestore Database
2. Click "Create database"
3. Choose "Start in test mode" (for development)
4. Select a location close to your users
5. Click "Create"

## Step 6: Run FlutterFire CLI

```bash
# Install FlutterFire CLI
dart pub global activate flutterfire_cli

# Configure Firebase for your Flutter app
flutterfire configure --project=YOUR_PROJECT_ID
```

This will generate `lib/firebase_options.dart` automatically.

## Step 7: Update main.dart

Replace `Firebase.initializeApp()` with:

```dart
import 'firebase_options.dart';

await Firebase.initializeApp(
  options: DefaultFirebaseOptions.currentPlatform,
);
```

## Step 8: Android Configuration

Add to `android/build.gradle`:
```gradle
buildscript {
    dependencies {
        classpath 'com.google.gms:google-services:4.4.0'
    }
}
```

Add to `android/app/build.gradle` at the end:
```gradle
apply plugin: 'com.google.gms.google-services'
```

## Step 9: SHA-1 for Google Sign-In (Android)

Run this command to get your SHA-1:
```bash
cd android
./gradlew signingReport
```

Add the SHA-1 fingerprint to Firebase Console → Project Settings → Your apps → Android app → SHA-1

## Troubleshooting

### "No Firebase App" error
Make sure `firebase_options.dart` is generated and imported

### Google Sign-In not working
- Check SHA-1 is added to Firebase
- Ensure Google Sign-In is enabled in Authentication

### Firestore permission denied
Update Firestore rules for testing:
```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /{document=**} {
      allow read, write: if request.auth != null;
    }
  }
}
```
