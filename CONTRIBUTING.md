# Panduan Kontributor

Dokumen ini menjelaskan cara menyiapkan project MotoManage di komputer masing-masing dan aturan
yang harus diikuti agar repository tetap aman dan bersih.

## 1. Prasyarat

| Tool | Versi / Catatan |
|---|---|
| Flutter | 3.47+ (Dart 3.13+) |
| Android SDK | compile/target API 36, NDK `28.2.13676358` |
| Java | JDK 21 |
| Node.js | hanya untuk `firebase-tools` (deploy hosting / privacy policy) |

## 2. Setup Pertama Kali

```bash
git clone https://github.com/Bima565/proyek_motomanager_3.git
cd proyek_motomanager_3
flutter pub get
```

Minta **3 file** ini ke ketua kelompok (Bima) lewat jalur privat — WhatsApp/Japri, jangan grup
publik dan jangan pernah di-commit:

| File | Letakkan di |
|---|---|
| `.env` | root project |
| `android/key.properties` | `android/` |
| `android/app/upload-keystore.jks` | `android/app/` |

Setelah ketiganya ada, langsung bisa build dan install tanpa setup Firebase/SHA tambahan.

### 2.1 Buat `.env`

File `.env` **tidak ada di repository** karena berisi API key rahasia. Minta nilainya ke ketua
kelompok (Bima) lewat jalur privat (WhatsApp/Japri), lalu:

```bash
cp .env.example .env
```

Isi `.env`:

```dotenv
BREVO_API_KEY=xkeysib-...
BREVO_SENDER_EMAIL=...@gmail.com
FIREBASE_WEB_API_KEY=AIza...
FIREBASE_ANDROID_API_KEY=AIza...
```

Tanpa file ini aplikasi tetap bisa dibuild, tetapi fitur kirim OTP email akan gagal dengan pesan
`Brevo API Key belum dikonfigurasi`.

### 2.2 `google-services.json`

File `android/app/google-services.json` **ikut di-commit** karena hanya berisi konfigurasi client
Firebase (bukan secret server) dan dibutuhkan agar semua orang bisa build tanpa setup tambahan.
Jangan mengganti isinya kecuali kamu memang menambah fingerprint/package baru di Firebase Console.

### 2.3 Keystore rilis — wajib untuk semua build

Project ini menandatangani **semua** build type (debug, profile, release) dengan upload keystore
yang sama. Tujuannya agar SHA-1 APK identik di mesin mana pun, sehingga Google Sign-In langsung
jalan tanpa perlu mendaftarkan fingerprint baru. Karena itu keystore bukan opsional.

Minta dua file ini ke Bima secara privat:

```
android/key.properties
android/app/upload-keystore.jks
```

Isi `key.properties` kurang lebih:

```properties
storePassword=<password keystore>
keyPassword=<password key>
keyAlias=upload
storeFile=upload-keystore.jks     # relatif terhadap android/app/
```

`storeFile` di-resolve relatif terhadap folder `android/app/`, jadi nilai
`upload-keystore.jks` berarti `android/app/upload-keystore.jks`.

Kalau dua file itu tidak ada, build tetap berhasil tetapi jatuh ke debug key lokal — SHA-1-nya
tidak terdaftar di Firebase, jadi **Google Sign-In gagal** dengan `ApiException: 10` (login
email/password tetap normal).

### 2.4 Google Sign-In

Fingerprint yang terdaftar di Firebase Console untuk `com.motomanage.app`:

| SHA-1 | Sumber |
|---|---|
| `E4:61:E8:7E:...:5E:B6` | `upload-keystore.jks` — dipakai semua build type project ini |
| `9A:4A:DF:DC:...:EF:68`, `27:E2:E7:11:...:39:F2` | debug keystore lama, tidak dipakai lagi |

Karena build.gradle memaksa semua build type memakai upload key, kamu **tidak perlu** mengurus
fingerprint. Cukup pastikan `key.properties` + `upload-keystore.jks` ada.

Verifikasi setelah setup:

```bash
flutter build apk --debug --dart-define-from-file=.env
apksigner verify --print-certs build/app/outputs/flutter-apk/app-debug.apk
# SHA-1 harus e461e87ec4307c5fd91f93916ea676ee964e5eb6
```

## 3. Menjalankan Aplikasi

Selalu sertakan `--dart-define-from-file=.env`:

```bash
flutter run --dart-define-from-file=.env          # debug di HP
flutter build apk --release --dart-define-from-file=.env
flutter build appbundle --release --dart-define-from-file=.env
```

`.env` sengaja **tidak** didaftarkan sebagai asset `pubspec.yaml`. Kalau dibundel sebagai asset,
`BREVO_API_KEY` ikut masuk ke dalam APK dan bisa diekstrak siapa pun. Dengan `--dart-define`,
nilainya ikut ter-compile ke kode dan tidak tersimpan sebagai file terpisah.

Tanpa flag itu aplikasi tetap bisa dibuka, tetapi fitur kirim OTP email gagal dengan
`Brevo API Key belum dikonfigurasi`.

## 4. Sebelum Push: Jalankan Pemeriksaan

```bash
flutter analyze     # wajib tanpa error
flutter test        # wajib lulus
```

CI tidak memblokir, jadi tanggung jawabmu memastikan keduanya bersih.

## 5. Aturan File Rahasia — JANGAN DI-COMMIT

File berikut sudah masuk `.gitignore`. Kalau kamu membuat yang baru, pastikan juga ter-ignore:

| File | Isi |
|---|---|
| `.env` | Brevo API key, Firebase API key |
| `*-firebase-adminsdk*.json` | Service account Firebase (akses penuh database) |
| `*.jks`, `*.keystore`, `key.properties` | Signing key Play Store |
| `db_*.json`, `*.dump`, `*.sql` | Export database |
| `.claude/`, `.commandcode/`, `.idea/`, `.vscode/` | State lokal tool/editor |

Cek sebelum commit:

```bash
git status
git check-ignore -v .env android/key.properties
```

Kalau tidak muncul karena ter-ignore, jangan di-`git add -f`.

### Kalau terlanjur ter-commit

Jangan hanya menghapus filenya di commit baru — isinya tetap ada di riwayat. Segera:

1. **Rotasi kredensialnya** (buat API key Brevo baru, revoke service account Firebase lama).
2. Kabari ketua kelompok.
3. Bersihkan riwayat dengan `git filter-repo` (minta bantuan Bima, ini operasi destruktif).

## 6. Alur Kerja Git

Repo memakai satu branch `main`. Alur yang dipakai:

```bash
git checkout -b feat/nama-fitur       # branch baru per fitur
# ...kerjakan perubahan...
flutter analyze && flutter test
git add .
git commit -m "feat: deskripsi singkat"
git push -u origin feat/nama-fitur
```

Lalu buka Pull Request ke `main` di GitHub. Jangan push langsung ke `main` kalau ada PR terbuka.

### Format commit

```
feat: menambah halaman laporan pengadaan
fix: memperbaiki parsing rupiah pada input stok
docs: memperbarui panduan setup
refactor: memisahkan service transaksi
```

### Yang perlu diperhatikan saat merge

- `android/app/build.gradle.kts` — konflik sering terjadi di sini (namespace, signing, R8).
  Pastikan `applicationId` tetap `com.motomanage.app` dan blok `signingConfigs` tidak terhapus.
- `lib/hooks/firebase_options.dart` — `appId` Android harus `1:596413030925:android:bd62869ffd7dbf682aeb44`.
  Kalau berubah, Google Sign-In gagal di build rilis.
- `pubspec.yaml` — jangan masukkan `.env` kembali ke daftar `assets`.

## 7. Perubahan yang Menyentuh Firebase / Play Store

Perubahan berikut **hanya boleh dilakukan oleh pemilik project Firebase (Bima)**, karena
memengaruhi build semua orang:

- Menambah/menghapus fingerprint SHA di Firebase Console
- Mengganti `google-services.json`
- Mengubah `applicationId` / `namespace`
- Menambah dependency Firebase atau mengubah versi SDK

Ajukan lewat issue/PR dengan penjelasan, jangan langsung push.

## 8. Checklist Pull Request

- [ ] `flutter analyze` tanpa error
- [ ] `flutter test` lulus
- [ ] Tidak ada file `.env`, keystore, atau service account yang ikut ter-add
- [ ] `git status` hanya berisi file yang memang dimaksudkan
- [ ] Deskripsi PR menjelaskan apa yang diubah dan cara mengujinya
