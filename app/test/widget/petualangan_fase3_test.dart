import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:numi/core/theme/app_theme.dart';
import 'package:numi/data/content/daftar_topik.dart';
import 'package:numi/data/models/bukti_skill.dart';
import 'package:numi/data/models/catatan_belajar.dart';
import 'package:numi/data/models/data_belajar.dart';
import 'package:numi/data/models/siswa.dart';
import 'package:numi/data/models/topik.dart';
import 'package:numi/data/repositories/preferensi_petualangan_repository.dart';
import 'package:numi/domain/learning_path_service.dart';
import 'package:numi/features/adventure/daftar_intro_pulau.dart';
import 'package:numi/features/adventure/panggung_intro_pulau.dart';
import 'package:numi/features/adventure/perayaan_peta_tertunda.dart';
import 'package:numi/features/home/home_shell.dart';
import 'package:numi/features/skill_map/peta_kepulauan_25d.dart';
import 'package:numi/state/numi_controller.dart';
import 'package:numi/state/preferensi_petualangan_controller.dart';

import '../state/numi_controller_test.dart' show RepositoryMemori;

void main() {
  final waktu = DateTime(2026, 12, 4, 10);

  test(
    'daftarIntroPulau lengkap 12 Pulau x 2 ketukan sesuai batas kata per Fase',
    () {
      expect(daftarIntroPulau.length, 12);
      final semuaKunci = <String>{};
      for (final topik in daftarTopik) {
        final spec = introPulauUntuk(topik.id);
        expect(spec.topikId, topik.id);
        expect(spec.langkah.length, 2);
        expect(spec.langkah.first.teksLayarTemplate, contains('{nama}'));
        for (final langkah in spec.langkah) {
          expect(semuaKunci.add(langkah.kunciAudioOgg), isTrue);
          final kata = langkah
              .teksUntuk('Raka')
              .trim()
              .split(RegExp(r'\s+'))
              .length;
          if (topik.fase == Fase.a) {
            expect(kata, lessThanOrEqualTo(10), reason: '${topik.id}: $kata');
          } else {
            expect(kata, lessThanOrEqualTo(16), reason: '${topik.id}: $kata');
          }
        }
      }
      expect(semuaKunci.length, 24);
    },
  );

  test(
    'LearningPathService memprioritaskan jangkar kelas ke atas & mode Jelajah Ulang 12/12',
    () {
      final path = LearningPathService(daftarTopik);

      // Siswa kelas 5 dengan semua pulau terbuka belum diuji -> mulai dari T10!
      final kelas5 = DataBelajar(
        siswa: Siswa(id: 'k5', nama: 'Budi', kelas: 5, dibuatPada: waktu),
        aksesMateri: {
          for (final t in daftarTopik)
            t.id: AksesMateri(topikId: t.id, terbuka: true, alasan: 'Terbuka'),
        },
      );
      final rek5 = path.rekomendasi(kelas5);
      expect(rek5, isNotNull);
      expect(rek5!.topik.id, 'T10');
      expect(rek5.jelajahUlang, isFalse);

      // Semua 12/12 Mercusuar menyala -> mode Jelajah Ulang!
      final semuaMastered = DataBelajar(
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
      final rekPenuh = path.rekomendasi(semuaMastered);
      expect(rekPenuh, isNotNull);
      expect(rekPenuh!.jelajahUlang, isTrue);
      expect(rekPenuh.sublabelMisi, contains('Jelajah Ulang'));
    },
  );

  testWidgets(
    'PanggungIntroPulau menampilkan nama, 2 ketukan, dan tombol Lewati aktif detik ke-0',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(420, 860));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      var selesai = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: NumiTema.terang,
          home: PanggungIntroPulau(
            spec: introPulauUntuk('T01'),
            namaPanggilan: 'Raka',
            fase: Fase.a,
            onSelesai: () => selesai++,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.textContaining('Halo Raka!'), findsOneWidget);
      expect(find.text('Lewati'), findsOneWidget);
      expect(find.text('Lanjut'), findsOneWidget);

      await tester.tap(find.text('Lanjut'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Mulai!'), findsOneWidget);

      await tester.tap(find.text('Mulai!'));
      await tester.pump();
      expect(selesai, 1);

      // Uji Lewati detik ke-0
      var dilewati = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: NumiTema.terang,
          home: PanggungIntroPulau(
            spec: introPulauUntuk('T05'),
            namaPanggilan: 'Sari',
            fase: Fase.a,
            onSelesai: () => dilewati++,
          ),
        ),
      );
      await tester.pump();
      await tester.tap(find.text('Lewati'));
      await tester.pump();
      expect(dilewati, 1);
    },
  );

  testWidgets(
    'HomeShell memakai 1 tombol MAIN + 2 tombol sudut atas & PerayaanPetaTertunda non-blocking',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(420, 880));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final data = DataBelajar(
        siswa: Siswa(id: 'anak-1', nama: 'Sari', kelas: 2, dibuatPada: waktu),
        aksesMateri: {
          'T01': const AksesMateri(
            topikId: 'T01',
            terbuka: true,
            alasan: 'Terbuka',
          ),
          'T02': const AksesMateri(
            topikId: 'T02',
            terbuka: true,
            alasan: 'Terbuka',
          ),
        },
        progresLesson: {
          'T01-L1': LessonProgress(
            lessonId: 'T01-L1',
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
      await tester.pump(const Duration(milliseconds: 300));

      // Tanpa NavigationBar & NavigationRail!
      expect(find.byType(NavigationBar), findsNothing);
      expect(find.byType(NavigationRail), findsNothing);
      expect(find.text('MAIN'), findsOneWidget);
      expect(find.text('Progres'), findsOneWidget);
      expect(find.text('Lemari'), findsOneWidget);

      // Jadwalkan PerayaanPetaTertunda dan pastikan peta tetap responsif.
      final container = ProviderScope.containerOf(
        tester.element(find.byType(HomeShell)),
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
      // Ketuk Lemari saat sekuens peta berjalan -> non-blocking langsung buka!
      await tester.tap(find.text('Lemari'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Lemari Petualang'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Samudra Angka merender 12 PulauIsometrik25D: vertikal di Portrait & horizontal di Landscape',
    (tester) async {
      // Portrait -> gulir vertikal
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(theme: NumiTema.terang, home: const HomeShell()),
        ),
      );
      await tester.pump(const Duration(milliseconds: 800));
      expect(find.byType(PulauIsometrik25D), findsNWidgets(12));
      final scrollPortrait = tester.widget<SingleChildScrollView>(
        find.byType(SingleChildScrollView).first,
      );
      expect(scrollPortrait.scrollDirection, Axis.vertical);
      expect(tester.takeException(), isNull);

      // Landscape -> otomatis pindah ke gulir horizontal!
      await tester.binding.setSurfaceSize(const Size(844, 390));
      await tester.pump(const Duration(milliseconds: 400));
      final scrollLandscape = tester.widget<SingleChildScrollView>(
        find.byType(SingleChildScrollView).first,
      );
      expect(scrollLandscape.scrollDirection, Axis.horizontal);
      expect(find.text('MAIN'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
