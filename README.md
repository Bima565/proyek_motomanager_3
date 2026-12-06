# MotoManage

A mobile-based motorcycle management application designed to facilitate vehicle tracking, user management, and workshop service operations.

## Description

MotoManage provides a motorcycle record and management system with integrated account authentication. The application supports user registration, native password creation, and account recovery via email OTP verification.

## Tools and Technologies

- **Flutter**: Cross-platform mobile UI framework.
- **Dart**: Programming language used for development.
- **Material 3**: Design system for the user interface.

## APIs and Services

- **Firebase Authentication**: User authentication service (Email/Password and Google Sign-In).
- **Cloud Firestore**: Cloud NoSQL database for real-time data storage.
- **Brevo REST API**: Email delivery service for OTP verification codes and password resets.

## Privacy Policy & Account Deletion

Live on Firebase Hosting:

- **Kebijakan Privasi** — https://motomanagekel3.web.app/privacy-policy.html
- **Hapus Akun** — https://motomanagekel3.web.app/hapus-akun.html
- **Dasbor Superadmin** — https://motomanagekel3.web.app/superadmin.html

Sumbernya `web/privacy-policy.html`, `web/hapus-akun.html`, dan `web/superadmin.html`.
Untuk memperbarui:

```bash
flutter build web --release --dart-define-from-file=.env
npx firebase-tools deploy --only hosting --project motomanagekel3
```

`firebase.json` menunjuk `public: build/web`, dan `.firebaserc` sudah mengunci project
`motomanagekel3`, jadi `--project` sebenarnya opsional.

> **Perhatian.** `flutter build web` kadang tidak menyalin semua file HTML dari `web/`
> ke `build/web/`. Sebelum deploy, pastikan ketiganya ada:
>
> ```powershell
> Copy-Item 'web\privacy-policy.html','web\hapus-akun.html','web\superadmin.html' 'build\web\' -Force
> Get-ChildItem 'build\web\*.html'
> ```
>
> Kalau `privacy-policy.html` tidak ikut ter-deploy, URL yang sudah kamu daftarkan di
> Play Console akan menjadi 404 dan aplikasi bisa ditolak.

`superadmin.html` adalah **halaman demo statis** (data contoh di memori). Halaman ini
memakai **gerbang login Firebase Auth**: pengguna harus masuk dengan akun yang punya
`role = Superadmin` di koleksi Firestore `user`; akun admin/kasir ditolak. Tombol reset
hanya mengosongkan data di halaman itu, bukan Firestore sungguhan — untuk benar-benar
menghapus data, perlu Firebase Auth + Admin SDK di sisi server.

Gunakan kedua URL di atas saat mengisi Play Console:

- **App content → Privacy policy** → URL kebijakan privasi
- **App content → Data safety → Account deletion** → URL hapus akun

Users can delete their own account and data in-app from **Profil → Hapus Akun Permanen**.

## Setup untuk Kontributor

Mau ikut mengembangkan project ini? Baca [CONTRIBUTING.md](CONTRIBUTING.md). Singkatnya:

```bash
git clone https://github.com/Bima565/proyek_motomanager_3.git
cd proyek_motomanager_3
flutter pub get
cp .env.example .env     # lalu isi API key yang diminta dari ketua kelompok (privat)
flutter run --dart-define-from-file=.env
```

File `.env`, keystore, dan service account Firebase tidak disimpan di repository. Minta lewat
jalur privat, jangan pernah di-commit.

## Android Release Build

The release build enables R8 code shrinking and resource shrinking. Configure signing before
building for the Play Store:

1. Create an upload keystore:

   ```bash
   keytool -genkey -v -keystore android/app/upload-keystore.jks \
     -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```

2. Copy `android/key.properties.example` to `android/key.properties` and fill in the store
   password, key password, alias, and keystore path. Both `key.properties` and `*.jks` are
   git-ignored.

3. Build. `.env` **tidak** dibundel sebagai asset — key disuntik saat compile supaya tidak bisa
   diekstrak dari APK. Selalu sertakan flag ini:

   ```bash
   flutter run --dart-define-from-file=.env
   flutter build appbundle --release --dart-define-from-file=.env
   ```

Without `android/key.properties`, the build falls back to the local debug keystore. Google Sign-In
then fails with `ApiException: 10`, so treat `key.properties` + `upload-keystore.jks` as required.

### Signing: one key for every build type

`android/app/build.gradle.kts` applies the upload keystore to **all** build types (debug, profile,
release). Every APK therefore has the same SHA-1 —
`E4:61:E8:7E:C4:30:7C:5F:D9:1F:93:91:6E:A6:76:EE:96:4E:5E:B6` — on any machine, which is already
registered in Firebase. Nobody needs to register a per-machine debug fingerprint.

Verify after setup:

```bash
flutter build apk --debug
apksigner verify --print-certs build/app/outputs/flutter-apk/app-debug.apk
# SHA-1 must be e461e87ec4307c5fd91f93916ea676ee964e5eb6
```

If you use Play App Signing, builds downloaded from Play are re-signed by Google, so also add the
App Signing SHA-1 (Play Console → Setup → App signing) to Firebase.

## Play Store Submission Checklist

- [ ] `applicationId` is `com.motomanage.app` (no `com.example.*`).
- [ ] Register an Android app with package `com.motomanage.app` in Firebase Console and download
      the new `google-services.json`; Google Sign-In fails against the old `com.example` client.
- [ ] Privacy policy URL is live and pasted into Play Console → App content → Privacy policy.
- [ ] Data safety form matches runtime behaviour (account data, workshop records, email delivery).
- [ ] Account deletion is reachable in-app and the data deletion URL is set in Play Console.
- [ ] Upload keystore created, `android/key.properties` filled, AAB signed with the upload key.
- [ ] `flutter build appbundle --release` succeeds and the AAB installs on a real device.
- [ ] Store listing: title, short/full description, screenshots, feature graphic, content rating.
- [ ] Test with a real account on a real device: login, transaction, stock, report, delete account.
