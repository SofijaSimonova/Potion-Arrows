# 02 · Setup: Godot + web build (Android optional)

Goal: early in Session 1 you can export a web build that plays in your phone's browser. **Do this first.** Do not discover export problems in your last session.

You only need sections 1, 2, 2b and 9. The Android part is optional and adds no points.

> Tip: hand this file to your AI assistant along with any error message. It is written to be AI-readable.

---

## 1 · Install Godot

1. Go to **https://godotengine.org/download**
2. Download the **latest stable 4.x** for your OS (standard version for GDScript, .NET version if you want C#).
3. Unzip and run. No installer needed.
4. Create a new project. Renderer: **Compatibility** (required for the web build).

Project settings to set now (Project → Project Settings):

| Setting | Value |
|---|---|
| Display → Window → Size → Viewport Width / Height | `1080` / `1920` |
| Display → Window → Handheld → Orientation | `Portrait` |
| Display → Window → Stretch → Mode | `canvas_items` |
| Display → Window → Stretch → Aspect | `expand` |
| Input Devices → Pointing → Emulate Touch From Mouse | `On` |

---

## 2 · Install export templates

Editor → **Manage Export Templates** → **Download and Install**.
(Must match your exact Godot version.)

---

## 2b · Web export (HTML5)

1. Project → **Export** → Add… → **Web**.
2. Leave **Thread Support** off (default). This avoids special server headers and works on itch.io and GitHub Pages.
3. Export to an empty folder as `index.html`.
4. Test locally (opening the file directly will not work):
   ```bash
   cd your_export_folder
   python -m http.server 8000
   ```
   Open `http://localhost:8000`. To test on your phone, use your laptop's local IP on the same Wi-Fi.
5. Publish a link:
   - **itch.io** (easiest): new project → Kind: HTML → upload a zip of the export folder → tick "This file will be played in the browser" → set viewport to 540x960 and enable mobile friendly + fullscreen button. If you don't want it public, set visibility to "Restricted" and send us the password or access link with your email.
   - **GitHub Pages**: push the export folder to a repo, enable Pages.
6. Open the link on your phone, in a private browser window, to make sure it works for someone else.

Tips: keep the build small (compress audio as OGG/MP3, downscale textures). The first load must be under ~15 seconds on mobile data. Use touch input, not keyboard.

Official docs: https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html

---

**Optional from here: Android APK.** Skip to section 9 if you only ship the web build.

## 3 · Install Java (JDK)

Install **OpenJDK 17** (recommended; newer JDKs are also supported), for example from https://adoptium.net.

---

## 4 · Install the Android SDK

Easiest path: install **Android Studio** (https://developer.android.com/studio), open it once, then:
SDK Manager → install:

- Android SDK Platform-Tools
- Android SDK Build-Tools (latest, e.g. 36.x)
- Android SDK Platform (latest, e.g. Android 36)
- Android SDK Command-line Tools (latest)
- NDK + CMake only if you turn on Gradle builds / plugins

If you are on Godot 4.8+, **Project → Setup Android Build...** can download the Android and Java SDKs for you.

Note the SDK path (shown at the top of the SDK Manager). It is the folder that contains `platform-tools/adb`.

---

## 5 · Point Godot to Java + SDK

Editor → Editor Settings → **Export → Android**:

| Field | Value |
|---|---|
| Java SDK Path | your JDK 17 folder |
| Android SDK Path | your Android SDK folder |

For a debug APK Godot uses a **debug keystore** (recent versions create one automatically; if export complains, set Debug Keystore under Editor Settings → Export → Android). Debug is enough.

---

## 6 · Create the Android export preset

Project → **Export** → Add… → **Android**

| Option | Value |
|---|---|
| Package → Unique Name | `com.<yourname>.<gamename>` |
| Package → Name | your game name |
| Architectures | `arm64-v8a` on (others optional) |
| Screen → Orientation | Portrait |
| Gradle Build | Off (unless you need plugins) |

Click **Export Project** → uncheck "Export With Debug" only if you set up a release keystore → save as `game.apk`.

---

## 7 · Get it on your phone

Option A (fastest, repeatable):

1. Phone: Settings → About → tap Build Number 7 times → Developer Options → **USB debugging On**.
2. Connect USB. In Godot, the **Android remote deploy** button (top right) appears. Click it. The game launches on the phone.

Option B: copy `game.apk` to the phone and open it (allow "install unknown apps").

---

## 8 · Common problems

| Symptom | Fix |
|---|---|
| "Export templates missing" | Step 2, version must match |
| "Invalid Java SDK path" | Point to the JDK root folder, not `/bin` |
| "Could not find build tools" | Install Build-Tools in SDK Manager, restart Godot |
| Black screen on phone | Renderer: try **Compatibility** (Project Settings → Rendering → Renderer) |
| Game too small / stretched | Re-check stretch mode + aspect in step 1 |
| Touch not working | Use `InputEventScreenTouch` / `InputEventScreenDrag`, or keep "emulate mouse from touch" on |

---

## 9 · Git

```bash
git init
```

Use the official Godot `.gitignore` (excludes `.godot/` cache):
https://github.com/github/gitignore/blob/main/Godot.gitignore

Add these lines too:

```
*.apk
.env
*.keystore
```

---

**Official docs:** https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html
