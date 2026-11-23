# 🏎️ McLaren F1 Fan Hub

Aplikasi *mobile* terpadu untuk komunitas penggemar tim **McLaren Formula 1 Team** (*Papaya Army*) yang dibangun menggunakan kerangka kerja **Flutter** dengan arsitektur data hibrida (*Hybrid Database*). Aplikasi ini menyatukan pemantauan agenda balap dunia, asisten strategi balap berbasis kecerdasan buatan, simulasi buku besar rantai blok (*blockchain ledger*), interaksi sensor gerak perangkat, hingga toko cendera mata resmi ke dalam satu antarmuka bertema *Papaya Orange*.

---

## 🌟 Fitur Utama

1. **Autentikasi Dual-Mode & Keamanan:**
   - Mendukung registrasi dan login **Online** (Supabase PostgreSQL) dan **Offline** (Hive NoSQL).
   - Enkripsi kata sandi berbasis *Secure Hash Algorithm 256-bit* (SHA-256).
   - Manajemen sesi otomatis 60 menit terintegrasi login cepat sensor **Biometrik** (sidik jari).

2. **Race Hub, LBS & Notifikasi Balap:**
   - Kalender balap Formula 1 musim berjalan dari Jolpi Ergast F1 API lengkap dengan pencarian dan filter benua.
   - Konversi zona waktu dinamis otomatis ke **WIB**, **WITA**, **WIT**, dan **London (GMT)**.
   - Layanan berbasis lokasi (*Location-Based Service*) untuk menghitung jarak pengguna ke sirkuit dunia dan markas *McLaren Technology Centre* (MTC) di Woking via formula Haversine.
   - Sistem pengingat notifikasi lokal 30 menit sebelum balapan dan tombol simulasi notifikasi instan.

3. **Store & Blockchain Vault:**
   - Katalog produk *merchandise* resmi dari Supabase dengan konversi kurs valas dinamis (GBP ke IDR, USD, EUR) via Frankfurter API.
   - Keranjang belanja lokal dan pencetakan sertifikat transaksi digital ke dalam **Blockchain Ledger** bersegel hash SHA-256 berantai.
   - Tab *Vault* untuk memverifikasi keutuhan rantai blok serta fitur uji coba deteksi manipulasi data (*anti-tampering proof*).

4. **Pit Wall AI & Mini Game Sensorik:**
   - Asisten konsultasi strategi balap bertenaga **Google Gemini AI** dengan persona Kepala Teknisi Balap (*Race Engineer*) berbahasa Indonesia dan penyimpanan riwayat obrolan lokal di Hive.
   - Kalkulator estimasi degradasi dan batas keausan ban balap (*AI Tire Life Prediction*).
   - Mini game balap *MCL Reflex Drive* yang memanfaatkan sensor **Giroskop** (kemudi belok sumbu-Z) dan sensor **Akselerometer** (guncangan fisik gawai untuk pergantian ban di *pit stop*).

5. **Profil Pengguna & Personalisasi:**
   - Indikator status akun (*Online/Offline*), pembaruan foto profil lokal (kamera/galeri Base64), penandaan sirkuit favorit, dan formulir kesan pesan perkuliahan.

---

## 🛠️ Teknologi & Pustaka Utama

- **Framework:** [Flutter](https://flutter.dev/) (Dart SDK `^3.13.2`)
- **Cloud Database:** [Supabase](https://supabase.com/) (PostgreSQL) via `supabase_flutter`
- **Local Storage:** [Hive](https://pub.dev/packages/hive_flutter) (NoSQL Key-Value) & `shared_preferences`
- **Artificial Intelligence:** [Google Gemini Generative AI](https://ai.google.dev/) via `google_generative_ai`
- **Hardware & Sensor:** `sensors_plus` (Giroskop & Akselerometer), `geolocator` (GPS), `local_auth` (Biometrik)
- **Notifikasi & Waktu:** `flutter_local_notifications`, `timezone`, dan `intl`
- **Peta & Lokasi:** `flutter_map` dan `latlong2`
- **API Eksternal:** Jolpi Ergast F1 API & Frankfurter Currency API

---

## 🚀 Panduan Menjalankan Aplikasi

1. **Pastikan Flutter SDK terpasang:**
   ```bash
   flutter doctor
   ```

2. **Unduh seluruh dependensi proyek:**
   ```bash
   flutter pub get
   ```

3. **Jalankan aplikasi pada perangkat/emulator:**
   ```bash
   flutter run
   ```
