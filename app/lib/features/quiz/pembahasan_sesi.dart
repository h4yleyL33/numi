import 'package:flutter/material.dart';

import '../../data/content/daftar_topik.dart';
import '../../data/models/sesi_soal.dart';
import '../../data/models/topik.dart';
import '../interactive/panggung_penjelasan_interaktif.dart';

class PembahasanSesi extends StatelessWidget {
  const PembahasanSesi({super.key, required this.blok});

  final List<SesiSoal> blok;

  @override
  Widget build(BuildContext context) {
    final item = [
      for (final sesi in blok)
        for (final (i, jawaban) in sesi.jawaban.indexed)
          (sesi.soal[i], jawaban),
    ];
    return ExpansionTile(
      title: const Text('Pembahasan jawaban'),
      children: [
        for (final (i, record) in item.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ListTile(
                  title: Text('${i + 1}. ${record.$1.pertanyaan}'),
                  subtitle: Text(
                    'Jawabanmu ${_teks(record.$2.jawaban)} · '
                    '${record.$2.benar ? 'Benar' : 'Perlu latihan'}\n'
                    'Kunci ${_teks(record.$1.jawabanBenar)}\n${record.$1.penjelasan}',
                  ),
                ),
                if (record.$1.penjelasanInteraktif != null &&
                    record.$1.penjelasanInteraktif!.langkah.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: PanggungPenjelasanInteraktif(
                      langkah: record.$1.penjelasanInteraktif!.langkah.first,
                      fase:
                          daftarTopik
                              .where(
                                (t) =>
                                    t.id.toUpperCase() ==
                                    record.$1.topikId.toUpperCase(),
                              )
                              .firstOrNull
                              ?.fase ??
                          Fase.a,
                      mode: ModePenjelasanInteraktif.ringkasanSesi,
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  String _teks(String nilai) => nilai.replaceAll('|', ', ');
}
