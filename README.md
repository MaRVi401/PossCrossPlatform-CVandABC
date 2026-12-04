# PossCrossPlatform-CVandABC

**Cross-Platform Point of Sale (POS) Ecosystem** berbasis **Flutter** yang terintegrasi dengan kecerdasan buatan (**Artificial Bee Colony** untuk optimasi paket promo, **AI Chatbot Assistant** untuk kueri penjualan & stok), **Computer Vision (YOLOv8)** untuk analitik pengunjung CCTV secara *real-time*, serta integrasi **Vehicle Routing Problem (VRP)** untuk optimasi distribusi.

---

## Daftar Isi

- [Fitur Utama](#fitur-utama)
- [Arsitektur & Struktur Proyek](#arsitektur--struktur-proyek)
- [Tech Stack](#tech-stack)
- [Prasyarat](#prasyarat)
- [Instalasi & Menjalankan Proyek](#instalasi--menjalankan-proyek)
- [Konfigurasi Backend & Layanan Terintegrasi](#konfigurasi-backend--layanan-terintegrasi)
- [Panduan Rilis Versi Baru (GitHub Actions CI/CD)](#panduan-rilis-versi-baru-github-actions-cicd)
- [Kontributor](#kontributor)

---

## Fitur Utama

1. **Point of Sale (POS) & Dashboard**
   - Dashboard ringkasan performa toko dan transaksi harian (`pos_dashboard_screen.dart`).
   - Antarmuka kasir interaktif dengan manajemen keranjang belanja (`cart_item_model.dart`) dan pemrosesan transaksi *real-time* (`pos_screen.dart`).
2. **Manajemen Katalog & Stok**
   - Pengelolaan data produk (`product_screen.dart`) dan kategori (`category_screen.dart`).
   - Penyesuaian dan pelacakan riwayat stok barang (`stock_adjustment_screen.dart`).
3. **Optimasi Paket Promo dengan Artificial Bee Colony (ABC)**
   - Rekomendasi *bundling* produk otomatis menggunakan algoritma metaheuristik **Artificial Bee Colony** untuk memaksimalkan nilai penjualan dan perputaran stok (`abc_bundle_screen.dart`), termasuk fitur **Custom Bundle** yang tersinkronisasi langsung dengan tombol promo pada layar kasir.
4. **AI Chatbot Assistant**
   - Asisten virtual terintegrasi untuk membantu kasir maupun pemilik toko mengecek laporan penjualan, ketersediaan stok, dan ringkasan operasional melalui bahasa alami (`chatbot_screen.dart`).
5. **Computer Vision CCTV Analytics (YOLOv8)**
   - Pemantauan kepadatan pengunjung, perhitungan jumlah orang (*visitor counting*), serta estimasi tinggi badan secara *real-time* melalui *streaming* video dari layanan Flask + YOLOv8 (`cctv_analytics_screen.dart`).
6. **Laporan Penjualan & Ekspor Dokumen**
   - Visualisasi dan rekapitulasi laporan penjualan lengkap dengan fitur ekspor dokumen PDF/Excel (`sales_report_screen.dart`, `report_service.dart`).
7. **Integrasi VRP Web**
   - Akses langsung ke simulasi optimasi rute pengiriman (*Vehicle Routing Problem*) berbasis web di dalam aplikasi (`vrp_webview_screen.dart`).
8. **Konfigurasi Server Dinamis (Runtime URL/IP Switcher)**
   - Pengaturan alamat server API Laravel dan Flask CCTV secara langsung melalui antarmuka aplikasi (`server_config_dialog.dart`) yang dapat diakses dari halaman Login maupun Menu Drawer tanpa perlu kompilasi ulang APK.
9. **Multi-Platform Support**
   - Mendukung kompilasi dan rilis otomatis untuk **Android (`PosApps.apk`)** dan **Windows (`windows-release.zip`)**, serta dukungan target **iOS**, **Web**, **macOS**, dan **Linux**.

---

## Arsitektur & Struktur Proyek

Proyek ini menerapkan **Clean Architecture** berbasis fitur (*feature-first*) dengan pemisahan lapisan `data` (datasources, models, repositories) dan `presentation` (screens, MobX stores):

```text
lib/
├── analytics/
│   └── presentation/
│       └── screens/
│           └── cctv_analytics_screen.dart      # Streaming & analitik CCTV YOLOv8
├── app/
│   └── di/
│       └── injection.dart                      # Dependency Injection (GetIt)
├── core/
│   ├── errors/
│   │   └── failures.dart                       # Penanganan error & failure
│   └── network/
│       └── api_client.dart                     # HTTP Client (Dio) & manajemen URL dinamis
├── features/
│   ├── auth/                                   # Autentikasi & manajemen sesi pengguna
│   ├── chatbot/                                # AI Assistant untuk kueri POS & stok
│   ├── katalog/                                # Produk, Kategori, Stock Adjustment & ABC Bundle
│   ├── pos/                                    # Kasir (POS), Keranjang & Dashboard
│   ├── reports/                                # Laporan penjualan & ekspor file
│   └── vrp_web/                                # WebView optimasi rute distribusi (VRP)
├── shared/
│   ├── utils/
│   │   └── currency_formatter.dart             # Utilitas format mata uang (IDR)
│   └── widgets/
│       ├── main_drawer.dart                    # Navigasi utama aplikasi
│       └── server_config_dialog.dart           # Dialog pengaturan IP/domain server dinamis
└── main.dart                                   # Entry point aplikasi

```

---

## Tech Stack

* **Framework:** Flutter (Dart SDK)
* **State Management:** MobX (`mobx`, `flutter_mobx`) + Code Generation (`build_runner`, `mobx_codegen`)
* **Dependency Injection:** GetIt
* **Networking & Storage:** Dio (REST API Client), SharedPreferences (penyimpanan token & konfigurasi server)
* **Integrasi Ekosistem Backend:**
* **Laravel REST API:** Manajemen autentikasi, transaksi POS, katalog produk, laporan, dan AI Chatbot.
* **Python Flask & Ultralytics YOLOv8:** Layanan deteksi objek, perhitungan pengunjung, dan streaming MJPEG CCTV.
* **Metaheuristic Engine:** Algoritma *Artificial Bee Colony* (ABC) untuk rekomendasi bundling promo.



---

## Prasyarat

Pastikan perangkat pengembangan Anda telah terpasang:

* [Flutter SDK](https://docs.flutter.dev/get-started/install) (versi terbaru yang stabil)
* Dart SDK (termasuk dalam paket Flutter)
* Android SDK / Xcode / Visual Studio (sesuai target platform kompilasi)
* Backend server aktif (Laravel API & Flask YOLOv8 Service)

---

## Instalasi & Menjalankan Proyek

1. **Clone repositori ini**
```bash
git clone https://github.com/MaRVi401/PossCrossPlatform-CVandABC.git

```


2. **Install dependensi Flutter**
```bash
flutter pub get

```


3. **Generate file MobX (`*.g.dart`)** *(opsional, jika melakukan perubahan pada file store)*
```bash
dart run build_runner build --delete-conflicting-outputs

```


4. **Jalankan aplikasi**
```bash
# Menjalankan pada emulator/perangkat yang terhubung
flutter run

# Atau jalankan pada platform spesifik (contoh: Windows / Chrome)
flutter run -d windows
flutter run -d chrome

```



---

## Konfigurasi Backend & Layanan Terintegrasi

Aplikasi menggunakan konfigurasi server dinamis (`lib/core/network/api_client.dart`) yang disimpan secara persisten menggunakan `SharedPreferences`, sehingga alamat backend dapat diubah langsung melalui UI aplikasi tanpa harus membangun ulang (*rebuild*) APK.

### 1. Nilai Bawaan (Default) Berdasarkan Platform

* **Android (Emulator):** Otomatis mengarah ke `http://10.0.2.2:8000/api/v1` (Laravel) dan `http://10.0.2.2:5000` (Flask CCTV).
* **Windows / Desktop:** Otomatis mengarah ke `http://localhost:8000/api/v1` (Laravel) dan `http://localhost:5000` (Flask CCTV).

### 2. Menjalankan Backend untuk Akses Perangkat Fisik / Jaringan

Agar aplikasi pada HP fisik (`PosApps.apk`) dapat terhubung ke laptop dalam satu jaringan Wi-Fi/Hotspot maupun melalui *tunnel*, jalankan kedua layanan backend dengan *binding* `0.0.0.0`:

```bash
# 1. Server API Laravel (pastikan service MySQL aktif)
php artisan serve --host=0.0.0.0 --port=8000

# 2. Layanan Computer Vision Flask YOLOv8
py -m flask --app app run --host=0.0.0.0 --port=5000

```

### 3. Mengatur Alamat Server di Aplikasi

1. Ketuk tombol indikator server di **pojok kanan atas halaman Login**, atau buka menu **Konfigurasi Server** di **Main Drawer** setelah masuk.
2. Masukkan **IP lokal laptop** (misalnya `10.245.107.24`) atau **URL domain tunnel HTTPS** (misalnya hasil dari `cloudflared tunnel --url http://localhost:8000` dan `http://localhost:5000`).
3. Tekan **Simpan** untuk menerapkan perubahan secara langsung, atau pilih **Default Localhost** untuk mengembalikan ke pengaturan awal.

---

## Panduan Rilis Versi Baru (GitHub Actions CI/CD)

Repositori ini menggunakan GitHub Actions untuk membangun paket rilis otomatis (`PosApps.apk` & `windows-release.zip`) setiap kali tag berawalan `v` (contoh: `v1.0.5`) di-*push* ke GitHub.

### 1. Memahami Arti & Aturan Perubahan Versi (`MAJOR.MINOR.PATCH+BUILD`)

Format versi pada Flutter menggabungkan standar **Semantic Versioning (`MAJOR.MINOR.PATCH`)** yang dibaca oleh pengguna/rilis GitHub dengan **Build Number (`+BUILD`)** yang dibaca oleh sistem operasi (Android `versionCode` / Windows installer).

```text
version: 1 . 0 . 4 + 6
         │   │   │   └── BUILD NUMBER : Nomor urut kompilasi (wajib naik +1 di setiap rilis)
         │   │   └────── PATCH        : Perbaikan bug & penyempurnaan kecil
         │   └────────── MINOR        : Penambahan fitur / modul baru (backward-compatible)
         └────────────── MAJOR        : Rombak arsitektur / perubahan besar (breaking changes)

```

#### A. Kapan Harus Mengubah Masing-Masing Angka? (Studi Kasus Ekosistem POS)

* **1. `MAJOR` (Angka ke-1 — `1.x.x` → `2.0.0`) — Perubahan Besar & Tidak Kompatibel (*Breaking Changes*)**
* **Makna:** Terjadi perombakan fundamental pada arsitektur aplikasi, alur kerja utama, atau kontrak API yang membuat aplikasi versi baru **tidak lagi kompatibel** dengan struktur backend/database lama.
* **Contoh nyata di proyek ini:** Migrasi state management dari MobX ke BLoC/Riverpod, perombakan total skema endpoint API Laravel (`/api/v1` ke `/api/v2`), atau perubahan sistem kasir menjadi *offline-first* dengan database lokal baru.
* **Aturan reset:** Setiap kali `MAJOR` naik `+1`, angka `MINOR` dan `PATCH` **wajib di-reset ke `0**` (`1.4.2` → `2.0.0`).


* **2. `MINOR` (Angka ke-2 — `x.0.x` → `x.1.0`) — Penambahan Fitur atau Modul Baru**
* **Makna:** Menambahkan kapabilitas, halaman, atau integrasi layanan baru yang memperkaya fungsi aplikasi, namun **tetap berjalan normal** dengan sistem dan API yang sudah ada (*backward-compatible*).
* **Contoh nyata di proyek ini:** Menambahkan fitur *Custom Bundle* pada halaman Optimasi ABC, menambah layar baru seperti *AI Chatbot Assistant*, *CCTV Analytics YOLOv8*, *VRP WebView*, atau dukungan ekspor laporan PDF/Excel.
* **Aturan reset:** Setiap kali `MINOR` naik `+1`, angka `PATCH` **wajib di-reset ke `0**`, sedangkan `MAJOR` tetap (`1.0.4` → `1.1.0`).


* **3. `PATCH` (Angka ke-3 — `x.x.4` → `x.x.5`) — Perbaikan Bug (*Bugfix*) & Penyempurnaan Kecil**
* **Makna:** Tidak ada fitur atau halaman baru yang ditambahkan; pembaruan berfokus pada perbaikan *error*, stabilitas performa, penyesuaian tata letak UI, atau sinkronisasi logika internal.
* **Contoh nyata di proyek ini:** Memperbaiki sinkronisasi agar tombol **Promo ABC** di layar Kasir membaca paket *Custom Bundle* aktif, memperbaiki error sintaks/analisis Dart, atau merapikan format mata uang Rupiah.
* **Aturan reset:** Hanya `PATCH` yang naik `+1`, sedangkan `MAJOR` dan `MINOR` tetap (`1.0.4` → `1.0.5`).


* **4. `+BUILD` (Angka setelah `+` — `+6` → `+7`) — Nomor Urut Kompilasi Internal**
* **Makna:** Dipetakan otomatis oleh Flutter menjadi `versionCode` pada Android (`build.gradle`) dan nomor versi internal *build*. Sistem operasi menggunakan angka ini untuk menentukan apakah file APK baru lebih mutakhir daripada aplikasi yang sudah terpasang di perangkat.
* **Aturan wajib:** **Selalu naik (`+1`) pada setiap rilis tanpa pengecualian** dan **tidak pernah di-reset ke `0**`, meskipun `MAJOR`, `MINOR`, atau `PATCH` di-reset (contoh: `1.0.4+6` → `1.1.0+7` atau `2.0.0+7`). Jika lupa dinaikkan, perangkat Android umumnya menolak instalasi pembaruan APK.



#### B. Matriks Keputusan Cepat (`pubspec.yaml` & Git Tag)

Gunakan tabel berikut sebagai acuan cepat sebelum melakukan *commit* rilis dari posisi saat ini (`1.0.4+6`):

| Skala Perubahan | Pola Perubahan | Isi `pubspec.yaml` | Tag GitHub | Skenario Penggunaan |
| --- | --- | --- | --- | --- |
| **Patch / Bugfix** | `PATCH +1`, `BUILD +1` | `version: 1.0.5+7` | `v1.0.5` | Perbaikan *bug*, penyempurnaan logika/UI kecil, atau *hotfix* tanpa menambah fitur baru |
| **Minor Release** | `MINOR +1`, `PATCH → 0`, `BUILD +1` | `version: 1.1.0+7` | `v1.1.0` | Penambahan fitur/halaman baru atau integrasi modul baru yang kompatibel dengan sistem lama |
| **Major Release** | `MAJOR +1`, `MINOR.PATCH → 0.0`, `BUILD +1` | `version: 2.0.0+7` | `v2.0.0` | Rombak arsitektur aplikasi, desain ulang menyeluruh, atau perubahan besar yang memutus kompatibilitas lama |

> **Catatan Konsistensi:** Pastikan tiga digit pertama pada `pubspec.yaml` (`X.Y.Z`) **selalu sama persis** dengan tag Git yang di-*push* (`vX.Y.Z`), sedangkan angka `+B` tidak perlu disertakan pada nama tag Git.

Ubah baris `version` di file `pubspec.yaml` sesuai skala perubahan Anda, lalu simpan:

```yaml
version: 1.0.5+7

```

### 2. Commit Perubahan, Buat Tag Versi, dan Push ke GitHub

Jalankan perintah berikut pada terminal PowerShell di direktori proyek (`PS D:\mobileapps\pos_app>`), pastikan nama tag (`v1.0.5`) sama dengan nomor versi di `pubspec.yaml`:

```powershell
git add .
git commit -m "chore: release v1.0.5"
git push origin main
git tag v1.0.5
git push origin v1.0.5

```

### 3. Pantau Proses Build Otomatis

Setelah `git push origin v1.0.5` dieksekusi, buka tab **Actions** pada repositori GitHub untuk memantau proses kompilasi hingga paket rilis baru terbit di halaman **Releases**.

---

## Kontributor

* Ahmad Yassin - Pahril Lesmana - Eka Dava