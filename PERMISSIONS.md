# EarTune – Permissions, in plain English

| Permission | Asked on screen? | Why EarTune needs it |
|---|---|---|
| `MODIFY_AUDIO_SETTINGS` | No (given automatically) | Lets the app change sound effects, i.e. turn the bass, mid and treble up or down. Without it the equalizer cannot work. |
| `BLUETOOTH_CONNECT` ("Nearby devices") | **Yes**, Android 12+ only, with a reason shown first | Tells EarTune when Bluetooth headphones or speakers connect, so it can load the setting you saved for them. The app does not scan for, pair with or control any device. |
| `BLUETOOTH` (Android 11 and older only) | No (given automatically) | The same as above, for older phones. |
| `FOREGROUND_SERVICE` + `FOREGROUND_SERVICE_SPECIAL_USE` | No (given automatically) | Keeps the equalizer working while you use other apps (YouTube, Spotify and so on), and lets it switch settings when headphones connect, even if EarTune is closed. |
| `POST_NOTIFICATIONS` | **Yes**, Android 13+ only, with a reason shown first | Shows the small "EarTune – Equalizer is on" notification. Android requires this notification while the equalizer runs in the background. If you say no, the equalizer still works; you just will not see the notification. |

**Not used:** Internet, location, contacts, storage, microphone, camera. No login, no ads, no tracking.

### Play Store note
`FOREGROUND_SERVICE_SPECIAL_USE` needs a short explanation in the Play Console
(App content → Foreground service permissions). Suggested text:
> "EarTune applies the user's chosen sound equalizer to all audio on the phone and switches to the saved setting when a known headphone device connects. This must keep running while the user listens in other apps."
