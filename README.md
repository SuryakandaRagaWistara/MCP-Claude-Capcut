# CapCut MCP — Windows Installer

Skrip PowerShell otomatis untuk menyiapkan dan menghubungkan server lokal **CapCut MCP** (`mynrd/capcut_mcp`) ke aplikasi **Claude Desktop** di sistem operasi Windows.

---

## Fitur Utama Installer

* **Deteksi & Peringatan Versi CapCut:** Membaca Windows Registry untuk mendeteksi versi CapCut Desktop yang terpasang dan memberikan peringatan kompatibilitas (khususnya jika versi bukan `8.3.0` atau berada di versi `10+`).
* **Instalasi Dependensi Otomatis:** Memeriksa dan memasang perangkat lunak yang dibutuhkan secara otomatis:
  * **Git** (`Git.Git`) melalui `winget`.
  * **uv** (Python package manager) melalui installer resmi Astral.
  * **FFmpeg & FFprobe** (`Gyan.FFmpeg.Shared`) melalui `winget`.
* **Manajemen Repository Aman:** Mengunduh repository `capcut_mcp` ke `%USERPROFILE%\capcut_mcp`. Jika folder sudah ada, skrip tidak akan melakukan `git pull` secara paksa agar perubahan lokal Anda tidak tertimpa.
* **Sinkronisasi Lingkungan Python & Transkripsi:** Memasang seluruh dependensi Python beserta fitur ekstra transkripsi (`--extra transcribe` / `faster-whisper`) dan memvalidasi bahwa modul server dapat diimpor dengan baik.
* **Konfigurasi Otomatis Claude Desktop:** Mencadangkan (*backup*) file `claude_desktop_config.json` yang sudah ada dengan penanda waktu (*timestamp*), lalu menambahkan konfigurasi server `capcut` dalam format UTF-8 tanpa BOM.

---

## Prasyarat Sistem

* **Sistem Operasi:** Windows (Win32NT).
* **Windows Package Manager (`winget`):** Terpasang dan aktif (dapat diperoleh/diperbarui melalui *App Installer* di Microsoft Store).
* **Claude Desktop:** Sudah terpasang di komputer Anda (folder `%APPDATA%\Claude` tersedia).
* **CapCut Desktop:** Disarankan menggunakan versi **8.3.0** untuk kompatibilitas terbaik[cite: 1].
* **Koneksi Internet:** Diperlukan untuk mengunduh dependensi, repository, dan paket Python[cite: 1].

---

## Cara Penggunaan

1. Simpan kode skrip sebagai file PowerShell, misalnya `install_capcut_mcp_full_features.ps1`[cite: 1].
2. Buka **PowerShell** atau **Command Prompt** (disarankan membuka *As Administrator* jika `winget` memerlukan izin instalasi)[cite: 1].
3. Jalankan skrip menggunakan perintah berikut (ganti `./path/ke/file.ps1` dengan lokasi skrip Anda):
   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File "./install_capcut_mcp_full_features.ps1"
