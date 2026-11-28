# Tramino Temporani

A real, original 3D endless-runner starter project made with Godot 4.

## Game features in this starter
- Original title screen: **TRAMINO FOR DOMINICAN MEMBERS**
- Three-lane running, lane switching, jumping and sliding
- Procedurally spawned obstacles and collectible coins
- Score and game-over/restart loop
- Original simple 3D shapes; no Temple Run artwork, characters, music or copied assets

## Open and test
1. Install Godot 4.3 or a compatible Godot 4.x release.
2. Open `project.godot` in Godot.
3. Press Play (F6/F5). Use Left/Right, Up/Down or swipe on a touchscreen.

## Build an Android APK
The GitHub Actions workflow in `.github/workflows/android-apk.yml` attempts a debug APK build.
1. Create a **public** GitHub repository named `Tramino-Temporani`.
2. Upload the contents of this ZIP to the repository (not the ZIP file itself).
3. Open the **Actions** tab and run **Build Tramino Android APK**.
4. When it finishes, open the workflow run and download the `Tramino-Temporani-debug-apk` artifact.

You may need to configure the Android export preset in Godot if the runner image or Godot version changes. This is a playable prototype, not a finished commercial game.
