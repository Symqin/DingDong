# Ding Dong

> *Jangan bukakan pintu.*

Game horor 3D orang pertama berbahasa Indonesia, dibuat dengan **Godot 4.7.2**. Kamu sendirian di rumah pada malam hujan. Ibu baru pulang jam tiga. Lalu bel pintu berbunyi, dan yang berdiri di luar ingin main petak umpet.

![Menu utama](docs/menu.jpg)

## Unduh dan main (Windows)

1. Buka halaman [**Releases**](https://github.com/Symqin/DingDong/releases/latest) dan unduh `DingDong-v1.1.1-windows.zip`.
2. Ekstrak, lalu jalankan `DingDong.exe`. Tidak perlu instalasi.
3. Kalau muncul peringatan Windows SmartScreen, itu karena berkasnya tidak bertanda tangan digital. Pilih **More info**, lalu **Run anyway**.

## Unduh dan main (Android)

1. Dari halaman [**Releases**](https://github.com/Symqin/DingDong/releases/latest), unduh `DingDong-v1.1.1-android.apk` langsung di HP.
2. Buka berkasnya. Kalau diminta, izinkan pemasangan dari sumber ini.

Perlu Android 7 ke atas, prosesor 64-bit (arm64), dan dukungan Vulkan. Gamenya tidak meminta izin apa pun.

Versi ini baru diuji di emulator. Kalau ada masalah di HP-mu, laporkan lewat [Issues](https://github.com/Symqin/DingDong/issues).

![Kendali sentuh di HP](docs/hp.jpg)

Paling seram dengan headphone. Kalau gamenya berat, pilih **Pengaturan > Grafis: Rendah**.

**Peringatan isi:** kejutan mendadak (jumpscare), gambar darah, lampu dan layar berkedip.

## Tangkapan layar

| | |
|---|---|
| ![Lubang intip](docs/lubang_intip.jpg) | ![Lorong](docs/lorong.jpg) |
| ![Kilau sekring](docs/sekring.jpg) | ![Tanda bahaya di pinggir layar](docs/tanda_bahaya.jpg) |

## Cara main

Tekan tombol **?** di menu utama atau di layar jeda untuk membuka halaman ini di dalam game.

| Tombol | Guna |
|---|---|
| W A S D | Jalan |
| Shift | Lari (menguras tenaga, berisik) |
| Ctrl / C | Jongkok (langkah lebih pelan) |
| E | Ambil, pakai, buka, sembunyi |
| F | Pilihan kedua kalau ada |
| Q | Senter |
| Spasi / klik kanan | Tahan napas saat sembunyi |
| Esc | Jeda |

**Di HP:** geser jempol kiri untuk jalan (dorong melewati lingkaran untuk lari) dan geser sisi kanan untuk melihat. Tombol Pakai, Senter, Jongkok, dan Tahan napas muncul sesuai keadaan. Tombol Kembali = jeda.

**Tujuan:** saat listrik padam, cari tiga sekring dan pasang di gudang. Lalu cari kunci di kamar orang tua dan kabur lewat pintu belakang di dapur.

**Tanda-tanda**
- Kilau emas: ada sekring di situ. Letaknya diacak setiap main.
- Pinggir layar berdenyut merah: dia dekat. Sisi yang paling merah adalah arahnya.
- Lampu berkedip atau lilin meredup: dia ada di dekatnya.

**Supaya selamat:** sembunyi sebelum dia melihatmu, tahan napas saat dia memeriksa, dan jangan pakai tempat yang sama terus. Dia ingat.

Ada tiga akhir cerita, satu di antaranya rahasia.

## Membuka proyeknya

1. Pasang [Godot 4.7.2](https://godotengine.org/download) atau yang lebih baru di seri 4.7.
2. `git clone https://github.com/Symqin/DingDong.git`
3. Di Godot, pilih **Import**, arahkan ke `project.godot`, lalu tekan **F5**.

## Mengubah game lewat editor
| Mau mengubah | Buka |
|---|---|
| Tata letak rumah, dinding, perabot | `scenes/house.tscn`, node `Navigasi/<nama ruangan>` |
| Bentuk satu perabot (berlaku di semua tempat) | `scenes/props/` |
| Letak sekring, baterai, kunci, senter, rute patroli | `scenes/house.tscn`, node `Titik` |
| Bentuk Tamu / otaknya | `scenes/characters/guest_model.tscn` / `scripts/guest.gd` |
| Senter dan kamera pemain | `scenes/characters/player.tscn` |
| Cahaya bulan, kabut, kamera menu | `scenes/main.tscn`, `materials/lingkungan_malam.tres` |
| Teks menu, letak UI, warna, font | `scenes/ui/hud.tscn`, `scenes/ui/tema.tres` |
| Warna dan bahan | `materials/` |
| Suara | ganti berkas di `audio/` dengan nama yang sama |
| Dialog dan alur cerita | `scripts/main.gd` |

- Perabot baru: seret scene dari `scenes/props` ke bawah ruangan. Jalur Tamu dihitung ulang tiap game dimulai.
  Lemari, ranjang, lampu, lilin, dan pintu langsung berfungsi tanpa menulis kode.
- Kotak memakai node `BevelBox`: ubah `Size` dan `Bevel` di Inspector. Bentuk tabrakannya node `Padat` terpisah.
- Isi halaman "Cara main" (tombol ?): node `CaraMain` di `scenes/ui/hud.tscn`. Font, warna, dan gaya tombol: `scenes/ui/tema.tres`.
- Tanda Tamu dekat (merah di pinggir layar): node `EfekLayar` di `scenes/ui/hud.tscn`, parameter `threat_color` dan `threat_strength` (0 = mati). Jarak mulainya di `_process` pada `scripts/main.gd` (8 meter).
- Kilau sekring: node `Bintang` di `scenes/items/sekring.tscn` (`reach` = jarak terlihat, `idle` = terang saat tidak dilihat), warna di `materials/kilau.tres`.
- Kendali sentuh: letak dan ukuran tombol di `scenes/ui/kontrol_sentuh.tscn`, kecepatan melihat di `look_speed` pada node teratasnya. Untuk mencobanya di laptop, jalankan game dengan `-- --sentuh`.
- Berat-ringannya gambar: node `Grafis` di `scenes/main.tscn` (resolusi, hujan, batas FPS). Lampu dan tembok baru otomatis ikut aturannya.
- Titik sekring minimal tiga. Setelah menggeser benda, jalankan uji untuk memastikan semua masih terjangkau.

## Uji

`bash tests/run.sh` menjalankan delapan uji main otomatis, sekitar satu menit. Kalau `godot` tidak ada di PATH, sebutkan lokasinya: `G=/jalur/ke/godot bash tests/run.sh`.

Uji kendali sentuh: `godot --path . --rendering-method mobile --resolution 1600x720 res://tests/touch_test.tscn -- --sentuh <folder gambar>`.

Game terasa berat? `tests/perf.tscn` mengukur FPS, dan `tests/bobot.tscn` menunjukkan bagian mana yang paling berat. Cara menjalankannya ada di baris atas `.gd` masing-masing.

## Membuat APK

Pasang Android SDK dan JDK 17, lalu ekspor dengan preset **Android**. Isi keystore milikmu sendiri di jendela Export; Godot menyimpannya di `.godot/`, yang tidak ikut git.

`tools/` berisi pembuat awal scene, tekstur, dan suara. Tidak perlu dijalankan lagi; menjalankannya dengan `--timpa` menghapus suntinganmu.

## Kredit

- **Inspirasi:** premis lagu "Hide and Seek" / "숨바꼭질" (Ho-ong-i, SeeU, 2012). Lirik, melodi, dan rekamannya tidak dipakai. Game ini karya penggemar dan tidak berafiliasi dengan pembuat lagunya.
- **Model Tamu:** dirakit dan diwarnai ulang dari [model contoh VRoid Studio](https://opengameart.org/content/vroid-studio-cc0-models) karya VRoid Project (pixiv), CC0. Rincian di `textures/tamu/KREDIT.txt`.
- **Suara pintu dan lemari:** [RPG sounds](https://opengameart.org/content/50-rpg-sound-effects) oleh Kenney, CC0. Rincian di `audio/KREDIT.txt`.
- **Font:** Nosifer (OFL 1.1), Special Elite dan Rock Salt (Apache 2.0). Lisensinya ada di `fonts/`.
- **Mesin:** [Godot Engine](https://godotengine.org), MIT.
- Dikembangkan dengan bantuan [Claude Code](https://claude.com/claude-code).
