/// Kontrak deklaratif 5 pola manipulatif generik `Penjelasan Interaktif`
/// (menutup 100% dari 12 `Pulau` & 48 templat `GeneratorSoal` tanpa `switch (topikId)`).
///
/// Tetap murni Dart tanpa impor `package:flutter` agar probe CLI Dart VM
/// (`tool/verifikasi_checkpoint_proses.dart`) dapat berjalan di luar runtime UI.
sealed class SpecManipulatif {
  const SpecManipulatif();

  Map<String, dynamic> toJson();

  factory SpecManipulatif.fromJson(Map<String, dynamic> json) {
    final jenis = json['jenis'] as String?;
    return switch (jenis) {
      'mejaBenda' => SpecMejaBenda.fromJson(json),
      'papanNilaiTempat' => SpecPapanNilaiTempat.fromJson(json),
      'jalurLompat' => SpecJalurLompat.fromJson(json),
      'papanKelompok' => SpecPapanKelompok.fromJson(json),
      'papanPecahan' => SpecPapanPecahan.fromJson(json),
      _ => throw FormatException('Jenis SpecManipulatif tidak dikenal: $jenis'),
    };
  }
}

/// Pola 1: **Meja Benda** (ketuk hitung, banding 2 kumpulan, gabung, ambil/coret, fokus 1 pasangan).
enum ModeMejaBenda {
  hitungUrut,
  bandingDuaKumpulan,
  gabungDuaKelompok,
  ambilCoret,
  ambilLaluBanding,
  fokusPasangan,
}

class SpecMejaBenda extends SpecManipulatif {
  const SpecMejaBenda({
    required this.mode,
    required this.ikonBenda,
    required this.jumlahA,
    this.jumlahB = 0,
    this.jumlahC = 0,
    this.tandaBanding,
    this.ringkasanPasangan = const [],
    this.simbolAkhir,
  });

  final ModeMejaBenda mode;
  final String ikonBenda;
  final int jumlahA;
  final int jumlahB;
  final int jumlahC;
  final String? tandaBanding;
  final List<String> ringkasanPasangan;
  final String? simbolAkhir;

  @override
  Map<String, dynamic> toJson() => {
    'jenis': 'mejaBenda',
    'mode': mode.name,
    'ikonBenda': ikonBenda,
    'jumlahA': jumlahA,
    'jumlahB': jumlahB,
    'jumlahC': jumlahC,
    'tandaBanding': tandaBanding,
    'ringkasanPasangan': ringkasanPasangan,
    'simbolAkhir': simbolAkhir,
  };

  factory SpecMejaBenda.fromJson(Map<String, dynamic> j) => SpecMejaBenda(
    mode: ModeMejaBenda.values.byName(j['mode'] as String),
    ikonBenda: j['ikonBenda'] as String,
    jumlahA: j['jumlahA'] as int,
    jumlahB: j['jumlahB'] as int? ?? 0,
    jumlahC: j['jumlahC'] as int? ?? 0,
    tandaBanding: j['tandaBanding'] as String?,
    ringkasanPasangan: List<String>.from(
      j['ringkasanPasangan'] as List? ?? const [],
    ),
    simbolAkhir: j['simbolAkhir'] as String?,
  );
}

/// Pola 2: **Papan Nilai Tempat & Susun Kolom** (termasuk kulit Rupiah `modeUang: true`).
enum ModeNilaiTempat {
  ikatPuluhan,
  balokPuluhanSatuan,
  uraiPuluhanSatuan,
  bandingPuluhan,
  bandingEmpatBar,
  susunKolom,
  susunKali,
  susunLaluBanding,
}

class SpecPapanNilaiTempat extends SpecManipulatif {
  const SpecPapanNilaiTempat({
    required this.mode,
    required this.angkaA,
    this.angkaB = 0,
    this.angkaC = 0,
    this.operatorSimbol = '+',
    this.modeUang = false,
    this.daftarBar = const [],
    this.tandaBanding,
    this.simbolAkhir,
  });

  final ModeNilaiTempat mode;
  final int angkaA;
  final int angkaB;
  final int angkaC;
  final String operatorSimbol;
  final bool modeUang;
  final List<int> daftarBar;
  final String? tandaBanding;
  final String? simbolAkhir;

  @override
  Map<String, dynamic> toJson() => {
    'jenis': 'papanNilaiTempat',
    'mode': mode.name,
    'angkaA': angkaA,
    'angkaB': angkaB,
    'angkaC': angkaC,
    'operatorSimbol': operatorSimbol,
    'modeUang': modeUang,
    'daftarBar': daftarBar,
    'tandaBanding': tandaBanding,
    'simbolAkhir': simbolAkhir,
  };

  factory SpecPapanNilaiTempat.fromJson(Map<String, dynamic> j) =>
      SpecPapanNilaiTempat(
        mode: ModeNilaiTempat.values.byName(j['mode'] as String),
        angkaA: j['angkaA'] as int,
        angkaB: j['angkaB'] as int? ?? 0,
        angkaC: j['angkaC'] as int? ?? 0,
        operatorSimbol: j['operatorSimbol'] as String? ?? '+',
        modeUang: j['modeUang'] as bool? ?? false,
        daftarBar: List<int>.from(j['daftarBar'] as List? ?? const []),
        tandaBanding: j['tandaBanding'] as String?,
        simbolAkhir: j['simbolAkhir'] as String?,
      );
}

/// Pola 3: **Jalur Lompat** (urutan bilangan, lompat maju/mundur, dan 2 penanda ritme KPK).
enum ModeJalurLompat { urutan, lompatMaju, lompatMundur, duaPenandaKpk }

class SpecJalurLompat extends SpecManipulatif {
  const SpecJalurLompat({
    required this.mode,
    required this.mulai,
    required this.langkahA,
    this.langkahB = 0,
    required this.target,
    this.labelA,
    this.labelB,
    this.simbolAkhir,
  });

  final ModeJalurLompat mode;
  final int mulai;
  final int langkahA;
  final int langkahB;
  final int target;
  final String? labelA;
  final String? labelB;
  final String? simbolAkhir;

  @override
  Map<String, dynamic> toJson() => {
    'jenis': 'jalurLompat',
    'mode': mode.name,
    'mulai': mulai,
    'langkahA': langkahA,
    'langkahB': langkahB,
    'target': target,
    'labelA': labelA,
    'labelB': labelB,
    'simbolAkhir': simbolAkhir,
  };

  factory SpecJalurLompat.fromJson(Map<String, dynamic> j) => SpecJalurLompat(
    mode: ModeJalurLompat.values.byName(j['mode'] as String),
    mulai: j['mulai'] as int,
    langkahA: j['langkahA'] as int,
    langkahB: j['langkahB'] as int? ?? 0,
    target: j['target'] as int,
    labelA: j['labelA'] as String?,
    labelB: j['labelB'] as String?,
    simbolAkhir: j['simbolAkhir'] as String?,
  );
}

/// Pola 4: **Papan Kelompok & Bagi Rata** (array perkalian, bagi rata piring, belanja Rp, paket FPB).
enum ModePapanKelompok {
  arrayWadah,
  bagiRataWadah,
  kelompokPerIsi,
  tautanBerulang,
  arrayBolakBalik,
  belanjaRupiah,
  paketFpb,
}

class SpecPapanKelompok extends SpecManipulatif {
  const SpecPapanKelompok({
    required this.mode,
    required this.jumlahWadah,
    required this.isiPerWadah,
    this.isiKeduaPerWadah = 0,
    this.hargaSatuan = 0,
    this.ikonA = '⭐',
    this.ikonB,
    this.labelWadah = 'kelompok',
    this.simbolAkhir,
  });

  final ModePapanKelompok mode;
  final int jumlahWadah;
  final int isiPerWadah;
  final int isiKeduaPerWadah;
  final int hargaSatuan;
  final String ikonA;
  final String? ikonB;
  final String labelWadah;
  final String? simbolAkhir;

  @override
  Map<String, dynamic> toJson() => {
    'jenis': 'papanKelompok',
    'mode': mode.name,
    'jumlahWadah': jumlahWadah,
    'isiPerWadah': isiPerWadah,
    'isiKeduaPerWadah': isiKeduaPerWadah,
    'hargaSatuan': hargaSatuan,
    'ikonA': ikonA,
    'ikonB': ikonB,
    'labelWadah': labelWadah,
    'simbolAkhir': simbolAkhir,
  };

  factory SpecPapanKelompok.fromJson(Map<String, dynamic> j) =>
      SpecPapanKelompok(
        mode: ModePapanKelompok.values.byName(j['mode'] as String),
        jumlahWadah: j['jumlahWadah'] as int,
        isiPerWadah: j['isiPerWadah'] as int,
        isiKeduaPerWadah: j['isiKeduaPerWadah'] as int? ?? 0,
        hargaSatuan: j['hargaSatuan'] as int? ?? 0,
        ikonA: j['ikonA'] as String? ?? '⭐',
        ikonB: j['ikonB'] as String?,
        labelWadah: j['labelWadah'] as String? ?? 'kelompok',
        simbolAkhir: j['simbolAkhir'] as String?,
      );
}

/// Pola 5: **Papan Potong Pecahan** (lingkaran & pita pecahan, senilai, banding, gabung/ambil).
enum ModePapanPecahan {
  potongLingkaran,
  bandingDuaPita,
  belahSenilai,
  samakanLaluBanding,
  gabungPenyebutSama,
  ambilPenyebutSama,
  samakanLaluGabung,
}

class SpecPapanPecahan extends SpecManipulatif {
  const SpecPapanPecahan({
    required this.mode,
    required this.pembilangA,
    required this.penyebutA,
    this.pembilangB = 0,
    this.penyebutB = 0,
    this.faktorPengali = 1,
    this.tandaBanding,
    this.namaBenda,
    this.simbolAkhir,
  });

  final ModePapanPecahan mode;
  final int pembilangA;
  final int penyebutA;
  final int pembilangB;
  final int penyebutB;
  final int faktorPengali;
  final String? tandaBanding;
  final String? namaBenda;
  final String? simbolAkhir;

  @override
  Map<String, dynamic> toJson() => {
    'jenis': 'papanPecahan',
    'mode': mode.name,
    'pembilangA': pembilangA,
    'penyebutA': penyebutA,
    'pembilangB': pembilangB,
    'penyebutB': penyebutB,
    'faktorPengali': faktorPengali,
    'tandaBanding': tandaBanding,
    'namaBenda': namaBenda,
    'simbolAkhir': simbolAkhir,
  };

  factory SpecPapanPecahan.fromJson(Map<String, dynamic> j) => SpecPapanPecahan(
    mode: ModePapanPecahan.values.byName(j['mode'] as String),
    pembilangA: j['pembilangA'] as int,
    penyebutA: j['penyebutA'] as int,
    pembilangB: j['pembilangB'] as int? ?? 0,
    penyebutB: j['penyebutB'] as int? ?? 0,
    faktorPengali: j['faktorPengali'] as int? ?? 1,
    tandaBanding: j['tandaBanding'] as String?,
    namaBenda: j['namaBenda'] as String?,
    simbolAkhir: j['simbolAkhir'] as String?,
  );
}

/// Satu langkah mini-eksperimen dalam `Penjelasan Interaktif`.
class LangkahPenjelasan {
  const LangkahPenjelasan({
    required this.teksPendek,
    required this.spec,
    this.labelAksi,
    this.kunciAudio,
  });

  /// Panduan singkat (Fase A <= 8 kata, Fase B-C <= 16 kata).
  final String teksPendek;
  final SpecManipulatif spec;
  final String? labelAksi;

  /// Kunci audio pra-rekam Ogg Opus (khusus 15 langkah `Kenalan` Fase A).
  final String? kunciAudio;

  Map<String, dynamic> toJson() => {
    'teksPendek': teksPendek,
    'spec': spec.toJson(),
    'labelAksi': labelAksi,
    'kunciAudio': kunciAudio,
  };

  factory LangkahPenjelasan.fromJson(Map<String, dynamic> j) =>
      LangkahPenjelasan(
        teksPendek: j['teksPendek'] as String,
        spec: SpecManipulatif.fromJson(
          Map<String, dynamic>.from(j['spec'] as Map),
        ),
        labelAksi: j['labelAksi'] as String?,
        kunciAudio: j['kunciAudio'] as String?,
      );
}

/// Kontrak visual opsional pada [Soal] untuk *In-Place Stage Swap* saat jawaban salah.
class PenjelasanInteraktifSpec {
  const PenjelasanInteraktifSpec({
    required this.judulRingkas,
    required this.langkah,
  });

  final String judulRingkas;
  final List<LangkahPenjelasan> langkah;

  Map<String, dynamic> toJson() => {
    'judulRingkas': judulRingkas,
    'langkah': langkah.map((l) => l.toJson()).toList(),
  };

  factory PenjelasanInteraktifSpec.fromJson(Map<String, dynamic> j) =>
      PenjelasanInteraktifSpec(
        judulRingkas: j['judulRingkas'] as String,
        langkah: (j['langkah'] as List)
            .map(
              (e) => LangkahPenjelasan.fromJson(
                Map<String, dynamic>.from(e as Map),
              ),
            )
            .toList(),
      );
}
