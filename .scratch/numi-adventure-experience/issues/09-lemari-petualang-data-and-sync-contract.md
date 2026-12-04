# Kontrak Data, Unlock Hadiah, & Kompatibilitas Sinkronisasi Lemari Petualang

Type: grilling
Status: resolved
Blocked by: 05, 12, 13

## Question

Bagaimana data koleksi `Lemari Petualang` (`Set Pakaian`, `Aksesoris Pulau`, dan status `Intro Pulau` yang sudah ditonton) dimodelkan, dibuka dari progres belajar, dan disimpan agar tidak merusak data profil lokal maupun sinkronisasi Firestore yang sudah berjalan?

## Decisions

### 1. Aturan Unlock Hadiah (Deterministik dari `DataBelajar` — Murni Gratis, Tanpa Toko)
- **Dua Tingkat Hadiah per `Pulau` (cepat terasa oleh anak `Fase A` kelas 1, tetap memberi puncak hadiah saat lulus `Pulau`):**
  1. **Hadiah Awal (`Aksesoris Pulau`):** Terbuka otomatis segera setelah anak menyelesaikan **Lesson pertama** (`progresLesson` dengan `selesai == true`) di sebuah `Pulau` (mis. `Topi Bintang`, `Ransel Peta`, `Lentera Pijar`, dst.).
  2. **Hadiah Puncak (`Set Pakaian`):** Terbuka otomatis saat anak **lulus Mastery Test** (`hasilMastery` lulus / `statusTopik == mastered`) pada `Pulau` atau menyelesaikan tonggak `Wilayah` (*Set Teluk Pagi* tersedia sejak awal sebagai seragam dasar, *Set Pulau Pelangi* saat lulus `Pulau` percontohan/Selat Ramai, *Set Lautan Bintang* saat membuka/menuntaskan `Lautan Bintang`).
- **Indikator Non-Interuptif:** Saat ada hadiah baru terbuka yang belum dilihat di `koleksiDilihat`, tombol `Lemari Petualang` di pojok kanan atas peta menampilkan titik pijar emas lembut tanpa pop-up paksa yang memotong alur belajar.

### 2. Skema Data, Migrasi, & Kompatibilitas Sinkronisasi Firestore (Zero Breaking Change)
- **Pemisahan Bersih antara *Fakta Progres* vs *Preferensi Kosmetik Lokal*:**
  - **Inventaris Terbuka (*Unlocked Rewards*):** **100% diturunkan secara deterministik (*derived*)** oleh *seam* `KatalogLemariPetualang.hitungKoleksiTerbuka(DataBelajar data)` dari `progresLesson`, `hasilMastery`, dan `buktiSkill`. Saat profil disinkronkan ke perangkat lain via Firestore, seluruh hadiah yang sudah dibuka otomatis langsung terbawa!
  - **Status Terpasang & Jejak Intro (*Local Profile Preferences*):** Pilihan aktif (`setPakaianAktif`, `topiAktif`, `ranselAktif`, `lenteraAktif`, `Set<String> introPulauDitonton`, `Set<String> koleksiDilihat`) disimpan pada store Sembast lokal terpisah **`preferensi-petualangan`** yang diindeks oleh `profilId` (pola identik dengan store `sinkron-profil` di `LocalProfilRepository`, lengkap dengan fallback `SharedPreferences` untuk Web jika diperlukan).
- **Keamanan `DataBelajar` & `firestore.rules`:**
  - `DataBelajar.toJson()` tetap **`versi: 5`** dengan 16 field eksisting persis sama.
  - `sidikDataBelajar(data)` dan validasi ketat `bentuk(data, [...])` pada `firebase/firestore.rules` tetap **100% utuh dan kompatibel mundur** tanpa risiko `PERMISSION_DENIED` maupun konflik migrasi profil lama.

### 3. Rencana Roll-Out Vertical Slice (Gelombang 1 → 12 Pulau)
- **Gelombang 1 (Vertical Slice Penuh — 3 `Pulau`):**
  - **`T01 Pulau Kerikil`** (`Wilayah` *Teluk Pagi*, `Fase A` — *Meja Benda* + *Papan Nilai Tempat*).
  - **`T02 Pulau Pita`** (`Wilayah` *Teluk Pagi*, `Fase A` — *Jalur Lompat* + *Susun Kolom*).
  - **`T05 Pulau Semangka`** (`Wilayah` *Teluk Pagi*, `Fase A` akhir — *Papan Kelompok & Bagi Rata* + *Papan Potong Pecahan*).
  - Tiga `Pulau` ini memverifikasi **ke-5 pola manipulatif `Penjelasan Interaktif`**, seluruh alur `Intro Pulau` → `Kenalan` → `Lesson` → `Mastery` → `PerayaanPetaTertunda` → `Lemari Petualang`, `NumiMascotStage` (gaya Bell-Chibi terkunci), `LayananAudioNumi`, serta `LatarSamudraHidup` + `LapisanVfxNumi` sebelum diperluas ke sisa 9 `Pulau` (`T03`, `T04`, `T06`–`T12`).
