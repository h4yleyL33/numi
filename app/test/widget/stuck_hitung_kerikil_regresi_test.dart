import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:numi/core/theme/app_theme.dart';
import 'package:numi/data/content/daftar_langkah_kenalan.dart';
import 'package:numi/data/models/bukti_skill.dart';
import 'package:numi/data/models/data_belajar.dart';
import 'package:numi/data/models/siswa.dart';
import 'package:numi/data/models/topik.dart';
import 'package:numi/data/repositories/preferensi_petualangan_repository.dart';
import 'package:numi/features/adventure/panggung_intro_pulau.dart';
import 'package:numi/features/home/home_shell.dart';
import 'package:numi/features/interactive/panggung_penjelasan_interaktif.dart';
import 'package:numi/features/lesson/lesson_screen.dart';
import 'package:numi/features/skill_map/skill_map_screen.dart';
import 'package:numi/features/skill_map/topik_sheet.dart';
import 'package:numi/state/numi_controller.dart';
import 'package:numi/state/preferensi_petualangan_controller.dart';

import '../state/numi_controller_test.dart' show RepositoryMemori;

void main() {
  final waktu = DateTime(2026, 12, 4, 10);

  DataBelajar dataAwalT01() => DataBelajar(
    siswa: Siswa(id: 'anak-t01', nama: 'Raka', kelas: 1, dibuatPada: waktu),
    aksesMateri: const {
      'T01': AksesMateri(topikId: 'T01', terbuka: true, alasan: 'Terbuka'),
    },
  );

  testWidgets(
    'masuk Pulau Kerikil lewat TopikSheet -> Intro Pulau -> Mulai! tidak crash & langsung masuk Kenalan',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(420, 880));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final data = dataAwalT01();
      final repo = RepositoryMemori()..tersimpan = data;
      final prefRepo = MemoriPreferensiPetualanganRepository();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            repositoryProvider.overrideWithValue(repo),
            dataAwalProvider.overrideWithValue(data),
            preferensiPetualanganRepositoryProvider.overrideWithValue(prefRepo),
          ],
          child: MaterialApp(theme: NumiTema.terang, home: const HomeShell()),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));

      // 1. Ketuk Pulau Kerikil di peta Samudra Angka untuk membuka TopikSheet.
      final pulauKerikil = find.widgetWithText(PulauTopik, 'Pulau Kerikil');
      expect(pulauKerikil, findsOneWidget);
      await tester.ensureVisible(pulauKerikil);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(pulauKerikil);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      expect(find.byType(TopikSheet), findsOneWidget);

      // 2. Ketuk MAIN · Kenalan -> TopikSheet ditutup (disposed) dan Intro Pulau muncul.
      final tombolMain = find.text('MAIN · Kenalan');
      expect(tombolMain, findsOneWidget);
      await tester.tap(tombolMain);
      await tester.pump();
      // Biarkan animasi tutup bottom sheet selesai agar TopikSheet benar-benar disposed!
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.byType(TopikSheet), findsNothing);
      expect(find.byType(PanggungIntroPulau), findsOneWidget);
      expect(find.textContaining('Halo Raka!'), findsOneWidget);

      // 3. Ketukan 1 -> Ketukan 2 ("Ayo hitung kerikil...").
      await tester.tap(find.text('Lanjut'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.textContaining('hitung kerikil'), findsOneWidget);
      expect(find.text('Mulai!'), findsOneWidget);

      // 4. Ketuk Mulai! -> harus bebas error (tidak stuck!) dan masuk ke LessonScreen Kenalan!
      await tester.tap(find.text('Mulai!'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(tester.takeException(), isNull);
      expect(find.byType(PanggungIntroPulau), findsNothing);
      expect(find.byType(LessonScreen), findsOneWidget);
      expect(find.text('Ketuk kerikil satu per satu yuk!'), findsOneWidget);

      // 5. Lanjut main langsung di Kenalan: hitung 3 kerikil 1-per-1 lalu ketuk Lanjut ke langkah 2!
      expect(find.text('0 / 3'), findsOneWidget);
      await tester.tap(find.text('Hitung kerikil'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('1 / 3'), findsOneWidget);
      await tester.tap(find.text('Hitung kerikil'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('2 / 3'), findsOneWidget);
      await tester.tap(find.text('Hitung kerikil'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('3 / 3'), findsOneWidget);

      await tester.tap(find.text('Lanjut'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Mana kerikil yang lebih banyak?'), findsOneWidget);

      // Pastikan status intro ditonton juga tercatat di repository preferensi.
      final tersimpan = await prefRepo.muat('anak-t01');
      expect(tersimpan.introPulauDitonton, contains('T01'));
    },
  );

  testWidgets(
    'tombol Lewati di Intro Pulau yang dibuka dari TopikSheet juga bebas crash & langsung ke Kenalan',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(420, 880));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final data = dataAwalT01();
      final repo = RepositoryMemori()..tersimpan = data;
      final prefRepo = MemoriPreferensiPetualanganRepository();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            repositoryProvider.overrideWithValue(repo),
            dataAwalProvider.overrideWithValue(data),
            preferensiPetualanganRepositoryProvider.overrideWithValue(prefRepo),
          ],
          child: MaterialApp(theme: NumiTema.terang, home: const HomeShell()),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));

      await tester.tap(find.widgetWithText(PulauTopik, 'Pulau Kerikil'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      await tester.tap(find.text('MAIN · Kenalan'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.byType(PanggungIntroPulau), findsOneWidget);

      await tester.tap(find.text('Lewati'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(tester.takeException(), isNull);
      expect(find.byType(LessonScreen), findsOneWidget);
    },
  );

  testWidgets(
    'T01 Kenalan hitungUrut menghitung kerikil 1 per 1 (0 -> 1 -> 2 -> 3 -> ulang) dan tidak buntu',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(420, 860));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          theme: NumiTema.terang,
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: PanggungPenjelasanInteraktif(
                langkah: daftarLangkahKenalan['T01']![0],
                fase: Fase.a,
                mode: ModePenjelasanInteraktif.kenalan,
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 120));

      // Awal: 0/3 kerikil terhitung.
      expect(find.text('0 / 3'), findsOneWidget);
      expect(find.text('1'), findsNothing);

      // Ketuk kerikil pertama langsung -> 1 terhitung (belum 2 atau 3).
      await tester.tap(find.text('🪨').first);
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('1 / 3'), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
      expect(find.text('2'), findsNothing);

      // Ketuk tombol aksi -> 2 terhitung.
      await tester.tap(find.text('Hitung kerikil'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('2 / 3'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('3'), findsNothing);

      // Ketuk kerikil ketiga -> 3/3 tuntas!
      await tester.tap(find.text('🪨').last);
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('3 / 3'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);

      // Ketuk lagi setelah tuntas -> ulang ke 0/3 agar ada umpan balik visual jelas.
      await tester.tap(find.text('Hitung kerikil'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('0 / 3'), findsOneWidget);
      expect(find.text('1'), findsNothing);
    },
  );

  testWidgets(
    'pola 1-langkah (PapanNilaiTempat ikatPuluhan) berganti maju & bisa diulang saat diketuk lagi',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(420, 860));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          theme: NumiTema.terang,
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: PanggungPenjelasanInteraktif(
                langkah: daftarLangkahKenalan['T02']![0],
                fase: Fase.a,
                mode: ModePenjelasanInteraktif.kenalan,
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 120));

      expect(find.text('1 Batang Puluhan (10)'), findsNothing);

      // Ketukan 1 -> terikat menjadi 1 Batang Puluhan (10).
      await tester.tap(find.text('Ikat 10 kelapa'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('1 Batang Puluhan (10)'), findsOneWidget);

      // Ketukan 2 -> kembali ke 10 kelapa lepas agar anak bisa mengulang perbandingan!
      await tester.tap(find.text('Ikat 10 kelapa'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('1 Batang Puluhan (10)'), findsNothing);
    },
  );

  testWidgets(
    'pola 2-langkah (PapanPecahan samakanLaluGabung) berjalan tahap 1 -> tahap 2 -> ulang 0',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(420, 860));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final statusLog = <bool>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: NumiTema.terang,
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: PanggungPenjelasanInteraktif(
                langkah: daftarLangkahKenalan['T11']![1],
                fase: Fase.c,
                mode: ModePenjelasanInteraktif.kenalan,
                onStatusTuntas: statusLog.add,
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 120));

      final aksi = daftarLangkahKenalan['T11']![1].labelAksi!;
      // Ketukan 1 -> samakan penyebut (belum tuntas).
      await tester.tap(find.text(aksi));
      await tester.pump(const Duration(milliseconds: 300));
      expect(statusLog, [false]);

      // Ketukan 2 -> gabung (tuntas!).
      await tester.tap(find.text(aksi));
      await tester.pump(const Duration(milliseconds: 300));
      expect(statusLog, [false, true]);

      // Ketukan 3 -> ulang ke awal (false).
      await tester.tap(find.text(aksi));
      await tester.pump(const Duration(milliseconds: 300));
      expect(statusLog, [false, true, false]);
      expect(tester.takeException(), isNull);
    },
  );
}
