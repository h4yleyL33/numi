import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:numi/core/theme/app_theme.dart';
import 'package:numi/data/models/bukti_skill.dart';
import 'package:numi/data/models/catatan_belajar.dart';
import 'package:numi/data/models/data_belajar.dart';
import 'package:numi/data/models/siswa.dart';
import 'package:numi/data/repositories/cloud_profil_repository.dart';
import 'package:numi/data/repositories/preferensi_petualangan_repository.dart';
import 'package:numi/domain/katalog_lemari_petualang.dart';
import 'package:numi/features/mascot/numi_mascot_contract.dart';
import 'package:numi/features/wardrobe/lemari_petualang_screen.dart';
import 'package:numi/state/numi_controller.dart';
import 'package:numi/state/preferensi_petualangan_controller.dart';
import 'package:sembast/sembast_memory.dart';

import '../state/numi_controller_test.dart' show RepositoryMemori;

void main() {
  final waktu = DateTime(2026, 12, 4, 10);

  DataBelajar profilAwal({
    Map<String, LessonProgress> progresLesson = const {},
    Map<String, BuktiSkill> buktiSkill = const {},
    Map<String, AksesMateri> aksesMateri = const {},
    List<MasteryResult> hasilMastery = const [],
  }) => DataBelajar(
    siswa: Siswa(id: 'anak-1', nama: 'Raka', kelas: 2, dibuatPada: waktu),
    progresLesson: progresLesson,
    buktiSkill: buktiSkill,
    aksesMateri: aksesMateri,
    hasilMastery: hasilMastery,
  );

  test(
    'unlock Lemari Petualang 100% deterministik dari DataBelajar tanpa mengubah versi 5',
    () {
      final kosong = profilAwal();
      final sidikAwal = sidikDataBelajar(kosong);
      final jsonAwal = kosong.toJson();
      expect(jsonAwal['versi'], 5);
      expect(jsonAwal.keys.length, 16);

      // Awal: hanya seragam & perlengkapan bawaan.
      final awal = KatalogLemariPetualang.hitungKoleksiTerbuka(kosong);
      expect(awal, contains(KatalogLemariPetualang.setTelukPagi));
      expect(awal, isNot(contains(KatalogLemariPetualang.setPulauPelangi)));
      expect(awal, isNot(contains('acc_pulau_t01')));

      // Selesai 1 Lesson di T01 -> Aksesoris Pulau T01 otomatis terbuka!
      final setelahLesson = profilAwal(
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
      final terbukaLesson = KatalogLemariPetualang.hitungKoleksiTerbuka(
        setelahLesson,
      );
      expect(terbukaLesson, contains('acc_pulau_t01'));
      expect(
        KatalogLemariPetualang.hadiahBaruDariPerubahan(
          kosong,
          setelahLesson,
        ).map((e) => e.id),
        ['acc_pulau_t01'],
      );

      // Lulus Mastery T01 -> Set Pulau Pelangi terbuka!
      final setelahMastery = profilAwal(
        hasilMastery: [
          MasteryResult(
            topikId: 'T01',
            skor: 100,
            lulus: true,
            waktu: waktu,
          ),
        ],
      );
      final terbukaMastery = KatalogLemariPetualang.hitungKoleksiTerbuka(
        setelahMastery,
      );
      expect(terbukaMastery, contains(KatalogLemariPetualang.setPulauPelangi));
      expect(
        terbukaMastery,
        isNot(contains(KatalogLemariPetualang.setLautanBintang)),
      );

      // Lulus Mastery T10 (Lautan Bintang) -> Set Lautan Bintang terbuka!
      final setelahT10 = profilAwal(
        hasilMastery: [
          MasteryResult(
            topikId: 'T10',
            skor: 100,
            lulus: true,
            waktu: waktu,
          ),
        ],
      );
      expect(
        KatalogLemariPetualang.hitungKoleksiTerbuka(setelahT10),
        contains(KatalogLemariPetualang.setLautanBintang),
      );

      // Sidik data belajar & skema versi 5 tetap 100% identik!
      expect(sidikDataBelajar(kosong), sidikAwal);
    },
  );

  test(
    'PreferensiPetualanganRepository menyimpan ke store Sembast preferensi-petualangan per profilId',
    () async {
      final db = await databaseFactoryMemory.openDatabase('uji-lemari.db');
      addTearDown(db.close);
      final repo = LocalPreferensiPetualanganRepository(database: db);

      const prefA = PreferensiPetualangan(
        lemari: NumiWardrobeState(
          tema: TemaPakaian.pulauPelangi,
          pakaiTopiBintang: false,
          aksesorisPulauId: 'acc_pulau_t01',
        ),
        introPulauDitonton: {'T01', 'T02'},
        koleksiDilihat: {'acc_pulau_t01', 'set_pulau_pelangi'},
      );
      const prefB = PreferensiPetualangan(
        lemari: NumiWardrobeState(tema: TemaPakaian.telukPagi),
        introPulauDitonton: {'T05'},
      );

      await repo.simpan('profil-a', prefA);
      await repo.simpan('profil-b', prefB);

      expect(await repo.muat('profil-a'), prefA);
      expect(await repo.muat('profil-b'), prefB);
      expect(await repo.muat('profil-baru'), const PreferensiPetualangan());
    },
  );

  testWidgets(
    'LemariPetualangScreen mengganti Set Pakaian & menandai koleksi sudah dilihat',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(420, 880));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final data = profilAwal(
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
        hasilMastery: [
          MasteryResult(
            topikId: 'T01',
            skor: 100,
            lulus: true,
            waktu: waktu,
          ),
        ],
      );
      final repoBelajar = RepositoryMemori()..tersimpan = data;
      final repoPref = MemoriPreferensiPetualanganRepository();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            repositoryProvider.overrideWithValue(repoBelajar),
            dataAwalProvider.overrideWithValue(data),
            preferensiPetualanganRepositoryProvider.overrideWithValue(repoPref),
          ],
          child: MaterialApp(
            theme: NumiTema.terang,
            home: const LemariPetualangScreen(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.text('Lemari Petualang'), findsOneWidget);
      expect(find.text('Set Pulau Pelangi'), findsOneWidget);

      await tester.tap(find.text('Set Pulau Pelangi'));
      await tester.pump(const Duration(milliseconds: 250));

      final tersimpan = await repoPref.muat('anak-1');
      expect(tersimpan.lemari.tema, TemaPakaian.pulauPelangi);
      expect(tersimpan.koleksiDilihat, contains('acc_pulau_t01'));
      expect(tester.takeException(), isNull);
    },
  );
}
