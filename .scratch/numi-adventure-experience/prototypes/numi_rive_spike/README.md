# `numi_rive_spike` — Prototipe Karakter Rive 2D/2.5D `Numi` (Tiket 13)

Prototipe *throwaway* untuk membuktikan `rive: ^0.14.11` (`rive_native: ^0.1.11`) di balik satu *seam* Dart `NumiMascotStage` di atas latar 2.5D *painterly* `Samudra Angka` secara **100% offline-first**.

## Cara Menjalankan Cepat

### 1. Uji Langsung di Browser Chrome (100% Offline WASM Lokal)
```powershell
cd e:\belajar\rpl\numi\.scratch\numi-adventure-experience\prototypes\numi_rive_spike
E:\D\khalee\flutter\bin\flutter.bat run -d chrome --dart-define=RIVE_NATIVE_WASM_HOST=rive/
```

### 2. Build Release Web Offline (Sudah Terbukti Lolos)
```powershell
E:\D\khalee\flutter\bin\flutter.bat build web --release --no-pub --dart-define=RIVE_NATIVE_WASM_HOST=rive/
```

### 3. Build Release Android Split-Per-ABI (Perlu `JAVA_HOME` JDK 17+)
```powershell
$env:JAVA_HOME = "C:\Program Files\Android\Android Studio\jbr" # sesuaikan path JDK
E:\D\khalee\flutter\bin\flutter.bat build apk --release --split-per-abi --no-pub
```

## 4 Mode Uji di Tab `Rive & Uji 20x`
1. **`Kit Numi 2.5D`** — Pratinjau interaktif langsung memakai seluruh potongan PNG 512×512 `Numi` (`assets/rive_editor_kit/` + `assets/wardrobe/`): 7 emosi, kedip otomatis, bicara, 3 `Set Pakaian`, dan 3 `Aksesoris Pulau`.
2. **`Rive DataBind`** — Menjalankan `probe_databinding_image.riv` nyata lewat `rive ^0.14.11` (`DataBind.auto()` + `ViewModelInstanceAssetImage` + `factory.decodeImage`) menukar PNG kostum `Numi` secara offline di runtime.
3. **`Rive Skins`** — Menjalankan `probe_skins_state_machine.riv` nyata untuk menguji *State Machine* + *Skins* + kanvas transparan di atas latar 2.5D.
4. **`numi_mascot.riv`** — Slot *drop-in* untuk file hasil ekspor Rive Editor buatanmu sendiri! Ikuti [RIVE_AUTHORING_GUIDE.md](assets/rive_editor_kit/RIVE_AUTHORING_GUIDE.md), taruh hasilnya di `assets/rive/numi_mascot.riv`, dan `RiveNumiAdapter` langsung mengikat seluruh properti `NumiViewModel` tanpa ubah kode.
