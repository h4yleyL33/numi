# Panduan Cepat Membuat `numi_mascot.riv` di Rive Editor

Seluruh file PNG di folder ini (`512×512` transparan) sudah **sejajar 100% di satu kanvas bersama** — tinggal seret ke **Rive Editor** (`https://editor.rive.app`, gratis di browser), pasang 10 tulang 2D, lalu ekspor ke `assets/rive/numi_mascot.riv`. Begitu file ditaruh, `RiveNumiAdapter` di Flutter langsung membacanya tanpa ubah kode!

> **Aturan Emas `Factory.flutter` (Android API 26 RAM 2 GB):** Jangan aktifkan efek **Vector Feathering** pada objek mana pun di artboard `Numi` agar tampilan 100% identik di Android & Web.

---

## 1. Daftar Aset PNG Siap-Impor di Folder Ini
- **Kepala (8 ekspresi sejajar untuk Solo Container):** `part_head_idle.png`, `part_head_senang.png`, `part_head_berpikir.png`, `part_head_semangat.png`, `part_head_sedih.png`, `part_head_mengantuk.png`, `part_head_bangga.png`, `part_head_kedip.png`
- **Badan (`Set Pakaian`):** `part_torso_teluk_pagi.png`, `part_torso_pulau_pelangi.png`, `part_torso_lautan_bintang.png`
- **Kaki:** `part_legs_teluk_pagi.png`, `part_legs_pulau_pelangi.png`, `part_legs_lautan_bintang.png`
- **Lengan:** `part_arm_L.png`, `part_arm_R.png`
- **`Aksesoris Pulau` (3 slot):** `acc_topi_bintang.png` (kepala), `acc_ransel_peta.png` (punggung), `acc_lentera_pijar.png` (pinggang/lentera)
- **Acuan Utuh:** `numi_full_reference.png`

---

## 2. Langkah Ringkas di Rive Editor (~20–30 Menit)

1. **Buat Artboard:** Ukuran `512 × 512`, latar **Transparan** (`Alpha = 0`), beri nama **`Numi`**.
2. **Import Semua PNG:** Seret semua `part_*.png` dan `acc_*.png` ke panel **Assets**, lalu taruh semuanya di koordinat `(256, 256)` — seluruh bagian tubuh langsung menempel rapi!
3. **Urutan Layer (bawah ke atas):**
   - `slot_ransel` (`acc_ransel_peta.png`)
   - `solo_legs` (Solo Container berisi 3 `part_legs_*.png`)
   - `part_arm_L` & `part_arm_R`
   - `solo_torso` (Solo Container berisi 3 `part_torso_*.png`)
   - `solo_head` (Solo Container berisi 8 `part_head_*.png`)
   - `slot_topi` (`acc_topi_bintang.png`)
   - `slot_lentera` (`acc_lentera_pijar.png`)
4. **Pasang 10 Tulang 2D (*Bone Tool*):**
   - `hips` → `torso` → `head` (ikat `solo_head` & `slot_topi` ke `head`; ikat `solo_torso` & `slot_ransel` ke `torso`)
   - Dari `torso`: `arm_L` (ikat `part_arm_L`), `arm_R` (ikat `part_arm_R`)
   - Dari `hips`: `legs` (ikat `solo_legs`), `lentera` (ikat `slot_lentera` agar bisa berayun lembut!)
5. **Buat ViewModel Data Binding (`NumiViewModel`, centang Exported & Default):**
   - `ekspresi` (**Number** `0..6`): `0=idle`, `1=senang`, `2=berpikir`, `3=semangat`, `4=sedih`, `5=mengantuk`, `6=bangga`
   - `ketuk` (**Trigger**): memicu pantulan ceria saat disentuh anak
   - `sedangBicara` (**Boolean**): memicu pantulan bicara halus (sinkron dengan `LayananAudioNumi.sedangBicara`)
   - `intensitasPijar` (**Number** `0.0..1.0`): mengatur opasitas/skala pendar `slot_lentera`
   - `temaPakaian` (**Number** `0..2`): mengikat pilihan `solo_torso` & `solo_legs`
   - `pakaiTopi`, `pakaiRansel`, `pakaiLentera` (**Boolean**): mengatur visibilitas 3 slot `Aksesoris Pulau`
   - *(Opsional skala 12 Pulau)* `bajuImage`, `topiImage`, `ranselImage`, `lenteraImage` (**Image**): cukup ikat ke properti Image slot agar Flutter bisa menukar PNG eksternal via `ViewModelInstanceAssetImage` tanpa re-export `.riv`!
6. **Buat 1 State Machine (`NumiStateMachine`) dengan 4 Layer Paralel:**
   - `Layer_BodyAndFace`: 7 timeline pendek (`idle`, `senang`, `berpikir`, `semangat`, `sedih`, `mengantuk`, `bangga`) dengan transisi mix `200 ms` mengikuti `ekspresi`.
   - `Layer_AutoBlink`: menukar `solo_head` ke `part_head_kedip` selama `0,14 dtk` setiap `2,6 dtk`.
   - `Layer_Interaction`: respons `ketuk` (lompat ringan) & `sedangBicara` (gerak bicara).
   - `Layer_Pijar`: pendar emas lentera mengikuti `intensitasPijar`.
7. **Export → Download `.riv`:** Simpan ke `prototypes/numi_rive_spike/assets/rive/numi_mascot.riv`, lalu pilih mode **Rive Custom Numi** di aplikasi prototipe!
