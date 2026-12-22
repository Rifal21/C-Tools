# C-Tools: arah desain

Pemilik produk meminta: **penuh warna, tidak kaku, banyak animasi, tetapi ringan.**

Dial: ENERGY 3 / RHYTHM 2 / MOTION 3

## Motif: rahang kunci pas

Huruf C pada C-Tools adalah kepala kunci pas: cincin tebal dengan celah dan dudukan mur segi enam.
Bentuk ini dipakai berulang dan selalu punya arti.

- Logo dan ikon aplikasi (draf, lihat README).
- Beranda: kunci pas berputar mengikuti guliran.
- Proses: cincin C menutup sesuai progres.
- Selesai: cincin tertutup penuh lalu muncul centang.

## Warna: satu tool, satu warna

Warna menjawab "saya sedang di tool apa". Kotak tool di Beranda membesar menjadi layar tool dengan
warna yang sama, lalu warna itu dipakai sampai hasil keluar.

| Nama | Hex | Dipakai untuk |
|---|---|---|
| Kunyit | `#FFC52E` | Merek, Beranda, navigasi aktif, Scan dokumen, Berkas lamaran, Nomor & watermark, Kolase |
| Tomat | `#FF7A66` | Kompres PDF, Konversi, Kompres video, Lindungi KTP, Kunci PDF |
| Langit | `#6BA6FF` | Gabung, PDF ke gambar, Pas foto, Potong video |
| Daun | `#3FD08A` | Gambar ke PDF, Resize, QR, Foto ke teks |
| Jambu | `#FF94CB` | Hapus background, Atur halaman, Surat & CV |
| Toska | `#43D5DF` | Pisah, Tanda tangan, Kompres gambar, Video ke audio, Cetak kartu |
| Tinta | `#14183A` | Semua teks dan garis di atas warna |

Aturan tunggal: **teks di atas warna selalu Tinta, tidak pernah putih.** Semua kombinasi lolos WCAG AA
di tema terang dan gelap. Warna selalu solid, tanpa gradien dan tanpa bayangan.

## Huruf

- **Gabarito** (judul, angka): tebal dan bulat, sesuai dengan bentuk perkakas.
- **Plus Jakarta Sans** (isi): dibuat untuk Jakarta, mudah dibaca pada ukuran kecil.

## Gerak

Setiap gerak menjelaskan sesuatu.

| Gerak | Tujuan |
|---|---|
| Gambar tool bergerak sekali saat muncul dan saat ditekan | Memperagakan apa yang dilakukan tool |
| Kotak membesar menjadi layar | Menunjukkan asal layar |
| Gambar tool berulang saat memproses | Tanda proses masih berjalan |
| Angka ukuran turun, balok menyusut | Menunjukkan hasil kompres |
| Serpihan warna saat selesai | Merayakan, satu kali, kurang dari satu detik |

Anggaran supaya ringan: hanya `CustomPainter`, skala, dan geser. Tanpa Lottie, video, blur, atau shader.
Tidak ada animasi yang berjalan saat layar diam. Setelan "kurangi animasi" di HP dihormati.
