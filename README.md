# Strict Focus Tracker

A Flutter mobile application designed to enforce strict focus sessions. 

## Requirements Addressed
- **Authentication**: Firebase Authentication (Email & Password).
- **Session Persistence**: App securely maintains user session across app restarts.
- **Strict Focus Tracking**: Utilizes `WidgetsBindingObserver` to listen to OS-level app lifecycle changes. The session immediately fails if the app goes into the background, is minimized, or interrupted by a lock screen.
- **Notification System**: A mock backend service in `notification_service.dart` triggers a webhook containing user details when a violation occurs.

## How to Setup and Run
*(Note: Flutter was not detected as a command line application in your workspace, so these are the standard setup instructions for running the code provided).*

1. **Install Flutter:** Ensure you have the Flutter SDK installed on your machine.
2. **Install Dependencies:**
   ```bash
   cd focus
   flutter pub get
   ```
3. **Firebase Setup:**
   - Install the FlutterFire CLI: `dart pub global activate flutterfire_cli`
   - Run `flutterfire configure` in the root of this project.
   - Select your Android and iOS projects to generate the `firebase_options.dart` file.
   - Go to the Firebase Console, enable "Authentication", and turn on the "Email/Password" sign-in method.
   - Add the options to the `Firebase.initializeApp()` block in `lib/main.dart`
4. **Run the App:**
   ```bash
   flutter run
   ```

## Suggestions to Reduce Bypassing (Within OS Limits)
It is inherently difficult to completely "lock" a user into a standard application without MDM (Mobile Device Management) profiles.
However, to ensure they cannot bypass the tracking within OS limits:
1. **Rely on Inactivity:** The current implementation correctly listens for `AppLifecycleState.inactive` and `paused`. Even pulling down the notification shade or getting an incoming full-screen call forces an `inactive` state on iOS/Android, which we use to instantly kill the session.
2. **App Pinning / Guided Access:** Instruct users to enable "App Pinning" (Android) or "Guided Access" (iOS) when using the app. This prevents the user from accidentally pressing the home button or getting interrupted by other applications.
3. **No Offline Bypassing:** Ensure that Firebase Auth and the Webhook requests are queued or timestamped securely so that users cannot turn off Wi-Fi before exiting the app to avoid the violation payload.
