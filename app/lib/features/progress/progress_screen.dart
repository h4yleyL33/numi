import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/audio/tombol_audio_anak.dart';
import '../../core/config/app_config.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/tanggal.dart';
import '../../core/widgets/bilah_progres.dart';
import '../../core/widgets/latar_samudra_hidup.dart';
import '../../core/widgets/transisi.dart';
import '../../data/content/daftar_lencana.dart';
import '../../data/models/badge.dart';
import '../../data/models/catatan_belajar.dart';
import '../../data/models/companion_message.dart';
import '../../state/numi_controller.dart';
import '../account/gerbang_wali.dart';
import '../mascot/numi_mascot.dart';
import '../onboarding/splash_screen.dart';
import 'progres_wali_screen.dart';

/// UC-006: XP, level, streak, dan lencana. Ringkasan untuk orang tua dan
/// keterangan aturan ada di bagian bawah yang tertutup sejak awal.
class ProgressScreen extends ConsumerWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(numiControllerProvider);
    final progres = ref.watch(progressServiceProvider);
    final hariIni = ref.read(jamProvider)();
    final streak = progres.streak(data.streakLog, hariIni);
    final level = progres.level(data.xp);
    final aktif = data.streakLog.map((l) => l.tanggal).toSet();

    return Scaffold(
      body: LatarSamudraHidup(
        scrimKontras: true,
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
                children: [
              Row(
                children: [
                  if (Navigator.of(context).canPop())
                    IconButton(
                      tooltip: 'Kembali ke peta',
                      icon: const Icon(
                        Icons.arrow_back_rounded,
                        size: 28,
                        color: NumiWarna.tinta,
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  Expanded(
                    child: Text(
                      'Progres',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                  ),
                  const TombolMuteAnak(),
                ],
              ),
            const SizedBox(height: 4),
            const Text(
              'Jejak petualanganmu',
              style: TextStyle(color: NumiWarna.tintaPudar),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: NumiWarna.kartu,
                border: Border.all(color: NumiWarna.garis),
                borderRadius: BorderRadius.circular(28),
              ),
              child: Row(
                children: [
                  const NumiMascot(ukuran: 90, ekspresi: EkspresiMaskot.bangga),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          data.siswa?.nama ?? '',
                          style: const TextStyle(
                            color: NumiWarna.tinta,
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          data.siswa?.kelas == null
                              ? 'Konfirmasi kelas bersama wali'
                              : 'Kelas ${data.siswa!.kelas}',
                          style: const TextStyle(
                            color: NumiWarna.tintaPudar,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 12,
                          runSpacing: 4,
                          children: [
                            Text(
                              'Level $level',
                              style: const TextStyle(
                                color: NumiWarna.tinta,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            Text(
                              '${progres.xpDiLevel(data.xp)}/${AppConfig.xpPerLevel} XP',
                              style: const TextStyle(
                                color: NumiWarna.tintaPudar,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        BilahProgres(
                          nilai:
                              progres.xpDiLevel(data.xp) / AppConfig.xpPerLevel,
                          latar: NumiWarna.cahayaMuda,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _KartuStreak(
              sekarang: streak.sekarang,
              terbaik: streak.terbaik,
              terancam: streak.terancam,
              hari: [
                for (var i = 6; i >= 0; i--)
                  hariIni.subtract(Duration(days: i)),
              ],
              aktif: aktif,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                _Statistik(
                  ikon: '🗼',
                  nilai: '${data.jumlahBuktiAwal}',
                  label: 'Bukti awal',
                ),
                const SizedBox(width: 10),
                _Statistik(
                  ikon: '📘',
                  nilai:
                      '${data.progresLesson.values.where((p) => p.selesai).length}',
                  label: 'Lesson selesai',
                ),
                const SizedBox(width: 10),
                _Statistik(ikon: '✨', nilai: '${data.xp}', label: 'Total XP'),
              ],
            ),
            const SizedBox(height: 24),
            Text('Lencanamu', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 4),
            const Text(
              'Ketuk kartu untuk melihat syaratnya',
              style: TextStyle(color: NumiWarna.tintaPudar),
            ),
            const SizedBox(height: 12),
            _KaroselLencana(lencanaDimiliki: data.lencana),
            const SizedBox(height: 24),
            _TombolGerbangWali(
              onBukaLangsung: () => Navigator.of(context).push(
                transisiPudar(ProgresWaliScreen(onReset: _konfirmasiUlang)),
              ),
              onKetukBiasa: () async {
                if (!await bukaGerbangWali(context) || !context.mounted) return;
                await Navigator.of(context).push(
                  transisiPudar(ProgresWaliScreen(onReset: _konfirmasiUlang)),
                );
              },
            ),
            _Lipatan(
              judul: 'Keterangan',
              children: const [
                Text(
                  'Setiap jawaban benar memberi ${AppConfig.xpPerBenar} XP. Lesson yang selesai memberi tambahan '
                  '${AppConfig.xpLessonSelesai} XP, dan mercusuar yang menyala memberi ${AppConfig.xpMasteryLulus} XP. '
                  'Setiap ${AppConfig.xpPerLevel} XP, level naik satu.\n\n'
                  'Nyala api bertambah setiap hari kamu belajar. Kalau satu hari terlewat, nyalanya mulai dari nol lagi.\n\n'
                  'Lesson dianggap selesai kalau minimal ${AppConfig.minBenarLesson} dari ${AppConfig.soalPerLesson} '
                  'soal benar. Bukti awal mastery memakai lima jawaban benar tanpa bantuan.',
                  style: TextStyle(height: 1.5),
                ),
              ],
            ),
            ],
          ),
        ),
      ),
      ),
      ),
    );
  }

  Future<void> _konfirmasiUlang(BuildContext context, WidgetRef ref) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Mulai dari awal?'),
        content: const Text(
          'Progres, XP, dan lencana profil ini akan direset. '
          'Jika sinkronisasi aktif, reset juga akan dikirim ke Firebase.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (yakin != true || !context.mounted) return;
    try {
      await ref.read(numiControllerProvider.notifier).mulaiUlang();
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Progres belum direset. Coba lagi.')),
        );
      }
      return;
    }
    if (!context.mounted) return;
    Navigator.of(context)
        .pushAndRemoveUntil(transisiPudar(const SplashScreen()), (_) => false);
  }
}

class _KartuStreak extends StatefulWidget {
  const _KartuStreak({
    required this.sekarang,
    required this.terbaik,
    required this.terancam,
    required this.hari,
    required this.aktif,
  });

  final int sekarang;
  final int terbaik;
  final bool terancam;
  final List<DateTime> hari;
  final Set<String> aktif;

  @override
  State<_KartuStreak> createState() => _KartuStreakState();
}

class _KartuStreakState extends State<_KartuStreak>
    with SingleTickerProviderStateMixin {
  late final AnimationController _api = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  bool _animasiBerjalan = false;
  static const _namaHari = ['Sn', 'Sl', 'Rb', 'Km', 'Jm', 'Sb', 'Mg'];

  void _selaraskanApi() {
    final aktif = !widget.terancam && !MediaQuery.disableAnimationsOf(context);
    if (aktif == _animasiBerjalan) return;
    _animasiBerjalan = aktif;
    if (aktif) {
      _api.repeat(reverse: true);
    } else {
      _api.stop();
      _api.value = 0.0;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _selaraskanApi();
  }

  @override
  void didUpdateWidget(covariant _KartuStreak oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.terancam != widget.terancam) {
      _selaraskanApi();
    }
  }

  @override
  void dispose() {
    _api.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFEDE7DA), width: 2),
      ),
      child: Column(
        children: [
          Row(
            children: [
              AnimatedBuilder(
                animation: _api,
                builder: (context, child) => Transform.scale(
                  scale: widget.terancam ? 0.9 : 1 + _api.value * 0.12,
                  alignment: Alignment.bottomCenter,
                  child: child,
                ),
                child: Text(
                  widget.terancam ? '🕯️' : '🔥',
                  style: const TextStyle(fontSize: 44),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${widget.sekarang} hari',
                      style: const TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      widget.terancam
                          ? 'Belajar hari ini supaya nyalanya tidak padam'
                          : 'Nyala api belajarmu',
                      style: const TextStyle(color: NumiWarna.tintaPudar),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Column(
                  children: [
                    const Text(
                      'Terbaik',
                      style: TextStyle(color: NumiWarna.tintaPudar),
                    ),
                    Text(
                      '${widget.terbaik}',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final h in widget.hari)
                Column(
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: widget.aktif.contains(kunciTanggal(h))
                            ? NumiWarna.cahaya
                            : const Color(0xFFF1ECE1),
                      ),
                      child: widget.aktif.contains(kunciTanggal(h))
                          ? const Icon(
                              Icons.local_fire_department_rounded,
                              size: 20,
                              color: Colors.white,
                            )
                          : null,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _namaHari[h.weekday - 1],
                      style: const TextStyle(
                        fontSize: 12,
                        color: NumiWarna.tintaPudar,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Statistik extends StatelessWidget {
  const _Statistik({
    required this.ikon,
    required this.nilai,
    required this.label,
  });

  final String ikon;
  final String nilai;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          children: [
            Text(ikon, style: const TextStyle(fontSize: 24)),
            Text(
              nilai,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
            ),
            Text(
              label,
              style: const TextStyle(fontSize: 12, color: NumiWarna.tintaPudar),
            ),
          ],
        ),
      ),
    );
  }
}

/// Kartu lencana yang berbalik saat diketuk: depan ikon, belakang syarat.
class KartuLencana extends StatefulWidget {
  const KartuLencana({
    super.key,
    required this.lencana,
    required this.diperoleh,
  });

  final Lencana lencana;
  final DateTime? diperoleh;

  @override
  State<KartuLencana> createState() => _KartuLencanaState();
}

class _KartuLencanaState extends State<KartuLencana>
    with SingleTickerProviderStateMixin {
  late final AnimationController _balik = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 550),
  );

  @override
  void dispose() {
    _balik.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final milik = widget.diperoleh != null;
    return GestureDetector(
      onTap: () => _balik.isCompleted ? _balik.reverse() : _balik.forward(),
      child: AnimatedBuilder(
        animation: _balik,
        builder: (context, _) {
          final sudut = Curves.easeInOutBack.transform(_balik.value) * pi;
          final belakang = sudut > pi / 2;
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.0015)
              ..rotateY(sudut),
            child: belakang
                ? Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.rotationY(pi),
                    child: _sisi(
                      warna: milik ? NumiWarna.malam : const Color(0xFF8E8BA8),
                      isi: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            widget.lencana.syarat,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              height: 1.4,
                            ),
                          ),
                          if (milik) ...[
                            const SizedBox(height: 8),
                            Text(
                              'Didapat ${kunciTanggal(widget.diperoleh!)}',
                              style: const TextStyle(
                                color: NumiWarna.cahayaMuda,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  )
                : _sisi(
                    warna: milik ? NumiWarna.cahaya : const Color(0xFFE9E5DA),
                    isi: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Opacity(
                          opacity: milik ? 1 : 0.35,
                          child: Text(
                            widget.lencana.ikon,
                            style: const TextStyle(fontSize: 56),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          widget.lencana.nama,
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 17,
                            color: milik
                                ? NumiWarna.tinta
                                : NumiWarna.tintaPudar,
                          ),
                        ),
                        if (!milik)
                          const Icon(
                            Icons.lock_rounded,
                            size: 18,
                            color: NumiWarna.tintaPudar,
                          ),
                      ],
                    ),
                  ),
          );
        },
      ),
    );
  }

  Widget _sisi({required Color warna, required Widget isi}) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: warna,
      borderRadius: BorderRadius.circular(24),
      boxShadow: [
        BoxShadow(
          color: Color.lerp(warna, Colors.black, 0.25)!,
          offset: const Offset(0, 6),
        ),
      ],
    ),
    child: isi,
  );
}

class _Lipatan extends StatelessWidget {
  const _Lipatan({required this.judul, required this.children});

  final String judul;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        childrenPadding: const EdgeInsets.only(bottom: 12),
        expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
        title: Text(
          judul,
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            color: NumiWarna.tintaPudar,
          ),
        ),
        children: children,
      ),
    );
  }
}

/// Pintu Gerbang Wali: tahan 3 detik untuk membuka Ruang Wali secara cepat,
/// atau ketuk biasa untuk membuka lewat tantangan hitung 2 digit.
class _TombolGerbangWali extends StatefulWidget {
  const _TombolGerbangWali({
    required this.onBukaLangsung,
    required this.onKetukBiasa,
  });

  final VoidCallback onBukaLangsung;
  final VoidCallback onKetukBiasa;

  @override
  State<_TombolGerbangWali> createState() => _TombolGerbangWaliState();
}

class _TombolGerbangWaliState extends State<_TombolGerbangWali>
    with SingleTickerProviderStateMixin {
  late final AnimationController _tahan = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  );
  bool _sudahTerbukaTahan = false;

  @override
  void initState() {
    super.initState();
    _tahan.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        _sudahTerbukaTahan = true;
        _tahan.reset();
        widget.onBukaLangsung();
      }
    });
  }

  @override
  void dispose() {
    _tahan.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) {
        _sudahTerbukaTahan = false;
        _tahan.forward(from: 0);
      },
      onTapCancel: () => _tahan.reset(),
      onTapUp: (_) {
        final selesai = _sudahTerbukaTahan;
        _tahan.reset();
        if (!selesai) widget.onKetukBiasa();
      },
      child: AnimatedBuilder(
        animation: _tahan,
        builder: (context, _) => Container(
          constraints: const BoxConstraints(minHeight: 52),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: NumiWarna.kartu,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: _tahan.isAnimating ? NumiWarna.malam : NumiWarna.garis,
              width: _tahan.isAnimating ? 2 : 1.4,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                width: 24,
                height: 24,
                child: _tahan.value > 0
                    ? CircularProgressIndicator(
                        value: _tahan.value,
                        strokeWidth: 3,
                        color: NumiWarna.malam,
                      )
                    : const Icon(
                        Icons.lock_outline_rounded,
                        size: 20,
                        color: NumiWarna.malam,
                      ),
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Untuk orang tua',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: NumiWarna.tinta,
                      ),
                    ),
                    Text(
                      _tahan.isAnimating
                          ? 'Terus tahan 3 detik...'
                          : 'Tahan 3 detik atau ketuk untuk Ruang Wali',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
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

class _KaroselLencana extends StatefulWidget {
  const _KaroselLencana({required this.lencanaDimiliki});

  final List<SiswaLencana> lencanaDimiliki;

  @override
  State<_KaroselLencana> createState() => _KaroselLencanaState();
}

class _KaroselLencanaState extends State<_KaroselLencana> {
  late final PageController _ctrl = PageController(viewportFraction: 0.46);

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 200,
    child: PageView.builder(
      controller: _ctrl,
      padEnds: false,
      itemCount: daftarLencana.length,
      itemBuilder: (context, i) {
        final l = daftarLencana[i];
        final milik = widget.lencanaDimiliki
            .where((x) => x.badgeId == l.id)
            .firstOrNull;
        return Padding(
          padding: const EdgeInsets.only(right: 12),
          child: KartuLencana(
            lencana: l,
            diperoleh: milik?.waktuDiperoleh,
          ),
        );
      },
    ),
  );
}
