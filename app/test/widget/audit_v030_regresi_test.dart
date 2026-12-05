import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:numi/core/audio/layanan_audio_numi.dart';
import 'package:numi/core/audio/tombol_audio_anak.dart';
import 'package:numi/core/theme/app_theme.dart';
import 'package:numi/core/utils/batas_utf16_formatter.dart';
import 'package:numi/core/utils/tanggal.dart';
import 'package:numi/core/widgets/teks_matematika.dart';
import 'package:numi/core/widgets/tombol_numi.dart';
import 'package:numi/data/content/daftar_lesson.dart';
import 'package:numi/data/content/daftar_topik.dart';
import 'package:numi/data/content/generator_soal.dart';
import 'package:numi/data/models/bukti_skill.dart';
import 'package:numi/data/models/catatan_belajar.dart';
import 'package:numi/data/models/data_belajar.dart';
import 'package:numi/data/models/penjelasan_interaktif.dart';
import 'package:numi/data/models/sesi_mastery.dart';
import 'package:numi/data/models/siswa.dart';
import 'package:numi/data/models/soal.dart';
import 'package:numi/data/repositories/akun_repository.dart';
import 'package:numi/data/repositories/cloud_profil_repository.dart';
import 'package:numi/data/repositories/local_profil_repository.dart';
import 'package:numi/data/repositories/preferensi_petualangan_repository.dart';
import 'package:numi/domain/learning_path_service.dart';
import 'package:numi/features/account/akun_app.dart';
import 'package:numi/features/adventure/perayaan_peta_tertunda.dart';
import 'package:numi/features/home/home_shell.dart';
import 'package:numi/features/interactive/pola_jalur_lompat.dart';
import 'package:numi/features/interactive/pola_papan_pecahan.dart';
import 'package:numi/features/mascot/numi_mascot_contract.dart';
import 'package:numi/features/mastery/mastery_screen.dart';
import 'package:numi/features/onboarding/splash_screen.dart';
import 'package:numi/features/progress/progress_screen.dart';
import 'package:numi/features/skill_map/topik_sheet.dart';
import 'package:numi/state/numi_controller.dart';
import 'package:numi/state/preferensi_petualangan_controller.dart';
import 'package:sembast/sembast_memory.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../state/numi_controller_test.dart' show RepositoryMemori;

class _FakeAudioBackend implements BackendAudioNumi {
  final List<SfxNumi> sfx = [];
  final List<String> narasiDiputar = [];

  @override
  Future<bool> inisialisasi({
    required VoidCallback onInterupsiJeda,
    required VoidCallback onInterupsiDuck,
    required VoidCallback onInterupsiPulih,
    VoidCallback? onAudioNoisy,
  }) async => true;

  @override
  void aturVolumeGlobal(double volume) {}
  @override
  void aturVolumeBgm(
    double volume, {
    Duration durasiFade = const Duration(milliseconds: 200),
  }) {}
  @override
  void aturVolumeSfx(double volume) {}
  @override
  void aturVolumeSuara(double volume) {}
  @override
  Future<void> putarBgm(String assetPath, {required double volume}) async {}
  @override
  void jedaBgm(bool jeda) {}
  @override
  Future<void> putarSfx(SfxNumi s, {required double volume}) async =>
      sfx.add(s);
  @override
  Future<bool> putarNarasi(
    String assetPath, {
    required double volume,
    required VoidCallback onSelesai,
  }) async {
    narasiDiputar.add(assetPath);
    return true;
  }

  @override
  Future<void> hentikanNarasi() async {}
  @override
  Future<bool> deteksiTtsOfflineId() async => false;
  @override
  Future<bool> mulaiTts(
    String teks, {
    required double volume,
    required double kecepatan,
    required VoidCallback onSelesai,
  }) async => false;
  @override
  Future<void> hentikanTts() async {}
  @override
  void dispose() {}
}

class _AkunFake implements AkunRepository {
  final events = StreamController<AkunWali?>.broadcast();
  @override
  String? uidAktif;
  void setUid(String? uid) {
    uidAktif = uid;
    events.add(uid == null ? null : AkunWali(uid: uid, nama: 'Wali'));
  }

  @override
  Stream<AkunWali?> get perubahanAkun => events.stream;
  @override
  Future<HasilMasuk> masukGoogle() async => HasilMasuk.berhasil;
  @override
  Future<void> keluar() async => setUid(null);
}

class _CloudKonflikFake implements CloudProfilRepository {
  _CloudKonflikFake(this.dataCloud);
  final Map<String, DataBelajar> dataCloud;

  @override
  Future<DaftarProfilCloud> daftar() async => DaftarProfilCloud(dataCloud);

  @override
  Future<bool> simpan(DataBelajar data, {required String? versiDasar}) async =>
      false;
}

void main() {
  final waktu = DateTime(2026, 12, 5, 10);

  Future<void> maju(WidgetTester tester, [int ms = 450]) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pump(Duration(milliseconds: ms));
  }

  testWidgets(
    'Bug #1: Pembahasan jawaban langsung tampil lengkap setelah selesai Mastery Test',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(420, 880));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final t01 = daftarTopik.firstWhere((t) => t.id == 'T01');
      final lessonsT01 = lessonUntuk('T01');
      final soalMastery = [
        for (var i = 1; i <= 5; i++)
          Soal(
            id: 'T01-uji-$i',
            topikId: 'T01',
            jenis: JenisSoal.pilihanGanda,
            tingkat: 2,
            pertanyaan: 'Berapa hasil $i + 10?',
            pilihan: ['${i + 10}', '${i + 11}', '${i + 12}'],
            jawabanBenar: '${i + 10}',
            penjelasan: '$i + 10 = ${i + 10}.',
          ),
      ];
      final data = DataBelajar(
        siswa: Siswa(id: 'anak-1', nama: 'Adi', kelas: 1, dibuatPada: waktu),
        aksesMateri: {
          'T01': const AksesMateri(
            topikId: 'T01',
            terbuka: true,
            alasan: 'Terbuka',
          ),
        },
        progresLesson: {
          for (final l in lessonsT01)
            l.id: LessonProgress(
              lessonId: l.id,
              topikId: 'T01',
              selesai: true,
              skorTerbaik: 100,
              jumlahPercobaan: 1,
              waktu: waktu,
            ),
        },
        // Mulai dari 0 jawaban — persis kondisi bug ketika selesai mengerjakan 5 soal.
        sesiMastery: {
          'T01': SesiMastery(
            id: 'anak-1/mastery/T01/1',
            topikId: 'T01',
            soal: soalMastery,
          ),
        },
      );
      final repo = RepositoryMemori()..tersimpan = data;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            repositoryProvider.overrideWithValue(repo),
            dataAwalProvider.overrideWithValue(data),
          ],
          child: MaterialApp(
            theme: NumiTema.terang,
            home: MasteryScreen(topik: t01),
          ),
        ),
      );
      await maju(tester);

      await tester.tap(find.text('Lanjutkan test'));
      await maju(tester);

      // Jawab seluruh 5 soal langsung di satu sesi MasteryScreen tanpa rebuild.
      for (var i = 1; i <= 5; i++) {
        final opsi = find.text('${i + 10}');
        await tester.ensureVisible(opsi);
        await tester.tap(opsi);
        await maju(tester, 250);
        await tester.tap(find.text('Kirim'));
        await maju(tester, 650);
      }

      expect(find.text('Mercusuar menyala!'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Pembahasan jawaban'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Pembahasan jawaban'));
      await maju(tester);

      // Semua 5 soal terjawab langsung tampil (tidak kosong 0 soal).
      for (var i = 1; i <= 5; i++) {
        await tester.scrollUntilVisible(
          find.textContaining('Berapa hasil $i + 10?'),
          160,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.textContaining('Berapa hasil $i + 10?'), findsOneWidget);
      }
    },
  );

  testWidgets(
    'Bug #2: SplashScreen mengganti dirinya di bawah dialog tanpa freeze',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(420, 880));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final data = DataBelajar(
        siswa: Siswa(id: 'a1', nama: 'Adi', kelas: 2, dibuatPada: waktu),
        aksesMateri: {
          'T01': const AksesMateri(
            topikId: 'T01',
            terbuka: true,
            alasan: 'Terbuka',
          ),
        },
        buktiSkill: {
          'T01': BuktiSkill(
            topikId: 'T01',
            skillId: 'T01-diag',
            status: StatusBukti.indikasiLatihan,
            benar: 1,
            total: 2,
            bantuan: 0,
            sumberSesi: 'diag-1',
            waktu: waktu,
            versiKebijakan: 'numi-pilot-v1',
            versiButir: const ['v1'],
          ),
        },
        hasilDiagnostic: const [
          DiagnosticResult(
            topikId: 'T01',
            benar: 1,
            total: 2,
            statusPenguasaan: StatusTopik.perluLatihan,
          ),
        ],
      );
      final repo = RepositoryMemori()..tersimpan = data;
      final navKey = GlobalKey<NavigatorState>();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            repositoryProvider.overrideWithValue(repo),
            dataAwalProvider.overrideWithValue(data),
          ],
          child: MaterialApp(
            navigatorKey: navKey,
            theme: NumiTema.terang,
            home: const SplashScreen(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      // Buka dialog di atas SplashScreen sebelum 1,9 detik berakhir.
      unawaited(
        showDialog<void>(
          context: navKey.currentState!.overlay!.context,
          builder: (ctx) => AlertDialog(
            title: const Text('Dialog Uji'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Tutup'),
              ),
            ],
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Dialog Uji'), findsOneWidget);

      // Tunggu melewati durasi 1,9 detik SplashScreen.
      await tester.pump(const Duration(milliseconds: 2000));
      // Dialog tidak tertimpa dan tetap tampil.
      expect(find.text('Dialog Uji'), findsOneWidget);

      // Tutup dialog -> langsung mendarat di HomeShell, BUKAN SplashScreen beku!
      await tester.tap(find.text('Tutup'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(SplashScreen), findsNothing);
      expect(find.byType(HomeShell), findsOneWidget);
    },
  );

  testWidgets(
    'Bug #2b: Mengetuk Ruang wali berkali-kali hanya membuka 1 dialog gerbang wali',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final akun = _AkunFake()..uidAktif = 'wali-a';
      addTearDown(akun.events.close);
      final repo = LocalProfilRepository(
        prefs,
        uid: 'wali-a',
        uidAktif: () => akun.uidAktif,
      );
      final siswa = await repo.tambah(nama: 'Adi', kelas: 2);
      await tester.pumpWidget(AkunApp(akun: akun, profilUntuk: (_) => repo));
      akun.setUid('wali-a');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      await tester.tap(find.text(siswa.nama));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Ketuk Ruang wali 3 kali berturut-turut seketika.
      final tombolWali = find.text('Ruang wali');
      await tester.tap(tombolWali);
      await tester.pump();
      await tester.tap(tombolWali);
      await tester.pump();
      await tester.tap(tombolWali);
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Buka ruang wali'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 2000));
    },
  );

  test(
    'Bug #3: mulaiUlang() mereset Lemari Petualang & Intro Pulau serta membersihkan koleksi terkunci',
    () async {
      final data = DataBelajar(
        siswa: Siswa(id: 'anak-1', nama: 'Adi', kelas: 1, dibuatPada: waktu),
        aksesMateri: {
          'T01': const AksesMateri(
            topikId: 'T01',
            terbuka: true,
            alasan: 'Terbuka',
          ),
        },
        buktiSkill: {
          'T01': BuktiSkill(
            topikId: 'T01',
            skillId: 'T01-m',
            status: StatusBukti.buktiAwal,
            benar: 5,
            total: 5,
            bantuan: 0,
            sumberSesi: 's1',
            waktu: waktu,
            versiKebijakan: 'numi-pilot-v1',
            versiButir: const ['v1'],
          ),
        },
      );
      final repo = RepositoryMemori()..tersimpan = data;
      final prefRepo = MemoriPreferensiPetualanganRepository();
      final container = ProviderContainer(
        overrides: [
          repositoryProvider.overrideWithValue(repo),
          dataAwalProvider.overrideWithValue(data),
          preferensiPetualanganRepositoryProvider.overrideWithValue(prefRepo),
        ],
      );
      addTearDown(container.dispose);

      // Buka T01 -> pakai set Pulau Pelangi, pin T01, dan tandai intro ditonton.
      final prefCtrl = container.read(preferensiPetualanganProvider.notifier);
      expect(await prefCtrl.pakaiSetPakaian(TemaPakaian.pulauPelangi), isTrue);
      expect(await prefCtrl.pilihAksesorisPulau('acc_pulau_t01'), isTrue);
      await prefCtrl.tandaiIntroPulauDitonton('T01');

      final sebelumReset = container.read(preferensiPetualanganProvider);
      expect(sebelumReset.lemari.tema, TemaPakaian.pulauPelangi);
      expect(sebelumReset.lemari.aksesorisPulauId, 'acc_pulau_t01');
      expect(sebelumReset.introPulauDitonton, contains('T01'));

      // Reset profil dari Ruang Orang Tua -> Lemari & intro ikut ter-reset penuh!
      await container.read(numiControllerProvider.notifier).mulaiUlang();
      final sesudahReset = container.read(preferensiPetualanganProvider);
      expect(sesudahReset.lemari.tema, TemaPakaian.telukPagi);
      expect(sesudahReset.lemari.aksesorisPulauId, isNull);
      expect(sesudahReset.introPulauDitonton, isEmpty);
      expect(
        (await prefRepo.muat('anak-1')).lemari.aksesorisPulauId,
        isNull,
      );
    },
  );

  testWidgets(
    'Bug #5 & #13: Konflik cloud muncul otomatis saat startup & hilang saat cloud dimatikan',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final akun = _AkunFake()..uidAktif = 'wali-a';
      addTearDown(akun.events.close);

      final repoKonflik = (await tester.runAsync(() async {
        final db = await newDatabaseFactoryMemory().openDatabase(
          'uji-konflik-v030',
        );
        addTearDown(db.close);
        final repoAwal = LocalProfilRepository(
          prefs,
          uid: 'wali-a',
          uidAktif: () => akun.uidAktif,
          database: db,
        );
        final p = await repoAwal.tambah(nama: 'Adi Lokal', kelas: 2);
        final repo = LocalProfilRepository(
          prefs,
          uid: 'wali-a',
          uidAktif: () => akun.uidAktif,
          database: db,
          cloud: _CloudKonflikFake({
            p.id: DataBelajar(siswa: p.copyWith(nama: 'Adi Cloud', kelas: 3)),
          }),
        );
        await repo.aturCloud(true);
        return repo;
      }))!;

      await tester.pumpWidget(
        AkunApp(akun: akun, profilUntuk: (_) => repoKonflik),
      );
      akun.setUid('wali-a');
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 60)),
      );
      await tester.pump(const Duration(milliseconds: 500));

      // Bug #5: Tombol 'Selesaikan konflik' langsung muncul saat startup tanpa tekan manual.
      expect(find.text('Selesaikan konflik'), findsOneWidget);

      // Bug #13: Mematikan cloud membersihkan konflik & mereset status lokal.
      await tester.runAsync(() => repoKonflik.aturCloud(false));
      expect(repoKonflik.konflik, isEmpty);
      expect(repoKonflik.hasilSinkron, HasilSinkronProfil.lokal);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    },
  );

  test(
    'Bug #6: BatasUtf16Formatter membatasi input emoji ke <=30 UTF-16 tanpa memutus kluster',
    () {
      const formatter = BatasUtf16Formatter(30);
      const input = 'Adi 👨‍👩‍👧‍👦👨‍👩‍👧‍👦👨‍👩‍👧‍👦';
      expect(input.length, greaterThan(30));

      final hasil = formatter.formatEditUpdate(
        const TextEditingValue(text: ''),
        const TextEditingValue(
          text: input,
          selection: TextSelection.collapsed(offset: input.length),
        ),
      );
      expect(hasil.text.length, lessThanOrEqualTo(30));
      expect(hasil.text.runes.length, lessThanOrEqualTo(30));
      expect(hasil.text, 'Adi 👨‍👩‍👧‍👦👨‍👩‍👧‍👦');
    },
  );

  testWidgets(
    'Bug #7: Perayaan peta & SFX mercusuar tidak memicu ganda saat tertutup layar di atasnya',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(420, 880));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      SharedPreferences.setMockInitialValues({});

      final fakeBackend = _FakeAudioBackend();
      final audio = LayananAudioNumi(
        backend: fakeBackend,
        modeWeb: false,
        aktifkanLifecycle: false,
      );
      addTearDown(audio.dispose);
      await audio.muatPreferensi();

      final navKey = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [layananAudioProvider.overrideWithValue(audio)],
          child: MaterialApp(
            navigatorKey: navKey,
            theme: NumiTema.terang,
            home: const HomeShell(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      // Dorong rute opaque di atas HomeShell (seperti MasteryScreen).
      unawaited(
        navKey.currentState!.push(
          MaterialPageRoute<void>(
            builder: (_) => const Scaffold(body: Text('Hasil Mastery')),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      final container = ProviderScope.containerOf(
        tester.element(find.byType(HomeShell, skipOffstage: false)),
      );
      container
          .read(perayaanPetaTertundaProvider.notifier)
          .jadwalkan(
            const PerayaanPetaTertunda(
              topikLulusId: 'T01',
              topikTujuanBaruId: 'T02',
            ),
          );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // Selama MasteryScreen masih menutup peta -> perayaan BELUM dikonsumsi & 0 SFX!
      expect(container.read(perayaanPetaTertundaProvider), isNotNull);
      expect(
        fakeBackend.sfx.where((s) => s == SfxNumi.mercusuarNyala),
        isEmpty,
      );

      // Kembali ke peta -> perayaan langsung berjalan & SFX bunyi tepat 1 kali!
      navKey.currentState!.pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(container.read(perayaanPetaTertundaProvider), isNull);
      expect(
        fakeBackend.sfx.where((s) => s == SfxNumi.mercusuarNyala).length,
        1,
      );
    },
  );

  testWidgets(
    'Bug #8: KotakKosong merender pecahan tanpa overflow pada skala teks 1.0x dan 1.5x',
    (tester) async {
      for (final skala in [1.0, 1.5]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: NumiTema.terang,
            home: MediaQuery(
              data: MediaQueryData(textScaler: TextScaler.linear(skala)),
              child: const Scaffold(
                body: Center(child: KotakKosong(ukuran: 38, isi: '3/8')),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('3'), findsOneWidget);
        expect(find.text('8'), findsOneWidget);
      }
    },
  );

  testWidgets(
    'Bug #9: Penjelasan interaktif KPK menampilkan seluruh kelipatan sampai titik temu (>8 langkah)',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 740));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      const spec = SpecJalurLompat(
        mode: ModeJalurLompat.duaPenandaKpk,
        mulai: 0,
        langkahA: 9,
        langkahB: 10,
        target: 90,
        simbolAkhir: 'KPK(9, 10) = 90',
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: NumiTema.terang,
          home: Scaffold(
            body: SingleChildScrollView(
              child: PolaJalurLompat(
                spec: spec,
                tahapAksi: 1,
                besarFaseA: false,
                onKetukAksi: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      // 90 muncul di kedua baris kelipatan (langkah ke-10 untuk +9 dan ke-9 untuk +10).
      expect(find.text('90'), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Bug #10: Pita pecahan memakai KPK penyebut, CustomPaint, dan label 1 baris di layar 320dp',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      // Penyebut sama (8 & 8) tetap 8, tidak membesar menjadi 64!
      const specSama = SpecPapanPecahan(
        mode: ModePapanPecahan.samakanLaluBanding,
        pembilangA: 7,
        penyebutA: 8,
        pembilangB: 5,
        penyebutB: 8,
        tandaBanding: '>',
        simbolAkhir: '7/8 > 5/8',
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: NumiTema.terang,
          home: Scaffold(
            body: PolaPapanPecahan(
              spec: specSama,
              tahapAksi: 1,
              besarFaseA: false,
              onKetukAksi: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('7/8'), findsOneWidget);
      expect(find.text('5/8'), findsOneWidget);
      expect(find.textContaining('/64'), findsNothing);
      expect(tester.takeException(), isNull);

      // Penyebut koprima besar (7 & 8 -> KPK 56) tetap 0 overflow di 320dp!
      const specBesar = SpecPapanPecahan(
        mode: ModePapanPecahan.samakanLaluBanding,
        pembilangA: 7,
        penyebutA: 8,
        pembilangB: 5,
        penyebutB: 7,
        tandaBanding: '>',
        simbolAkhir: '49/56 > 40/56',
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: NumiTema.terang,
          home: Scaffold(
            body: PolaPapanPecahan(
              spec: specBesar,
              tahapAksi: 1,
              besarFaseA: false,
              onKetukAksi: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('49/56'), findsOneWidget);
      expect(find.text('40/56'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // GeneratorSoal T09 juga memakai KPK (tidak pernah /64 untuk penyebut <=8).
      final gen = GeneratorSoal(Random(42));
      for (final s in gen.buat('T09', 60, tingkat: 2)) {
        if (s.id.startsWith('T09-banding-')) {
          expect(s.penjelasan, isNot(contains('/64')));
        }
      }
    },
  );

  testWidgets(
    'Bug #11: Putar ulang Intro Pulau dari ikon buku menyertakan tombol Mute & narasi audio',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(420, 880));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      SharedPreferences.setMockInitialValues({});

      final fakeBackend = _FakeAudioBackend();
      final audio = LayananAudioNumi(
        backend: fakeBackend,
        modeWeb: false,
        aktifkanLifecycle: false,
      );
      addTearDown(audio.dispose);
      await audio.muatPreferensi();

      final t01 = daftarTopik.firstWhere((t) => t.id == 'T01');
      final data = DataBelajar(
        siswa: Siswa(id: 'a1', nama: 'Sari', kelas: 1, dibuatPada: waktu),
        aksesMateri: {
          'T01': const AksesMateri(
            topikId: 'T01',
            terbuka: true,
            alasan: 'Terbuka',
          ),
        },
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dataAwalProvider.overrideWithValue(data),
            layananAudioProvider.overrideWithValue(audio),
          ],
          child: MaterialApp(
            theme: NumiTema.terang,
            home: Scaffold(
              body: Builder(
                builder: (ctx) => TextButton(
                  onPressed: () => tampilkanTopikSheet(ctx, t01),
                  child: const Text('Buka Sheet'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Buka Sheet'));
      await maju(tester);

      await tester.tap(find.byTooltip('Putar ulang Intro Pulau'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(TombolMuteAnak), findsOneWidget);
      expect(fakeBackend.narasiDiputar, isNotEmpty);
    },
  );

  test(
    'Bug #12: Rekomendasi MAIN & controller menolak topik terkunci meski ada checkpoint lama',
    () async {
      final path = LearningPathService(daftarTopik);
      final lessonT07 = lessonUntuk('T07').first;
      final soalDummy = GeneratorSoal(Random(1)).buat('T07', 5, tingkat: 1);
      final data = DataBelajar(
        siswa: Siswa(id: 'a1', nama: 'Budi', kelas: 4, dibuatPada: waktu),
        aksesMateri: {
          'T06': const AksesMateri(
            topikId: 'T06',
            terbuka: true,
            alasan: 'Terbuka',
          ),
          // T07 terkunci setelah T06 gagal Mastery
          'T07': const AksesMateri(
            topikId: 'T07',
            terbuka: false,
            alasan: 'Terkunci',
          ),
        },
        sesiLesson: {
          lessonT07.id: SesiSoal(
            id: 'a1/lesson/${lessonT07.id}/1',
            topikId: 'T07',
            lessonId: lessonT07.id,
            soal: soalDummy,
            konteks: KonteksJawaban.lesson,
            mulaiPada: waktu,
          ),
        },
        sesiMastery: {
          'T07': SesiMastery(
            id: 'a1/mastery/T07/1',
            topikId: 'T07',
            soal: soalDummy,
          ),
        },
      );

      final rek = path.rekomendasi(data);
      expect(rek, isNotNull);
      expect(rek!.topik.id, 'T06');

      final repo = RepositoryMemori()..tersimpan = data;
      final container = ProviderContainer(
        overrides: [
          repositoryProvider.overrideWithValue(repo),
          dataAwalProvider.overrideWithValue(data),
        ],
      );
      addTearDown(container.dispose);

      await expectLater(
        container
            .read(numiControllerProvider.notifier)
            .mulaiSesiLesson(lessonT07, soalDummy),
        throwsStateError,
      );
      await expectLater(
        container
            .read(numiControllerProvider.notifier)
            .mulaiMastery('T07', soalDummy),
        throwsStateError,
      );
    },
  );

  testWidgets(
    'Bug #15: TombolNumi berwarna dapat diaktifkan lewat SemanticsAction.tap (TalkBack)',
    (tester) async {
      final handle = tester.ensureSemantics();
      try {
        var ditekan = 0;
        await tester.pumpWidget(
          MaterialApp(
            theme: NumiTema.terang,
            home: Scaffold(
              body: Center(
                child: TombolNumi(
                  label: 'Coba Jawab',
                  warna: NumiWarna.benar,
                  onTap: () => ditekan++,
                ),
              ),
            ),
          ),
        );

        final node = tester.semantics.find(find.byType(TombolNumi));
        expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
        tester.semantics.tap(find.semantics.byLabel('Coba Jawab'));
        await tester.pump();
        expect(ditekan, 1);
      } finally {
        handle.dispose();
      }
    },
  );

  testWidgets(
    'Bug #16: Karosel lencana di ProgressScreen mempertahankan posisi gulir saat orientasi berubah',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final data = DataBelajar(
        siswa: Siswa(id: 'a1', nama: 'Adi', kelas: 2, dibuatPada: waktu),
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [dataAwalProvider.overrideWithValue(data)],
          child: MaterialApp(theme: NumiTema.terang, home: const ProgressScreen()),
        ),
      );
      await maju(tester);

      await tester.scrollUntilVisible(
        find.text('Lencanamu'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await maju(tester);

      final pageViewFinder = find.byType(PageView);
      final pvSebelum = tester.widget<PageView>(pageViewFinder);
      pvSebelum.controller!.jumpToPage(3);
      await tester.pump();
      expect(pvSebelum.controller!.page, closeTo(3.0, 0.01));

      // Putar orientasi layar -> controller tetap sama dan tidak loncat ke 0!
      await tester.binding.setSurfaceSize(const Size(844, 390));
      await maju(tester);

      final pvSesudah = tester.widget<PageView>(pageViewFinder);
      expect(identical(pvSebelum.controller, pvSesudah.controller), isTrue);
      expect(pvSesudah.controller!.page, closeTo(3.0, 0.1));
    },
  );

  test(
    'Bug #18: Mode Jelajah Ulang berotasi ke pulau berikutnya setelah latihanUlang selesai',
    () {
      final path = LearningPathService(daftarTopik);
      final dasar = DataBelajar(
        siswa: Siswa(id: 'k5', nama: 'Budi', kelas: 5, dibuatPada: waktu),
        aksesMateri: {
          for (final t in daftarTopik)
            t.id: AksesMateri(topikId: t.id, terbuka: true, alasan: 'Terbuka'),
        },
        buktiSkill: {
          for (final t in daftarTopik)
            t.id: BuktiSkill(
              topikId: t.id,
              skillId: '${t.id}-m',
              status: StatusBukti.buktiAwal,
              benar: 5,
              total: 5,
              bantuan: 0,
              sumberSesi: 's1',
              waktu: waktu,
              versiKebijakan: 'numi-pilot-v1',
              versiButir: const ['v1'],
            ),
        },
      );

      final rek1 = path.rekomendasi(dasar)!;
      expect(rek1.jelajahUlang, isTrue);
      expect(rek1.topik.id, 'T01');

      final setelahUlang1 = dasar.copyWith(
        progresLesson: {
          'T01-L2': LessonProgress(
            lessonId: 'T01-L2',
            topikId: 'T01',
            selesai: true,
            skorTerbaik: 100,
            jumlahPercobaan: 1,
            waktu: waktu,
          ),
        },
      );
      final rek2 = path.rekomendasi(setelahUlang1)!;
      expect(rek2.jelajahUlang, isTrue);
      expect(rek2.topik.id, 'T02');
    },
  );

  test('Bug #19b: selisihHari menghitung selisih hari kalender murni via UTC', () {
    expect(selisihHari(DateTime(2026, 3, 8, 23, 50), DateTime(2026, 3, 9, 0, 5)), 1);
    expect(selisihHari(DateTime(2024, 2, 28), DateTime(2024, 3, 1)), 2);
    expect(selisihHari(DateTime(2026, 12, 5), DateTime(2026, 12, 5)), 0);
  });
}
