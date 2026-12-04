import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:numi/core/theme/app_theme.dart';
import 'package:numi/data/content/daftar_langkah_kenalan.dart';
import 'package:numi/data/content/daftar_lesson.dart';
import 'package:numi/data/content/daftar_topik.dart';
import 'package:numi/data/content/generator_soal.dart';
import 'package:numi/data/models/catatan_belajar.dart';
import 'package:numi/data/models/penjelasan_interaktif.dart';
import 'package:numi/data/models/soal.dart';
import 'package:numi/data/models/topik.dart';
import 'package:numi/features/interactive/panggung_penjelasan_interaktif.dart';
import 'package:numi/features/quiz/pemutar_soal.dart';

void main() {
  test(
    'seluruh 12 Pulau Kenalan punya 3 langkah interaktif sesuai batas kata & 15 kunci audio Fase A',
    () {
      final kunciFaseA = <String>{};
      for (final topik in daftarTopik) {
        final kenalan = lessonUntuk(topik.id).first;
        expect(kenalan.langkahKenalan.length, 3, reason: topik.id);
        for (final langkah in kenalan.langkahKenalan) {
          final kata = langkah.teksPendek.trim().split(RegExp(r'\s+')).length;
          if (topik.fase == Fase.a) {
            expect(kata, lessThanOrEqualTo(8), reason: '${topik.id}: $kata');
            expect(langkah.kunciAudio, isNotNull);
            expect(kunciFaseA.add(langkah.kunciAudio!), isTrue);
          } else {
            expect(kata, lessThanOrEqualTo(16), reason: '${topik.id}: $kata');
          }
          // Round-trip JSON setiap langkah!
          final kembali = LangkahPenjelasan.fromJson(langkah.toJson());
          expect(kembali.teksPendek, langkah.teksPendek);
        }
      }
      expect(kunciFaseA.length, 15);
    },
  );

  test(
    'seluruh 48 templat GeneratorSoal (T01-T12) menghasilkan PenjelasanInteraktifSpec & round-trip JSON',
    () {
      final gen = GeneratorSoal(Random(42));
      final polaTerlihat = <Type>{};
      for (final topik in daftarTopik) {
        for (final tingkat in [1, 2]) {
          final daftar = gen.buat(topik.id, 12, tingkat: tingkat);
          expect(daftar, isNotEmpty);
          for (final soal in daftar) {
            expect(
              soal.penjelasanInteraktif,
              isNotNull,
              reason: 'Templat ${soal.id} belum punya penjelasanInteraktif',
            );
            expect(soal.penjelasanInteraktif!.langkah, isNotEmpty);
            polaTerlihat.add(
              soal.penjelasanInteraktif!.langkah.first.spec.runtimeType,
            );
            final pulih = Soal.fromJson(soal.toJson());
            expect(
              pulih.penjelasanInteraktif?.judulRingkas,
              soal.penjelasanInteraktif?.judulRingkas,
            );
          }
        }
      }
      // Semua 5 pola manipulatif generik benar-benar terpakai!
      expect(polaTerlihat, {
        SpecMejaBenda,
        SpecPapanNilaiTempat,
        SpecJalurLompat,
        SpecPapanKelompok,
        SpecPapanPecahan,
      });
    },
  );

  testWidgets(
    'semua 5 pola manipulatif merespons ketukan tanpa error (T01, T02, T05, T10, T12)',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(420, 860));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final contoh = [
        (Fase.a, daftarLangkahKenalan['T01']![0]), // MejaBenda
        (Fase.a, daftarLangkahKenalan['T02']![0]), // PapanNilaiTempat
        (Fase.a, daftarLangkahKenalan['T05']![0]), // PapanPecahan
        (Fase.c, daftarLangkahKenalan['T10']![0]), // PapanKelompok (Rupiah)
        (Fase.c, daftarLangkahKenalan['T12']![0]), // JalurLompat (KPK)
      ];

      for (final (fase, langkah) in contoh) {
        var ketukan = 0;
        await tester.pumpWidget(
          MaterialApp(
            theme: NumiTema.terang,
            home: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: PanggungPenjelasanInteraktif(
                  langkah: langkah,
                  fase: fase,
                  mode: ModePenjelasanInteraktif.kenalan,
                  onAksiKetuk: () => ketukan++,
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 120));
        expect(find.text(langkah.labelAksi!), findsOneWidget);
        await tester.tap(find.text(langkah.labelAksi!));
        await tester.pump(const Duration(milliseconds: 300));
        expect(ketukan, 1);
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets(
    'In-Place Stage Swap muncul saat jawaban salah dan tombol Lanjut aktif detik ke-0',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(420, 860));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final soal = GeneratorSoal(Random(7)).buat('T02', 8, tingkat: 1);
      final soalPertama = soal.firstWhere(
        (s) => s.jenis == JenisSoal.pilihanGanda && s.penjelasanInteraktif != null,
      );
      final pilihanSalah = soalPertama.pilihan.firstWhere(
        (p) => p != soalPertama.jawabanBenar,
      );

      var selesai = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: NumiTema.terang,
          home: Scaffold(
            body: SafeArea(
              child: PemutarSoal(
                soal: [soalPertama],
                konteks: KonteksJawaban.lesson,
                onSelesai: (_) => selesai = true,
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pump(const Duration(milliseconds: 500));

      final targetPilihan = find.text(pilihanSalah).last;
      await tester.ensureVisible(targetPilihan);
      await tester.pump();
      await tester.tap(targetPilihan);
      await tester.pump();
      await tester.tap(find.text('Cek Jawaban'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 420));

      // In-Place Stage Swap aktif menampilkan PanggungPenjelasanInteraktif!
      expect(find.byType(PanggungPenjelasanInteraktif), findsOneWidget);
      expect(find.text('Lanjut'), findsOneWidget);

      // Anak bebas langsung mengetuk Lanjut tanpa dipaksa menyelesaikan ketukan!
      await tester.ensureVisible(find.text('Lanjut'));
      await tester.pump();
      await tester.tap(find.text('Lanjut'));
      await tester.pump();
      expect(selesai, isTrue);
      expect(tester.takeException(), isNull);
    },
  );
}
