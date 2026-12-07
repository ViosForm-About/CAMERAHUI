# CameraHUI

Aplikasi kamera lintas platform (**Android & iOS**) dengan antarmuka **rata kanan** yang bersih, sederhana seperti kamera bawaan, namun dilengkapi kontrol canggih:

- **AI Camera**: Deteksi pencahayaan & scene real-time (*Night, HDR Backlight, Bright Outdoor, Balanced*) + peningkatan tone/ketajaman otomatis.
- **FotoLive**: Menangkap foto beresolusi penuh beserta klip gerak pendek (tekan lama di galeri untuk memutar).
- **Zoom 0.5x Asli**: Deteksi & perpindahan lensa fisik Ultra-Wide (`Camera2` di Android berbagai manufaktur & `AVFoundation` di iOS) serta zoom 1x, 2x, 5x.
- **Cinematic Mode & Pro Custom**: LUT warna (*Teal & Orange, Kodak 2383, Noir B&W, Golden Hour*), rasio sinematik `2.39:1`, pilihan 24/30/60fps, EV, Kontras, Saturasi, White Balance, Manual Focus Lock, dan simpan Preset.
- **Permission Nyata (Real)**: Menggunakan izin asli Kamera, Mikrofon, dan Galeri/Storage di Android & iOS (bukan sandbox).

---

## Cara Atur Nama Aplikasi & Logo

1. **Ubah Nama Aplikasi / Versi / Package ID**:
   Edit file `config/app_config.yaml`, lalu jalankan:
   ```bash
   python3 scripts/apply_config.py
   ```
2. **Ganti Logo Aplikasi**:
   Taruh file logo PNG Anda (disarankan `1024x1024`) di folder:
   ```
   image/logo.png
   ```
   Lalu jalankan:
   ```bash
   flutter pub get
   dart run flutter_launcher_icons
   ```

---

## Cara Upload ke GitHub & Download APK / IPA Lewat GitHub

Proyek ini sudah dilengkapi **GitHub Actions** (`.github/workflows/build.yml`) yang otomatis mem-build **Android APK, AAB, dan iOS IPA** di cloud GitHub.

### 1. Upload ke GitHub
```bash
git init
git add .
git commit -m "Initial commit CameraHUI"
git branch -M main
git remote add origin https://github.com/USERNAME_ANDA/CameraHUI.git
git push -u origin main
```

### 2. Download Hasil Build dari GitHub
1. Buka repository `CameraHUI` Anda di GitHub.
2. Klik tab **Actions** -> pilih workflow **Build CameraHUI (Android & iOS)** yang selesai (centang hijau).
3. Gulir ke bagian **Artifacts** di bawah:
   - **CameraHUI-Android** -> berisi `app-release.apk` (siap install di HP Android) & `app-release.aab`.
   - **CameraHUI-iOS** -> berisi `CameraHUI-iOS-unsigned.ipa`.
