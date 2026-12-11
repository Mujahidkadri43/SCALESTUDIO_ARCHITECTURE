# ScaleStudio

**Professional Architectural Measurement, Engineering, AR Scanning, 3D Modelling & BIM Platform**
Target Platforms: **Android (API 26+)** & **iOS (iOS 15+)**
Framework: **Flutter** + Native **Kotlin** & **Swift**

## How to Build & Download the Android APK on GitHub

1. Create a new GitHub repository (e.g., `scalestudio`).
2. Extract `scalestudio-github-repo.zip` and push all files (including `.github/workflows/android_apk_build.yml` and `.gitignore`) to the `main` branch.
3. Open the **Actions** tab in your GitHub repository.
4. Click the workflow run **ScaleStudio Android APK & AAB Build**.
5. Download the compiled artifacts:
   - `scalestudio-debug-apk` (`app-debug.apk`)
   - `scalestudio-release-apk` (`app-release.apk`)
   - `scalestudio-release-aab` (`app-release.aab`)

## Optional: Protected Release Signing (Google Play)

Never commit `.jks` keystores or `key.properties`. Add these GitHub Repository Secrets under **Settings → Secrets and variables → Actions**:
- `ANDROID_KEYSTORE_BASE64`
- `ANDROID_KEY_ALIAS`
- `ANDROID_KEY_PASSWORD`
- `ANDROID_STORE_PASSWORD`

See `SCALESTUDIO_ARCHITECTURE.md` for the complete system architecture, SQLite schema, mathematical specifications, and Phase 1–7 Feature Implementation Tracker.
