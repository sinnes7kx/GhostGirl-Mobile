# M04 Android first export and device acceptance

Main reviewed: 4c4cf2483a798cdec44ba4c839f8024b61c9a6f9. Godot 4.5.1 Standard (GL Compatibility). Main has no Android export preset. PR #66 supplies lifecycle improvements and a separate profiler scene; merge/review it before running final M04 acceptance. This guide and the device collector can be reviewed independently.

## Workstation preparation

- Godot 4.5.1 Standard and matching 4.5.1 export templates (Editor > Manage Export Templates).
- OpenJDK 17, Android Studio or Android command-line SDK, platform-tools 35.0.0+, build-tools 35.0.0, platform android-35, latest command-line tools, NDK 28.1.13356709 and CMake 3.10.2.4988404.
- Official version-specific guide: https://docs.godotengine.org/en/4.5/tutorials/export/exporting_for_android.html
- Python 3 is optional for the device snapshot helper, not required for playing or building the game.
- In Godot Editor Settings > Export > Android, set Java SDK Path to the JDK root and Android SDK Path to the SDK root (on Windows commonly %LOCALAPPDATA%/Android/Sdk).
- Use a physical Android phone, data cable and USB debugging. Authorize your own workstation on the phone and verify it appears as device in the output of adb devices. Do not send the device serial or signing credentials to anyone.

## Create a local debug export

1. Use a disposable checkout or separate copy and record its Git commit. Open the root project.godot.
2. Project > Export > Add > Android. Use a local test preset named Android Debug. Keep the existing renderer and landscape orientation.
3. Choose a distinct test package identifier, for example org.sinnes7kx.ghostgirl.mobiletest, if not already occupied. This avoids overwriting an existing app and its saves. Enable arm64-v8a for a phone that supports it; retain armeabi-v7a if needed by the chosen device. Leave Gradle build disabled for the initial template-based APK unless a dependency requires it.
4. Export Project as a debug APK. Keep it outside tracked repository files. Do not commit credentials, private keystores, SDK paths or production signing information.
5. Install the debug APK on the authorized test phone using Godot remote deploy or adb install -r path/to/GhostGirl-debug.apk. Do not uninstall a previous installation merely to resolve signing errors without backing up its data. A separate package is preferable.
6. Verify launch, menu and first room. Do not treat successful export as device acceptance.

The package ID is an example, not a production ID decision. No export preset or production project settings are changed by this PR.

## Collect repeatable evidence

From the repository root, with the debug game open on the phone:

    python tools/android_device_report.py --package org.sinnes7kx.ghostgirl.mobiletest --output m04_android_report.json

If adb is not on PATH, use --adb with the full platform-tools/adb executable path. If multiple devices are connected, select the intended authorized device with --serial. The helper does not install, launch, clear or modify the app; it collects Android model, OS/API, ABI, screen size/density and an app-specific memory snapshot if available. It omits the serial from JSON and refuses to overwrite a prior report. Review the report before sharing. Missing commands are recorded rather than interpreted as success; an unavailable package query is not proof the app is absent. An ADB snapshot does not measure FPS or establish physical-device playtest success.

After PR #66 is integrated, use its docs/M04_MOBILE_REVIEW.md and opt-in profiler for frame interval percentiles and room load times. Use a temporary debug-only profiler export, not a production main-scene change. Repeat samples with the actual game active, record build, room, device, refresh rate and thermal conditions. Keep the memory snapshot and Godot profile JSON separate, and do not compare static Godot memory directly with Android PSS.

## Physical playtest checklist

- Launch menu, start first puzzle and solve using real touch. Check both handedness layouts and button sizes.
- Walk and aim simultaneously; jump and use hook; check near corners, safe-area insets, clipped labels and gesture cancellation.
- Hold a carried object, pause/resume, background/foreground, restart with two fingers held. No unintended throw or stuck input.
- Check settings, saves and reload with the test package. Never clear production app data.
- Profile representative rooms and cosmetic effects at least twice, with idle and active 20-second samples. Record median, p95 and p99 frame intervals and observed hitches. Target 60 FPS (16.67 ms) or an explicitly approved low-end 30 FPS (33.33 ms).
- Report any failures with reproduction steps and optional screenshots or video. Do not mark checks passed unless actually performed.

## Validation of this helper

Local Python unittest command:

    python -m unittest discover -s tools -p test_android_device_report.py -v

Five mocked ADB tests passed: authorized selection, ambiguous/unauthorized selection, package validation, partial query failures and privacy, and missing-package memory-query behavior. CLI help also ran. No ADB executable or connected phone was available in the local execution environment; actual APK export, device commands and playtest are unverified. M04 remains in progress.
