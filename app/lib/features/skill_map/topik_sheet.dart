import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/audio/layanan_audio_numi.dart';
import '../../core/audio/tombol_audio_anak.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/chip_status.dart';
import '../../core/widgets/tombol_numi.dart';
import '../../data/content/daftar_lesson.dart';
import '../../data/content/daftar_topik.dart';
import '../../data/models/catatan_belajar.dart';
import '../../data/models/topik.dart';
import '../../state/numi_controller.dart';
import '../adventure/daftar_intro_pulau.dart';
import '../adventure/panggung_intro_pulau.dart';
import '../lesson/lesson_screen.dart';
import '../mastery/mastery_screen.dart';
import 'peta_kepulauan_25d.dart';

void tampilkanTopikSheet(BuildContext context, Topik topik) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => Center(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: TopikSheet(topik: topik),
      ),
    ),
  );
}

/// Kartu `Pulau` ringkas ramah anak: miniatur `PulauIsometrik25D`, 3 tahap
/// visual (`Kenalan · Latihan · Mercusuar`), 1 tombol `MAIN` besar, dan
/// catatan status ringkas di bawah.
class TopikSheet extends ConsumerWidget {
  const TopikSheet({super.key, required this.topik});

  final Topik topik;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(numiControllerProvider);
    final status = data.statusTopik(topik.id);
    final path = ref.watch(learningPathProvider);
    final lessons = lessonUntuk(topik.id);
    final siapMastery = path.siapMastery(topik.id, data);
    final terkunci =
        status == StatusTopik.terkunci || status == StatusTopik.belumTersedia;
    final kurang = ref.watch(skillMapServiceProvider).prasyaratBelumDikuasai(
      topik,
      {for (final t in daftarTopik) t.id: data.statusTopik(t.id)},
    );

    void buka(Widget halaman, {bool paksaIntro = false}) {
      final container = ProviderScope.containerOf(context, listen: false);
      final nav = Navigator.of(context);
      nav.pop();
      unawaited(
        bukaSesiDenganIntro(
          context,
          ref,
          topik: topik,
          tujuan: halaman,
          paksaPutarIntro: paksaIntro,
          navigator: nav,
          container: container,
        ),
      );
    }

    void putarUlangCerita() {
      final container = ProviderScope.containerOf(context, listen: false);
      final audio = container.read(layananAudioProvider);
      final nav = Navigator.of(context);
      nav.pop();
      final nama = data.siswa?.namaPanggilan ?? 'Teman';
      nav.push(
        MaterialPageRoute<void>(
          builder: (navCtx) => PanggungIntroPulau(
            spec: introPulauUntuk(topik.id),
            namaPanggilan: nama,
            fase: topik.fase,
            tombolAudioPojok: TombolMuteAnak(layanan: audio),
            onPutarKetukan: (langkah) => unawaited(
              audio.putarNarasiOgg(
                langkah.kunciAudioOgg,
                teksFallback: langkah.teksUntuk(nama),
                fase: topik.fase,
              ),
            ),
            onHentikanAudio: () => unawaited(audio.hentikanSuara()),
            onSelesai: () {
              unawaited(audio.hentikanSuara());
              Navigator.of(navCtx).pop();
            },
          ),
        ),
      );
    }

    final nextLesson = path.lessonBerikutnya(topik.id, data);
    final Widget? tujuanUtama = terkunci
        ? null
        : status == StatusTopik.mastered
        ? (lessons.isNotEmpty
              ? LessonScreen(lesson: lessons.last, latihanUlang: true)
              : MasteryScreen(topik: topik, periksaUlang: true))
        : (nextLesson != null
              ? LessonScreen(
                  lesson: nextLesson,
                  latihanUlang: data.lessonSelesai(nextLesson.id),
                )
              : MasteryScreen(topik: topik));

    final labelMain = status == StatusTopik.mastered
        ? 'MAIN LAGI'
        : nextLesson != null
        ? 'MAIN · ${nextLesson.tipe.label}'
        : 'NYALAKAN MERCUSUAR';

    final kenalanSelesai =
        lessons.isNotEmpty && data.lessonSelesai(lessons.first.id);
    final latihanSelesai =
        lessons.length > 1 && data.lessonSelesai(lessons[1].id);
    final mercusuarMenyala = status == StatusTopik.mastered;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.84,
      ),
      decoration: const BoxDecoration(
        color: NumiWarna.krem,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: Color(0x330D3342),
            blurRadius: 20,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.black12,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  PulauIsometrik25D(
                    topikId: topik.id,
                    status: status,
                    lebar: 80,
                    tinggi: 66,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          topik.namaPulau,
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          topik.nama,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: NumiWarna.tintaPudar,
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                          ),
                        ),
                        const SizedBox(height: 6),
                        ChipStatus(status: status),
                      ],
                    ),
                  ),
                  if (!terkunci)
                    IconButton(
                      tooltip: 'Putar ulang Intro Pulau',
                      onPressed: putarUlangCerita,
                      icon: const Icon(
                        Icons.auto_stories_rounded,
                        color: NumiWarna.malam,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              _TigaTahapVisual(
                kenalan: kenalanSelesai,
                latihan: latihanSelesai,
                mercusuar: mercusuarMenyala,
              ),
              const SizedBox(height: 14),
              if (!terkunci && tujuanUtama != null) ...[
                TombolNumi(
                  label: labelMain,
                  lebar: double.infinity,
                  tinggi: topik.fase == Fase.a ? 62 : 54,
                  onTap: () => buka(tujuanUtama),
                ),
                const SizedBox(height: 12),
              ],
              if (data.sesiMastery[topik.id] case final sesi?)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: TombolNumi(
                    label: sesi.selesai
                        ? 'Lihat hasil Mercusuar'
                        : 'Lanjutkan (${sesi.jawaban.length}/5)',
                    warna: NumiWarna.kartu,
                    onTap: () => buka(MasteryScreen(topik: topik)),
                  ),
                ),
              for (final lesson in lessons.where(
                (l) => data.sesiLesson[l.id]?.selesai == false,
              ))
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: TombolNumi(
                    label: 'Lanjutkan ${lesson.tipe.label}',
                    warna: NumiWarna.kartu,
                    onTap: () => buka(LessonScreen(lesson: lesson)),
                  ),
                ),
              if (terkunci)
                _TerkunciRingkas(kurang: kurang)
              else
                Row(
                  children: [
                    for (final (i, l) in lessons.indexed) ...[
                      if (i > 0) const SizedBox(width: 8),
                      Expanded(
                        child: _KartuTahapRingkas(
                          ikon: i == 0 ? '🌱' : '🧩',
                          label: l.tipe.label,
                          selesai: data.lessonSelesai(l.id),
                          terbuka:
                              i == 0 || data.lessonSelesai(lessons[i - 1].id),
                          onTap: () => buka(
                            LessonScreen(
                              lesson: l,
                              latihanUlang:
                                  data.lessonSelesai(l.id) &&
                                  path.lessonBerikutnya(topik.id, data)?.id ==
                                      l.id,
                            ),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(width: 8),
                    Expanded(
                      child: _KartuTahapRingkas(
                        ikon: '🗼',
                        label: 'Mercusuar',
                        selesai: mercusuarMenyala,
                        terbuka: siapMastery || mercusuarMenyala,
                        aksenGelap: true,
                        onTap: () => buka(MasteryScreen(topik: topik)),
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 14),
              // Catatan ringkas untuk wali (tetap tersedia namun tidak mendominasi mata anak).
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.72),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: NumiWarna.garis.withValues(alpha: 0.7),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Bukti pada sampel: ${data.buktiSkill[topik.id]?.label ?? 'Belum dicoba'}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: NumiWarna.tintaPudar,
                      ),
                    ),
                    Text(
                      'Akses: ${data.aksesMateri[topik.id]?.alasan ?? 'Akses tersimpan dari versi sebelumnya.'}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: NumiWarna.tintaPudar,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TigaTahapVisual extends StatelessWidget {
  const _TigaTahapVisual({
    required this.kenalan,
    required this.latihan,
    required this.mercusuar,
  });

  final bool kenalan;
  final bool latihan;
  final bool mercusuar;

  @override
  Widget build(BuildContext context) {
    Widget titik(String label, bool selesai) => Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 6),
        decoration: BoxDecoration(
          color: selesai ? NumiWarna.benarMuda : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selesai ? NumiWarna.benar : NumiWarna.garis,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              selesai ? Icons.check_circle_rounded : Icons.circle_outlined,
              size: 16,
              color: selesai ? NumiWarna.benar : NumiWarna.tintaPudar,
            ),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: selesai ? NumiWarna.tinta : NumiWarna.tintaPudar,
                ),
              ),
            ),
          ],
        ),
      ),
    );

    return Row(
      children: [
        titik('Kenalan', kenalan),
        const SizedBox(width: 6),
        titik('Latihan', latihan),
        const SizedBox(width: 6),
        titik('Mercusuar', mercusuar),
      ],
    );
  }
}

class _KartuTahapRingkas extends StatelessWidget {
  const _KartuTahapRingkas({
    required this.ikon,
    required this.label,
    required this.selesai,
    required this.terbuka,
    required this.onTap,
    this.aksenGelap = false,
  });

  final String ikon;
  final String label;
  final bool selesai;
  final bool terbuka;
  final VoidCallback onTap;
  final bool aksenGelap;

  @override
  Widget build(BuildContext context) {
    final bg = !terbuka
        ? const Color(0xFFEEECE6)
        : aksenGelap
        ? NumiWarna.malam
        : Colors.white;
    final fg = aksenGelap && terbuka ? Colors.white : NumiWarna.tinta;
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: terbuka ? onTap : null,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selesai
                  ? NumiWarna.benar
                  : terbuka
                  ? NumiWarna.garis
                  : Colors.transparent,
              width: 1.8,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                terbuka ? ikon : '🔒',
                style: const TextStyle(fontSize: 22),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: terbuka ? fg : NumiWarna.tintaPudar,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TerkunciRingkas extends StatelessWidget {
  const _TerkunciRingkas({required this.kurang});

  final List<Topik> kurang;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: NumiWarna.garis),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.lock_rounded, color: NumiWarna.tintaPudar, size: 20),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Terangi dulu pulau ini:',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final t in kurang)
                Chip(
                  avatar: Text(t.ikon),
                  label: Text(
                    t.namaPulau,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
