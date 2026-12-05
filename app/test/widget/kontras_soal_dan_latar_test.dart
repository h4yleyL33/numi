import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:numi/core/theme/app_theme.dart';
import 'package:numi/core/widgets/latar_samudra_hidup.dart';
import 'package:numi/core/widgets/permukaan_kontras.dart';
import 'package:numi/core/widgets/tombol_numi.dart';
import 'package:numi/data/models/catatan_belajar.dart';
import 'package:numi/data/models/companion_message.dart';
import 'package:numi/data/models/soal.dart';
import 'package:numi/data/models/topik.dart';
import 'package:numi/features/adventure/daftar_intro_pulau.dart';
import 'package:numi/features/adventure/panggung_intro_pulau.dart';
import 'package:numi/features/lesson/hasil_sesi_view.dart';
import 'package:numi/features/quiz/gagal_simpan_sesi.dart';
import 'package:numi/features/quiz/pemutar_soal.dart';
import 'package:numi/state/numi_controller.dart';

void main() {
  final daftar7Jenis = <Soal>[
    const Soal(
      id: 'k-pg',
      topikId: 'T12',
      jenis: JenisSoal.pilihanGanda,
      pertanyaan: 'FPB dari 8 dan 6 adalah?',
      pilihan: ['2', '24', '4', '6'],
      jawabanBenar: '2',
      penjelasan: 'Faktor persekutuan terbesar dari 8 dan 6 adalah 2.',
    ),
    const Soal(
      id: 'k-hitung',
      topikId: 'T01',
      jenis: JenisSoal.hitungBenda,
      pertanyaan: 'Ada berapa benda di bawah ini?',
      benda: '🐥',
      jumlahBenda: 6,
      pilihan: ['5', '6', '7', '8'],
      jawabanBenar: '6',
      penjelasan: 'Ada 6 anak ayam.',
    ),
    const Soal(
      id: 'k-pecahan',
      topikId: 'T05',
      jenis: JenisSoal.pecahanGambar,
      pertanyaan: 'Bagian yang diwarnai menunjukkan pecahan berapa?',
      gambarPecahan: Pecahan(2, 4),
      pilihan: ['1/4', '2/4', '3/4', '1/2'],
      jawabanBenar: '2/4',
      penjelasan: '2 dari 4 bagian sama besar.',
    ),
    const Soal(
      id: 'k-cerita',
      topikId: 'T07',
      jenis: JenisSoal.soalCerita,
      pertanyaan: 'Ada 5 kotak berisi 7 pensil. Berapa pensil seluruhnya?',
      benda: '✏️',
      pilihan: ['35', '40', '37', '28'],
      jawabanBenar: '35',
      penjelasan: '5 × 7 = 35.',
    ),
    const Soal(
      id: 'k-seret',
      topikId: 'T03',
      jenis: JenisSoal.seretKeKotak,
      pertanyaan: 'Lengkapi angka yang hilang!',
      kalimat: '4 + ☐ = 9',
      pilihan: ['3', '5', '6', '7'],
      jawabanBenar: '5',
      penjelasan: '4 + 5 = 9.',
    ),
    const Soal(
      id: 'k-pasang',
      topikId: 'T01',
      jenis: JenisSoal.pasangkan,
      pertanyaan: 'Pasangkan angka yang sama nilainya!',
      pasangan: [
        PasanganSoal('2 + 3', '5'),
        PasanganSoal('4 + 2', '6'),
      ],
      pilihan: ['6', '5'],
      jawabanBenar: '5|6',
      penjelasan: '2 + 3 = 5 dan 4 + 2 = 6.',
    ),
    const Soal(
      id: 'k-banding',
      topikId: 'T02',
      jenis: JenisSoal.bandingkan,
      pertanyaan: 'Pilih tanda yang tepat!',
      kalimat: '18 ☐ 24',
      pilihan: ['<', '=', '>'],
      jawabanBenar: '<',
      penjelasan: '18 lebih kecil dari 24.',
    ),
  ];

  testWidgets(
    'Seluruh 7 JenisSoal pada PemutarSoal di T12 malam terbungkus permukaan kontras & nol overflow (Portrait + Landscape)',
    (tester) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));

      for (final ukuran in const [Size(390, 844), Size(1280, 720)]) {
        await tester.binding.setSurfaceSize(ukuran);

        for (final soal in daftar7Jenis) {
          await tester.pumpWidget(
            MaterialApp(
              theme: NumiTema.terang,
              home: Scaffold(
                body: LatarSamudraHidup(
                  topikId: 'T12',
                  scrimKontras: true,
                  animasiAktif: false,
                  child: SafeArea(
                    child: PemutarSoal(
                      key: ValueKey('${soal.id}-${ukuran.width}'),
                      soal: [soal],
                      konteks: KonteksJawaban.lesson,
                      judul: 'T12 · Pulau Mercusuar',
                      onSelesai: (_) {},
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 500));

          expect(find.byType(TombolTutupKontras), findsOneWidget);
          expect(find.byType(PilKontras), findsAtLeastNWidgets(2));
          if (soal.jenis != JenisSoal.soalCerita) {
            expect(
              find.byType(KartuPertanyaanKontras),
              findsAtLeastNWidgets(1),
              reason: '${soal.jenis} wajib membungkus teks pertanyaan',
            );
          }
          expect(tester.takeException(), isNull, reason: '${soal.id} @ $ukuran');
        }
      }
    },
  );

  testWidgets(
    'TombolNumi nonaktif solid tanpa Opacity tembus pandang dan T12 Intro + HasilSesiView memakai permukaan kontras',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      // 1. TombolNumi nonaktif tidak dibungkus Opacity.
      await tester.pumpWidget(
        MaterialApp(
          theme: NumiTema.terang,
          home: const Scaffold(
            body: Center(
              child: TombolNumi(
                label: 'Pilih jawaban dulu',
                lebar: 300,
                onTap: null,
              ),
            ),
          ),
        ),
      );
      expect(
        find.descendant(
          of: find.byType(TombolNumi),
          matching: find.byType(Opacity),
        ),
        findsNothing,
      );

      // 2. PanggungIntroPulau T12 memakai PilKontras pada header.
      await tester.pumpWidget(
        MaterialApp(
          theme: NumiTema.terang,
          home: PanggungIntroPulau(
            spec: introPulauUntuk('T12'),
            namaPanggilan: 'Nadia',
            fase: Fase.c,
            onSelesai: () {},
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(PilKontras), findsOneWidget);
      expect(tester.takeException(), isNull);

      // 3. HasilSesiView di atas latar malam T12 membungkus judul di KartuPertanyaanKontras.
      await tester.pumpWidget(
        MaterialApp(
          theme: NumiTema.terang,
          home: Scaffold(
            body: LatarSamudraHidup(
              topikId: 'T12',
              animasiAktif: false,
              mercusuarMenyala: true,
              child: HasilSesiView(
                ringkasan: RingkasanSesi(
                  benar: 5,
                  total: 5,
                  lulus: true,
                  xpDidapat: 100,
                  levelSebelum: 3,
                  levelSesudah: 4,
                  lencanaBaru: const [],
                  pesan: CompanionMessage(
                    id: 'm1',
                    trigger: JenisTrigger.masteryLulus,
                    isi: 'Hebat, Mercusuar menyala!',
                    ekspresi: EkspresiMaskot.bangga,
                    waktuKirim: DateTime(2026, 12, 4),
                  ),
                ),
                judul: 'Mercusuar menyala!',
                catatan: 'Hasil tersimpan di perangkat ini.',
                tombolUtama: 'Kembali ke Peta',
                onUtama: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(KartuPertanyaanKontras), findsOneWidget);
      expect(tester.takeException(), isNull);

      // 4. GagalSimpanSesi di atas latar malam T12 memakai KartuPertanyaanKontras.
      await tester.pumpWidget(
        MaterialApp(
          theme: NumiTema.terang,
          home: Scaffold(
            body: LatarSamudraHidup(
              topikId: 'T12',
              animasiAktif: false,
              child: GagalSimpanSesi(onCobaLagi: () {}),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(KartuPertanyaanKontras), findsOneWidget);
      expect(find.byType(TombolNumi), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    },
  );
}
