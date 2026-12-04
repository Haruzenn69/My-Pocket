# 💰 My Pocket

**Aplikasi pencatatan keuangan personal yang ringan, offline, dan menyenangkan.**

My Pocket membantu kamu mengelola rekap keuangan per periode: mencatat pemasukan dan pengeluaran, memantau sisa uang, mengarsipkan riwayat, serta mengekspor laporan ke PDF atau backup JSON. Semua data tersimpan **lokal di perangkat** — tidak ada server, tidak perlu akun.

---

## ✨ Fitur Utama

- 📒 **Rekap per periode** — nama, rentang tanggal, dan total pemasukan
- 💸 **Pencatatan pengeluaran** — nama, nominal, dan tanggal
- 📊 **Ringkasan visual** — sisa uang, progress bar, pengeluaran terbesar
- 🔁 **Carry-over otomatis** — sisa rekap aktif ditambahkan ke rekap baru, rekap lama diarsipkan
- ➕ **Top-up pemasukan** pada rekap aktif
- 📄 **Ekspor PDF** rapi (4 kartu ringkasan 2×2 + tabel) dengan `printing`
- 💾 **Backup & restore** data ke file `.json` (ekspor ke Downloads, impor kembali)
- 🎨 **Tema** terang/gelap + palet Material You opsional (warna wallpaper)
- 🌸 **Tampilan kawaii** pastel dengan latar dekoratif
- 🇮🇩 **Bahasa Indonesia** untuk tanggal dan mata uang Rupiah

## 🛠️ Teknologi

- [Flutter](https://flutter.dev) + Dart `^3.13.3`
- `sqflite` (mobile/desktop) & `sqflite_common_ffi_web` (web) untuk penyimpanan lokal
- `pdf` + `printing` untuk pembuatan/preview PDF
- `intl` untuk format tanggal & Rupiah
- `shared_preferences` untuk pengaturan tema
- `dynamic_color` + `material_ui` untuk Material You
- `file_picker` & `file_saver` untuk backup/restore

## 📋 Prasyarat

- Flutter SDK (stable) dengan Dart `^3.13.3`
- Android Studio / Xcode / Chrome sesuai platform target

## 🚀 Menjalankan

```bash
git clone https://github.com/Haruzenn69/My-Pocket.git
cd My-Pocket
flutter pub get
flutter run
```

Pilih device dengan `flutter devices` lalu `flutter run -d <device-id>`.

## 📦 Build

```bash
# Android (debug)
flutter build apk --debug

# Android (release)
flutter build apk --release

# Web
flutter build web
```

## 🧪 Pengujian

```bash
flutter analyze
flutter test
```

Suite pengujian mencakup repositori (CRUD, carry-over, arsip, backup/import) dan widget dasar. Status terakhir: **18/18 lulus**.

## 🗂️ Struktur Proyek

```text
lib/
├── main.dart
├── app.dart
├── core/               # tema, formatter, pengaturan, backup
├── data/
│   ├── budget_repository.dart
│   ├── database/       # SQLite + factory per platform
│   └── models/         # Budget, Expense
├── screens/            # daftar, detail, tambah rekap
└── widgets/            # dialog konfirmasi, latar kawaii
test/                   # unit & widget tests
```

## 💾 Data & Penyimpanan

Data disimpan di SQLite lokal dengan dua tabel:

- `budgets` — rekap per periode (judul, tanggal mulai/selesai, pemasukan, status arsip)
- `expenses` — pengeluaran per rekap (nama, nominal, tanggal)

Backup diekspor sebagai JSON versi `1` (`rekap-mypocket-YYYY-MM-DD.json`) dan dapat diimpor kembali. Rekap yang sudah ada (nama + periode sama) dilewati agar impor ulang aman.

## 📄 Ekspor PDF

Dari layar detail rekap, ikon PDF menghasilkan laporan dengan:

- Judul & periode rekap
- 4 kartu ringkasan: Pemasukan, Total Pengeluaran, Sisa Uang, Jumlah Item
- Tabel pengeluaran (pengelompokan nama yang sama ditotal, tanggal digabung)
- Footer catatan dan nomor halaman

## 🎨 Tampilan

- Palet **kawaii** (cream + pastel) sebagai default
- Mode gelap hangat (cocoa)
- Opsi **Material You** (warna wallpaper) di Android 12+ via menu Tampilan
- Transisi/rounded shape Material 3

## 🔒 Privasi

Aplikasi **offline-first**: tidak ada telemetry, tidak ada akun, data tidak meninggalkan perangkat kecuali kamu mengekspor file sendiri.

## 📝 Catatan Pengembangan

- Proyek bersifat privat (`publish_to: 'none'`)
- Bahasa UI dan format keuangan mengikuti locale `id_ID`
- Database mendukung migrasi dari versi lama (v1/v2) ke skema terbaru

---

Dibuat dengan ❤️ menggunakan Flutter.
