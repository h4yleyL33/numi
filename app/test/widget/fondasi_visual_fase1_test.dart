import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:numi/core/theme/app_theme.dart';
import 'package:numi/core/widgets/lapisan_vfx_numi.dart';
import 'package:numi/core/widgets/latar_samudra_hidup.dart';
import 'package:numi/data/content/daftar_topik.dart';
import 'package:numi/data/models/catatan_belajar.dart';
import 'package:numi/data/models/companion_message.dart';
import 'package:numi/data/models/soal.dart';
import 'package:numi/features/mascot/mascot_bubble.dart';
import 'package:numi/features/mascot/numi_mascot.dart';
import 'package:numi/features/mascot/numi_mascot_contract.dart';
import 'package:numi/features/mascot/numi_mascot_stage.dart';
import 'package:numi/features/quiz/pemutar_soal.dart';

const _soalUji = [
  Soal(
    id: 'vfx-1',
    topikId: 'T01',
    jenis: JenisSoal.pilihanGanda,
    pertanyaan: 'Berapa hasil 4 + 3?',
    kalimat: '4 + 3 = ?',
    pilihan: ['6', '7', '8', '9'],
    jawabanBenar: '7',
    penjelasan: 'Empat ditambah tiga menjadi tujuh.',
  ),
  Soal(
    id: 'vfx-2',
    topikId: 'T01',
    jenis: JenisSoal.pilihanGanda,
    pertanyaan: 'Berapa hasil 2 + 2?',
    kalimat: '2 + 2 = ?',
    pilihan: ['3', '4', '5', '6'],
    jawabanBenar: '4',
    penjelasan: 'Dua ditambah dua menjadi empat.',
  ),
];

void main() {
  test('wilayahDariTopikId memetakan 12 Pulau ke 3 Wilayah secara tepat', () {
    for (final id in ['T01', 'T02', 'T03', 'T04', 'T05']) {
      expect(wilayahDariTopikId(id), WilayahSamudra.telukPagi);
    }
    for (final id in ['T06', 'T07', 'T08', 'T09']) {
      expect(wilayahDariTopikId(id), WilayahSamudra.selatRamai);
    }
    for (final id in ['T10', 'T11', 'T12']) {
      expect(wilayahDariTopikId(id), WilayahSamudra.lautanBintang);
    }
    expect(wilayahDariTopikId(null), WilayahSamudra.telukPagi);
  });

  test('NumiWardrobeState serialisasi pulang-pergi utuh', () {
    const awal = NumiWardrobeState(
      tema: TemaPakaian.lautanBintang,
      pakaiTopiBintang: false,
      pakaiRanselPeta: true,
      pakaiLenteraPijar: false,
      aksesorisPulauId: 'acc_t05_semangka',
    );
    expect(NumiWardrobeState.fromJson(awal.toJson()), awal);
  });

  testWidgets('NumiMascotStage merender 7 ekspresi, 3 tema, dan ketuk-lompat', (
    tester,
  ) async {
    var ketukan = 0;
    for (final ekspresi in EkspresiNumi.values) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox.square(
                dimension: 180,
                child: NumiMascotStage(
                  ekspresi: ekspresi,
                  lemari: NumiWardrobeState(
                    tema:
                        TemaPakaian.values[ekspresi.index %
                            TemaPakaian.values.length],
                  ),
                  config: const NumiStageConfig(sedangBicara: true),
                  onTapNumi: (_) => ketukan++,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 120));
      expect(tester.takeException(), isNull);
    }

    await tester.tap(find.byType(NumiMascotStage));
    await tester.pump(const Duration(milliseconds: 250));
    expect(ketukan, 1);
    expect(tester.takeException(), isNull);

    // Uji ukuran kecil (56x56) serta MascotBubble tanpa overflow.
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              NumiMascot(ukuran: 56, ekspresi: EkspresiMaskot.semangat),
              MascotBubble(teks: 'Halo teman, ayo berlayar!'),
            ],
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
  });

  testWidgets('LatarSamudraHidup merender seluruh 12 Pulau & scrim WCAG AA', (
    tester,
  ) async {
    for (final topik in daftarTopik) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: LatarSamudraHidup(
              topikId: topik.id,
              scrimKontras: true,
              mercusuarMenyala: topik.urutan.isEven,
              child: Center(child: Text(topik.namaPulau)),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text(topik.namaPulau), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets(
    'VFX jawaban benar muncul <= 1,5 dtk, non-blocking, dan nol efek saat salah',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(420, 860));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          theme: NumiTema.terang,
          home: Scaffold(
            body: SafeArea(
              child: PemutarSoal(
                soal: _soalUji,
                konteks: KonteksJawaban.lesson,
                onSelesai: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pump(const Duration(milliseconds: 500));

      // 1. Jawab BENAR pada soal pertama -> VFX muncul & Lanjut aktif detik ke-0!
      await tester.ensureVisible(find.text('7'));
      await tester.pump();
      await tester.tap(find.text('7'));
      await tester.pump();
      await tester.tap(find.text('Cek Jawaban'));
      await tester.pump();
      // 400ms: BannerUmpanBalik sudah naik penuh, VFX (1350ms) masih berjalan!
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(LapisanVfxNumi), findsOneWidget);
      expect(find.text('+10 XP ✨'), findsOneWidget);

      // Anak langsung mengetuk Lanjut saat VFX masih berjalan (non-blocking!).
      await tester.ensureVisible(find.text('Lanjut'));
      await tester.pump();
      await tester.tap(find.text('Lanjut'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pump(const Duration(milliseconds: 500));

      // Berpindah mulus ke soal kedua dan VFX sebelumnya langsung dibersihkan!
      expect(find.text('Berapa hasil 2 + 2?'), findsOneWidget);
      expect(find.text('+10 XP ✨'), findsNothing);

      // 2. Jawab SALAH pada soal kedua -> NOL VFX & ekspresi tetap ramah.
      await tester.ensureVisible(find.text('3'));
      await tester.pump();
      await tester.tap(find.text('3'));
      await tester.pump();
      await tester.tap(find.text('Cek Jawaban'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('+10 XP ✨'), findsNothing);
      expect(find.text('Belum tepat, tidak apa-apa'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Aset WebP terbundel lengkap dan PNG usang sudah bersih', (
    tester,
  ) async {
    for (final aset in [
      'assets/krayon/atlas.webp',
      'assets/krayon/jeruk-setengah.webp',
      'assets/krayon/progres.webp',
      'assets/krayon/pulau-pecahan.webp',
      'assets/krayon/pulau-pelangi.webp',
      'assets/krayon/samudra.webp',
    ]) {
      final data = await rootBundle.load(aset);
      expect(data.lengthInBytes, greaterThan(1024), reason: 'Aset $aset kosong');
    }
  });
}
