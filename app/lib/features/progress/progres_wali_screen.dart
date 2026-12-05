import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/audio/layanan_audio_numi.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/tanggal.dart';
import '../../core/widgets/transisi.dart';
import '../../data/content/daftar_lesson.dart';
import '../../data/content/daftar_topik.dart';
import '../../data/models/catatan_belajar.dart';
import '../../state/numi_controller.dart';
import '../mastery/mastery_screen.dart';

class ProgresWaliScreen extends ConsumerWidget {
  const ProgresWaliScreen({super.key, required this.onReset});

  final Future<void> Function(BuildContext, WidgetRef) onReset;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(numiControllerProvider);
    final jalur = ref.watch(learningPathProvider);
    final saran = jalur.rekomendasi(data);
    final hariIni = ref.watch(jamProvider)();
    final aksiKelolaProfil = ref.watch(aksiKelolaProfilProvider);
    final diagnostik = data.sesiDiagnostic;
    final hasilTes = [...data.hasilMastery]
      ..sort((a, b) => b.waktu.compareTo(a.waktu));
    final aktivitasTerakhir = data.streakLog
        .map((e) => e.tanggal)
        .fold<String?>(null, (a, b) => a == null || b.compareTo(a) > 0 ? b : a);
    final judul = Theme.of(context).textTheme.titleLarge;

    return Scaffold(
      appBar: AppBar(title: const Text('Progres untuk wali')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (data.siswa case final siswa?)
            Text('${siswa.nama} · Kelas ${siswa.kelas ?? "belum dipilih"}'),
          const SizedBox(height: 16),
          Text('Langkah berikutnya', style: judul),
          Text(
            data.perluDiagnostic
                ? 'Selesaikan tes penempatan agar Numi dapat menyarankan latihan.'
                : saran == null
                ? 'Belum ada latihan berikutnya yang direkomendasikan.'
                : '${saran.lesson?.judul ?? 'Tes penguasaan'} · ${saran.topik.nama}\n${saran.alasan}',
          ),
          const SizedBox(height: 24),
          Text('Kemampuan per topik', style: judul),
          for (final topik in daftarTopik)
            Builder(
              builder: (context) {
                final bukti = data.buktiSkill[topik.id];
                final lesson = lessonUntuk(topik.id);
                final selesai = lesson.where((l) => data.lessonSelesai(l.id));
                final status = data.statusTopik(topik.id);
                final periksaUlang = jalur.jadwalPeriksaUlang(topik.id, data);
                final siapPeriksa =
                    periksaUlang != null &&
                    !hariIni.isBefore(periksaUlang) &&
                    status != StatusTopik.terkunci &&
                    status != StatusTopik.belumTersedia;
                final lulusMastery = data.hasilMastery
                    .where((h) => h.topikId == topik.id && h.lulus)
                    .length;
                final label =
                    bukti?.label ??
                    (status == StatusTopik.belumTersedia
                        ? 'Materi belum tersedia'
                        : 'Belum diukur');
                final infoRetensi = switch ((
                  periksaUlang,
                  siapPeriksa,
                  lulusMastery,
                )) {
                  (final jadwal?, true, _) =>
                    'Siap periksa ulang (${kunciTanggal(jadwal)})'
                        '${lulusMastery > 0 ? ' · $lulusMastery× lulus' : ''}',
                  (final jadwal?, false, >= 2) =>
                    'Retensi terkonfirmasi ($lulusMastery× lulus) · '
                        'Periksa ulang ${kunciTanggal(jadwal)}',
                  (final jadwal?, false, _) =>
                    'Periksa ulang ${kunciTanggal(jadwal)}',
                  _ => null,
                };
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(topik.nama),
                  subtitle: Text(
                    [
                      label,
                      if (bukti != null)
                        '${bukti.benar}/${bukti.total} benar · ${bukti.bantuan} bantuan · ${kunciTanggal(bukti.waktu)}',
                      if (lesson.isNotEmpty)
                        '${selesai.length}/${lesson.length} lesson selesai',
                      ?infoRetensi,
                    ].join('\n'),
                  ),
                  trailing: siapPeriksa
                      ? IconButton(
                          tooltip: 'Mulai periksa ulang ${topik.nama}',
                          icon: const Icon(Icons.replay_rounded),
                          onPressed: () => Navigator.of(context).push(
                            transisiPudar(
                              MasteryScreen(topik: topik, periksaUlang: true),
                            ),
                          ),
                        )
                      : null,
                );
              },
            ),
          const SizedBox(height: 16),
          Text('Hasil tes penempatan terakhir', style: judul),
          const SizedBox(height: 8),
          if (data.hasilDiagnostic.isEmpty)
            const Text('Tes penempatan belum selesai.')
          else
            _RingkasanDiagnosticWali(
              hasil: data.hasilDiagnostic,
              tanggal:
                  diagnostik != null &&
                      diagnostik.ditutup &&
                      diagnostik.jawaban.isNotEmpty
                  ? kunciTanggal(diagnostik.jawaban.last.waktu)
                  : null,
              namaTopik: _namaTopik,
            ),
          const SizedBox(height: 24),
          Text('Tes penguasaan terakhir', style: judul),
          if (hasilTes.isEmpty) const Text('Belum ada tes penguasaan.'),
          for (final hasil in hasilTes.take(8))
            Text(
              '${_namaTopik(hasil.topikId)} · ${hasil.skor}% · '
              '${hasil.lulus ? 'Bukti awal tercatat' : 'Ambang tes belum tercapai'} · '
              '${kunciTanggal(hasil.waktu)}',
            ),
          const SizedBox(height: 24),
          Text('Aktivitas belajar', style: judul),
          Text(
            aktivitasTerakhir == null
                ? 'Belum ada aktivitas tersimpan.'
                : 'Terakhir belajar $aktivitasTerakhir. '
                      '${data.streakLog.length} hari aktif tercatat.',
          ),
          const SizedBox(height: 24),
          Text('Pengaturan suara', style: judul),
          const SizedBox(height: 8),
          _KartuPengaturanAudioWali(audio: ref.watch(layananAudioProvider)),
          const SizedBox(height: 24),
          if (aksiKelolaProfil != null) ...[
            FilledButton.tonalIcon(
              onPressed: () {
                Navigator.of(context).pop();
                aksiKelolaProfil();
              },
              icon: const Icon(Icons.switch_account_rounded),
              label: const Text('Ganti profil anak'),
            ),
            const SizedBox(height: 12),
          ],
          OutlinedButton.icon(
            onPressed: () => onReset(context, ref),
            icon: const Icon(Icons.restart_alt_rounded),
            label: const Text('Hapus data dan mulai dari awal'),
          ),
        ],
      ),
    );
  }

  String _namaTopik(String id) =>
      daftarTopik.where((t) => t.id == id).firstOrNull?.nama ?? id;
}

class _RingkasanDiagnosticWali extends StatelessWidget {
  const _RingkasanDiagnosticWali({
    required this.hasil,
    required this.tanggal,
    required this.namaTopik,
  });

  final List<DiagnosticResult> hasil;
  final String? tanggal;
  final String Function(String) namaTopik;

  @override
  Widget build(BuildContext context) {
    final totalBenar = hasil.fold<int>(0, (s, e) => s + e.benar);
    final totalSoal = hasil.fold<int>(0, (s, e) => s + e.total);
    final perluLatihan = hasil
        .where((e) => e.statusPenguasaan == StatusTopik.perluLatihan)
        .length;
    final siapLanjut = hasil.length - perluLatihan;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: NumiWarna.kartu,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: NumiWarna.garis),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${hasil.length} topik diuji · $totalBenar/$totalSoal benar'
            '${tanggal == null ? '' : ' · $tanggal'}',
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              color: NumiWarna.tinta,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '$siapLanjut indikasi siap lanjut · $perluLatihan perlu latihan',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: NumiWarna.tintaPudar,
            ),
          ),
          const Divider(height: 16),
          for (final item in hasil)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                '${namaTopik(item.topikId)} · ${item.benar}/${item.total} benar · '
                '${item.statusPenguasaan == StatusTopik.perluLatihan ? 'Perlu latihan' : 'Siap lanjut'}',
                style: const TextStyle(
                  fontSize: 13.5,
                  color: NumiWarna.tinta,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _KartuPengaturanAudioWali extends StatelessWidget {
  const _KartuPengaturanAudioWali({required this.audio});

  final LayananAudioNumi audio;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: audio,
      builder: (context, _) {
        final pref = audio.preferensi;
        final ttsSiap = audio.ttsOfflineTersedia;
        final statusLabel = switch (audio.statusTtsOffline) {
          StatusTtsOffline.memeriksa => 'Memeriksa paket suara perangkat...',
          StatusTtsOffline.tersedia => 'Suara baca soal offline (id-ID): Tersedia',
          StatusTtsOffline.tidakTersedia =>
            'Suara baca soal offline (id-ID): Belum terpasang',
        };
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: NumiWarna.kartu,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: NumiWarna.garis),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (pref.muteAnak)
                Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: NumiWarna.cahayaMuda,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Mode senyap anak sedang aktif. Setelan volume di bawah tetap tersimpan.',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: NumiWarna.tinta,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () => unawaited(audio.toggleMuteAnak()),
                        child: const Text('Nyalakan'),
                      ),
                    ],
                  ),
                ),
              _BarisKanalAudio(
                judul: 'Musik Latar',
                aktif: pref.bgmAktif,
                volume: pref.volumeBgm,
                onUbahAktif: (v) =>
                    unawaited(audio.aturVolumeWali(bgmAktif: v)),
                onUbahVolume: (v) =>
                    unawaited(audio.aturVolumeWali(volumeBgm: v)),
              ),
              const Divider(height: 12),
              _BarisKanalAudio(
                judul: 'Efek Suara',
                aktif: pref.sfxAktif,
                volume: pref.volumeSfx,
                onUbahAktif: (v) =>
                    unawaited(audio.aturVolumeWali(sfxAktif: v)),
                onUbahVolume: (v) =>
                    unawaited(audio.aturVolumeWali(volumeSfx: v)),
              ),
              const Divider(height: 12),
              _BarisKanalAudio(
                judul: 'Suara Narasi & Baca Soal',
                aktif: pref.suaraAktif,
                volume: pref.volumeSuara,
                onUbahAktif: (v) =>
                    unawaited(audio.aturVolumeWali(suaraAktif: v)),
                onUbahVolume: (v) =>
                    unawaited(audio.aturVolumeWali(volumeSuara: v)),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: ttsSiap
                      ? NumiWarna.benarMuda
                      : const Color(0xFFF3EFE6),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      statusLabel,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                        color: NumiWarna.tinta,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      ttsSiap
                          ? 'Pembaca soal otomatis aktif di kelas awal (Fase A) pada Android dan tersedia lewat tombol Bacakan.'
                          : 'Bila ingin mengaktifkan pembaca soal offline di Android, buka Setelan perangkat > Aksesibilitas > Text-to-Speech, lalu unduh paket suara Bahasa Indonesia.',
                      style: const TextStyle(
                        fontSize: 12,
                        color: NumiWarna.tintaPudar,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _BarisKanalAudio extends StatelessWidget {
  const _BarisKanalAudio({
    required this.judul,
    required this.aktif,
    required this.volume,
    required this.onUbahAktif,
    required this.onUbahVolume,
  });

  final String judul;
  final bool aktif;
  final double volume;
  final ValueChanged<bool> onUbahAktif;
  final ValueChanged<double> onUbahVolume;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                judul,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: NumiWarna.tinta,
                ),
              ),
            ),
            Text(
              '${(volume * 100).round()}%',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 12.5,
                color: NumiWarna.tintaPudar,
              ),
            ),
            const SizedBox(width: 6),
            Switch(value: aktif, onChanged: onUbahAktif),
          ],
        ),
        Slider(
          value: volume.clamp(0.0, 1.0),
          onChanged: aktif ? onUbahVolume : null,
        ),
      ],
    );
  }
}
