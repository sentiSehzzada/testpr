# Flutter platform setup

This repository keeps the Dart application source independent of generated Flutter platform projects.

From the `mobile` directory, with Flutter 3.38+ installed, run:

```bash
flutter create --platforms=android,ios .
flutter pub get
```

Then add these Android permissions to `android/app/src/main/AndroidManifest.xml` inside `<manifest>`:

```xml
<uses-permission android:name="android.permission.INTERNET" />
<uses-permission android:name="android.permission.CAMERA" />
<uses-permission android:name="android.permission.RECORD_AUDIO" />
<uses-permission android:name="android.permission.POST_NOTIFICATIONS" />
<uses-permission android:name="android.permission.FOREGROUND_SERVICE" />
<uses-permission android:name="android.permission.FOREGROUND_SERVICE_CAMERA" />
<uses-permission android:name="android.permission.FOREGROUND_SERVICE_MICROPHONE" />
```

Set Android `minSdk` to 24 or newer.

Add these iOS keys to `ios/Runner/Info.plist`:

```xml
<key>NSCameraUsageDescription</key>
<string>Camera access is required for private photo and video messaging and video calls.</string>
<key>NSMicrophoneUsageDescription</key>
<string>Microphone access is required for private voice messages and calls.</string>
<key>NSPhotoLibraryUsageDescription</key>
<string>Photo library access is required to select media for private messaging.</string>
<key>NSPhotoLibraryAddUsageDescription</key>
<string>Photo library access is required to save edited media.</string>
```

Set the iOS deployment target to 13.0 or newer.

Screen capture on iOS requires the ReplayKit broadcast-extension flow; the Dart call service provides the WebRTC media path but the production iOS broadcast extension must be configured in Xcode. Android screen capture requires the MediaProjection permission flow exposed by the WebRTC plugin.
