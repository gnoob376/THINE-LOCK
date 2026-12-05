# THINE LOCK — Admin Dashboard Prototype

This is a Flutter UI prototype for THINE ENTERPRISE. It currently uses in-memory demo data only. It does not yet include authentication, cloud storage, payment processing, or Android device-management/locking.

## Build an APK from a phone using GitHub Actions

1. Extract this ZIP on your Android phone.
2. Create a GitHub repository named `THINE-LOCK` with a `README.md`.
3. In the repository, use **Add file → Upload files** and upload `pubspec.yaml`, the `lib` folder (including `main.dart`), and this `.github/workflows/build.yml` file. Keep the `.github/workflows/` folder path exactly as shown. If the mobile uploader cannot upload the hidden `.github` folder, create `.github/workflows/build.yml` in GitHub using **Add file → Create new file**, then paste the workflow content from this file.
4. Commit the files to the `main` branch.
5. Open the repository's **Actions** tab. Select **Build THINE LOCK APK**, then **Run workflow** if it has not started automatically.
6. When the run completes successfully, open the run, scroll to **Artifacts**, and download `thine-lock-debug-apk`. Extract it and install `app-debug.apk` on your Android phone. Android may ask permission to install apps from that browser/file manager.

The workflow generates the standard Android platform folder during the build, so it is not included in this source ZIP.

## Important limitations

- This is a dashboard UI prototype. Records are demo-only and disappear when the app closes.
- No Firebase, admin sign-in, payment verification, remote commands, or device locking is implemented.
- A normal app cannot silently or arbitrarily lock other phones. Any future device restriction feature must use supported Android Enterprise/Device Owner enrollment, transparent customer consent, lawful contract terms, and preserve emergency and essential safety functions. Compatibility varies by brand/model and must be tested.
