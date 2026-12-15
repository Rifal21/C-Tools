# PRD — ToolKit Hub (nama kerja)

**Aplikasi mobile all-in-one: tools dokumen (PDF, konverter) dan tools media (penghapus background, kompres, dll.)**

| | |
|---|---|
| **Versi** | 0.1 (Draft untuk review) |
| **Tanggal** | 15 Desember 2026 |
| **Status** | Draft — menunggu keputusan di Bagian 18 |
| **Pemilik produk** | _(isi nama Anda)_ |
| **Catatan** | Angka target, harga, dan estimasi waktu bertanda **(hipotesis)** adalah titik awal untuk divalidasi, bukan fakta. |

---

## Daftar Isi

1. [Ringkasan Eksekutif](#1-ringkasan-eksekutif)
2. [Analisis Kebutuhan](#2-analisis-kebutuhan)
3. [Konteks Pasar & Kompetitor](#3-konteks-pasar--kompetitor)
4. [Visi, Tujuan, Non-Goals, dan KPI](#4-visi-tujuan-non-goals-dan-kpi)
5. [Pengguna & Persona](#5-pengguna--persona)
6. [Prinsip Produk & UX](#6-prinsip-produk--ux)
7. [Katalog Fitur (Backlog Lengkap)](#7-katalog-fitur-backlog-lengkap)
8. [Kebutuhan Fungsional Inti (CORE)](#8-kebutuhan-fungsional-inti-core)
9. [Spesifikasi Detail Fitur MVP](#9-spesifikasi-detail-fitur-mvp)
10. [Kebutuhan Non-Fungsional](#10-kebutuhan-non-fungsional)
11. [Arsitektur & Teknologi](#11-arsitektur--teknologi)
12. [Monetisasi & Paket](#12-monetisasi--paket)
13. [Privasi, Keamanan, dan Kepatuhan](#13-privasi-keamanan-dan-kepatuhan)
14. [Analytics & Eksperimen](#14-analytics--eksperimen)
15. [Roadmap & Fase Rilis](#15-roadmap--fase-rilis)
16. [Strategi QA & Rilis](#16-strategi-qa--rilis)
17. [Risiko & Mitigasi](#17-risiko--mitigasi)
18. [Pertanyaan Terbuka & Keputusan yang Dibutuhkan](#18-pertanyaan-terbuka--keputusan-yang-dibutuhkan)
19. [Lampiran](#19-lampiran)

---

## 1. Ringkasan Eksekutif

**Masalah.** Orang sehari-hari butuh tugas file yang kecil tapi sering: menggabung PDF, mengubah foto jadi PDF, mengecilkan ukuran file untuk upload ke portal, menghapus background foto. Solusi yang ada tersebar di banyak aplikasi atau situs web yang meminta file diunggah ke server, penuh iklan, atau membatasi fitur gratis dengan ketat.

**Solusi.** Satu aplikasi mobile berisi kumpulan "tools" yang konsisten dan cepat. Prinsip utamanya: **proses di perangkat (on-device) sebisa mungkin**, sehingga cepat, bisa offline, dan dokumen sensitif (KTP, ijazah, slip gaji) tidak meninggalkan HP. Tools yang tidak realistis dijalankan di HP (mis. Word ⇄ PDF dengan layout presisi) diproses lewat server dengan penghapusan file otomatis.

**Kata kunci arsitektur.** Karena Anda menyebut "masih banyak lainnya", produk ini harus dirancang sebagai **platform tools yang bisa diperluas**: menambah tool baru = menambah satu modul + satu manifest, bukan membangun ulang layar dan alur. Ini keputusan desain paling penting di dokumen ini (lihat Bagian 11.2).

**Rekomendasi singkat.**

| Keputusan | Rekomendasi |
|---|---|
| Platform | Android lebih dulu (pasar Indonesia didominasi Android), iOS di Fase 2 |
| Framework | Flutter (alternatif: Kotlin Multiplatform bila tim berbasis Kotlin) |
| Pemrosesan | On-device default; server hanya untuk konversi Office dan fitur berat |
| MVP | 11 tools inti (7 dokumen, 4 gambar) + fondasi platform, tanpa backend |
| Monetisasi | Freemium: iklan terbatas + langganan Pro; fitur server sebagai nilai Pro |
| Pembeda | Privasi (on-device), kompres ke **target ukuran**, Pas Foto, UI Bahasa Indonesia, ringan di HP kelas menengah-bawah |

---

## 2. Analisis Kebutuhan

### 2.1 Interpretasi permintaan

Dari permintaan Anda, saya menarik empat kesimpulan:

1. **Dua kategori besar sudah jelas**: (a) tools dokumen — konverter dokumen, PDF merger, JPG to PDF; (b) tools media — penghapus background dan sejenisnya.
2. **Jumlah tools akan terus bertambah** ("masih banyak lainnya"). Maka katalog, navigasi, pencarian, dan alur proses harus generik.
3. **Ini produk utilitas massal**, bukan aplikasi niche. Pengguna datang dengan satu tujuan ("gabung dua PDF"), ingin selesai dalam hitungan detik, lalu pergi. Metrik dan UX harus mengikuti pola itu.
4. **Belum disebut**: platform, target pasar, tim, anggaran, dan model bisnis. Semuanya saya isi dengan asumsi di 2.3 dan saya tandai sebagai pertanyaan terbuka di Bagian 18.

### 2.2 Kebutuhan eksplisit vs implisit

| Jenis | Kebutuhan |
|---|---|
| **Eksplisit (disebut Anda)** | Konverter dokumen, PDF merger, JPG to PDF, penghapus background, "tools lainnya" |
| **Implisit — pengguna** | Cepat; hasil bisa langsung dibagikan ke WhatsApp/email; ukuran file bisa diatur; tidak perlu daftar akun; aman untuk dokumen pribadi; bisa dibuka dari aplikasi lain ("Buka dengan…") |
| **Implisit — bisnis** | Biaya server terkendali; ada jalur pendapatan; mudah menambah tool; lolos kebijakan Google Play/App Store untuk aplikasi utilitas |
| **Implisit — teknis** | Tahan file besar di HP RAM kecil; akses file sesuai aturan scoped storage; bekerja saat proses dibatalkan, aplikasi ditutup, atau memori habis |

### 2.3 Asumsi kerja

| # | Asumsi | Dampak bila salah |
|---|---|---|
| A1 | Target pasar awal: **Indonesia**, UI Bahasa Indonesia + Inggris | Lokalisasi dan fitur lokal (Pas Foto, ukuran F4) bisa diganti |
| A2 | **Android dulu**, iOS menyusul | Bila iOS wajib dari hari pertama, jadwal MVP bertambah ±3–4 minggu |
| A3 | Tim awal: 2 developer mobile, 1 desainer paruh waktu, 1 QA paruh waktu, backend mulai Fase 2 | Jadwal di Bagian 15 bergeser proporsional |
| A4 | **Tanpa akun pengguna** di MVP (anonim) | Bila butuh sinkronisasi lintas perangkat, perlu auth dan cloud storage |
| A5 | Anggaran server kecil; server baru dipakai di Fase 2 | Bila konverter Office wajib di MVP, backend ikut masuk MVP |
| A6 | Monetisasi freemium (iklan + Pro) | Lihat Bagian 12 untuk alternatif |

### 2.4 Prioritisasi tools

Penilaian kualitatif (**hipotesis**; validasi dengan riset kata kunci ASO dan wawancara pengguna di Fase 0).

| Tool | Permintaan | Bisa on-device? | Kompleksitas | Biaya operasional | Diferensiasi | Prioritas |
|---|---|---|---|---|---|---|
| JPG/Gambar → PDF | Tinggi | Ya | Rendah | Nol | Rendah | **MVP** |
| Gabung PDF | Tinggi | Ya | Rendah | Nol | Rendah | **MVP** |
| Kompres PDF (+ target ukuran) | Tinggi | Ya | Sedang | Nol | **Tinggi** | **MVP** |
| Pisah/Ekstrak PDF | Sedang | Ya | Rendah | Nol | Rendah | **MVP** |
| Scan dokumen → PDF | Tinggi | Ya (API platform) | Rendah–Sedang | Nol | Rendah | **MVP** |
| Hapus background | Tinggi | Ya (model ringan) | Sedang–Tinggi | Nol | Sedang (kualitas) | **MVP** |
| Kompres/Resize/Konversi gambar | Tinggi | Ya | Rendah | Nol | **Tinggi** (target KB) | **MVP** |
| Word/Excel/PPT ⇄ PDF | Tinggi | Sulit | **Tinggi** | Sedang–Tinggi | Rendah | Fase 2 (server) |
| OCR | Sedang–Tinggi | Ya | Sedang | Nol | Sedang | Fase 2 |
| Pas Foto (3x4, 4x6, latar merah/biru) | Tinggi (lokal) | Ya | Sedang | Nol | **Tinggi** | Fase 2 |
| Tanda tangan PDF | Sedang | Ya | Sedang | Nol | Rendah | Fase 2 |
| Kompres/Trim video, Video → MP3 | Sedang–Tinggi | Ya | Sedang | Nol | Rendah | Fase 2 |
| Upscaler foto, Object remover | Sedang | Sebagian | Tinggi | Sedang | Sedang | Fase 3 |
| Video background remover | Rendah–Sedang | Berat | Sangat tinggi | Tinggi | Sedang | Backlog |

> **Insight:** tools berbiaya nol dan on-device (baris "MVP") memberi cakupan terbesar dengan risiko terkecil. Konverter Office adalah tool yang paling mahal untuk dijalankan, jadi cocok dijadikan nilai tambah berbayar. Jika Anda menganggap konverter dokumen sebagai daya tarik utama, lihat opsi "tarik ke depan" di Bagian 18.

---

## 3. Konteks Pasar & Kompetitor

### 3.1 Lanskap

Kategori ini padat. Pemain besar menawarkan paket tools yang luas: iLovePDF menyebut lebih dari 25 tools untuk edit, konversi, dan tanda tangan, sedangkan Smallpdf menyebut 21 tools untuk membuat, mengonversi, dan mengedit dokumen. Adobe Acrobat kuat di PDF profesional, e-signature, dan fitur AI, dan Foxit serta Xodo dikenal untuk pembaca/anotasi PDF. Smallpdf juga menyertakan pemindai kamera, OCR, dan enkripsi di aplikasinya.

### 3.2 Analisis celah

| Kompetitor | Kekuatan | Celah yang bisa dimasuki (hipotesis) |
|---|---|---|
| iLovePDF / Smallpdf | Katalog luas, merek kuat, web + app | Banyak proses berbasis cloud; batas fitur gratis; kurang lokal |
| Adobe Acrobat / Reader | Otoritas PDF, e-sign, ekosistem | Berat, dorongan langganan kuat, terlalu kompleks untuk tugas sederhana |
| Foxit, Xodo | Pembaca & anotasi bagus | Fokus membaca/anotasi, bukan "kotak perkakas" |
| Aplikasi penghapus background (kategori) | Hasil AI bagus | Umumnya cloud + kredit berbayar; tidak terintegrasi dengan alur dokumen |
| Aplikasi scanner (CamScanner, Adobe Scan, dll.) | Kualitas scan | Satu fungsi; watermark/langganan |

### 3.3 Pembeda produk (positioning)

1. **Privasi nyata**: mayoritas tool berjalan 100% di HP. Pesan pemasaran: "Dokumenmu tidak diunggah."
2. **Kompres ke target ukuran** (mis. "maks 200 KB") untuk upload ke portal pendaftaran/instansi yang membatasi ukuran file.
3. **Alur lintas tool**: hapus background → jadikan tanda tangan → tempel ke PDF. Tool saling terhubung lewat menu "Lanjutkan dengan…" di layar hasil.
4. **Lokal**: Pas Foto, ukuran kertas F4, UI Bahasa Indonesia, harga terjangkau, pembayaran lokal.
5. **Ringan**: berjalan baik di HP RAM 2–3 GB.

---

## 4. Visi, Tujuan, Non-Goals, dan KPI

### 4.1 Visi

> Satu aplikasi yang menyelesaikan tugas file sehari-hari dalam tiga ketukan, tanpa unggah, tanpa ribet.

### 4.2 Tujuan produk

| # | Tujuan | Ukuran keberhasilan |
|---|---|---|
| G1 | Menjadi aplikasi "tools file" yang cepat dan terpercaya | Tingkat selesai tool ≥ 85% |
| G2 | Membangun basis pengguna organik via ASO | Instalasi organik > 60% dari total |
| G3 | Menciptakan pendapatan berkelanjutan tanpa merusak UX | Konversi ke Pro 2–4% dari MAU **(hipotesis)** |
| G4 | Platform mudah diperluas | Tool baru sederhana selesai ≤ 3 hari kerja dev |

### 4.3 Non-goals (v1)

- Bukan editor PDF penuh (edit teks bebas, reflow) — masuk backlog jauh.
- Bukan aplikasi penyimpanan cloud atau manajer file lengkap.
- Bukan editor foto/video lengkap (filter, efek kreatif).
- Tidak ada akun, sosial, atau kolaborasi di MVP.
- Tidak ada fitur generatif AI (gambar/teks) di v1.

### 4.4 KPI (semua target **hipotesis awal**, kalibrasi setelah beta)

| Kategori | Metrik | Target awal |
|---|---|---|
| Aktivasi | Pengguna yang menyelesaikan ≥ 1 tool di sesi pertama | ≥ 60% |
| Keberhasilan | Tool completion rate (mulai → hasil tersimpan/dibagikan) | ≥ 85% |
| Retensi | D1 / D7 / D30 | 35% / 15% / 8% |
| Kualitas | Crash-free sessions | ≥ 99,5% |
| Kualitas | Rating Play Store | ≥ 4,3 |
| Kinerja | Waktu proses median Gabung 5 PDF (HP menengah) | ≤ 5 dtk |
| Kinerja | Hapus background foto 12 MP (HP menengah) | ≤ 4 dtk |
| Bisnis | Free → Pro | 2–4% MAU |
| Bisnis | ARPDAU / LTV | Tetapkan setelah 8 minggu data |

---

## 5. Pengguna & Persona

### P1 — Rina, 22, mahasiswa/pencari kerja
- **Konteks:** mendaftar CPNS/beasiswa/magang; sering upload berkas ke portal dengan batas ukuran.
- **Kebutuhan:** foto → PDF, gabung berkas, kompres ke ≤ 200 KB, Pas Foto latar merah/biru.
- **Frustrasi:** file ditolak portal karena kebesaran; takut KTP/ijazah diunggah ke situs asing.
- **Tool utama:** DOC-03, DOC-01, DOC-04, IMG-05, IMG-02.

### P2 — Budi, 34, karyawan administrasi
- **Konteks:** menerima PDF/Word lewat WhatsApp dan email; mengirim laporan.
- **Kebutuhan:** Word ⇄ PDF, gabung laporan, tanda tangan, tambah watermark.
- **Frustrasi:** harus membuka laptop untuk hal kecil.
- **Tool utama:** DOC-13, DOC-01, DOC-11, DOC-09.

### P3 — Sari, 28, penjual online / kreator konten
- **Konteks:** foto produk dan konten media sosial.
- **Kebutuhan:** hapus background, ganti latar, resize ke ukuran marketplace, kompres video.
- **Frustrasi:** aplikasi penghapus background berbayar per gambar.
- **Tool utama:** IMG-01, IMG-03, IMG-04, MED-01.

### Perjalanan inti (semua persona)

`Cari/pilih tool → Pilih file → (Atur opsi) → Proses → Hasil → Simpan / Bagikan / Lanjutkan dengan tool lain`

---

## 6. Prinsip Produk & UX

### 6.1 Prinsip

1. **Tiga ketukan**: pilih tool → pilih file → hasil. Opsi lanjutan disembunyikan di balik "Atur".
2. **Default cerdas**: kualitas "Sedang" cukup untuk 80% kasus.
3. **Jangan pernah kehilangan pekerjaan pengguna**: proses berjalan di background service, bisa dilanjutkan bila aplikasi ditutup.
4. **Jujur soal ukuran dan kualitas**: selalu tampilkan ukuran sebelum/sesudah.
5. **Iklan tahu diri**: tidak pernah menyela di tengah proses; hanya setelah hasil sukses dan dengan batas frekuensi.
6. **Satu pola, banyak tool**: semua tool memakai kerangka layar yang sama (6.3).

### 6.2 Struktur navigasi

Bottom navigation, 3 tab:

| Tab | Isi |
|---|---|
| **Beranda** | Pencarian, "Terakhir dipakai", kategori tools |
| **File Saya** | Riwayat hasil, filter per jenis, buka/bagikan/hapus |
| **Setelan / Pro** | Tema, bahasa, folder simpan, hapus cache, langganan, bantuan |

### 6.3 Pola alur universal (Tool Flow)

```
[1 Pilih]  →  [2 Atur]  →  [3 Proses]  →  [4 Hasil]
 picker       opsi tool     progress +     pratinjau, ukuran
 multi-file   (opsional)    batal          simpan / bagikan /
 urutkan                    (cancel)       lanjutkan dengan…
```

Status yang harus ditangani setiap tool: `idle → selecting → configuring → processing → success | error | cancelled`.

**Taksonomi error (seragam di seluruh tool):**

| Kode | Arti | Pesan ke pengguna (contoh) |
|---|---|---|
| `E_INPUT_UNSUPPORTED` | Format tidak didukung | "Format file ini belum didukung." |
| `E_INPUT_CORRUPT` | File rusak | "File "X" tidak bisa dibaca. Coba file lain." |
| `E_PASSWORD_REQUIRED` | PDF terkunci | Dialog minta kata sandi |
| `E_STORAGE_FULL` | Penyimpanan penuh | "Ruang penyimpanan tidak cukup." |
| `E_OOM` | Memori habis | "File terlalu besar untuk perangkat ini. Coba kualitas lebih rendah." |
| `E_NETWORK` | Tidak ada jaringan (tool server) | "Tool ini butuh internet." |
| `E_QUOTA` | Kuota habis | Tawaran Pro / iklan reward |
| `E_TIMEOUT` | Proses server terlalu lama | "Server sibuk. Coba lagi." |
| `E_CANCELLED` | Dibatalkan pengguna | (tanpa pesan error) |

### 6.4 Wireframe teks — Beranda

```
┌────────────────────────────────────┐
│  ToolKit Hub                  [PRO]│
│  🔍 Cari tool… (mis. "gabung pdf") │
├────────────────────────────────────┤
│  Terakhir dipakai                  │
│  [Gabung PDF] [Kompres] [Hapus BG] │
├────────────────────────────────────┤
│  Dokumen & PDF            Semua ›  │
│  [Gabung] [Pisah] [JPG→PDF]        │
│  [Kompres] [Scan] [PDF→Gambar]     │
│                                    │
│  Foto & Gambar            Semua ›  │
│  [Hapus BG] [Kompres] [Resize]     │
│  [Konversi] [Pas Foto]             │
│                                    │
│  Video & Audio            Semua ›  │
│  [Kompres Video] [Video→MP3]       │
├────────────────────────────────────┤
│   Beranda  │  File Saya  │ Setelan │
└────────────────────────────────────┘
```

### 6.5 Aksesibilitas dan lokalisasi

- Ukuran sentuh ≥ 48 dp, kontras WCAG AA, dukungan TalkBack/VoiceOver, ukuran font dinamis.
- Tema terang/gelap/ikuti sistem.
- Semua string lewat file lokalisasi (ID & EN di v1); format ukuran file dan tanggal mengikuti locale.

---

## 7. Katalog Fitur (Backlog Lengkap)

**Legenda.** Prioritas: P0 wajib MVP, P1 penting, P2 bagus punya, P3 opsional. Mesin: **L** = lokal/on-device, **S** = server, **H** = hybrid. Fase: lihat Bagian 15.

### 7.1 Dokumen & PDF (DOC)

| ID | Fitur | Deskripsi singkat | Prior. | Mesin | Fase |
|---|---|---|---|---|---|
| DOC-01 | Gabung PDF | Gabung banyak PDF (dan gambar) jadi satu; urutkan dengan drag | P0 | L | 1 |
| DOC-02 | Pisah / Ekstrak halaman | Pisah per halaman, per rentang, atau pilih halaman dari pratinjau | P0 | L | 1 |
| DOC-03 | Gambar → PDF | JPG/PNG/HEIC/WebP → PDF; ukuran A4/Letter/F4/Auto; margin; kualitas | P0 | L | 1 |
| DOC-04 | Kompres PDF | 3 level + **target ukuran** (mis. ≤ 200 KB) | P0 | L | 1 |
| DOC-05 | PDF → Gambar | Tiap halaman jadi JPG/PNG, pilih DPI | P1 | L | 1 |
| DOC-06 | Atur halaman | Putar, urutkan ulang, hapus, duplikat halaman | P1 | L | 1 |
| DOC-07 | Scan → PDF | Kamera, deteksi tepi otomatis, filter (B&W, Warna, Abu), multi-halaman | P1 | L | 1 |
| DOC-08 | Kunci / Buka kunci PDF | Tambah kata sandi; buka kunci bila sandi diketahui | P1 | L | 2 |
| DOC-09 | Watermark | Teks atau gambar, posisi, opasitas, rentang halaman | P1 | L | 2 |
| DOC-10 | Nomor halaman & header/footer | Format, posisi, mulai dari angka tertentu | P2 | L | 2 |
| DOC-11 | Tanda tangan PDF | Gambar/unggah tanda tangan, tempatkan, simpan tanda tangan | P1 | L | 2 |
| DOC-12 | OCR | Gambar/PDF scan → teks atau PDF yang bisa dicari; **Bahasa Indonesia** + Inggris | P1 | L | 2 |
| DOC-13 | Office ⇄ PDF | Word, Excel, PPT → PDF; PDF → Word | P0* | S | 2 |
| DOC-14 | PDF → Excel / PPT | Ekstraksi tabel/slide (kualitas bervariasi) | P2 | S | 3 |
| DOC-15 | Teks / HTML / Markdown → PDF | Dari teks tempel, file .txt/.md/.html | P2 | L | 3 |
| DOC-16 | Pembaca PDF | MVP: viewer minimal untuk pratinjau; Fase 2: cari teks, bookmark, mode malam | P1 | L | 1→2 |
| DOC-17 | Anotasi PDF | Sorot, gambar, kotak teks, stempel | P2 | L | 3 |
| DOC-18 | Metadata PDF | Lihat/hapus/ubah metadata | P3 | L | 4 |
| DOC-19 | EPUB ⇄ PDF | Konversi e-book | P3 | S | 4 |

\* P0 dari sisi permintaan pengguna, tetapi dijadwalkan Fase 2 karena butuh server (alasan di 2.4). Lihat opsi tarik-ke-depan di Bagian 18.

### 7.2 Foto & Gambar (IMG)

| ID | Fitur | Deskripsi singkat | Prior. | Mesin | Fase |
|---|---|---|---|---|---|
| IMG-01 | **Hapus background** | Otomatis; sikat Hapus/Pulihkan; ganti latar (transparan, warna, gradien, gambar, blur) | P0 | L | 1 |
| IMG-02 | Kompres gambar | Level + **target ukuran KB** | P0 | L | 1 |
| IMG-03 | Resize & Crop | Piksel/persen/preset (media sosial, marketplace), rasio terkunci | P0 | L | 1 |
| IMG-04 | Konversi format | JPG, PNG, WebP, HEIC, BMP, GIF (statis) | P0 | L | 1 |
| IMG-05 | **Pas Foto** | 2x3, 3x4, 4x6; latar merah/biru/putih; lembar cetak 4R | P1 | L | 2 |
| IMG-06 | Peningkat kualitas / Upscaler | 2x–4x, kurangi noise | P2 | H | 3 |
| IMG-07 | Penghapus objek | Sikat area, isi otomatis | P2 | H | 3 |
| IMG-08 | Watermark foto | Teks/logo, posisi, opasitas | P2 | L | 2 |
| IMG-09 | Hapus EXIF/lokasi | Lihat dan hapus metadata sebelum berbagi | P2 | L | 2 |
| IMG-10 | Gambar → Teks | Memakai mesin OCR yang sama dengan DOC-12 | P1 | L | 2 |
| IMG-11 | Buat tanda tangan | Foto tanda tangan di kertas → PNG transparan (dipakai DOC-11) | P2 | L | 2 |
| IMG-12 | Kolase / Border / Blur latar | Pembuat kolase sederhana | P3 | L | 4 |
| IMG-13 | Pemilih warna | Ambil palet dari gambar | P3 | L | 4 |

### 7.3 Video & Audio (MED)

| ID | Fitur | Deskripsi singkat | Prior. | Mesin | Fase |
|---|---|---|---|---|---|
| MED-01 | Kompres video | Preset resolusi/bitrate; target ukuran | P1 | L | 2 |
| MED-02 | Video → Audio | Ekstrak ke MP3/AAC/M4A | P1 | L | 2 |
| MED-03 | Potong video | Trim awal/akhir, tanpa encode ulang bila memungkinkan | P2 | L | 2 |
| MED-04 | Video ⇄ GIF | Pembuat GIF dari video/gambar | P2 | L | 3 |
| MED-05 | Konversi & potong audio | MP3/AAC/WAV/M4A | P2 | L | 3 |
| MED-06 | Hapus background video | Pemrosesan per frame; berat | P3 | H | 4 |

### 7.4 Utilitas (UTL)

| ID | Fitur | Deskripsi singkat | Prior. | Mesin | Fase |
|---|---|---|---|---|---|
| UTL-01 | QR & Barcode | Pindai dan buat QR (URL, teks, Wi-Fi, kontak) | P1 | L | 2 |
| UTL-02 | ZIP / Unzip | Kompres dan ekstrak arsip | P2 | L | 3 |
| UTL-03 | Alat teks | Hitung kata, ubah huruf besar/kecil | P3 | L | 4 |

### 7.5 Fitur platform (CORE)

| ID | Fitur | Prior. | Fase |
|---|---|---|---|
| CORE-01 | Beranda, pencarian tool, terakhir dipakai, favorit | P0 | 1 |
| CORE-02 | Pemilih file/foto (SAF + Photo Picker), multi-pilih, drag-urutkan | P0 | 1 |
| CORE-03 | Terima file dari aplikasi lain (Share / "Buka dengan") | P0 | 1 |
| CORE-04 | Layar hasil: pratinjau, ganti nama, simpan, bagikan, lanjutkan dengan tool lain | P0 | 1 |
| CORE-05 | File Saya / riwayat dengan masa simpan yang bisa diatur | P0 | 1 |
| CORE-06 | Setelan: tema, bahasa, folder simpan, kualitas default, bersihkan cache | P0 | 1 |
| CORE-07 | Onboarding singkat (maks 3 layar) + penjelasan izin | P0 | 1 |
| CORE-08 | Paywall, langganan, restore pembelian, kuota | P0 | 2 |
| CORE-09 | Analytics, crash reporting, persetujuan (consent) | P0 | 1 |
| CORE-10 | Feature flag & remote config (urutan tool, kuota, eksperimen) | P1 | 1 |
| CORE-11 | Pemrosesan di background (WorkManager/Foreground Service) + notifikasi progres | P1 | 1 |
| CORE-12 | Dialog rating, update dalam aplikasi | P2 | 2 |
| CORE-13 | Mode batch (banyak file, satu pengaturan) | P2 | 3 |
| CORE-14 | Integrasi cloud (Google Drive/Dropbox) sebagai sumber & tujuan | P2 | 3 |
| CORE-15 | Pintasan aplikasi / widget "tool favorit" | P3 | 4 |

---

## 8. Kebutuhan Fungsional Inti (CORE)

### 8.1 Pemilihan file (CORE-02, CORE-03)

- **FR-C01** Pemilihan gambar memakai Photo Picker sistem (tanpa izin penyimpanan); pemilihan dokumen memakai Storage Access Framework. Aplikasi **tidak** meminta izin akses semua file.
- **FR-C02** Pemilih mendukung multi-pilih, menampilkan nama, ukuran, jumlah halaman (PDF), dan thumbnail.
- **FR-C03** Aplikasi muncul sebagai target "Bagikan" dan "Buka dengan" untuk PDF dan gambar. Setelah diterima, pengguna memilih tool yang relevan dari sheet bawah.
- **FR-C04** File input disalin ke cache sandbox atau diakses lewat URI; tidak pernah dimodifikasi di tempat asal.

### 8.2 Layar hasil (CORE-04)

- **FR-C05** Menampilkan pratinjau, nama file (bisa diubah), ukuran akhir, dan perbandingan dengan ukuran awal bila relevan.
- **FR-C06** Aksi: **Simpan** (Downloads/Documents atau folder pilihan), **Bagikan** (share sheet), **Buka dengan…**, **Lanjutkan dengan…** (daftar tool yang cocok dengan tipe hasil), **Hapus**.
- **FR-C07** Konvensi nama: `NamaAsli_hasil.ext` atau `NamaTool_YYYYMMDD_HHmm.ext`; bila bentrok, tambahkan sufiks `(1)`, `(2)`.
- **FR-C08** Iklan interstitial (pengguna gratis) hanya muncul **setelah** hasil tampil dan sesuai batas frekuensi di Bagian 12.

### 8.3 Riwayat / File Saya (CORE-05)

- **FR-C09** Setiap hasil dicatat (metadata: tool, waktu, ukuran, lokasi file). Isi file tidak disalin ke database.
- **FR-C10** Masa simpan default 30 hari, dapat diatur (7 hari / 30 hari / selamanya / **Mode Privat** tanpa riwayat).
- **FR-C11** Bila file hasil sudah dihapus/dipindah pengguna, entri ditandai "tidak ditemukan" dan bisa dibersihkan.

### 8.4 Pemrosesan dan pembatalan (CORE-11)

- **FR-C12** Semua tool menampilkan progres (persentase bila bisa ditentukan) dan tombol **Batal** yang benar-benar menghentikan proses dan membersihkan file sementara.
- **FR-C13** Proses > 3 detik berjalan sebagai tugas background dengan notifikasi progres; bila aplikasi dimatikan sistem, tugas bisa dilanjutkan atau dibatalkan bersih.
- **FR-C14** File sementara dihapus otomatis ≤ 24 jam, atau saat aplikasi dibuka lagi setelah crash.

### 8.5 Setelan (CORE-06)

Tema, bahasa, folder simpan default, kualitas default tiap kategori, hapus riwayat, bersihkan cache (tampilkan ukuran), tentang/lisensi, kebijakan privasi, hubungi dukungan, kelola langganan.

---

## 9. Spesifikasi Detail Fitur MVP

Format tiap fitur: tujuan, alur, aturan bisnis, kriteria penerimaan (AC), kasus tepi.

### 9.1 DOC-01 — Gabung PDF

**Cerita pengguna.** Sebagai pencari kerja, saya ingin menggabung surat lamaran, CV, dan ijazah menjadi satu PDF agar bisa saya unggah sekali.

**Alur.**
1. Pilih 2+ file (PDF; gambar otomatis dikonversi jadi halaman).
2. Daftar file dengan thumbnail, jumlah halaman, ukuran; **drag** untuk urutkan; geser untuk hapus; tombol "Tambah file".
3. Atur (opsional): nama keluaran.
4. Gabung → progres → Hasil.

**Aturan bisnis.**
- Gratis: maks **10 file** dan **100 MB** total per proses **(hipotesis)**. Pro: maks 50 file dan 500 MB.
- Urutan hasil = urutan daftar. Orientasi dan ukuran halaman asli dipertahankan.
- PDF yang dilindungi kata sandi: minta sandi; bila dilewati, file dikeluarkan dari proses.

**AC.**
- [ ] Menggabung 5 PDF (total 50 halaman) selesai ≤ 5 detik di perangkat kelas menengah.
- [ ] Hasil terbuka normal di Adobe Reader, Chrome, dan pembaca bawaan Android/iOS.
- [ ] Urutan halaman sama persis dengan urutan daftar.
- [ ] Pembatalan di tengah proses tidak meninggalkan file parsial.
- [ ] Memakai pemrosesan bertahap (streaming), bukan memuat seluruh file ke RAM.

**Kasus tepi.** File 0 byte; PDF rusak (tunjukkan nama file bermasalah); file duplikat; nama file Unicode/emoji; 1.000+ halaman; ukuran halaman campuran; penyimpanan penuh di tengah proses.

### 9.2 DOC-03 — Gambar → PDF

**Cerita pengguna.** Sebagai mahasiswa, saya ingin memotret berkas lalu membuatnya jadi PDF A4 rapi.

**Alur.** Pilih gambar (atau ambil dari kamera/scan) → urutkan → pilih ukuran halaman, orientasi, margin, kualitas → buat PDF.

**Opsi.**

| Opsi | Nilai |
|---|---|
| Ukuran halaman | A4 (default), Letter, **F4/Folio**, Sesuai gambar |
| Orientasi | Otomatis, Potret, Lanskap |
| Margin | Tanpa, Kecil, Besar |
| Kualitas | Tinggi, Sedang (default), Rendah |
| Per gambar (P1) | Putar, Potong, Filter dokumen |

**AC.**
- [ ] Mendukung JPG, PNG (termasuk transparan → latar putih), WebP, HEIC.
- [ ] Orientasi EXIF diterapkan benar (foto dari kamera tidak miring).
- [ ] 20 foto 12 MP → PDF kualitas "Sedang" menghasilkan file < 25 MB dan selesai ≤ 15 detik di HP menengah.
- [ ] Tidak terjadi OOM pada 50 foto 12 MP (decode bertahap dan downsample sesuai ukuran halaman).

**Kasus tepi.** Gambar sangat panjang (screenshot web 1×20.000 px); gambar CMYK; PNG animasi; gambar rusak.

### 9.3 DOC-04 — Kompres PDF

**Cerita pengguna.** Sebagai pelamar, saya ingin memperkecil PDF menjadi di bawah 200 KB agar diterima portal pendaftaran.

**Mode.**

| Mode | Perilaku | Catatan |
|---|---|---|
| Ringan | Rekompresi gambar di dalam PDF, teks tetap vektor | Teks tetap bisa dipilih |
| Sedang (default) | Rekompresi + downsample gambar ke ~150 DPI | Teks tetap bisa dipilih |
| Tinggi | Downsample agresif ~96 DPI | Kualitas gambar turun nyata |
| **Target ukuran** | Pengguna mengisi nilai (mis. 200 KB); aplikasi mencoba bertahap dengan kualitas menurun sampai target tercapai | Bila tidak mungkin, tampilkan ukuran terkecil yang dicapai dan sarankan opsi "Rasterisasi" |
| Rasterisasi (opsi lanjutan) | Render ulang tiap halaman jadi gambar lalu susun ulang | Kompres maksimal, **teks tidak bisa dipilih lagi** — wajib diberi peringatan |

**AC.**
- [ ] Layar hasil menampilkan ukuran sebelum → sesudah dan persentase hemat.
- [ ] Jika hasil lebih besar dari asli, aplikasi menawarkan file asli dan menjelaskan.
- [ ] Mode Target ukuran: dari 10 PDF uji (scan 5–30 MB), ≥ 8 mencapai target 500 KB atau memberi saran jelas.
- [ ] Mode Ringan/Sedang mempertahankan teks yang bisa dipilih dan dicari.

**Catatan teknis.** Trade-off utama: rekompresi gambar di dalam PDF menjaga teks, tetapi butuh library PDF yang bisa mengakses image stream; rasterisasi lebih mudah tetapi menghilangkan teks. Putuskan library di Fase 0 (Bagian 11.4).

### 9.4 IMG-01 — Hapus Background

**Cerita pengguna.** Sebagai penjual online, saya ingin foto produk berlatar putih/transparan tanpa membayar per gambar.

**Alur.** Pilih foto → proses otomatis → pratinjau (latar kotak-kotak) → (opsional) sikat **Hapus/Pulihkan**, slider kehalusan tepi → pilih latar → ekspor.

**Fitur.**

| Area | Rincian |
|---|---|
| Mode | **Cepat** (model ringan, bundel di aplikasi) dan **HD** (model besar, diunduh sekali saat pertama dipakai) |
| Hasil | PNG/WebP transparan; JPG dengan latar pilihan |
| Latar | Transparan, warna solid, gradien, gambar dari galeri, blur latar asli |
| Penyempurnaan | Sikat Hapus/Pulihkan dengan zoom dan undo/redo (≥ 20 langkah), kehalusan tepi |
| Batas | Mask dihitung pada resolusi turun, lalu diterapkan ke gambar **resolusi asli** (hingga ~12 MP; di atas itu diturunkan dengan pemberitahuan) |

**Pipeline (rekomendasi).**
`Decode (+EXIF) → Resize ke input model → Normalisasi → Inferensi (GPU/NNAPI, fallback CPU) → Mask → Upsample mask + haluskan tepi → Terapkan alpha pada gambar asli → Ekspor`

**Pilihan model (evaluasi di Fase 0, pada 3 kelas perangkat):**

| Model | Catatan |
|---|---|
| U²-Net (varian "p" kecil) | Varian kecil sekitar 4–5 MB, ringan di CPU, cocok sebagai model "Cepat"; varian penuh sekitar 170 MB (terlalu besar untuk dibundel) |
| MODNet | Khusus potret/matting rambut; varian terkuantisasi sekitar 7–26 MB; lisensi Apache-2.0 |
| ISNet/RMBG, BEN2 | Kualitas tinggi pada resolusi 1024; ukuran 40–170 MB; **periksa lisensi untuk penggunaan komersial** sebelum dipakai |
| API platform | iOS: Vision foreground mask; Android: ML Kit selfie segmentation (khusus orang) |

**AC.**
- [ ] Berjalan **offline** setelah model tersedia; tidak ada unggahan gambar.
- [ ] Waktu proses foto 12 MP ≤ 4 detik di HP kelas menengah dengan model "Cepat" **(hipotesis; ukur di Fase 0)**.
- [ ] Tidak ada crash/OOM pada HP RAM 3 GB untuk foto 12 MP.
- [ ] Hasil memakai orientasi EXIF yang benar; resolusi hasil = resolusi input (hingga batas).
- [ ] Model HD diunduh dengan konfirmasi (tampilkan ukuran), bisa dilanjutkan bila terputus, diverifikasi checksum.

**Kasus tepi.** Foto tanpa subjek jelas; banyak orang/objek; rambut halus/transparan (kaca); gambar gelap; PNG sudah transparan; foto hasil screenshot.

### 9.5 IMG-02, IMG-03, IMG-04 — Kompres, Resize, Konversi

| Fitur | Inti spesifikasi | AC utama |
|---|---|---|
| IMG-02 Kompres | Slider kualitas + **target ukuran KB**; pratinjau sebelum/sesudah dengan pembanding geser | Target "maks 100 KB" tercapai pada ≥ 90% foto uji, atau ukuran terkecil dilaporkan |
| IMG-03 Resize & Crop | Piksel/persen/preset; kunci rasio; potong bebas atau rasio tetap (1:1, 4:3, 16:9, 3:4) | Hasil tepat sesuai piksel yang dimasukkan; EXIF orientasi benar |
| IMG-04 Konversi | JPG/PNG/WebP/HEIC/BMP/GIF; transparansi diubah ke latar putih saat ke JPG (dengan opsi warna) | Warna akurat (profil sRGB); mendukung batch di Fase 3 |

### 9.6 Template spesifikasi untuk tool lain

Setiap tool baru wajib mengisi: tujuan & persona → input/output (format, batas) → opsi (default + lanjutan) → aturan kuota Free/Pro → mesin (L/S/H) → AC terukur (waktu, memori, kualitas) → kasus tepi → event analytics → string lokalisasi → **Definition of Done** (Lampiran 19.2).

---

## 10. Kebutuhan Non-Fungsional

| Kategori | Persyaratan | Target |
|---|---|---|
| **Kinerja** | Cold start sampai Beranda interaktif | ≤ 2 dtk (menengah), ≤ 3,5 dtk (low-end) |
| | UI tetap 60 fps saat proses berjalan | Proses berat di isolate/thread terpisah |
| | Memori puncak saat proses | ≤ 400 MB di HP RAM 3 GB; tidak memuat seluruh file ke RAM |
| **Ukuran** | Unduhan awal (AAB per ABI) | ≤ 35 MB **(hipotesis)**; model besar diunduh sesuai permintaan |
| **Kompatibilitas** | Android | minSdk 26 (Android 8.0) **(rekomendasi)**; target SDK mengikuti kebijakan Play (lihat 13.4) |
| | iOS (Fase 2) | iOS 16+ **(rekomendasi)** |
| | Layar | Ponsel 5–7", tablet dan layar lipat dasar (responsif) |
| **Keandalan** | Crash-free sessions | ≥ 99,5% |
| | ANR rate | Di bawah ambang "buruk" Android vitals |
| | Proses tidak merusak file asli | 100% (kerja pada salinan) |
| **Offline** | Semua tool mesin L | Berfungsi tanpa internet (kecuali unduh model, iklan, langganan) |
| **Keamanan** | Data transit | TLS 1.2+ |
| | Data diam | Hasil di sandbox/aplikasi atau lokasi pilihan pengguna; sandi PDF tidak pernah disimpan/dicatat |
| **Privasi** | Tool mesin L | Tidak ada unggahan konten; analytics tanpa nama/isi file |
| **Aksesibilitas** | WCAG AA, TalkBack/VoiceOver | Semua kontrol berlabel |
| **Lokalisasi** | ID, EN | Siap tambah bahasa (tanpa string hard-coded) |
| **Daya tahan baterai** | Proses > 10 dtk | Efisien (tanpa busy-loop), hormati Doze |
| **Observabilitas** | Crash, performa, funnel tool | Crashlytics/Sentry + event analytics (Bagian 14) |

---

## 11. Arsitektur & Teknologi

### 11.1 Pilihan framework

Per November 2026, tiga opsi lintas-platform yang matang adalah Kotlin Multiplatform (Kotlin 2.4.x), Flutter (3.47.x), dan React Native (0.88).

| Kriteria | Flutter | Kotlin Multiplatform | React Native |
|---|---|---|---|
| Berbagi UI | Hampir 100% | Opsional (Compose Multiplatform) | Hampir 100% |
| Akses mesin native (PDF, ML) | Platform channel / FFI | **Langsung** | Native module |
| Banyak layar mirip (tools) | **Sangat cocok** | Cocok | Cocok |
| Kurva belajar tim web/JS | Dart (sedang) | Kotlin (butuh Android dev) | **Rendah** |
| Risiko ekosistem | Rendah | Sedang (lebih muda) | Rendah |

**Rekomendasi: Flutter**, karena aplikasi ini terdiri dari banyak layar berpola sama (cocok dengan Tool Flow), UI konsisten di Android/iOS, dan mesin berat tetap dijalankan di kode native/FFI. **Alternatif kuat:** KMP bila tim Anda berlatar Android/Kotlin dan ingin akses native tanpa jembatan. Keputusan akhir bergantung pada keahlian tim (Bagian 18, Q3).

### 11.2 Desain "Tool Registry" (inti ekstensibilitas)

Setiap tool = modul mandiri + manifest. Beranda, pencarian, kuota, analytics, dan paywall membaca dari registry, bukan di-hard-code.

```yaml
# contoh manifest tool
id: doc.merge_pdf
category: document          # document | image | media | utility
title: { id: "Gabung PDF", en: "Merge PDF" }
keywords: [gabung, merge, satukan, combine]
inputs:
  - kind: [pdf, image]
    min: 2
    max_free: 10
    max_pro: 50
options:
  - key: output_name
    type: text
engine: local               # local | remote | hybrid
tier: free                  # free | metered | pro
chain_to: [doc.compress_pdf, doc.protect_pdf, doc.split_pdf]
analytics_name: merge_pdf
```

Manfaat: menambah tool = (1) modul UI opsi, (2) engine, (3) manifest, (4) string, (5) tes. Urutan di Beranda bisa diubah via remote config tanpa rilis ulang.

### 11.3 Arsitektur logis

```
┌──────────────────────── Aplikasi Mobile (Flutter) ────────────────────────┐
│  Presentation: Beranda · Tool Flow (Pilih/Atur/Proses/Hasil) · File Saya  │
│  State: Riwayat, Kuota, Pengaturan, Langganan                             │
│                                                                           │
│  Tool Modules (doc_*, img_*, media_*, util_*)  ←  Tool Registry           │
│        │                                                                  │
│  Core Services                                                            │
│   ├─ File I/O (SAF, Photo Picker, cache, save)                            │
│   ├─ Job Runner (isolate/WorkManager, progress, cancel, cleanup)          │
│   ├─ History DB (SQLite)                                                  │
│   ├─ Billing & Entitlement   ├─ Ads & Consent   ├─ Analytics/Crash        │
│   └─ Remote Config / Feature flags                                        │
│        │                                                                  │
│  Native Engines (platform channel / FFI)                                  │
│   ├─ PDF engine (render, manipulasi)   ├─ Image codec (HEIC, WebP, JPEG)  │
│   ├─ ML runtime (ONNX Runtime / LiteRT) ├─ OCR (ML Kit / Tesseract)       │
│   └─ Video/Audio (MediaCodec/Media3, AVFoundation)                        │
└───────────────┬───────────────────────────────────────────────────────────┘
                │ HTTPS (hanya tool mesin S/H)
┌───────────────▼────────────────── Backend (Fase 2) ───────────────────────┐
│  API Gateway (auth anonim + Play Integrity/App Attest, rate limit)        │
│  Job Service ── Queue ── Workers (LibreOffice headless, OCR, upscaler)    │
│  Object Storage (presigned URL, TTL ≤ 1 jam, enkripsi)                    │
└───────────────────────────────────────────────────────────────────────────┘
```

### 11.4 Rekomendasi komponen (evaluasi di Fase 0)

| Kebutuhan | Opsi | Catatan penting |
|---|---|---|
| Render/manipulasi PDF | PDFium (mis. paket `pdfrx`), PdfRenderer/PDFKit (platform), PDFBox-Android | **Waspadai lisensi:** MuPDF dan iText berlisensi AGPL/komersial; Syncfusion punya syarat lisensi komunitas. Periksa sebelum dipilih |
| Pembuatan PDF dari gambar | Paket `pdf` (Dart) atau engine native | Uji memori pada 50 foto 12 MP |
| Scanner | Google ML Kit Document Scanner (Android), VisionKit (iOS) | Gratis, UI sistem, hemat usaha |
| Hapus background | ONNX Runtime Mobile atau LiteRT (TFLite) | Delegate GPU/NNAPI + fallback CPU; uji pada 3 kelas perangkat |
| OCR | ML Kit Text Recognition (on-device), Tesseract (dukungan bahasa lebih luas) | Uji Bahasa Indonesia pada dokumen nyata |
| Video | Media3 Transformer / MediaCodec (Android), AVFoundation (iOS) | Jangan bergantung pada `ffmpeg-kit`: setahu saya proyek resminya sudah dihentikan; **verifikasi** sebelum memutuskan |
| Konversi Office | LibreOffice headless (mis. via Gotenberg) | Layout kompleks bisa berbeda dari Word asli; beri label "beta" |
| State management | Riverpod (atau Bloc) | Pilih satu, konsisten |
| DB lokal | SQLite (Drift) | Hanya metadata |
| Analytics/Crash | Firebase Analytics + Crashlytics (atau PostHog + Sentry) | Patuhi consent |
| Iklan | AdMob + UMP consent | Atur frekuensi (Bagian 12) |
| Langganan | Google Play Billing langsung atau RevenueCat | RevenueCat mempercepat entitlement lintas platform |
| CI/CD | GitHub Actions/Codemagic + Firebase Test Lab | Build per ABI, uji otomatis |

### 11.5 Strategi mesin: lokal vs server

| Aspek | Lokal (L) | Server (S) |
|---|---|---|
| Privasi | Terbaik | Perlu unggah + kebijakan hapus otomatis |
| Biaya | Nol per penggunaan | Bertambah seiring pemakaian |
| Kualitas fitur kompleks | Terbatas perangkat | Lebih konsisten (Office, upscaler) |
| Offline | Ya | Tidak |
| Aturan | Default untuk semua tool yang layak | Hanya jika kualitas/ketepatan tak tercapai di HP |

### 11.6 Rancangan backend (Fase 2, ringkas)

**Alur.** Aplikasi `POST /v1/jobs {type, options}` → server membalas URL unggah bertanda tangan → aplikasi mengunggah → worker memproses → `GET /v1/jobs/{id}` (polling/SSE) → aplikasi mengunduh hasil → `DELETE /v1/jobs/{id}`.

**Aturan.**
- Token anonim per instalasi + **attestation** (Play Integrity / App Attest) untuk menekan penyalahgunaan.
- Rate limit per perangkat/IP dan kuota harian per tier.
- File input/output dihapus otomatis ≤ 1 jam (lifecycle policy di object storage); tidak ada isi dokumen di log.
- Batas ukuran: Gratis ≤ 20 MB, Pro ≤ 100 MB **(hipotesis)**.
- Region terdekat dengan pengguna (Asia Tenggara) demi latensi.
- Worker terisolasi (container tanpa jaringan keluar, batas CPU/RAM/waktu) karena memproses file tak tepercaya.

### 11.7 Model data lokal (minimal)

| Tabel | Kolom utama |
|---|---|
| `history` | id, tool_id, created_at, input_count, output_uri, output_size, input_size, status |
| `favorites` | tool_id, created_at |
| `settings` | key, value |
| `entitlement_cache` | plan, expires_at, last_verified_at |

Tidak ada isi dokumen, nama file asli, atau sandi dalam database.

---

## 12. Monetisasi & Paket

### 12.1 Model

**Freemium**: semua tool inti gratis dengan batas wajar; iklan terbatas; Pro membuka batas, menghilangkan iklan, dan memberi akses fitur server/HD.

### 12.2 Gratis vs Pro (usulan, **hipotesis**)

| Aspek | Gratis | Pro |
|---|---|---|
| Tool lokal inti | Ya | Ya |
| Iklan | Banner ringan di Beranda/File Saya + interstitial setelah hasil (batas frekuensi) | Tanpa iklan |
| Gabung PDF | ≤ 10 file / 100 MB | ≤ 50 file / 500 MB |
| Hapus background | Model Cepat tanpa batas; **HD** lewat iklan reward atau Pro | HD tanpa batas |
| Konversi Office (server) | 3x/hari, ≤ 20 MB | Longgar, ≤ 100 MB |
| Batch | — | Ya |
| OCR | Halaman terbatas per hari | Tanpa batas |
| Watermark pada hasil | **Tidak ada** (menjaga kepercayaan pengguna) | Tidak ada |

### 12.3 Aturan iklan

- Tidak pernah menyela saat memilih/mengatur/memproses file.
- Interstitial: hanya setelah hasil sukses, maksimal 1 per 3 proses dan jeda ≥ 3 menit; tidak pada 2 hari pertama setelah instal **(hipotesis)**.
- Rewarded ad ditawarkan sebagai pilihan, bukan paksaan.
- Wajib consent (UMP) di wilayah yang mensyaratkannya.

### 12.4 Harga awal untuk A/B test (**hipotesis**, pasar sensitif harga)

| Paket | Rentang uji |
|---|---|
| Mingguan | Rp 9.000 – 15.000 |
| Bulanan | Rp 25.000 – 39.000 |
| Tahunan | Rp 149.000 – 249.000 |
| Seumur hidup | Rp 299.000 – 499.000 |

Sertakan uji coba gratis 3–7 hari dan metode pembayaran lokal yang tersedia di Google Play (pulsa/e-wallet — verifikasi ketersediaan terkini).

### 12.5 Alternatif

Tanpa langganan (hanya iklan + beli sekali "Hapus iklan"), atau kredit per fitur berat. Dipilih berdasarkan data setelah beta.

---

## 13. Privasi, Keamanan, dan Kepatuhan

### 13.1 Mengapa ini kritis

Pengguna akan memproses **KTP, KK, ijazah, slip gaji, dan kontrak**. Ini data pribadi sensitif. Posisi "diproses di HP" adalah keunggulan sekaligus mitigasi risiko hukum.

### 13.2 Kebijakan

- **Kebijakan Privasi** dalam Bahasa Indonesia dan Inggris, mudah dibaca, dengan penjelasan terpisah untuk tool lokal vs server.
- **Google Play Data Safety** diisi akurat (analytics, iklan, ID perangkat, diagnostik).
- **UU Pelindungan Data Pribadi (UU No. 27 Tahun 2022)**: tentukan dasar pemrosesan, hak subjek data (akses/hapus), retensi, dan kontak penanggung jawab; konsultasikan ke penasihat hukum sebelum rilis.
- **Consent** untuk analytics dan iklan yang dipersonalisasi.
- Pengguna bisa **menghapus semua data lokal** dari Setelan.

### 13.3 Kontrol teknis

| Kontrol | Rincian |
|---|---|
| Minimisasi izin | Photo Picker & SAF; tanpa `MANAGE_EXTERNAL_STORAGE`; kamera hanya saat scan; notifikasi opsional |
| Data lokal | Sandbox aplikasi; pembersihan cache terjadwal; Mode Privat tanpa riwayat |
| Server | TTL ≤ 1 jam, worker terisolasi, tanpa log konten, TLS, secret di vault |
| Rantai pasok | Pindai dependensi (SBOM), pin versi, tinjau lisensi (AGPL/NC) |
| Integritas | Play Integrity/App Attest untuk API; obfuscation rilis |
| Model ML | Unduhan lewat HTTPS + verifikasi checksum |

### 13.4 Kebijakan toko

- **Google Play — target API:** sejak 31 Agustus 2026, aplikasi baru dan pembaruan harus menargetkan Android 16 (API level 36) atau lebih tinggi. Bangun proyek dengan target 36 sejak awal.
- **Akun developer baru:** akun pribadi baru umumnya harus menjalani closed testing sebelum bisa meminta akses produksi — periksa syarat terbaru di Play Console agar jadwal rilis realistis.
- **Kebijakan spam/utilitas:** satu aplikasi dengan nilai jelas lebih aman daripada banyak aplikasi tool mirip. Hindari metadata menyesatkan dan kata kunci berlebihan di listing.
- **Apple App Store (Fase 2):** aplikasi utilitas harus punya fungsi yang cukup dan UI yang rapi; siapkan akun developer berbayar tahunan.
- **Biaya akun:** Google Play dikenakan biaya pendaftaran sekali bayar, Apple Developer Program berbayar tahunan (cek nominal terbaru).
- **Lisensi model dan library:** catat semua lisensi dalam halaman "Lisensi open source" di aplikasi; hindari model berlisensi non-komersial untuk fitur yang dimonetisasi.

---

## 14. Analytics & Eksperimen

### 14.1 Prinsip

Ukur perilaku, bukan konten. **Tidak boleh** mencatat nama file, isi file, atau sandi.

### 14.2 Event utama

| Event | Properti |
|---|---|
| `app_open` | source (launcher / share / open_with), cold/warm |
| `tool_view` | tool_id, entry (home / search / recent / chain) |
| `files_selected` | tool_id, jumlah, bucket ukuran, tipe |
| `process_start` | tool_id, opsi non-sensitif (mis. level kompres) |
| `process_success` | tool_id, durasi ms, bucket ukuran in/out, mesin (L/S) |
| `process_error` | tool_id, kode error taksonomi 6.3 |
| `process_cancel` | tool_id, tahap |
| `result_action` | save / share / open / chain_to:<tool_id> |
| `paywall_view` / `paywall_convert` | trigger, paket |
| `ad_impression` / `ad_reward` | placement |
| `rating_prompt_shown` / `rating_given` | skor |

### 14.3 Eksperimen awal

1. Urutan tool di Beranda (remote config).
2. Posisi dan teks paywall (setelah hasil vs saat menyentuh batas).
3. Frekuensi interstitial vs retensi D7.
4. Harga dan uji coba gratis.
5. Default kualitas kompres (Sedang vs Target ukuran).

### 14.4 Dashboard mingguan

Aktivasi, completion rate per tool, error rate per tool/perangkat, waktu proses P50/P95, funnel paywall, retensi kohort, crash-free, rating.

---

## 15. Roadmap & Fase Rilis

**Asumsi tim (A3):** 2 dev mobile, 1 desainer (paruh waktu), 1 QA (paruh waktu), 1 backend dari Fase 2. Estimasi ±30% **(hipotesis)**.

| Fase | Durasi | Fokus |
|---|---|---|
| **0 — Discovery & fondasi** | Minggu 1–2 | Validasi + spike teknis + setup |
| **1 — MVP** | Minggu 3–12 | Platform + 11 tool inti, rilis Android Indonesia |
| **2 — Monetisasi & Server** | Minggu 13–22 | Backend konverter, OCR, Pas Foto, Pro, iOS |
| **3 — Ekspansi** | Minggu 23–34 | Tool lanjutan, batch, cloud |
| **4 — Pertumbuhan** | Minggu 35+ | Backlog P3, AI lanjutan, kemitraan |

### 15.1 Fase 0 — Discovery & fondasi (2 minggu)

- Riset kata kunci ASO dan analisis 10 aplikasi teratas (fitur, ulasan negatif, harga).
- Wawancara 10–15 calon pengguna (mahasiswa, pencari kerja, penjual online).
- **Spike teknis:**
  - Benchmark PDF merge/compress pada 1.000 halaman di HP RAM 2–3 GB.
  - Benchmark 3 model hapus background di 3 kelas perangkat (kecepatan, memori, kualitas rambut/tepi).
  - Uji lisensi: library PDF, model ML, ikon/font.
  - Prototipe kompres ke target ukuran.
- Desain: UI kit, komponen Tool Flow, prototipe Beranda + 2 tool.
- Setup: repo, CI/CD, Firebase, akun Play Console (mulai proses closed testing sedini mungkin).
- **Gerbang keluar:** keputusan framework, library PDF, model BG; backlog MVP terestimasi.

### 15.2 Fase 1 — MVP (10 minggu)

**Cakupan:** CORE-01 s.d. 07, 09, 10, 11; DOC-01 s.d. 07 (+ viewer minimal DOC-16); IMG-01 s.d. 04.

| Sprint (2 mgn) | Target |
|---|---|
| S1 (mgg 3–4) | Kerangka app, Tool Registry, Tool Flow, file picker, job runner, History; DOC-03 |
| S2 (mgg 5–6) | DOC-01, DOC-02, DOC-06, layar hasil lengkap, Share target |
| S3 (mgg 7–8) | DOC-04 (kompres + target ukuran), DOC-05, IMG-02/03/04 |
| S4 (mgg 9–10) | IMG-01 hapus background (Cepat + HD), DOC-07 scan |
| S5 (mgg 11–12) | Hardening, lokalisasi, analytics, closed test, perbaikan, rilis bertahap |

**Gerbang keluar (rilis publik):**
- Crash-free ≥ 99,5% pada closed test; semua AC Bagian 9 lulus.
- Lulus uji perangkat low-end (RAM 2–3 GB).
- Kebijakan privasi, Data Safety, dan consent siap.
- Rollout bertahap 5% → 20% → 50% → 100%.

### 15.3 Fase 2 — Monetisasi & Server (10 minggu)

DOC-13 (server), DOC-08, 09, 10, 11, 12; IMG-05, 08, 09, 10, 11; MED-01, 02, 03; UTL-01; DOC-16 lengkap; CORE-08 (paywall, langganan), CORE-12; **iklan**; **backend**; **rilis iOS**.

**Gerbang keluar:** konversi Pro terukur, biaya server per pengguna aktif di bawah ambang yang disepakati, kualitas konversi Word/Excel/PPT → PDF lolos 30 dokumen uji.

### 15.4 Fase 3 — Ekspansi (12 minggu)

DOC-14, 15, 17; IMG-06, 07; MED-04, 05; UTL-02; CORE-13 (batch), CORE-14 (cloud). Prioritas ulang berdasarkan data pemakaian.

### 15.5 Fase 4 — Pertumbuhan

Backlog P3 (DOC-18/19, IMG-12/13, MED-06, UTL-03, CORE-15), kemitraan (sekolah, UMKM), paket bisnis, versi tablet/desktop companion, riset fitur AI baru.

### 15.6 Epic ringkas (untuk backlog)

| Epic | Isi | Fase |
|---|---|---|
| E1 Platform & Tool Framework | Registry, Tool Flow, job runner, error taxonomy | 1 |
| E2 File Access & Hasil | Picker, share target, layar hasil, riwayat | 1 |
| E3 PDF Core | DOC-01..07 | 1 |
| E4 Image Core | IMG-01..04 | 1 |
| E5 Observability & Compliance | Analytics, consent, crash, privasi | 1 |
| E6 Monetisasi | Ads, Billing, paywall, kuota | 2 |
| E7 Backend & Converter | API, worker, DOC-13/14 | 2–3 |
| E8 Vision Tools | OCR, Pas Foto, tanda tangan | 2 |
| E9 Video/Audio | MED-01..05 | 2–3 |
| E10 Growth | Batch, cloud, widget, ASO | 3–4 |

---

## 16. Strategi QA & Rilis

### 16.1 Matriks uji

| Dimensi | Cakupan |
|---|---|
| Perangkat | Low-end (RAM 2 GB, Android Go jika ada), menengah (RAM 4–6 GB), flagship; layar kecil dan besar |
| OS | Android 8–16; iOS 16+ (Fase 2) |
| Merek | OEM populer di Indonesia (Samsung, Xiaomi, Oppo, Vivo, Realme, Infinix, Tecno) — perilaku penyimpanan/baterai berbeda |
| Bahasa | ID, EN; teks panjang; RTL siap (tidak wajib) |

### 16.2 Korpus file uji (wajib dibuat di Fase 0)

- PDF: 1 halaman, 1.000 halaman, scan 30 MB, terkunci kata sandi, rusak sebagian, campuran ukuran halaman, bertabel, bertanda tangan digital.
- Gambar: 50 MP, panorama panjang, HEIC dari iPhone, PNG transparan, CMYK, berorientasi EXIF, foto rambut halus, foto produk, selfie, dokumen miring.
- Office: 30 dokumen nyata (tabel, gambar, font khusus, bahasa Indonesia).
- Video: 4K 60 fps, vertikal, durasi panjang, tanpa audio.

### 16.3 Jenis tes

| Jenis | Alat/cara |
|---|---|
| Unit | Engine (logika kompres, urutan halaman, penamaan file) |
| Widget/UI | Golden tests untuk komponen Tool Flow |
| Integrasi | Alur lengkap per tool dengan file uji |
| Kinerja | Benchmark waktu & memori di CI pada perangkat nyata/Test Lab; ambang regresi |
| Eksploratori | Putus jaringan, matikan aplikasi saat proses, penyimpanan penuh, rotasi layar |
| Aksesibilitas | TalkBack, font besar, kontras |
| Keamanan | Pindai dependensi, uji worker server dengan file berbahaya (zip bomb, PDF jahat) |

### 16.4 Rilis

Internal → closed test → open test (opsional) → produksi bertahap 5/20/50/100%. **Gerbang berhenti:** crash-free < 99%, ANR tinggi, atau error rate satu tool > 5%. Siapkan rencana rollback (hentikan rollout, nonaktifkan tool via feature flag).

### 16.5 Dukungan pasca rilis

Kotak masuk dukungan, template jawaban, pemantauan ulasan harian di 2 minggu pertama, siklus rilis mingguan (perbaikan) dan 2-mingguan (fitur).

---

## 17. Risiko & Mitigasi

| # | Risiko | Kemungkinan | Dampak | Mitigasi |
|---|---|---|---|---|
| R1 | Pasar jenuh; kompetitor besar menang di ASO | Tinggi | Tinggi | Pembeda lokal (target ukuran, Pas Foto), ASO Bahasa Indonesia, ulasan awal dari komunitas |
| R2 | Ditandai spam/utilitas berkualitas rendah oleh toko | Sedang | Tinggi | Satu aplikasi bernilai jelas, metadata jujur, kebijakan privasi lengkap |
| R3 | Biaya server membengkak / disalahgunakan | Sedang | Tinggi | Kuota, attestation, TTL, limit ukuran, tool server sebagai nilai Pro |
| R4 | Kualitas PDF → Word kurang baik | Tinggi | Sedang | Label "beta", atur ekspektasi, uji korpus nyata, evaluasi SDK komersial |
| R5 | Lisensi library/model melarang pemakaian komersial | Sedang | Tinggi | Audit lisensi di Fase 0, daftar komponen (SBOM), pilih Apache/MIT/BSD |
| R6 | OOM/crash di HP low-end | Tinggi | Tinggi | Streaming, downsample, batas ukuran, uji korpus besar, fallback kualitas |
| R7 | Kualitas hapus background tidak memuaskan (rambut, objek rumit) | Sedang | Sedang | Mode HD, sikat penyempurnaan, pilih model berdasarkan benchmark nyata |
| R8 | Iklan merusak UX → retensi turun | Sedang | Sedang | Aturan frekuensi, eksperimen, Pro sebagai alternatif |
| R9 | Scope creep ("tools banyak") | Tinggi | Tinggi | Gerbang fase, template Tool + Definition of Done, prioritas berdasar data |
| R10 | Insiden privasi (kebocoran/ketidakpatuhan UU PDP) | Rendah | Sangat tinggi | On-device default, TTL, tanpa log konten, tinjau hukum |
| R11 | Perubahan kebijakan toko (target API, izin) | Sedang | Sedang | Pantau jadwal, target API terbaru sejak awal, hindari izin luas |
| R12 | Ketergantungan library tidak dipelihara | Sedang | Sedang | Abstraksi engine di belakang antarmuka, hindari ketergantungan tunggal |
| R13 | Jadwal akun developer baru (closed test) mundur | Sedang | Sedang | Daftarkan akun dan mulai uji di Fase 0–1 |
| R14 | Perilaku penyimpanan beda antar OEM | Sedang | Sedang | Uji di banyak merek, gunakan API resmi (SAF/MediaStore) |

---

## 18. Pertanyaan Terbuka & Keputusan yang Dibutuhkan

| # | Pertanyaan | Opsi | Rekomendasi sementara |
|---|---|---|---|
| Q1 | **Platform**: Android saja dulu, atau Android + iOS bersamaan? | A) Android dulu B) Keduanya | A (Fase 2 untuk iOS) |
| Q2 | **Pasar**: Indonesia saja atau global sejak awal? | A) ID B) Global | A; arsitektur lokalisasi siap global |
| Q3 | **Tim & keahlian**: siapa yang membangun? | Flutter / Kotlin / JS | Flutter; ubah bila tim Kotlin |
| Q4 | **Konverter dokumen (Office ⇄ PDF)** sebagai daya tarik utama? | A) Fase 2 (server) B) Tarik ke MVP | A. Jika B: +3–4 minggu dan backend wajib sejak MVP |
| Q5 | **Anggaran** server & pemasaran bulanan? | — | Tentukan batas untuk R3 |
| Q6 | **Model bisnis**: iklan + Pro, hanya Pro, atau gratis total? | Lihat Bagian 12 | Iklan + Pro |
| Q7 | **Kebutuhan akun/sinkronisasi** di masa depan? | Ya/Tidak | Tidak untuk MVP |
| Q8 | **Nama dan branding** aplikasi | — | Perlu dicek ketersediaan di Play/App Store dan merek dagang |
| Q9 | **Cakupan video** di Fase 2 atau ditunda? | A) Fase 2 B) Fase 3 | A bila tim cukup, B bila ingin MVP lebih fokus |
| Q10 | **Pas Foto & fitur lokal** sebagai pembeda utama? | Ya/Tidak | Ya, setelah divalidasi di wawancara Fase 0 |

---

## 19. Lampiran

### 19.1 Glosarium

| Istilah | Arti |
|---|---|
| On-device | Diproses di HP pengguna, tanpa unggah ke server |
| SAF | Storage Access Framework, mekanisme Android untuk memilih/menyimpan file tanpa izin luas |
| ASO | App Store Optimization |
| OCR | Mengubah teks di gambar menjadi teks digital |
| Inferensi | Menjalankan model ML untuk menghasilkan prediksi (mis. mask objek) |
| TTL | Time to live: batas waktu file disimpan sebelum dihapus otomatis |
| Feature flag | Sakelar jarak jauh untuk menyalakan/mematikan fitur tanpa rilis ulang |
| MAU / DAU | Pengguna aktif bulanan / harian |

### 19.2 Definition of Done untuk setiap tool

- [ ] Manifest terdaftar di Tool Registry dan muncul di Beranda/pencarian.
- [ ] Mengikuti Tool Flow; semua status (idle … cancelled) tertangani.
- [ ] Semua AC lulus pada korpus uji dan 3 kelas perangkat.
- [ ] Progres, pembatalan, dan pembersihan file sementara teruji.
- [ ] Kuota Free/Pro dan perilaku paywall terkonfigurasi.
- [ ] String ID & EN, aksesibilitas (label, kontras, font besar).
- [ ] Event analytics terpasang tanpa data sensitif.
- [ ] Dokumentasi singkat (opsi, batas, keterbatasan) dan dicatat di changelog.
- [ ] Tinjauan lisensi dependensi baru.

### 19.3 Daftar periksa kasus tepi umum

Nama file Unicode/panjang; file dari penyimpanan eksternal/cloud (URI tidak persisten); izin dicabut di tengah proses; aplikasi di-kill sistem; rotasi layar; mode hemat daya; penyimpanan hampir penuh; file sangat besar; file sama dipilih dua kali; proses dibatalkan tepat saat selesai; berbagi hasil ke aplikasi yang tidak mendukung tipe file; tanggal/jam perangkat salah (memengaruhi validasi langganan); jaringan putus saat unduh model; HP tanpa Google Play Services.

### 19.4 Referensi yang dipakai

- Persyaratan target API Google Play (Android 16 / API 36 sejak 31 Agustus 2026): https://support.google.com/googleplay/android-developer/answer/11926878
- Perbandingan framework lintas-platform per November 2026: https://tech-insider.org/kotlin-multiplatform-vs-flutter-vs-react-native-2026/
- Daftar aplikasi PDF Android dan fitur iLovePDF/Adobe: https://www.capterra.com/pdf-software/s/android/
- Fitur Smallpdf (scan, OCR, enkripsi): https://apps.apple.com/app/smallpdf-pdf-scanner-editor/id1485259500
- Model U²-Net (ONNX, varian ringan): https://huggingface.co/Heliosoph/u2net-onnx
- Model MODNet (LiteRT, Apache-2.0): https://huggingface.co/litert-community/MODNet-LiteRT
- Ukuran varian model hapus background (rembg): https://npmjs.com/package/modern-rembg
- Catatan syarat closed testing akun developer baru: https://medium.com/@AmitGuptaAppschance/update-your-target-api-level-by-august-31-2026-what-it-means-why-it-matters-and-how-to-prepare-34daa479bdb2

> **Catatan verifikasi.** Hal-hal berikut berasal dari pengetahuan umum dan perlu dicek ulang sebelum diputuskan: lisensi tiap model/library (khususnya RMBG/BEN2, MuPDF, iText, Syncfusion), status proyek `ffmpeg-kit`, nominal biaya akun developer, metode pembayaran lokal di Google Play, dan syarat terbaru closed testing.

— **Akhir dokumen** —
