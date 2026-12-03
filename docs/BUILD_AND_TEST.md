# Build, test, and release checklist

## Automated validation

Every push and pull request runs the Godot 4.4.1 CI workflow:

1. Imports the project in headless editor mode.
2. Loads the configured main scene and runs a short headless smoke test.
3. Fails the workflow if Godot exits with an import, parse, or startup error.

A green CI run is a useful import/startup gate. It does not prove gameplay correctness, multiplayer security, visual quality, or Android device performance.

## Local editor test

1. Install Godot 4.4.1 (or verify compatibility before changing engine versions).
2. Clone the repository and open the project folder in Godot.
3. Let the editor finish importing resources.
4. Run the main scene (F6) and the project (F5).
5. Check the Output and Debugger panels for parse errors, runtime errors, and physics warnings.

## Multiplayer test matrix

- Two Android/desktop clients on the same Wi-Fi: host, join, move, leave, reconnect.
- Try each boss and ordinary enemy with both host and remote player.
- Verify shared enemy/boss HP and reward attribution.
- Verify heavy-blade purchase, potion use, ability unlock and elemental ability energy.
- Verify dash costs 18 energy, cannot be spammed, and rejected requests do not move the client.
- Test host shutdown and client disconnect during combat and while aboard the boat.

## Automated Android debug APK export

The separate `Android debug APK` GitHub Actions workflow can be run manually from the repository Actions tab, and it also runs when the Android preset, project configuration, scripts, scenes, or that workflow change. It installs JDK 17, Android API 34/build-tools 34.0.0, and Godot 4.4.1 export templates, then attempts a debug export using the `Android` preset. If export succeeds, the `AnimeWorld3D-Android-debug` artifact is available in that workflow run for 7 days. A successful CI export is not a substitute for installing and testing the APK on physical Android devices; it is not a release-signed production build.

## Android release gate

- Install matching Godot export templates, Android SDK, build-tools, platform-tools, and a supported JDK.
- Configure an Android export preset and unique application ID.
- Configure release signing outside source control; never commit keystores or passwords.
- Export a debug APK first, install it on physical devices, and inspect logs.
- Test touch controls, safe areas, orientation changes, save/load, suspend/resume, memory use, heat, and sustained frame pacing.
- Profile Ultra, High, Balanced, and Performance settings on representative hardware before selecting defaults.
- Build and sign the release artifact only after the above gates pass.

## Current release status

Godot 4.4.1 import and headless main-scene smoke tests have passed repeatedly in GitHub Actions, including the recent combat and co-op targeting changes. These are import/startup checks only; they do not replace multiplayer gameplay tests. An Android export preset and an automated debug-APK export workflow are present. The workflow must complete successfully before an APK artifact exists; no release signing configuration or physical-device test report is claimed yet.

## Android export preset

The repository now includes an unsigned-secret-free Android preset named **Android** in `export_presets.cfg`. It targets landscape orientation, Android API 24+, API 34 target, and arm64-v8a, with APK as the export format. The preset intentionally contains no release keystore path, alias, or password. It is suitable as a project-side starting point for a debug APK only after the matching Godot 4.4.1 Android export templates and Android SDK/JDK are installed and configured. Never add signing credentials to Git.
