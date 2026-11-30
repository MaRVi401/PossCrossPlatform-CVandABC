# PossCrossPlatform-CVandABC

**Cross-Platform Point of Sale (POS) Ecosystem** berbasis **Flutter** yang terintegrasi dengan kecerdasan buatan (**Artificial Bee Colony** untuk optimasi paket promo, **AI Chatbot Assistant** untuk kueri penjualan & stok), **Computer Vision (YOLOv8)** untuk analitik pengunjung CCTV secara *real-time*, serta integrasi **Vehicle Routing Problem (VRP)** untuk optimasi distribusi.

---

## Daftar Isi

- [Fitur Utama](#-fitur-utama)
- [Arsitektur & Struktur Proyek](#-arsitektur--struktur-proyek)
- [Tech Stack](#-tech-stack)
- [Prasyarat](#-prasyarat)
- [Instalasi & Menjalankan Proyek](#-instalasi--menjalankan-proyek)
- [Konfigurasi Backend & Layanan Terintegrasi](#-konfigurasi-backend--layanan-terintegrasi)
- [Kontributor](#-kontributor)

---

## Fitur Utama

1. **Point of Sale (POS) & Dashboard**
   - Dashboard ringkasan performa toko dan transaksi harian (`pos_dashboard_screen.dart`).
   - Antarmuka kasir interaktif dengan manajemen keranjang belanja (`cart_item_model.dart`) dan pemrosesan transaksi *real-time* (`pos_screen.dart`).
2. **Manajemen Katalog & Stok**
   - Pengelolaan data produk (`product_screen.dart`) dan kategori (`category_screen.dart`).
   - Penyesuaian dan pelacakan riwayat stok barang (`stock_adjustment_screen.dart`).
3. **Optimasi Paket Promo dengan Artificial Bee Colony (ABC)**
   - Rekomendasi *bundling* produk otomatis menggunakan algoritma metaheuristik **Artificial Bee Colony** untuk memaksimalkan nilai penjualan dan perputaran stok (`abc_bundle_screen.dart`).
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
cd PossCrossPlatform-CVandABC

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

## Kontributor

* Ahmad Yassin - Pahril Lesmana - Eka Dava
