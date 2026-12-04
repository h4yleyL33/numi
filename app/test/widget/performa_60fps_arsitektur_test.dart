import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:numi/core/theme/app_theme.dart';
import 'package:numi/core/widgets/latar_samudra_hidup.dart';
import 'package:numi/data/content/daftar_topik.dart';
import 'package:numi/data/models/bukti_skill.dart';
import 'package:numi/data/models/catatan_belajar.dart';
import 'package:numi/data/models/data_belajar.dart';
import 'package:numi/data/models/siswa.dart';
import 'package:numi/features/home/home_shell.dart';
import 'package:numi/features/mascot/numi_mascot_contract.dart';
import 'package:numi/features/mascot/numi_mascot_stage.dart';
import 'package:numi/features/skill_map/peta_kepulauan_25d.dart';
import 'package:numi/features/skill_map/skill_map_screen.dart';
import 'package:numi/state/numi_controller.dart';

import '../state/numi_controller_test.dart' show RepositoryMemori;

void main() {
  test(
    'LatarLautStatisPetaPainter hanya repaint bila geometri/status berubah, bukan saat ombak berjalan',
    () {
      const titik = [Offset(100, 100), Offset(220, 240)];
      const terbuka = [true, false];

      final a = LatarLautStatisPetaPainter(
        titikPulau: titik,
        terbuka: terbuka,
        horizontal: false,
        lebarPulau: 180,
      );
      final b = LatarLautStatisPetaPainter(
        titikPulau: const [Offset(100, 100), Offset(220, 240)],
        terbuka: const [true, false],
        horizontal: false,
        lebarPulau: 180,
      );
      final berubahTerbuka = LatarLautStatisPetaPainter(
        titikPulau: titik,
        terbuka: const [true, true],
        horizontal: false,
        lebarPulau: 180,
      );

      expect(a.shouldRepaint(b), isFalse);
      expect(a.shouldRepaint(berubahTerbuka), isTrue);

      final animA = LatarLautAnimasiPetaPainter(
        horizontal: false,
        faseOmbak: 0.1,
      );
      final animB = LatarLautAnimasiPetaPainter(
        horizontal: false,
        faseOmbak: 0.2,
      );
      expect(animA.shouldRepaint(animB), isTrue);
    },
  );

  test(
    'PelukisLatarStatisPulau terpisah dari fase animasi ambient & shouldRepaint == false saat statis',
    () {
      const statisA = PelukisLatarStatisPulau(
        wilayah: WilayahSamudra.telukPagi,
        topikId: 'T01',
        parallaxX: 0.0,
        mercusuarMenyala: false,
      );
      const statisB = PelukisLatarStatisPulau(
        wilayah: WilayahSamudra.telukPagi,
        topikId: 'T01',
        parallaxX: 0.0,
        mercusuarMenyala: false,
      );
      const statisNyala = PelukisLatarStatisPulau(
        wilayah: WilayahSamudra.telukPagi,
        topikId: 'T01',
        parallaxX: 0.0,
        mercusuarMenyala: true,
      );

      expect(statisA.shouldRepaint(statisB), isFalse);
      expect(statisA.shouldRepaint(statisNyala), isTrue);
    },
  );

  testWidgets(
    'Samudra Angka memisahkan lapisan peta statis vs animasi dan hanya 1 Pulau rekomendasi yang berdenyut',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(420, 880));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final data = DataBelajar(
        siswa: Siswa(
          id: 'perf-1',
          nama: 'Nadia',
          kelas: 1,
          dibuatPada: DateTime(2026, 12, 4),
        ),
        aksesMateri: const {
          'T01': AksesMateri(topikId: 'T01', terbuka: true, alasan: 'Terbuka'),
        },
      );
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
      await tester.pump(const Duration(milliseconds: 800));

      // Pastikan LatarLautStatisPetaPainter dan LatarLautAnimasiPetaPainter keduanya terpasang terpisah.
      final customPaints = tester.widgetList<CustomPaint>(
        find.byType(CustomPaint),
      );
      expect(
        customPaints.where((cp) => cp.painter is LatarLautStatisPetaPainter),
        hasLength(1),
      );
      expect(
        customPaints.where((cp) => cp.painter is LatarLautAnimasiPetaPainter),
        hasLength(1),
      );

      // Pastikan hanya tepat 1 dari 12 PulauTopik yang direkomendasikan & menjalankan denyut.
      final pulauList = tester
          .widgetList<PulauTopik>(find.byType(PulauTopik))
          .toList();
      expect(pulauList, hasLength(12));
      expect(pulauList.where((p) => p.direkomendasikan), hasLength(1));

      // Identitas widget PulauTopik (instance) tidak berubah walau 10 frame animasi ombak melaju!
      final pulauSebelum = pulauList.toList();
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 32));
      }
      final pulauSesudah = tester
          .widgetList<PulauTopik>(find.byType(PulauTopik))
          .toList();
      for (var i = 0; i < 12; i++) {
        expect(identical(pulauSebelum[i], pulauSesudah[i]), isTrue);
      }
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'LatarSamudraHidup merender 2 lapisan terpisah (statis + ambient) untuk seluruh 12 Pulau & samudra umum',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(420, 840));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      for (final topikId in <String?>[null, ...daftarTopik.map((t) => t.id)]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: NumiTema.terang,
            home: Scaffold(
              body: LatarSamudraHidup(
                topikId: topikId,
                mercusuarMenyala: topikId == 'T01' || topikId == 'T12',
                child: const SizedBox.expand(),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 120));

        final customPaints = tester.widgetList<CustomPaint>(
          find.byType(CustomPaint),
        );
        expect(
          customPaints.where((cp) => cp.painter is PelukisLatarStatisPulau),
          hasLength(1),
          reason: 'Lapisan statis wajib ada untuk $topikId',
        );
        expect(
          customPaints.where((cp) => cp.painter is PelukisLapisanAmbientPulau),
          hasLength(1),
          reason: 'Lapisan ambient wajib ada untuk $topikId',
        );
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets(
    'NumiMascotStage (radial gradient tanpa MaskFilter.blur) merender 7 ekspresi & loncat tanpa error',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 360));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      for (final ekspresi in EkspresiNumi.values) {
        await tester.pumpWidget(
          MaterialApp(
            theme: NumiTema.terang,
            home: Scaffold(
              body: Center(
                child: SizedBox(
                  width: 220,
                  height: 220,
                  child: NumiMascotStage(
                    ekspresi: ekspresi,
                    lemari: const NumiWardrobeState(
                      tema: TemaPakaian.lautanBintang,
                      pakaiLenteraPijar: true,
                      pakaiRanselPeta: true,
                      pakaiTopiBintang: true,
                    ),
                    jumpTriggerEpoch: ekspresi.index,
                    config: const NumiStageConfig(intensitasPijar: 1.0),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 220));
        expect(tester.takeException(), isNull, reason: ekspresi.name);
      }
    },
  );

  testWidgets(
    'PulauIsometrik25D memisahkan daratan statis dan cincin sorot tanpa error untuk 12 Pulau',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(300, 240));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      for (final topik in daftarTopik) {
        await tester.pumpWidget(
          MaterialApp(
            theme: NumiTema.terang,
            home: Scaffold(
              body: Center(
                child: PulauIsometrik25D(
                  topikId: topik.id,
                  status: StatusTopik.mastered,
                  direkomendasikan: topik.id == 'T01',
                  denyut: 0.4,
                  kilauBaru: topik.id == 'T01' ? 0.5 : 0.0,
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 50));
        expect(tester.takeException(), isNull, reason: topik.id);
      }
    },
  );
}
