import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:numi/core/theme/app_theme.dart';
import 'package:numi/data/models/bukti_skill.dart';
import 'package:numi/data/models/catatan_belajar.dart';
import 'package:numi/data/models/data_belajar.dart';
import 'package:numi/data/models/siswa.dart';
import 'package:numi/features/progress/progres_wali_screen.dart';
import 'package:numi/features/progress/progress_screen.dart';
import 'package:numi/state/numi_controller.dart';

void main() {
  testWidgets('laporan kemampuan muncul setelah gerbang wali dibuka', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final tanggal = DateTime(2026, 11, 17);
    final data = DataBelajar(
      siswa: Siswa(id: 'uji', nama: 'Sari', kelas: 2, dibuatPada: tanggal),
      hasilDiagnostic: const [
        DiagnosticResult(
          topikId: 'T01',
          benar: 1,
          total: 2,
          statusPenguasaan: StatusTopik.perluLatihan,
        ),
      ],
      buktiSkill: {
        'T01': BuktiSkill(
          topikId: 'T01',
          skillId: 'T01-jangkar',
          status: StatusBukti.indikasiLatihan,
          benar: 1,
          total: 2,
          bantuan: 0,
          sumberSesi: 'diagnostic-uji',
          waktu: tanggal,
          versiKebijakan: 'numi-pilot-v1',
          versiButir: const ['kelas-2-v1'],
        ),
      },
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [dataAwalProvider.overrideWithValue(data)],
        child: MaterialApp(
          theme: NumiTema.terang,
          home: const Scaffold(body: ProgressScreen()),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    final tombol = find.text('Untuk orang tua');
    await tester.scrollUntilVisible(
      tombol,
      250,
      scrollable: find.byWidgetPredicate(
        (widget) =>
            widget is Scrollable && widget.axisDirection == AxisDirection.down,
      ),
    );
    await tester.tap(tombol);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Progres untuk wali'), findsNothing);

    final soal = find.textContaining(RegExp(r'^\d+ \+ \d+ = \?$'));
    final angka = (tester.widget<Text>(soal).data!).split(' ');
    await tester.enterText(
      find.byType(TextField),
      '${int.parse(angka[0]) + int.parse(angka[2])}',
    );
    await tester.pump();
    await tester.tap(find.text('Buka ruang wali'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 550));

    expect(find.text('Progres untuk wali'), findsOneWidget);
    expect(
      find.textContaining('1/2 benar · 0 bantuan · 2026-11-17'),
      findsOneWidget,
    );
    expect(find.text('Kemampuan per topik'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'ProgresWaliScreen menampilkan ringkasan diagnostic terstruktur dan status retensi mastery',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final waktu1 = DateTime(2026, 11, 10);
      final waktu2 = DateTime(2026, 11, 16);
      final data = DataBelajar(
        siswa: Siswa(id: 'uji-ret', nama: 'Bima', kelas: 3, dibuatPada: waktu1),
        aksesMateri: const {
          'T01': AksesMateri(topikId: 'T01', terbuka: true, alasan: 'Terbuka'),
        },
        hasilDiagnostic: const [
          DiagnosticResult(
            topikId: 'T01',
            benar: 2,
            total: 2,
            statusPenguasaan: StatusTopik.siapLanjut,
          ),
          DiagnosticResult(
            topikId: 'T02',
            benar: 1,
            total: 2,
            statusPenguasaan: StatusTopik.perluLatihan,
          ),
        ],
        buktiSkill: {
          'T01': BuktiSkill(
            topikId: 'T01',
            skillId: 'T01-jangkar',
            status: StatusBukti.buktiAwal,
            benar: 5,
            total: 5,
            bantuan: 0,
            sumberSesi: 'mastery-2',
            waktu: waktu2,
            versiKebijakan: 'numi-pilot-v1',
            versiButir: const ['kelas-3-v1'],
          ),
        },
        hasilMastery: [
          MasteryResult(
            topikId: 'T01',
            skor: 100,
            lulus: true,
            waktu: waktu1,
          ),
          MasteryResult(
            topikId: 'T01',
            skor: 100,
            lulus: true,
            waktu: waktu2,
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dataAwalProvider.overrideWithValue(data),
            jamProvider.overrideWithValue(() => DateTime(2026, 11, 18)),
          ],
          child: MaterialApp(
            theme: NumiTema.terang,
            home: ProgresWaliScreen(onReset: (_, _) async {}),
          ),
        ),
      );
      await tester.pump();

      expect(
        find.textContaining('Retensi terkonfirmasi (2× lulus)'),
        findsOneWidget,
      );
      final ringkasanDiag = find.textContaining('2 topik diuji · 3/4 benar');
      await tester.scrollUntilVisible(ringkasanDiag, 300);
      expect(ringkasanDiag, findsOneWidget);
      expect(
        find.text('1 indikasi siap lanjut · 1 perlu latihan'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
