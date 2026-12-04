import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:numi_rive_spike/main.dart';
import 'package:numi_rive_spike/seam/numi_mascot_contract.dart';

void main() {
  testWidgets(
    'NumiRivePrototypeApp switches all 7 emotions, Lemari Petualang, factory mode, and passes 20x Peta->Soal->Hasil stress test',
    (tester) async {
      await tester.pumpWidget(
        const NumiRivePrototypeApp(
          initialBackend: NumiRenderBackend.layered25dPreview,
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.textContaining('PROTOTIPE RIVE'), findsOneWidget);

      // 1. Cycle all 7 emotions + bicara toggle
      for (final expr in [
        'idle',
        'senang',
        'berpikir',
        'semangat',
        'sedih',
        'mengantuk',
        'bangga',
      ]) {
        await tester.tap(find.text(expr));
        await tester.pump(const Duration(milliseconds: 30));
      }
      await tester.tap(find.text('Lompat & Ketawa!'));
      await tester.pump(const Duration(milliseconds: 120));
      await tester.tap(find.text('Bicara'));
      await tester.pump(const Duration(milliseconds: 30));

      // 1b. Switch live between Bandingkan (Gacha vs Bell-Chibi), Gacha Life, and Bedah 15 Part
      await tester.tap(find.text('Bandingkan').first);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.text('Bedah 15 Part'));
      await tester.pump(const Duration(milliseconds: 80));
      await tester.tap(find.text('Gabung Part'));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.text('Gacha Life').first);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.text('Bell-Chibi').first);
      await tester.pump(const Duration(milliseconds: 50));

      // 2. Open Lemari Petualang tab & toggle all 3 Set Pakaian + 3 Aksesoris Pulau
      await tester.tap(find.text('Lemari'));
      await tester.pump(const Duration(milliseconds: 30));
      for (final tema in ['Teluk Pagi', 'Pulau Pelangi', 'Lautan Bintang']) {
        await tester.tap(find.text(tema));
        await tester.pump(const Duration(milliseconds: 30));
      }
      for (final acc in ['Topi Bintang', 'Ransel Peta', 'Lentera Pijar']) {
        await tester.tap(find.text(acc));
        await tester.pump(const Duration(milliseconds: 30));
      }

      // 3. Open Engine tab, toggle Factory.rive <-> Factory.flutter, and run full 20x navigation stress test!
      await tester.tap(find.text('Rive & Uji 20x'));
      await tester.pump(const Duration(milliseconds: 30));
      await tester.tap(find.text('Factory.rive'));
      await tester.pump(const Duration(milliseconds: 30));
      await tester.tap(find.text('Factory.flutter'));
      await tester.pump(const Duration(milliseconds: 30));

      await tester.tap(find.text('Uji 20x Peta→Soal→Hasil'));
      // Advance clock through all 20 cycles (20 * (220+220+140)ms = 11.6s)
      for (var i = 0; i < 65; i++) {
        await tester.pump(const Duration(milliseconds: 220));
      }
      expect(
        find.text('LOLOS 20/20 siklus (dispose bersih)'),
        findsOneWidget,
      );

      // 4. Verify clean unmount/dispose
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    },
  );
}
