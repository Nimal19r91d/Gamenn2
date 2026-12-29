# CAMPING SUV — Enhanced Android source (Godot 4.4.1)

This is an enhanced, procedural 3D driving/camping prototype intended for Android. It is a source project, not a prebuilt APK.

## Graphics work included
- Godot Mobile renderer selected for a modern mobile 3D pipeline.
- PBR materials with procedural normal and roughness maps on the terrain, road and vehicle paint.
- Filmic tonemapping, contrast/saturation grading, directional shadows and atmospheric fog.
- More detailed forest foliage, rocks, vehicle roof rack, grille, mirrors, side steps and wheel hubs.
- Lightweight Boids-style bird flock movement (separation, alignment and cohesion).
- Existing touch driving, braking, camera switching and campsite retained.

## Build Android APK from GitHub on a phone
1. Upload the **contents** of this folder to the root of your GitHub repository. Include the hidden `.github` folder.
2. Open the repository's **Actions** tab.
3. Choose **Build Android APK** and tap **Run workflow**, or push the files to the `main` branch.
4. Open the successful workflow run and download the `CampingSUV-Android-APK` artifact.
5. Extract the artifact ZIP; it contains `CampingSUV-debug.apk`.

## Honest status / limitations
- The project has not been run in the Godot editor or compiled in this environment. GitHub Actions must complete successfully before an APK can be called build-ready.
- Graphics are procedural and improved, but this is not yet photorealistic: no professionally authored high-poly SUV asset, scanned terrain, authored 4K texture set, physically simulated suspension, or advanced real-time reflections are included.
- Normal/roughness maps are generated procedurally at runtime. Performance and visual quality must be checked on the target Android device.
- The APK workflow exports a debug build. A signed release build needs a private release keystore and secure signing configuration.
