# C-Tools

by FKStudio IT Solution. Kotak perkakas PDF dan foto untuk Android, dibangun dari
`PRD_Aplikasi_Toolkit_Mobile.md` (Fase 1 dan sebagian Fase 2). Semua proses berjalan di HP.

## Menjalankan

```bash
flutter pub get
flutter run                                  # HP atau emulator yang terhubung
flutter test                                 # logika dan semua layar
flutter build apk --release --split-per-abi  # APK untuk dibagikan langsung
flutter build appbundle --release            # AAB untuk Play Store
```

Tes engine butuh perangkat: `cd android && ./gradlew :app:connectedDebugAndroidTest`.
Untuk menyimpan gambar semua layar: `SHOTS=/tmp/shots flutter test test/screens_test.dart`.

## Isi

| Folder | Isi |
|---|---|
| `lib/registry` | Daftar tool (manifest PRD 11.2). Beranda, pencarian, batas, dan menu bagikan membaca dari sini |
| `lib/features/flow` | Alur bersama: pilih, atur, proses, hasil |
| `lib/features/tools` | Panel khusus per tool |
| `lib/widgets/glyph.dart` | Gambar tool yang bergerak |
| `lib/l10n` | Teks Indonesia dan Inggris |
| `android/.../ctool/*.kt` | Engine native: PDF, gambar, hapus background, job, file |

Arah desain ada di `DESIGN.md`.

### Menambah tool

1. Tambah entri di `lib/registry/tools.dart`.
2. Tambah satu baris di `Tools.execute` (`Jobs.kt`) dan fungsi engine-nya.
3. Tambah teks di `app_id.arb` dan `app_en.arb`.
4. Bila opsinya tidak cukup dengan `ChoiceOption`, tambah panel di `features/tools/panels.dart`.
5. Tambah tes di `EngineTest.kt`.

## Rilis otomatis

Setiap push ke `main` diuji oleh GitHub Actions. Bila versinya belum punya tag, GitHub langsung
membangun APK, membuat tag `v<versi>`, dan menerbitkan rilis. Untuk merilis versi baru:

1. Naikkan `version` di `pubspec.yaml`, termasuk angka setelah `+` (contoh `1.0.1+2`).
2. Samakan `appVersion` di `lib/core/app_info.dart`.
3. Tambah bagian `## 1.0.1` di `CHANGELOG.md` (folder utama repo).
4. Push ke `main`.

### Kunci tanda tangan

Rilis hanya terbit bila kuncinya benar, supaya versi baru selalu bisa dipasang menimpa versi lama.
Kuncinya dibuat satu kali. Simpan cadangannya, lalu isi secret di GitHub:

```bash
keytool -genkeypair -v -keystore ~/ctool-upload.jks -alias ctool -keyalg RSA -keysize 4096 -validity 10000
base64 -w0 ~/ctool-upload.jks
```

Di repo: **Settings > Secrets and variables > Actions**, tambahkan `KEYSTORE_BASE64` (hasil perintah
kedua), `KEYSTORE_PASSWORD`, `KEY_ALIAS` (`ctool`), dan `KEY_PASSWORD`. Rilis berisi APK dan AAB untuk
Play Store.

## Sebelum rilis ke Play Store

- [ ] **Kunci tanda tangan**, lihat bagian di atas. Untuk build di laptop, isi `android/key.properties`
      (`storeFile`, `storePassword`, `keyAlias`, `keyPassword`). Jangan masukkan ke git.
- [ ] **ID aplikasi** `id.fkstudio.ctool` tidak bisa diganti setelah terbit. Pastikan sudah sesuai.
- [ ] **Logo** kunci pas adalah draf dan perlu persetujuan. Cek juga nama C-Tools di Play Store dan merek dagang (Q8).
- [ ] **Email dukungan**: isi `supportEmail` di `lib/core/app_info.dart`.
- [ ] **Analytics dan crash**: sambungkan Firebase atau lainnya ke `Analytics(sink: ...)` di `main.dart`.
      Saat ini tidak ada data yang dikirim. Perbarui kebijakan privasi bila ini berubah.
- [ ] **Kebijakan privasi** di aplikasi perlu ditinjau hukum dan dipasang di alamat web untuk Play Console.
- [ ] **Scan dokumen** perlu dicoba di HP dengan Google Play Services terbaru.
- [ ] **Model HD** diunduh dari rilis GitHub proyek rembg. Pindahkan ke server sendiri, dan pastikan
      lisensi model `silueta` dan `u2netp` cocok untuk pemakaian komersial.
- [ ] Uji di HP nyata RAM 2 sampai 3 GB, Android 8 sampai 16.

## Keputusan

- **PDFBox-Android** (Apache 2.0) untuk mengubah PDF, **PdfRenderer** bawaan Android untuk menggambar.
- **ONNX Runtime 1.22**, bukan versi terbaru: ukurannya separuh dan sudah mendukung page 16 KB.
- **Media3 Transformer** untuk video, memakai encoder bawaan HP. MP3 tidak dibuat karena Android tidak punya encodernya; M4A disalin tanpa mengubah kualitas.
- **CameraX + ZXing** untuk QR, supaya bekerja tanpa Google Play Services.
- **Penutup data di Lindungi KTP selalu hitam penuh**, karena blur dan mosaik bisa dibaca ulang.
- **Pengecekan versi** memakai halaman rilis GitHub, jadi repo harus publik selama cara ini dipakai. Untuk build Play Store,
  isi `"update_check": false` di `assets/config/flags.json`. Salinan yang dipasang dari Play otomatis tidak mengecek.
- **Foto ke teks** memakai model ML Kit yang ikut di dalam APK, supaya bekerja tanpa internet dan tanpa Google Play Services.
- **Batas gratis** (10 file untuk Gabung) dimatikan lewat `free_limits` di `assets/config/flags.json`
  karena paket Pro baru ada di Fase 2. Batas yang berlaku sekarang 50 file dan 500 MB.
- **Hasil disimpan di ruang aplikasi** sampai masa simpan habis. Database hanya mencatat folder hasil, tanpa nama file.
