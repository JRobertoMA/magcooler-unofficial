# MagCooler

**[Leer en español](README.es.md)**

An unofficial Android app, optimized for tablets, that controls the **Black Shark MagCooler 6Pro** (model BR62) over Bluetooth LE. It replaces the official *Shark Arsenal* app.

![Landscape layout: monitor panel and cooling controls](docs/en/landscape-cooling.png)

> **Disclaimer.** This project is not affiliated with, endorsed by, or connected to Black Shark. "Black Shark", "MagCooler" and "Shark Arsenal" are trademarks of their respective owners. The BLE protocol was documented independently for interoperability. Use at your own risk.

## Features

- **Cooling:** OC, Smart, Silent and Custom (levels 1–5) modes.
  - Custom 5 is blocked when the power supply can't deliver it.
  - Without USB-PD fast charging the cooler only accepts Silent; the app explains why instead of failing silently.
- **Lighting:**
  - Standard effects with palettes, color modes, brightness and speed.
  - Temperature-reactive lighting.
  - A **PixelCanvas** editor for the 16-LED ring (up to 15 frames), with saved profiles.
- **Screen:** turn the cooler screen on/off, screen saver with ordered data fields, built-in animations and images, and your own image (crop it, or pick one frame of a GIF).
- **Options:** desktop mode, low-temperature protection (−25…0 °C) and scheduled shutdown (30 min steps, up to 12 h).
- **Monitoring:**
  - Cold/hot side, fan RPM, power and supply voltage.
  - A single chart combining the cooler with the device's own sensors: back, battery, CPU, GPU, front and screen. Ranges: 5 min, 30 min or the whole session.
  - Session statistics: change since start, min/max and time stable.
- **Background:**
  - Persistent notification with quick actions, a floating bubble and a home-screen widget.
  - Automatic reconnection. If the cooler is gone for a minute, everything shuts down to save battery.
- **Layouts:** landscape tablet (monitor panel + control tabs), portrait tablet and phone.
- **Updates:** check for new versions from GitHub Releases inside the app (Options → App updates, or About → Updates). Before Android asks you to confirm the install, the app checks the download against the SHA-256 published by GitHub, the package name and the signing key. Automatic checking is off by default; the internet permission is used only for this.
- **Languages:** English and Spanish. The app follows the system language; on Android 13+ you can also pick it per app (Settings → Apps → MagCooler → Language).

## Screenshots

| Lighting | Screen |
|---|---|
| ![Lighting tab](docs/en/landscape-lighting.png) | ![Screen tab](docs/en/landscape-screen.png) |

| Portrait | Notification and floating bubble |
|---|---|
| ![Portrait layout](docs/en/portrait.png) | ![Notification and bubble](docs/en/notification-bubble.png) |

## Requirements

- Android 8.0 (API 26) or newer with Bluetooth LE.
- A Black Shark MagCooler 6Pro (BR62).
- A USB-PD power supply (and cable) for all modes. The cooler reports the negotiated voltage:

| Voltage | Power | Modes |
|---|---|---|
| 15 V | up to 34 W | all, including Custom 5 |
| 12 V | 25 W | up to Custom 4 |
| 0 V (no USB-PD) | 7 W | Silent only |

- Close *Shark Arsenal* first: the cooler accepts a single connection.

## Building

Requirements: Flutter (stable), JDK 21 and the Android SDK.

```bash
cd app
flutter pub get
flutter test
flutter build apk --release
```

Without a signing key, release builds are signed with the debug key (fine for local testing). To sign with your own key, copy `app/android/key.properties.example` to `app/android/key.properties` and fill it in. That file is git-ignored.

## Repository layout

| Path | Contents |
|---|---|
| `app/` | Flutter app (Dart + native Android: foreground service, bubble, widget, thermal sensors) |
| `app/lib/protocol.dart` | BR62 frame builders and parsers |
| `app/lib/ble_link.dart` | Thin Bluetooth layer; the only file that talks to the BLE library |
| `app/test/` | Protocol tests against captured frames, and connection tests with a simulated cooler |
| `PROTOCOL.md` | The BLE protocol, documented for interoperability (Spanish) |
| `tools/parse_btsnoop.py` | Decodes Android HCI snoop logs / bugreports into BR62 frames |

## Support the project

MagCooler is free and will stay free. If it's useful to you, you can support its development with a donation via [PayPal](https://paypal.me/jrobertoma). Thank you!

## License

The code in this repository is licensed under the [Mozilla Public License 2.0](LICENSE).

Dependencies keep their own licenses: Bluetooth LE is handled by [universal_ble](https://pub.dev/packages/universal_ble) (BSD-3-Clause). The app lists every third-party license under *About → Third-party licenses*.
