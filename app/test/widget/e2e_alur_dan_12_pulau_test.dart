import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:numi/core/theme/app_theme.dart';
import 'package:numi/data/content/daftar_lesson.dart';
import 'package:numi/data/content/daftar_topik.dart';
import 'package:numi/data/models/bukti_skill.dart';
import 'package:numi/data/models/catatan_belajar.dart';
import 'package:numi/data/models/data_belajar.dart';
import 'package:numi/data/models/siswa.dart';
import 'package:numi/data/repositories/preferensi_petualangan_repository.dart';
import 'package:numi/features/adventure/daftar_intro_pulau.dart';
import 'package:numi/features/adventure/panggung_intro_pulau.dart';
import 'package:numi/features/home/home_shell.dart';
import 'package:numi/features/interactive/panggung_penjelasan_interaktif.dart';
import 'package:numi/features/lesson/lesson_screen.dart';
import 'package:numi/features/mastery/mastery_screen.dart';
import 'package:numi/features/progress/progress_screen.dart';
import 'package:numi/features/quiz/pemutar_soal.dart';
import 'package:numi/features/skill_map/skill_map_screen.dart';
import 'package:numi/features/skill_map/topik_sheet.dart';
import 'package:numi/features/wardrobe/lemari_petualang_screen.dart';
import 'package:numi/state/numi_controller.dart';
import 'package:numi/state/preferensi_petualangan_controller.dart';

import '../state/numi_controller_test.dart' show RepositoryMemori;

void main() {
  final waktu = DateTime(2026, 12, 4, 10);

  DataBelajar buatDataAwal({
    int kelas = 1,
    Map<String, LessonProgress> progresLesson = const {},
  }) => DataBelajar(
    siswa: Siswa(
      id: 'e2e-anak',
      nama: 'Bima',
      kelas: kelas,
      dibuatPada: waktu,
    ),
    aksesMateri: {
      for (final t in daftarTopik)
        t.id: AksesMateri(
          topikId: t.id,
          terbuka: t.id == 'T01',
          alasan: t.id == 'T01' ? 'Terbuka' : 'Terkunci',
        ),
    },
    progresLesson: progresLesson,
  );

  testWidgets(
    'E2E alur utama: Samudra Angka -> TopikSheet -> Intro Pulau -> Kenalan 3 langkah -> Soal -> Lemari -> Progres',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(420, 880));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final data = buatDataAwal();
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
      await tester.pump(const Duration(milliseconds: 500));

      // 1. Buka TopikSheet Pulau Kerikil (T01) dari peta Samudra Angka.
      final pulauT01 = find.widgetWithText(PulauTopik, 'Pulau Kerikil');
      await tester.ensureVisible(pulauT01);
      await tester.pump(const Duration(milliseconds: 150));
      await tester.tap(pulauT01);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      expect(find.byType(TopikSheet), findsOneWidget);

      // 2. Masuk MAIN · Kenalan -> Intro Pulau (2 ketukan) -> Mulai!
      await tester.tap(find.text('MAIN · Kenalan'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 550));
      expect(find.byType(PanggungIntroPulau), findsOneWidget);
      expect(find.textContaining('Halo Bima!'), findsOneWidget);

      await tester.tap(find.text('Lanjut'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Mulai!'), findsOneWidget);

      await tester.tap(find.text('Mulai!'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(LessonScreen), findsOneWidget);

      // 3. Jalani seluruh 3 langkah Kenalan T01 (termasuk hitung kerikil 1-2-3!).
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.text('Hitung kerikil'));
        await tester.pump(const Duration(milliseconds: 150));
      }
      expect(find.text('3 / 3'), findsOneWidget);
      await tester.tap(find.text('Lanjut'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      // Langkah 2 -> ketuk Bandingkan -> Lanjut.
      await tester.tap(find.text('Bandingkan'));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.text('Lanjut'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      // Langkah 3 -> ketuk Ayo latihan! -> masuk PemutarSoal!
      await tester.tap(find.text('Ayo latihan!'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(PemutarSoal), findsOneWidget);

      // Keluar dari PemutarSoal kembali ke Samudra Angka.
      await tester.tap(find.byTooltip('Keluar'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      expect(find.byType(SkillMapScreen), findsOneWidget);

      // 4. Buka Lemari Petualang dan kembali.
      await tester.tap(find.text('Lemari'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      expect(find.byType(LemariPetualangScreen), findsOneWidget);
      await tester.tap(find.byTooltip('Kembali ke peta'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      expect(find.byType(SkillMapScreen), findsOneWidget);

      // 5. Buka Progres dan kembali.
      await tester.tap(find.text('Progres'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      expect(find.byType(ProgressScreen), findsOneWidget);
      await tester.tap(find.byTooltip('Kembali ke peta'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      expect(find.byType(SkillMapScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'E2E jalur Mastery (Mercusuar) lewat TopikSheet membuka MasteryScreen tanpa error',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(420, 880));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final lessonsT01 = lessonUntuk('T01');
      final data = buatDataAwal(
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
      );
      final repo = RepositoryMemori()..tersimpan = data;
      final prefRepo = MemoriPreferensiPetualanganRepository();
      await prefRepo.simpan(
        'e2e-anak',
        const PreferensiPetualangan(introPulauDitonton: {'T01'}),
      );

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
      await tester.pump(const Duration(milliseconds: 500));

      final pulauT01 = find.widgetWithText(PulauTopik, 'Pulau Kerikil');
      await tester.ensureVisible(pulauT01);
      await tester.pump(const Duration(milliseconds: 150));
      await tester.tap(pulauT01);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      expect(find.text('NYALAKAN MERCUSUAR'), findsOneWidget);

      await tester.tap(find.text('NYALAKAN MERCUSUAR'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 550));
      expect(find.byType(MasteryScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Smoke 12 Pulau (T01-T12) pada Intro Pulau di Portrait (390x844) & Landscape (1280x720) nol overflow',
    (tester) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));

      for (final ukuran in const [Size(390, 844), Size(1280, 720)]) {
        await tester.binding.setSurfaceSize(ukuran);
        for (final topik in daftarTopik) {
          var selesai = 0;
          await tester.pumpWidget(
            MaterialApp(
              theme: NumiTema.terang,
              home: PanggungIntroPulau(
                spec: introPulauUntuk(topik.id),
                namaPanggilan: 'Bima',
                fase: topik.fase,
                onSelesai: () => selesai++,
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 150));
          expect(
            tester.takeException(),
            isNull,
            reason: 'Intro ${topik.id} beat 1 gagal di $ukuran',
          );

          await tester.tap(find.text('Lanjut'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 280));
          expect(find.text('Mulai!'), findsOneWidget);
          expect(
            tester.takeException(),
            isNull,
            reason: 'Intro ${topik.id} beat 2 gagal di $ukuran',
          );

          await tester.tap(find.text('Mulai!'));
          await tester.pump();
          expect(selesai, 1, reason: 'onSelesai ${topik.id} di $ukuran');
        }
      }
    },
  );

  testWidgets(
    'Smoke 12 Pulau (T01-T12) pada LessonScreen Kenalan di Portrait (390x844) & Landscape (1280x720) nol overflow',
    (tester) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));

      for (final ukuran in const [Size(390, 844), Size(1280, 720)]) {
        await tester.binding.setSurfaceSize(ukuran);
        for (final topik in daftarTopik) {
          final kenalan = lessonUntuk(topik.id).first;
          final data = buatDataAwal();
          final repo = RepositoryMemori()..tersimpan = data;

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                repositoryProvider.overrideWithValue(repo),
                dataAwalProvider.overrideWithValue(data),
              ],
              child: MaterialApp(
                theme: NumiTema.terang,
                home: LessonScreen(
                  key: ValueKey('${topik.id}-$ukuran'),
                  lesson: kenalan,
                ),
              ),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 300));

          expect(
            find.byType(PanggungPenjelasanInteraktif),
            findsOneWidget,
            reason: 'Kenalan ${topik.id} di $ukuran',
          );
          expect(
            tester.takeException(),
            isNull,
            reason: 'Kenalan ${topik.id} langkah 1 gagal di $ukuran',
          );

          // Pastikan tombol Lanjut melaju hingga Ayo latihan! tanpa overflow.
          for (var step = 0; step < 2; step++) {
            await tester.tap(find.text('Lanjut'));
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 280));
            expect(
              tester.takeException(),
              isNull,
              reason: 'Kenalan ${topik.id} langkah ${step + 2} di $ukuran',
            );
          }
          expect(
            find.text('Ayo latihan!'),
            findsOneWidget,
            reason: 'Tombol akhir Kenalan ${topik.id} di $ukuran',
          );
        }
      }
    },
  );

  testWidgets(
    'HomeShell yang di-dispose cepat (<700ms) tidak membocorkan timer & ProgressScreen aman saat disableAnimations',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final data = buatDataAwal();
      final repo = RepositoryMemori()..tersimpan = data;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            repositoryProvider.overrideWithValue(repo),
            dataAwalProvider.overrideWithValue(data),
          ],
          child: MaterialApp(theme: NumiTema.terang, home: const HomeShell()),
        ),
      );
      // Dispose cepat sebelum timer sapaan 700ms sempat jalan -> tidak boleh ada Pending timers!
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            repositoryProvider.overrideWithValue(repo),
            dataAwalProvider.overrideWithValue(data),
          ],
          child: MediaQuery(
            data: const MediaQueryData(
              size: Size(1280, 720),
              disableAnimations: true,
            ),
            child: MaterialApp(
              theme: NumiTema.terang,
              home: const ProgressScreen(),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byType(ProgressScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
