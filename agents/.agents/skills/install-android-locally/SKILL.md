---
name: install-android-locally
description: Build and install an Android app on the user's own phone over USB or wireless debugging. Use when the user says to install a build, PR or APK on their phone (a model name such as "17T Pro" or "X3" counts), or when adb or the Android SDK seems missing.
---

# Install on the phone

## 1. Find adb and the phone

`adb` missing from `PATH` doesn't mean it isn't installed. Look in `$ANDROID_HOME`, the project's `local.properties`, then `~/.local/opt/android-sdk`, `~/Android/Sdk` and `~/Library/Android/sdk`.

`adb devices -l` lists serials with model names. Match the model the user named, and pass `-s <serial>` on every command. With several phones and no name given, ask which one.

Nothing listed:
1. **Wireless**: `adb mdns services` lists phones with wireless debugging on. `adb connect <ip>:<port>` for an `_adb-tls-connect` entry. A phone this computer has never paired needs `adb pair`: ask for the six-digit code with T3's `request_secret`.
2. **USB**: check `lsusb`. A phone that shows there but not in adb needs USB debugging turned on and the "Allow" prompt accepted. Xiaomi also needs *Install via USB*.

Only then tell the user what to switch on.

## 2. Build

Follow the project's own instructions for the variant, JDK and SDK. Build the branch or PR the user means, and note its commit. When there's a debug build with its own application id, use it: it installs beside the stable app. `java` missing: look in `~/.local/opt/jdk21` and the system JDKs, and set `JAVA_HOME` for that command only.

## 3. Install

`adb -s <serial> install -r <apk>` keeps the app's data. Wait for `Success`.

- `INSTALL_FAILED_UPDATE_INCOMPATIBLE`: the signing keys differ. Rebuild with the matching key. Uninstalling erases the app's data and permissions, so do that only with the user's yes.
- `INSTALL_FAILED_USER_RESTRICTED` (Xiaomi): the phone is showing a prompt to accept.

Then do the project's after-install steps. HyperOS resets *display over other apps* and drops the notification listener on every install, so an app that needs them looks broken until they are restored. Chronotif's steps are in its AGENTS.md under Verifying.

## 4. Check and report

Read the version back with `adb shell dumpsys package <id> | grep -E 'versionName|lastUpdateTime'`.

Tell the user, in this order: which build is on which phone (PR or commit, and debug or stable), what to open, what to try, what they should see, and anything you changed on the phone.
