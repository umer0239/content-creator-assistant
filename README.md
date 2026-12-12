# CreatorFlow (Flutter, offline-first)

Requires Flutter 3.24+ (Dart 3.3+). No backend, no sign-up; everything is stored in SQLite and the app sandbox.

## Run in VS Code
1. Install the Flutter + Dart extensions, then run `flutter doctor`.
2. Generate the platform folders in a fresh project:
   `flutter create --org com.creatorflow --platforms=android,ios creatorflow_app`
3. Copy this zip's `lib/` folder and `pubspec.yaml` over the new project's (replace both). Delete `test/widget_test.dart`.
4. Android setup (needed for notifications and opening links):
   - `android/app/src/main/AndroidManifest.xml`, inside `<manifest>`:
     ```xml
     <uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
     <uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>
     <uses-permission android:name="android.permission.VIBRATE"/>
     <queries><intent><action android:name="android.intent.action.VIEW"/><data android:scheme="https"/></intent></queries>
     ```
     and inside `<application>`:
     ```xml
     <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver"/>
     <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">
       <intent-filter>
         <action android:name="android.intent.action.BOOT_COMPLETED"/>
         <action android:name="android.intent.action.MY_PACKAGE_REPLACED"/>
       </intent-filter>
     </receiver>
     ```
   - `android/app/build.gradle.kts`: in `compileOptions` add `isCoreLibraryDesugaringEnabled = true`, and add
     `dependencies { coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.0.4") }`
     (Groovy `build.gradle`: `coreLibraryDesugaringEnabled true` and `coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.0.4'`).
5. `flutter pub get`, then `flutter run`.
6. Build the APK: `flutter build apk --release` → `build/app/outputs/flutter-apk/app-release.apk`
