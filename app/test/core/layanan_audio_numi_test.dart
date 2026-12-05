import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:numi/core/audio/layanan_audio_numi.dart';
import 'package:numi/core/audio/normalisasi_teks_numerasi.dart';
import 'package:numi/core/audio/tombol_audio_anak.dart';
import 'package:numi/core/theme/app_theme.dart';
import 'package:numi/data/models/data_belajar.dart';
import 'package:numi/data/models/topik.dart';
import 'package:numi/features/progress/progres_wali_screen.dart';
import 'package:numi/state/numi_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeBackendAudio implements BackendAudioNumi {
  _FakeBackendAudio({this.ttsTersedia = true, this.narasiTersedia = true});

  bool ttsTersedia;
  bool narasiTersedia;
  bool sudahInit = false;
  int hitungInit = 0;
  Completer<void>? tundaInit;
  Completer<void>? tundaBgm;
  Completer<void>? tundaTts;
  double volumeGlobal = 1.0;
  double volumeBgmTerakhir = 0.5;
  double volumeSfxTerakhir = 1.0;
  double volumeSuaraTerakhir = 1.0;
  String? bgmAktif;
  bool bgmDijeda = false;
  final List<SfxNumi> sfxDiputar = [];
  final List<String> ttsDibaca = [];
  int hitungHentiNarasi = 0;
  int hitungHentiTts = 0;
  VoidCallback? _onSelesaiNarasi;
  VoidCallback? _onSelesaiTts;
  VoidCallback? _onInterupsiJeda;
  VoidCallback? _onInterupsiPulih;
  VoidCallback? _onAudioNoisy;

  void selesaikanNarasi() => _onSelesaiNarasi?.call();
  void selesaikanTts() => _onSelesaiTts?.call();
  void picuInterupsiJeda() => _onInterupsiJeda?.call();
  void picuInterupsiPulih() => _onInterupsiPulih?.call();
  void picuAudioNoisy() => _onAudioNoisy?.call();

  @override
  Future<bool> inisialisasi({
    required VoidCallback onInterupsiJeda,
    required VoidCallback onInterupsiDuck,
    required VoidCallback onInterupsiPulih,
    VoidCallback? onAudioNoisy,
  }) async {
    hitungInit++;
    _onInterupsiJeda = onInterupsiJeda;
    _onInterupsiPulih = onInterupsiPulih;
    _onAudioNoisy = onAudioNoisy;
    if (tundaInit != null) await tundaInit!.future;
    sudahInit = true;
    return true;
  }

  @override
  void aturVolumeGlobal(double volume) => volumeGlobal = volume;

  @override
  void aturVolumeBgm(
    double volume, {
    Duration durasiFade = const Duration(milliseconds: 200),
  }) => volumeBgmTerakhir = volume;

  @override
  void aturVolumeSfx(double volume) => volumeSfxTerakhir = volume;

  @override
  void aturVolumeSuara(double volume) => volumeSuaraTerakhir = volume;

  @override
  Future<void> putarBgm(String assetPath, {required double volume}) async {
    if (tundaBgm != null) await tundaBgm!.future;
    bgmAktif = assetPath;
    volumeBgmTerakhir = volume;
    bgmDijeda = false;
  }

  @override
  void jedaBgm(bool jeda) => bgmDijeda = jeda;

  @override
  Future<void> putarSfx(SfxNumi sfx, {required double volume}) async {
    sfxDiputar.add(sfx);
    volumeSfxTerakhir = volume;
  }

  @override
  Future<bool> putarNarasi(
    String assetPath, {
    required double volume,
    required VoidCallback onSelesai,
  }) async {
    if (!narasiTersedia) return false;
    volumeSuaraTerakhir = volume;
    _onSelesaiNarasi = onSelesai;
    return true;
  }

  @override
  Future<void> hentikanNarasi() async {
    hitungHentiNarasi++;
    _onSelesaiNarasi = null;
  }

  @override
  Future<bool> deteksiTtsOfflineId() async => ttsTersedia;

  @override
  Future<bool> mulaiTts(
    String teks, {
    required double volume,
    required double kecepatan,
    required VoidCallback onSelesai,
  }) async {
    if (tundaTts != null) await tundaTts!.future;
    if (!ttsTersedia) return false;
    ttsDibaca.add(teks);
    volumeSuaraTerakhir = volume;
    _onSelesaiTts = onSelesai;
    return true;
  }

  @override
  Future<void> hentikanTts() async {
    hitungHentiTts++;
    _onSelesaiTts = null;
  }

  @override
  void dispose() {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('normalisasiTeksNumerasi', () {
    test('mengubah simbol operator, pecahan, Rupiah, ribuan, dan kotak kosong', () {
      expect(
        normalisasiTeksNumerasi('3 + 4 = ☐'),
        '3 tambah 4 sama dengan titik titik',
      );
      expect(
        normalisasiTeksNumerasi('12 − 5 = 7'),
        '12 kurang 5 sama dengan 7',
      );
      expect(
        normalisasiTeksNumerasi('6 × 4 ÷ 2'),
        '6 kali 4 bagi 2',
      );
      expect(
        normalisasiTeksNumerasi('8 : 2 = 4'),
        '8 bagi 2 sama dengan 4',
      );
      expect(
        normalisasiTeksNumerasi('1/2 + 1/4 = 3/4'),
        'setengah tambah seperempat sama dengan 3 per 4',
      );
      expect(
        normalisasiTeksNumerasi('Harga Rp12.500 dan Rp 5.000'),
        'Harga 12500 rupiah dan 5000 rupiah',
      );
      expect(
        normalisasiTeksNumerasi('1.250 < 2.500 > 1,5'),
        '1250 lebih kecil dari 2500 lebih besar dari 1 koma 5',
      );
      expect(
        normalisasiTeksNumerasi('✨ 3 + ? = 9'),
        '3 tambah berapa sama dengan 9',
      );
    });
  });

  group('LayananAudioNumi', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('default volume 50%/100%/100%, mute anak non-destruktif & tersimpan lokal', () async {
      final fake = _FakeBackendAudio();
      final layanan = LayananAudioNumi(
        backend: fake,
        modeWeb: false,
        aktifkanLifecycle: false,
      );
      addTearDown(layanan.dispose);

      await layanan.muatPreferensi();
      expect(layanan.preferensi.volumeBgm, closeTo(0.50, 0.001));
      expect(layanan.preferensi.volumeSfx, closeTo(1.00, 0.001));
      expect(layanan.preferensi.volumeSuara, closeTo(1.00, 0.001));

      await layanan.putarBgmWilayah(Wilayah.telukPagi);
      expect(fake.bgmAktif, 'assets/audio/bgm/bgm_teluk_pagi.ogg');

      // Wali mengatur 3 kanal terpisah.
      await layanan.aturVolumeWali(
        volumeBgm: 0.40,
        volumeSfx: 0.80,
        volumeSuara: 0.65,
      );
      expect(fake.volumeBgmTerakhir, closeTo(0.40, 0.001));
      expect(fake.volumeSfxTerakhir, closeTo(0.80, 0.001));
      expect(fake.volumeSuaraTerakhir, closeTo(0.65, 0.001));

      // Anak menekan mute cepat -> membisukan semua tanpa menghapus slider wali.
      await layanan.toggleMuteAnak();
      expect(layanan.preferensi.muteAnak, isTrue);
      expect(fake.volumeGlobal, 0.0);
      expect(layanan.preferensi.volumeBgm, closeTo(0.40, 0.001));
      expect(layanan.preferensi.volumeSfx, closeTo(0.80, 0.001));
      expect(layanan.preferensi.volumeSuara, closeTo(0.65, 0.001));

      // Anak membuka mute lagi -> komposisi volume Ruang Wali pulih persis.
      await layanan.toggleMuteAnak();
      expect(layanan.preferensi.muteAnak, isFalse);
      expect(fake.volumeGlobal, 1.0);
      expect(fake.volumeBgmTerakhir, closeTo(0.40, 0.001));
      expect(fake.volumeSfxTerakhir, closeTo(0.80, 0.001));
      expect(fake.volumeSuaraTerakhir, closeTo(0.65, 0.001));

      // Instansiasi baru membaca kembali dari SharedPreferences.
      final layananBaru = LayananAudioNumi(
        backend: _FakeBackendAudio(),
        modeWeb: false,
        aktifkanLifecycle: false,
      );
      addTearDown(layananBaru.dispose);
      await layananBaru.muatPreferensi();
      expect(layananBaru.preferensi.volumeBgm, closeTo(0.40, 0.001));
      expect(layananBaru.preferensi.volumeSfx, closeTo(0.80, 0.001));
      expect(layananBaru.preferensi.volumeSuara, closeTo(0.65, 0.001));
    });

    test('ducking BGM ke 20% & sedangBicara aktif saat narasi/TTS lalu pulih', () async {
      final fake = _FakeBackendAudio(ttsTersedia: true, narasiTersedia: true);
      final layanan = LayananAudioNumi(
        backend: fake,
        modeWeb: false,
        aktifkanLifecycle: false,
      );
      addTearDown(layanan.dispose);

      await layanan.muatPreferensi();
      await layanan.putarBgmWilayah(null);
      expect(fake.volumeBgmTerakhir, closeTo(0.50, 0.001));
      expect(layanan.sedangBicara.value, isFalse);

      // Putar Intro Pulau -> duck BGM ke 20% (0.50 * 0.20 = 0.10) & lip-sync ON.
      final mulai = await layanan.putarNarasiOgg('intro_t01_1');
      expect(mulai, isTrue);
      expect(layanan.sedangBicara.value, isTrue);
      expect(fake.volumeBgmTerakhir, closeTo(0.10, 0.001));

      // Narasi selesai -> BGM pulih ke 0.50 & lip-sync OFF.
      fake.selesaikanNarasi();
      expect(layanan.sedangBicara.value, isFalse);
      expect(fake.volumeBgmTerakhir, closeTo(0.50, 0.001));

      // Auto-baca Fase A Android -> duck BGM + normalisasi teks.
      final ttsOk = await layanan.bacakanTeks('3 + 4 = ☐', fase: Fase.a);
      expect(ttsOk, isTrue);
      expect(fake.ttsDibaca.last, '3 tambah 4 sama dengan titik titik');
      expect(layanan.sedangBicara.value, isTrue);
      expect(fake.volumeBgmTerakhir, closeTo(0.10, 0.001));

      // Instant cancel -> henti seketika & BGM pulih.
      await layanan.hentikanSuara();
      expect(layanan.sedangBicara.value, isFalse);
      expect(fake.volumeBgmTerakhir, closeTo(0.50, 0.001));
    });

    test('aturan pemicu TTS: Fase B-C/Diagnostic/Web hanya manual, tanpa TTS offline diam', () async {
      final fake = _FakeBackendAudio(ttsTersedia: true);
      final layananAndroid = LayananAudioNumi(
        backend: fake,
        modeWeb: false,
        aktifkanLifecycle: false,
      );
      addTearDown(layananAndroid.dispose);
      await layananAndroid.muatPreferensi();

      expect(await layananAndroid.bacakanTeks('12 + 3', fase: Fase.b), isFalse);
      expect(
        await layananAndroid.bacakanTeks(
          '12 + 3',
          fase: Fase.a,
          dariDiagnostic: true,
        ),
        isFalse,
      );
      expect(
        await layananAndroid.bacakanTeks(
          '12 + 3',
          fase: Fase.b,
          paksaManual: true,
        ),
        isTrue,
      );

      // Web tidak pernah auto-baca bahkan di Fase A.
      final fakeWeb = _FakeBackendAudio(ttsTersedia: true);
      final layananWeb = LayananAudioNumi(
        backend: fakeWeb,
        modeWeb: true,
        aktifkanLifecycle: false,
      );
      addTearDown(layananWeb.dispose);
      await layananWeb.muatPreferensi();
      expect(await layananWeb.bacakanTeks('2 + 3', fase: Fase.a), isFalse);
      expect(
        await layananWeb.bacakanTeks('2 + 3', fase: Fase.a, paksaManual: true),
        isTrue,
      );

      // Tanpa TTS offline -> diam tanpa error.
      final fakeTanpaTts = _FakeBackendAudio(ttsTersedia: false);
      final layananTanpaTts = LayananAudioNumi(
        backend: fakeTanpaTts,
        modeWeb: false,
        aktifkanLifecycle: false,
      );
      addTearDown(layananTanpaTts.dispose);
      await layananTanpaTts.muatPreferensi();
      expect(layananTanpaTts.ttsOfflineTersedia, isFalse);
      expect(
        await layananTanpaTts.bacakanTeks(
          '2 + 3',
          fase: Fase.a,
          paksaManual: true,
        ),
        isFalse,
      );
    });

    test('Bug #4: becomingNoisy menjeda BGM tanpa mematikannya permanen', () async {
      final fake = _FakeBackendAudio();
      final layanan = LayananAudioNumi(
        backend: fake,
        modeWeb: false,
        aktifkanLifecycle: false,
      );
      addTearDown(layanan.dispose);

      await layanan.muatPreferensi();
      await layanan.putarBgmWilayah(Wilayah.telukPagi);
      expect(fake.bgmDijeda, isFalse);

      // Cabut earphone -> BGM terjeda seketika.
      fake.picuAudioNoisy();
      expect(fake.bgmDijeda, isTrue);

      // Pindah wilayah atau buka mute lagi -> BGM pulih normal.
      await layanan.putarBgmWilayah(Wilayah.selatRamai);
      expect(fake.bgmDijeda, isFalse);
      expect(fake.bgmAktif, 'assets/audio/bgm/bgm_selat_ramai.ogg');
    });

    test('Bug #14: mute saat BGM masih memuat mencegah BGM menyala terlambat', () async {
      final completer = Completer<void>();
      final fake = _FakeBackendAudio()..tundaBgm = completer;
      final layanan = LayananAudioNumi(
        backend: fake,
        modeWeb: false,
        aktifkanLifecycle: false,
      );
      addTearDown(layanan.dispose);

      await layanan.muatPreferensi();
      final tugasBgm = layanan.putarBgmWilayah(Wilayah.lautanBintang);
      await Future<void>.delayed(Duration.zero);
      // Anak/pengguna langsung mute sebelum file BGM selesai dimuat.
      await layanan.toggleMuteAnak();
      completer.complete();
      await tugasBgm;

      expect(fake.bgmDijeda, isTrue);
    });

    test('Bug #17: inisialisasi paralel hanya dipanggil sekali & aman saat dispose tengah TTS', () async {
      final tundaInit = Completer<void>();
      final tundaTts = Completer<void>();
      final fake = _FakeBackendAudio(ttsTersedia: true)
        ..tundaInit = tundaInit
        ..tundaTts = tundaTts;
      final layanan = LayananAudioNumi(
        backend: fake,
        modeWeb: false,
        aktifkanLifecycle: false,
      );

      // Dua pemanggilan paralel sebelum init selesai -> hanya 1 inisialisasi backend.
      final f1 = layanan.putarBgmWilayah(Wilayah.telukPagi);
      final f2 = layanan.putarSfx(SfxNumi.jawabanBenar);
      await Future<void>.delayed(Duration.zero);
      tundaInit.complete();
      await Future.wait([f1, f2]);
      expect(fake.hitungInit, 1);

      await layanan.periksaTtsOffline();
      // Mulai TTS lalu dispose layanan sebelum TTS selesai dimulai -> tidak crash ValueNotifier.
      final tugasTts = layanan.bacakanTeks('2 + 3 = 5', fase: Fase.a);
      await Future<void>.delayed(Duration.zero);
      layanan.dispose();
      tundaTts.complete();
      final ok = await tugasTts;
      expect(ok, isFalse);
      // Callback onSelesai yang datang terlambat juga aman.
      fake.selesaikanTts();
    });
  });

  testWidgets('TombolBacaTeks sembunyi diam-diam bila TTS offline tidak tersedia', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final tanpaTts = LayananAudioNumi(
      backend: _FakeBackendAudio(ttsTersedia: false),
      modeWeb: false,
      aktifkanLifecycle: false,
    );
    addTearDown(tanpaTts.dispose);
    await tanpaTts.muatPreferensi();

    await tester.pumpWidget(
      MaterialApp(
        theme: NumiTema.terang,
        home: Scaffold(
          body: TombolBacaTeks(layanan: tanpaTts, onTekan: () {}),
        ),
      ),
    );
    expect(find.text('Bacakan'), findsNothing);

    final adaTts = LayananAudioNumi(
      backend: _FakeBackendAudio(ttsTersedia: true),
      modeWeb: false,
      aktifkanLifecycle: false,
    );
    addTearDown(adaTts.dispose);
    await adaTts.muatPreferensi();

    await tester.pumpWidget(
      MaterialApp(
        theme: NumiTema.terang,
        home: Scaffold(
          body: TombolBacaTeks(layanan: adaTts, onTekan: () {}),
        ),
      ),
    );
    expect(find.text('Bacakan'), findsOneWidget);
  });

  testWidgets('Ruang Wali menampilkan 3 kanal audio & status TTS tanpa overflow di 320x568', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final audio = LayananAudioNumi(
      backend: _FakeBackendAudio(ttsTersedia: false),
      modeWeb: false,
      aktifkanLifecycle: false,
    );
    addTearDown(audio.dispose);
    await audio.muatPreferensi();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dataAwalProvider.overrideWithValue(const DataBelajar()),
          layananAudioProvider.overrideWithValue(audio),
        ],
        child: MaterialApp(
          theme: NumiTema.terang,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(1.4),
            ),
            child: child!,
          ),
          home: ProgresWaliScreen(onReset: (_, _) async {}),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Pengaturan suara'),
      260,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    expect(find.text('Musik Latar'), findsOneWidget);
    expect(find.text('Efek Suara'), findsOneWidget);
    expect(find.text('Suara Narasi & Baca Soal'), findsOneWidget);
    expect(
      find.textContaining('Suara baca soal offline (id-ID)'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
