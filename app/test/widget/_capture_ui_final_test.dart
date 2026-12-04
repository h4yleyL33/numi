import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:numi/app.dart';
import 'package:numi/core/theme/app_theme.dart';
import 'package:numi/data/content/daftar_lesson.dart';
import 'package:numi/data/content/daftar_topik.dart';
import 'package:numi/data/models/bukti_skill.dart';
import 'package:numi/data/models/catatan_belajar.dart';
import 'package:numi/data/models/data_belajar.dart';
import 'package:numi/data/models/siswa.dart';
import 'package:numi/data/repositories/akun_repository.dart';
import 'package:numi/data/repositories/preferensi_petualangan_repository.dart';
import 'package:numi/features/account/masuk_screen.dart';
import 'package:numi/features/account/profil_screen.dart';
import 'package:numi/features/adventure/daftar_intro_pulau.dart';
import 'package:numi/features/adventure/panggung_intro_pulau.dart';
import 'package:numi/features/diagnostic/diagnostic_intro_screen.dart';
import 'package:numi/features/diagnostic/diagnostic_result_screen.dart';
import 'package:numi/features/diagnostic/diagnostic_screen.dart';
import 'package:numi/features/home/home_shell.dart';
import 'package:numi/features/lesson/lesson_screen.dart';
import 'package:numi/features/mastery/mastery_screen.dart';
import 'package:numi/features/onboarding/onboarding_screen.dart';
import 'package:numi/features/progress/progres_wali_screen.dart';
import 'package:numi/features/progress/progress_screen.dart';
import 'package:numi/features/skill_map/skill_map_screen.dart';
import 'package:numi/features/wardrobe/lemari_petualang_screen.dart';
import 'package:numi/state/numi_controller.dart';
import 'package:numi/state/preferensi_petualangan_controller.dart';

import '../state/numi_controller_test.dart' show RepositoryMemori;

class _AkunDummy implements AkunRepository {
  @override
  String? get uidAktif => null;
  @override
  Stream<AkunWali?> get perubahanAkun => const Stream.empty();
  @override
  Future<HasilMasuk> masukGoogle() async => HasilMasuk.dibatalkan;
  @override
  Future<void> keluar() async {}
}

Future<void> _muatFontApp() async {
  Future<void> muat(String family, List<String> paths) async {
    final loader = FontLoader(family);
    for (final p in paths) {
      final f = File(p);
      if (f.existsSync()) {
        final b = f.readAsBytesSync();
        loader.addFont(Future.value(ByteData.view(b.buffer)));
      }
    }
    await loader.load();
  }

  await muat('Mali', [
    'assets/fonts/Mali-Medium.ttf',
    'assets/fonts/Mali-SemiBold.ttf',
    'assets/fonts/Mali-Bold.ttf',
  ]);
  await muat('Cabin Sketch', ['assets/fonts/CabinSketch-Bold.ttf']);
}

void main() {
  const outBase =
      '../../docs/04-pengujian/evidence/ui-final-2026-12-04';

  setUpAll(() async {
    Directory(
      'C:/Users/LENOVO/Downloads/RPL Prak/numi/docs/04-pengujian/evidence/ui-final-2026-12-04',
    ).createSync(recursive: true);
    await _muatFontApp();
  });

  final waktu = DateTime(2026, 12, 4, 10, 30);

  DataBelajar buatDataProgres() {
    final bukti = <String, BuktiSkill>{
      'T01': BuktiSkill(
        topikId: 'T01',
        skillId: 'T01-jangkar',
        status: StatusBukti.buktiAwal,
        benar: 5,
        total: 5,
        bantuan: 0,
        sumberSesi: 'mastery',
        waktu: waktu.subtract(const Duration(days: 2)),
        versiKebijakan: 'numi-pilot-v1',
        versiButir: const ['g1', 'g2', 'g3', 'g4', 'g5'],
      ),
      'T02': BuktiSkill(
        topikId: 'T02',
        skillId: 'T02-jangkar',
        status: StatusBukti.indikasiSiap,
        benar: 2,
        total: 2,
        bantuan: 0,
        sumberSesi: 'diagnostic',
        waktu: waktu.subtract(const Duration(days: 1)),
        versiKebijakan: 'numi-pilot-v1',
        versiButir: const ['k2-1', 'k2-2'],
      ),
      'T03': BuktiSkill(
        topikId: 'T03',
        skillId: 'T03-jangkar',
        status: StatusBukti.indikasiLatihan,
        benar: 1,
        total: 2,
        bantuan: 0,
        sumberSesi: 'diagnostic',
        waktu: waktu,
        versiKebijakan: 'numi-pilot-v1',
        versiButir: const ['g1', 'g2'],
      ),
    };
    final akses = <String, AksesMateri>{
      for (final t in daftarTopik)
        t.id: AksesMateri(
          topikId: t.id,
          terbuka: const {'T01', 'T02', 'T03', 'T04', 'T05'}.contains(t.id),
          alasan: const {'T01', 'T02', 'T03', 'T04', 'T05'}.contains(t.id)
              ? 'Terbuka'
              : 'Selesaikan prasyarat dahulu',
        ),
    };
    return DataBelajar(
      siswa: Siswa(
        id: 'profil-demo-1',
        nama: 'Bima',
        waliUid: 'wali-demo',
        kelas: 2,
        dibuatPada: waktu.subtract(const Duration(days: 5)),
      ),
      buktiSkill: bukti,
      aksesMateri: akses,
      hasilDiagnostic: const [
        DiagnosticResult(
          topikId: 'T01',
          benar: 2,
          total: 2,
          statusPenguasaan: StatusTopik.siapLanjut,
        ),
        DiagnosticResult(
          topikId: 'T02',
          benar: 2,
          total: 2,
          statusPenguasaan: StatusTopik.siapLanjut,
        ),
        DiagnosticResult(
          topikId: 'T03',
          benar: 1,
          total: 2,
          statusPenguasaan: StatusTopik.perluLatihan,
        ),
      ],
      progresLesson: {
        'T01-L1': LessonProgress(
          lessonId: 'T01-L1',
          topikId: 'T01',
          selesai: true,
          skorTerbaik: 5,
          jumlahPercobaan: 1,
          waktu: waktu.subtract(const Duration(days: 2)),
        ),
        'T01-L2': LessonProgress(
          lessonId: 'T01-L2',
          topikId: 'T01',
          selesai: true,
          skorTerbaik: 5,
          jumlahPercobaan: 1,
          waktu: waktu.subtract(const Duration(days: 2)),
        ),
        'T03-L1': LessonProgress(
          lessonId: 'T03-L1',
          topikId: 'T03',
          selesai: true,
          skorTerbaik: 4,
          jumlahPercobaan: 1,
          waktu: waktu,
        ),
      },
      hasilMastery: [
        MasteryResult(
          topikId: 'T01',
          skor: 100,
          lulus: true,
          waktu: waktu.subtract(const Duration(days: 2)),
        ),
      ],
      lencana: [
        SiswaLencana(
          badgeId: 'pemula',
          waktuDiperoleh: waktu.subtract(const Duration(days: 2)),
        ),
        SiswaLencana(
          badgeId: 'juara',
          waktuDiperoleh: waktu.subtract(const Duration(days: 2)),
        ),
        SiswaLencana(
          badgeId: 'teliti',
          waktuDiperoleh: waktu.subtract(const Duration(days: 2)),
        ),
      ],
      streakLog: [
        StreakLog(tanggal: '2026-12-02', jumlahAktivitas: 2),
        StreakLog(tanggal: '2026-12-03', jumlahAktivitas: 1),
        StreakLog(tanggal: '2026-12-04', jumlahAktivitas: 2),
      ],
      xp: 290,
    );
  }

  Future<void> siapkanViewport(WidgetTester tester) async {
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Future<void> rekam(WidgetTester tester, String file) async {
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('$outBase/$file'),
    );
  }

  Widget bungkus(DataBelajar data, Widget home) {
    final repo = RepositoryMemori()..tersimpan = data;
    final prefRepo = MemoriPreferensiPetualanganRepository();
    return ProviderScope(
      overrides: [
        repositoryProvider.overrideWithValue(repo),
        dataAwalProvider.overrideWithValue(data),
        jamProvider.overrideWithValue(() => waktu),
        preferensiPetualanganRepositoryProvider.overrideWithValue(prefRepo),
      ],
      child: NumiApp(home: home),
    );
  }

  testWidgets('Rekam 16 layar final Numi (390x844 @2x)', (tester) async {
    await siapkanViewport(tester);
    final data = buatDataProgres();

    // 01 Masuk Google
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: NumiTema.terang,
        home: MasukScreen(akun: _AkunDummy()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await rekam(tester, '01-masuk-google.png');

    // 02 Pilih Profil
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: NumiTema.terang,
        home: ProfilScreen(
          namaWali: 'Ibu Sari',
          daftar: [
            data.siswa!,
            Siswa(
              id: 'profil-demo-2',
              nama: 'Nadia',
              waliUid: 'wali-demo',
              kelas: 5,
              dibuatPada: waktu,
            ),
          ],
          onPilih: (_) {},
          onTambah: (n, k) async => true,
          onUbah: (id, n, k) async => true,
          onKeluar: () {},
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await rekam(tester, '02-pilih-profil.png');

    // 03 Onboarding Cerita
    await tester.pumpWidget(
      bungkus(const DataBelajar(), const OnboardingScreen(tampilkanCerita: true)),
    );
    await tester.pump(const Duration(milliseconds: 400));
    await rekam(tester, '03-onboarding-cerita.png');

    // 04 Diagnostic Intro
    await tester.pumpWidget(bungkus(data, const DiagnosticIntroScreen()));
    await tester.pump(const Duration(milliseconds: 400));
    await rekam(tester, '04-diagnostik-intro.png');

    // 05 Diagnostic Soal
    await tester.pumpWidget(bungkus(data, const DiagnosticScreen()));
    await tester.pump(const Duration(milliseconds: 500));
    await rekam(tester, '05-diagnostik-soal.png');

    // 06 Diagnostic Hasil
    await tester.pumpWidget(bungkus(data, const DiagnosticResultScreen()));
    await tester.pump(const Duration(milliseconds: 400));
    await rekam(tester, '06-diagnostik-hasil.png');

    // 07 Peta Samudra Angka 2.5D
    await tester.pumpWidget(bungkus(data, const HomeShell()));
    await tester.pump(const Duration(milliseconds: 500));
    await rekam(tester, '07-peta-samudra-angka.png');

    // 08 TopikSheet Pulau Kerikil (T01)
    final t01 = find.widgetWithText(PulauTopik, 'Pulau Kerikil');
    await tester.ensureVisible(t01);
    await tester.pump(const Duration(milliseconds: 150));
    await tester.tap(t01);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    await rekam(tester, '08-topik-sheet.png');

    // 09 Intro Pulau T01 (Fajar)
    await tester.pumpWidget(
      bungkus(
        data,
        PanggungIntroPulau(
          spec: introPulauUntuk('T01'),
          namaPanggilan: 'Bima',
          fase: Fase.a,
          onSelesai: () {},
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    await rekam(tester, '09-intro-pulau-t01.png');

    // 10 Intro Pulau T07 (Taman Kupu-kupu)
    await tester.pumpWidget(
      bungkus(
        data,
        PanggungIntroPulau(
          spec: introPulauUntuk('T07'),
          namaPanggilan: 'Bima',
          fase: Fase.b,
          onSelesai: () {},
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    await rekam(tester, '10-intro-pulau-t07.png');

    // 11 Intro Pulau T12 (Malam Aurora Mercusuar)
    await tester.pumpWidget(
      bungkus(
        data,
        PanggungIntroPulau(
          spec: introPulauUntuk('T12'),
          namaPanggilan: 'Bima',
          fase: Fase.c,
          onSelesai: () {},
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    await rekam(tester, '11-intro-pulau-t12.png');

    // 12 Lesson Kenalan Interaktif (T01)
    await tester.pumpWidget(
      bungkus(
        data,
        LessonScreen(
          topik: topikById('T01'),
          lesson: lessonUntuk('T01').first,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    await rekam(tester, '12-lesson-kenalan.png');

    // 13 Lesson Soal Latihan (T03)
    await tester.pumpWidget(
      bungkus(
        data,
        LessonScreen(
          topik: topikById('T03'),
          lesson: lessonUntuk('T03').last,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    await rekam(tester, '13-lesson-soal.png');

    // 14 Mastery Pembuka (T01)
    await tester.pumpWidget(
      bungkus(data, MasteryScreen(topik: topikById('T01'))),
    );
    await tester.pump(const Duration(milliseconds: 400));
    await rekam(tester, '14-mastery-pembuka.png');

    // 15 Lemari Petualang
    await tester.pumpWidget(bungkus(data, const LemariPetualangScreen()));
    await tester.pump(const Duration(milliseconds: 400));
    await rekam(tester, '15-lemari-petualang.png');

    // 16 Progres Anak
    await tester.pumpWidget(bungkus(data, const ProgressScreen()));
    await tester.pump(const Duration(milliseconds: 400));
    await rekam(tester, '16-progres-anak.png');

    // 17 Ruang Wali
    await tester.pumpWidget(
      bungkus(data, ProgresWaliScreen(onReset: () async {})),
    );
    await tester.pump(const Duration(milliseconds: 400));
    await rekam(tester, '17-ruang-wali.png');
  });
}
