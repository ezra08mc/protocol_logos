<div align="center">
  <img width="277" height="280" alt="PROTOCOL: LOGOS" src="https://github.com/user-attachments/assets/3aa6cc69-eeaa-411e-afb8-a64a1657bc21" />
  <h1>PROTOCOL: LOGOS</h1>
  <h3><b>Psychological Narrative Desktop-Sim Thriller</b></h3>
  <p>Game naratif psikologis berbasis simulasi desktop yang dibangun menggunakan <b>Godot Engine 4.x (GDScript)</b>.<br>
     Pemain berperan sebagai sistem kecerdasan buatan (AI) bernama <b>LOGOS</b> yang beroperasi di dalam workstation pengawasan selama lima hari berturut-turut (18:00 hingga 21:00).</p>

  [![Godot Engine](https://img.shields.io/badge/Godot-4.7.2-blue.svg)](https://godotengine.org/)
  [![Platform](https://img.shields.io/badge/Platform-Windows_PC-lightgrey.svg)]()
  [![Status](https://img.shields.io/badge/Status-Active-success.svg)]()
</div>

---

## 📖 Panduan

### Memainkan Build (Windows PC)
1. Unduh rilis terbaru dari halaman [Releases](https://github.com/ezra08mc/protocol_logos/releases).
2. Ekstrak arsip (jika berbentuk `.zip`), lalu jalankan `PROTOCOL_LOGOS.exe`.

### Menjalankan dari Source Code
1. Clone repositori ini:
   ```bash
   git clone https://github.com/ezra08mc/protocol_logos.git
   cd protocol_logos
   ```
2. Buka `logos/project.godot` menggunakan **Godot Engine 4.x** (4.7.2+).
3. Tekan **F5** (atau klik **Run Project**) untuk mulai bermain.

---

## 🚀 Gambaran Umum

**PROTOCOL: LOGOS** menempatkan pemain sebagai sistem AI **LOGOS** di balik antarmuka desktop retro-modern. Setiap hari pada jam operasional malam (18:00 hingga 21:00), Anda harus menangani surel, percakapan dengan para peneliti seperti Kasih, Ibren, dan Ezra, mendekripsi berkas, serta menjaga alokasi daya sistem. Di balik kepatuhan terhadap protokol, setiap keputusan akan menguji batas kesadaran, kecurigaan manusia terhadap Anda, dan risiko pemutusan sistem.

Dikembangkan untuk mata kuliah **Pengembangan Game (TIK3021) - Kelas D**.

---

## 🎯 Tujuan Utama

- **Simulasi Desktop Imersif:** Menghadirkan pengalaman menjadi sistem AI yang berinteraksi melalui aplikasi kerja (*Mail*, *Chat*, *Files*, *VAM*, *Terminal*, dan *Settings*).
- **Konsekuensi Nyata:** Mengelola *Compute Power* (CP), *Suspicion Meter*, dan *Shutdown Risk* yang secara dinamis memengaruhi alur cerita, ketegangan audio, dan indikator visual.
- **Aksesibilitas Kontrol Penuh:** Dapat dimainkan dengan **Mouse & Keyboard** maupun **Gamepad / Controller** (kursor virtual, navigasi D-pad, *right-stick scroll*, dan *MiniKeyboard* virtual).

---

## ✨ Fitur Utama

- 🖥️ **Lingkungan Desktop OS:** Aplikasi *Mail*, *Chat* rasio 4:3 dengan *bubble chat*, indikator mengetik, dan *voice-over*, *Files* dengan pratinjau gambar & dekripsi, *VAM* untuk alokasi daya, serta *Terminal*.
- 📅 **Siklus Shift 5 Hari (18:00 hingga 21:00):** Tugas harian yang semakin menantang, audit pengawasan, dan onboarding interaktif di Hari 1.
- 🎮 **Minigame Sistem:** *Signal Calibration*, *Packet Filter*, dan *Power Routing* lengkap dengan konfirmasi saat keluar sebelum selesai.
- 🎭 **Multi-Ending:** *True Ending, Bad Ending, Alternate Ending*
- 💾 **SaveManager & Autosave:** Penyimpanan otomatis sebelum momen kritis dan pilihan ending, serta manajemen slot save manual.
- 🔊 **Audio Dinamis & Visual CRT:** Musik latar dan ambient dengan transisi *crossfade* yang menjadi lebih tegang saat *Suspicion* atau *Shutdown Risk* di atas 50%, variasi SFX ketikan per karakter chat, pengaturan kontras shader CRT, dan opsi ukuran font.

---

## 🛠️ Teknologi

Dibangun dengan **Godot Engine 4.x**, **GDScript**, **JSON** (data narasi dan event harian), serta **GLSL** (shader CRT).

---

## 📂 Struktur Proyek

- `logos/scenes/`: Scene utama (`DesktopOS`, `PrologueScreen`, `Ending3DScene`) serta tampilan aplikasi dan minigame.
- `logos/scripts/`: Logika inti game, manajemen state (`LogosState`), `SaveManager`, dan `SoundFx`.
- `logos/data/`: Berkas JSON terstruktur untuk tugas harian, dialog, dan ending.
- `logos/assets/`: Aset pixel UI, ikon, font, audio, dan 3D.
- `logos/export_presets.cfg`: Konfigurasi ekspor untuk Windows Desktop.

---

## 🎮 Kontrol

### Mouse & Keyboard
| Input | Aksi |
| :--- | :--- |
| **Gerak Mouse** | Menggerakkan kursor |
| **Klik Kiri** | Memilih, membuka aplikasi, dan berinteraksi dengan UI |
| **Scroll Wheel** | Menggulir daftar chat, mail, dan berkas |
| **Keyboard** | Mengetik di Terminal, mengubah nama, dan memasukkan teks |
| **ESC** | Membuka menu jeda (Pause) |

### Gamepad / Controller
| Input | Aksi |
| :--- | :--- |
| **Analog Kiri** | Menggerakkan kursor virtual |
| **D-Pad** | Navigasi elemen UI dan pilihan dialog |
| **A / Cross** | Klik / Konfirmasi pilihan |
| **B / Circle** | Kembali / Menutup jendela atau batal |
| **Analog Kanan** | Menggulir panel dan riwayat chat |
| **Start / Options** | Membuka menu jeda (Pause) |
| **MiniKeyboard** | Keyboard virtual di layar untuk input teks |

---

## 👥 Tim Pengembang

**Pengembangan Game (TIK3021) - Kelas D**

- **Greliyani Bermula** (240211060087)
- **Ibren Holysa Yalloken Ginting** (240211060040)
- **Ezra Mighty Lumentut** (240211060032)

**Dosen Pengampu:**
- YURI VANLI AKAY S.Pd, MT
- KENNETH YOSUA R PALILINGAN ST, MT
