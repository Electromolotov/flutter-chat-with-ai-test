
# Flutter Chat AI

Aplikasi chat sederhana berbasis Flutter yang berjalan di **Android/iOS**, **Tablet**, dan **Desktop (Windows/macOS/Linux)**. 
Menggunakan **OpenAI API** (atau API yang kompatibel) untuk menghasilkan balasan AI.

> Dibuat untuk memenuhi instruksi pada dokumen *"Programmer Practice Test PROG-V.01"* yang mewajibkan: aplikasi sederhana, chat app lintas platform, dan penggunaan OpenAI API/alternatif.


## ✨ Fitur
- UI responsif: satu kolom (mobile) & dua kolom (sidebar) untuk layar lebar (tablet/desktop).
- Chat bubble dengan dukungan **Markdown** (kode, list, bold, dll).
- **Settings** untuk mengatur API Key, Base URL, Model, dan Timeout. Tersimpan lokal (Shared Preferences).
- Bekerja dengan endpoint **/chat/completions** yang kompatibel (OpenAI / OpenRouter / proxy lain).
- Tanpa package berat—hanya `http`, `flutter_markdown`, dan `shared_preferences`.

## ⚠️ Catatan Keamanan
Menyimpan API key di aplikasi **bukan** praktik ideal untuk produksi, terutama untuk **web / desktop**. 
Untuk produksi, **gunakan backend** sebagai perantara. Untuk keperluan tes ini, penyimpanan lokal diperbolehkan.

---

## 🚀 Cara Menjalankan

### 0) Prasyarat
- **Flutter SDK** terbaru terpasang. Cek:
  ```bash
  flutter --version
  ```

### 1) Clone / Download
Ekstrak folder proyek ini, lalu masuk ke direktori:
```bash
cd flutter_chat_ai
```

### 2) (Opsional) Aktifkan Dukungan Desktop
```bash
flutter config --enable-windows-desktop
flutter config --enable-macos-desktop
flutter config --enable-linux-desktop
```

### 3) Get Dependencies
```bash
flutter pub get
```

### 4) Siapkan API Key
- Salin `assets/.env.example` menjadi `assets/.env` lalu isi:
  ```env
  OPENAI_API_KEY=sk-********
  OPENAI_BASE_URL=https://api.openai.com/v1
  OPENAI_MODEL=gpt-4o-mini
  REQUEST_TIMEOUT_SECONDS=60
  ```
- **Atau**, jalankan aplikasi lalu buka **Settings (ikon roda gigi)** dan tempel API key langsung di sana.

### 5) Jalankan Aplikasi
- **Android**:
  ```bash
  flutter run -d android
  ```
- **iOS** (butuh Xcode & provisioning):
  ```bash
  flutter run -d ios
  ```
- **Windows/macOS/Linux**:
  ```bash
  flutter run -d windows   # atau macos / linux
  ```

> Pastikan internet aktif dan API key punya akses ke model yang Anda set.

---

## 🧪 Pengujian Cepat
1. Buka aplikasi.
2. Klik **Settings** → isi **API Key**, **Base URL**, **Model** → **Simpan**.
3. Tulis pesan di kolom input, tekan **Kirim**.
4. Lihat balasan AI muncul di layar. Markdown akan dirender otomatis.

---

## 🧰 Arsitektur Ringkas
- `lib/main.dart` — Seluruh UI & logic sederhana di satu file: daftar pesan, input, settings dialog, pemanggilan API.
- `assets/.env` — Tempat menyimpan **API key** & konfigurasi (di-load saat start). 
- Endpoint menggunakan **`/chat/completions`** dengan payload:
  ```json
  {
    "model": "gpt-4o-mini",
    "messages": [{"role":"system","content":"..."}, {"role":"user","content":"..."}],
    "temperature": 0.2,
    "stream": false
  }
  ```

---

## ❓ Troubleshooting
- **HTTP 401 / 403**: API key salah / tidak punya akses ke model.
- **`SocketException` / timeout**: periksa internet & `REQUEST_TIMEOUT_SECONDS`.
- **`Tidak ada respons dari model`**: cek payload & ketersediaan model.
- **Web build**: menyimpan secret di web memperbesar risiko kebocoran; gunakan backend untuk produksi.

---

## ✅ Kesesuaian dengan Dokumen
- Cross-platform (HP, tablet, desktop) — **OK**.
- Chat app dengan API AI — **OK** (OpenAI/kompatibel).
- Mockup / UI siap pakai — **OK** (sederhana & bersih).
- Siap dikirim via Git + README lengkap — **OK**.


---

## 🌐 Build & Run untuk Web (Browser)

> Web **opsional** pada soal, tapi project ini sudah disiapkan agar bisa dijalankan di browser juga.

### 1) Aktifkan Flutter Web
```bash
flutter config --enable-web
flutter devices   # pastikan ada 'Chrome' / 'Edge'
```

### 2) Jalankan di Dev Server (Chrome)
```bash
flutter run -d chrome
```

### 3) Build Production Web
```bash
flutter build web --release
# Output ada di folder: build/web
```

### 4) Hosting Sederhana (contoh dengan Python HTTP Server)
```bash
cd build/web
python3 -m http.server 8000
# buka http://localhost:8000
```

> Catatan: Jangan menaruh API key di repo publik. Untuk produksi, lebih baik pakai backend proxy untuk menyimpan kunci.


---
