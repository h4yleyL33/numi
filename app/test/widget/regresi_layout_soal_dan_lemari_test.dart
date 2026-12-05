import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:numi/core/theme/app_theme.dart';
import 'package:numi/core/widgets/teks_matematika.dart';
import 'package:numi/data/models/data_belajar.dart';
import 'package:numi/data/models/siswa.dart';
import 'package:numi/data/models/soal.dart';
import 'package:numi/data/repositories/preferensi_petualangan_repository.dart';
import 'package:numi/features/mascot/numi_interactive_25d_rig.dart';
import 'package:numi/features/quiz/tampilan_soal.dart';
import 'package:numi/features/skill_map/skill_map_screen.dart';
import 'package:numi/features/wardrobe/lemari_petualang_screen.dart';
import 'package:numi/state/numi_controller.dart';
import 'package:numi/state/preferensi_petualangan_controller.dart';

import '../state/numi_controller_test.dart' show RepositoryMemori;

void main() {
  testWidgets(
    'seretKeKotak deret angka (7 8 ☐ 10) sejajar horizontal satu baris & kartu seret kompak',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      const soal = Soal(
        id: 'T01-urutan-7',
        topikId: 'T01',
        jenis: JenisSoal.seretKeKotak,
        tingkat: 1,
        pertanyaan: 'Bilangan berapa yang hilang?',
        kalimat: '7 8 ☐ 10',
        pilihan: ['8', '9', '10', '11'],
        jawabanBenar: '9',
        penjelasan: 'Bilangannya naik satu-satu: 7, 8, 9, 10.',
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: NumiTema.terang,
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: TampilanSoal(soal: soal, onPilih: (_) {}),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final pos7 = tester.getCenter(find.text('7'));
      final pos8 = tester.getCenter(find.text('8').first);
      final posKotak = tester.getCenter(find.byType(KotakKosong));
      final pos10 = tester.getCenter(find.text('10').first);
      final lebarKotak = tester.getSize(find.byType(KotakKosong)).width;

      // KotakKosong wajib kompak (tidak melebar 100% kartu) sehingga 7, 8, [?], 10 satu baris.
      expect(lebarKotak, lessThan(120));
      expect((pos7.dy - pos8.dy).abs(), lessThan(8));
      expect((pos8.dy - posKotak.dy).abs(), lessThan(12));
      expect((posKotak.dy - pos10.dy).abs(), lessThan(12));
      expect(pos7.dx, lessThan(pos8.dx));
      expect(pos8.dx, lessThan(posKotak.dx));
      expect(posKotak.dx, lessThan(pos10.dx));

      // Pemisah koma tampil jelas di antara token deret agar "7 8" tidak terbaca "78".
      expect(find.text(','), findsNWidgets(3));

      // Seluruh 4 kartu seret di bawah bersifat kompak (tidak membentang penuh 350 dp).
      final kartuSeret = tester.widgetList<Draggable<String>>(
        find.byType(Draggable<String>),
      );
      expect(kartuSeret.length, 4);
      for (final d in find.byType(Draggable<String>).evaluate()) {
        final box = d.renderObject as RenderBox;
        expect(box.size.width, lessThan(120));
      }
    },
  );

  testWidgets(
    'bandingkan (4 ☐ 8) menempatkan angka dan kotak tanda sejajar satu baris tanpa koma',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      const soal = Soal(
        id: 'T01-banding-4-8',
        topikId: 'T01',
        jenis: JenisSoal.bandingkan,
        tingkat: 1,
        pertanyaan: 'Pilih tanda yang tepat.',
        kalimat: '4 ☐ 8',
        pilihan: ['<', '=', '>'],
        jawabanBenar: '<',
        penjelasan: '4 lebih kecil dari 8.',
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: NumiTema.terang,
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: TampilanSoal(soal: soal, onPilih: (_) {}),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final pos4 = tester.getCenter(find.text('4'));
      final posKotak = tester.getCenter(find.byType(KotakKosong));
      final pos8 = tester.getCenter(find.text('8'));
      final lebarKotak = tester.getSize(find.byType(KotakKosong)).width;

      expect(lebarKotak, lessThan(120));
      expect((pos4.dy - posKotak.dy).abs(), lessThan(12));
      expect((posKotak.dy - pos8.dy).abs(), lessThan(12));
      expect(pos4.dx, lessThan(posKotak.dx));
      expect(posKotak.dx, lessThan(pos8.dx));
      expect(find.text(','), findsNothing);
    },
  );

  testWidgets(
    'ketuk ganti kostum berulang cepat di Lemari Petualang tidak membuat Numi terbang melewati batas',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      NumiInteractive25DRig.debugLastRenderedJumpY = 0.0;
      final awal = DataBelajar(
        siswa: Siswa(
          id: 'regresi-yo',
          nama: 'Yo',
          kelas: 5,
          dibuatPada: DateTime(2026, 12, 5),
        ),
      );
      final repo = RepositoryMemori()..tersimpan = awal;
      final prefRepo = MemoriPreferensiPetualanganRepository();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            repositoryProvider.overrideWithValue(repo),
            dataAwalProvider.overrideWithValue(awal),
            preferensiPetualanganRepositoryProvider.overrideWithValue(prefRepo),
          ],
          child: MaterialApp(
            theme: NumiTema.terang,
            home: const LemariPetualangScreen(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      // Gulir daftar koleksi sampai chip "Topi Bintang" terlihat.
      await tester.scrollUntilVisible(
        find.text('Topi Bintang'),
        120,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump(const Duration(milliseconds: 100));

      var puncakJumpY = 0.0;
      // Spam ketuk 15 kali perlengkapan tiap 60 ms saat Numi masih di udara!
      for (var i = 0; i < 15; i++) {
        await tester.tap(find.text('Topi Bintang'));
        await tester.pump(const Duration(milliseconds: 60));
        if (NumiInteractive25DRig.debugLastRenderedJumpY > puncakJumpY) {
          puncakJumpY = NumiInteractive25DRig.debugLastRenderedJumpY;
        }
      }
      for (var i = 0; i < 15; i++) {
        await tester.pump(const Duration(milliseconds: 40));
        if (NumiInteractive25DRig.debugLastRenderedJumpY > puncakJumpY) {
          puncakJumpY = NumiInteractive25DRig.debugLastRenderedJumpY;
        }
      }

      // Numi tetap melompat ceria (> 10 unit), tetapi TIDAK PERNAH melampaui plafon 48 unit.
      expect(puncakJumpY, greaterThan(10.0));
      expect(puncakJumpY, lessThanOrEqualTo(48.0));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'peta Samudra Angka memakai ClampingScrollPhysics & latar penyambung tepi agar tidak bocor saat mentok',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final awal = DataBelajar(
        siswa: Siswa(
          id: 'regresi-peta',
          nama: 'Yo',
          kelas: 5,
          dibuatPada: DateTime(2026, 12, 5),
        ),
      );
      final repo = RepositoryMemori()..tersimpan = awal;
      final prefRepo = MemoriPreferensiPetualanganRepository();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            repositoryProvider.overrideWithValue(repo),
            dataAwalProvider.overrideWithValue(awal),
            preferensiPetualanganRepositoryProvider.overrideWithValue(prefRepo),
          ],
          child: MaterialApp(
            theme: NumiTema.terang,
            home: const Scaffold(body: SkillMapScreen()),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byKey(const ValueKey('latar-penyambung-peta')), findsOneWidget);
      final scrollView = tester.widget<SingleChildScrollView>(
        find.byType(SingleChildScrollView),
      );
      expect(scrollView.physics, isA<ClampingScrollPhysics>());
    },
  );
}
