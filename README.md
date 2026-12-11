# EarTune

An Android app (Flutter) that lets you set your own sound equalizer (bass, mid,
treble) and **save a separate setting for each pair of headphones**: Bluetooth,
wired or the phone speaker. When a saved Bluetooth device connects, its setting
loads by itself.

- Android 8.0 (API 26) and above
- No login, no internet, everything is stored on the phone
- Light and dark mode (Auto / Light / Dark in Settings)

## Screens

| Screen | What it does |
|---|---|
| **Home** | Presets: Flat, Bass Boost, Vocal Clear, Podcast, Gaming. Tap one to apply it. Shows which device is playing now. |
| **Equalizer** | 5 vertical sliders (60 Hz, 230 Hz, 910 Hz, 3.6 kHz, 14 kHz), each −12 to +12 dB. On/Off switch, **Reset**, **Save for this device**. |
| **My Devices** | Your saved devices and their settings. Tap to load, swipe to delete (with Undo). |
| **Settings** | Privacy note, app version, light/dark mode, permission button, **Rate this app**. |

If the phone blocks equalizer changes, the app shows:
*"Your phone does not allow sound changes on this device."*

## Setup (step by step)

1. **Install Flutter** (3.50 or newer): https://docs.flutter.dev/get-started/install
2. **Install Android Studio** and, inside it, the Android SDK
   (SDK Manager → install the latest Android SDK Platform and Build-Tools).
3. Check everything is ready:
   ```bash
   flutter doctor
   ```
   Fix anything shown with a red ✗ (usually: accept Android licences with
   `flutter doctor --android-licenses`).
4. Get the code and its packages:
   ```bash
   git clone https://github.com/venuikkada/Ear-tune.git
   cd Ear-tune
   flutter pub get
   ```
5. Connect your Android phone with a USB cable and turn on
   **Developer options → USB debugging**. Then:
   ```bash
   flutter run
   ```
6. To make an installable APK file:
   ```bash
   flutter build apk --release
   ```
   The file is at `build/app/outputs/flutter-apk/app-release.apk`.
   For the Play Store, build `flutter build appbundle` and set up your own
   signing key first (https://docs.flutter.dev/deployment/android).

Run the tests with `flutter test`.

> **Test on a real phone.** The Android emulator usually has no working
> equalizer, so it will show the "does not allow sound changes" message.

## How it works (short version)

```
Flutter screens (lib/)  ──MethodChannel "eartune/equalizer"──►  MainActivity.kt
                        ◄──EventChannel "eartune/device_events"─  (headphones in/out)
                                                                    │
                                    EqEngine.kt  ◄──────────────────┤
                       (android.media.audiofx.Equalizer)            │
                                    ▲                               │
                                    └──── EqService.kt (foreground service:
                                          keeps EQ on, auto-loads per device)
```

### Folder guide

| File | What's inside |
|---|---|
| `lib/main.dart` | App start, light/dark theme, bottom tabs |
| `lib/state/app_state.dart` | All app logic: presets, sliders, save/load devices, auto-switch |
| `lib/models/` | Data classes and the 5 presets |
| `lib/services/storage.dart` | Saving on the phone (SharedPreferences) |
| `lib/services/equalizer_channel.dart` | Messages to/from the Android side |
| `lib/screens/` | The 4 screens |
| `lib/widgets/` | Vertical slider, mini bar chart, banners, permission dialog |
| `android/.../EqEngine.kt` | Drives Android's built-in Equalizer |
| `android/.../EqService.kt` | Background service + notification |
| `android/.../AudioOutputs.kt` | Works out which headphones are playing |
| `android/.../NativeStore.kt` | Copy of saved devices, used when the app is closed |
| `PERMISSIONS.md` | Every permission and why |

## Honest limitations

- **Not every app can be changed.** EarTune uses the phone's main audio output
  (session 0) and also attaches to apps that announce their audio
  (Spotify, YouTube Music and most music players do). Some apps and some phone
  brands (often Samsung with Dolby Atmos on, or some Xiaomi/Realme models) ignore
  or block outside equalizers. On those, the sound may not change.
- **Only one equalizer wins.** If another equalizer app (or the phone's built-in
  one, e.g. Dolby or Wavelet) is on, they may fight. Turn the other one off.
- **Device names are the key.** Two headphones with the exact same name share
  one saved setting.
- **Phone killers.** Some phones close background apps aggressively. If
  auto-switching stops after a while, set EarTune's battery setting to
  "Unrestricted" / "No restrictions".

## Website (landing page + privacy policy)

The `website/` folder holds a simple static page for EarTune and the privacy
policy that Google Play asks for. It is live on a temporary Hostinger domain:

- Home: https://wholesome-goldenrod-termite-83.hostingersite.com/
- Web preview of the app (pretend devices, no real sound change):
  https://wholesome-goldenrod-termite-83.hostingersite.com/app/
- Privacy policy (paste this link into the Play Console):
  https://wholesome-goldenrod-termite-83.hostingersite.com/privacy.html

Deploy details are saved in `.hostinger/site.json`.

To rebuild the web preview: `flutter build web --release --base-href /app/ --no-web-resources-cdn`,
then put `build/web` into the site's `app/` folder next to the `website/` files.
In a browser the app uses `lib/services/demo_channel.dart` (pretend devices)
instead of the real Android equalizer.
