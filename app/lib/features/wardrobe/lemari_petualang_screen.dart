import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/audio/layanan_audio_numi.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/latar_samudra_hidup.dart';
import '../../domain/katalog_lemari_petualang.dart';
import '../../state/numi_controller.dart';
import '../../state/preferensi_petualangan_controller.dart';
import '../mascot/numi_mascot_contract.dart';
import '../mascot/numi_mascot_stage.dart';

/// Layar **`Lemari Petualang`** — koleksi gratis `Set Pakaian` & `Aksesoris Pulau`
/// yang terbuka murni dari progres belajar (tanpa koin, tanpa toko).
class LemariPetualangScreen extends ConsumerStatefulWidget {
  const LemariPetualangScreen({super.key});

  @override
  ConsumerState<LemariPetualangScreen> createState() =>
      _LemariPetualangScreenState();
}

class _LemariPetualangScreenState extends ConsumerState<LemariPetualangScreen> {
  int _lompatEpoch = 0;
  EkspresiNumi _ekspresi = EkspresiNumi.idle;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final data = ref.read(numiControllerProvider);
      final terbuka = KatalogLemariPetualang.hitungKoleksiTerbuka(data);
      unawaited(
        ref
            .read(preferensiPetualanganProvider.notifier)
            .tandaiKoleksiDilihat(terbuka),
      );
    });
  }

  void _reaksiGanti() {
    unawaited(ref.read(layananAudioProvider).putarSfx(SfxNumi.lemariPasang));
    setState(() {
      _lompatEpoch++;
      _ekspresi = EkspresiNumi.bangga;
    });
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(numiControllerProvider);
    final pref = ref.watch(preferensiPetualanganProvider);
    final terbuka = KatalogLemariPetualang.hitungKoleksiTerbuka(data);
    final lemari = pref.lemari;
    final totalKoleksi = KatalogLemariPetualang.semuaItem.length;

    return Scaffold(
      body: LatarSamudraHidup(
        scrimKontras: true,
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 16, 4),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: 'Kembali ke peta',
                      icon: const Icon(
                        Icons.arrow_back_rounded,
                        size: 30,
                        color: NumiWarna.tinta,
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    Expanded(
                      child: Text(
                        'Lemari Petualang',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: NumiWarna.kartu,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: NumiWarna.garis),
                      ),
                      child: Text(
                        '${terbuka.length}/$totalKoleksi terbuka',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: NumiWarna.tinta,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, batas) {
                    final mendatar = batas.maxWidth >= 680;
                    final panggungNumi = SizedBox(
                      width: mendatar ? 240 : 210,
                      height: mendatar ? 240 : 196,
                      child: NumiMascotStage(
                        ekspresi: _ekspresi,
                        lemari: lemari,
                        jumpTriggerEpoch: _lompatEpoch,
                        config: const NumiStageConfig(intensitasPijar: 0.95),
                      ),
                    );
                    final daftarKoleksi = ListView(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                      children: [
                        const _JudulBagian(
                          judul: 'Set Pakaian',
                          subjudul: '',
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            for (final item
                                in KatalogLemariPetualang.daftarSetPakaian)
                              _KartuSetPakaian(
                                item: item,
                                terbuka: terbuka.contains(item.id),
                                dipakai: lemari.tema == item.temaPakaian,
                                onPilih: () async {
                                  final ok = await ref
                                      .read(
                                        preferensiPetualanganProvider.notifier,
                                      )
                                      .pakaiSetPakaian(item.temaPakaian!);
                                  if (ok && mounted) _reaksiGanti();
                                },
                              ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        const _JudulBagian(
                          judul: 'Perlengkapan',
                          subjudul: '',
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            _ChipPerlengkapan(
                              ikon: '👒',
                              label: 'Topi Bintang',
                              aktif: lemari.pakaiTopiBintang,
                              onTap: () async {
                                await ref
                                    .read(
                                      preferensiPetualanganProvider.notifier,
                                    )
                                    .ubahAksesorisDasar(
                                      pakaiTopiBintang: !lemari.pakaiTopiBintang,
                                    );
                                if (mounted) _reaksiGanti();
                              },
                            ),
                            _ChipPerlengkapan(
                              ikon: '🎒',
                              label: 'Ransel Peta',
                              aktif: lemari.pakaiRanselPeta,
                              onTap: () async {
                                await ref
                                    .read(
                                      preferensiPetualanganProvider.notifier,
                                    )
                                    .ubahAksesorisDasar(
                                      pakaiRanselPeta: !lemari.pakaiRanselPeta,
                                    );
                                if (mounted) _reaksiGanti();
                              },
                            ),
                            _ChipPerlengkapan(
                              ikon: '🏮',
                              label: 'Lentera Pijar',
                              aktif: lemari.pakaiLenteraPijar,
                              onTap: () async {
                                await ref
                                    .read(
                                      preferensiPetualanganProvider.notifier,
                                    )
                                    .ubahAksesorisDasar(
                                      pakaiLenteraPijar:
                                          !lemari.pakaiLenteraPijar,
                                    );
                                if (mounted) _reaksiGanti();
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        const _JudulBagian(
                          judul: 'Aksesoris Pulau',
                          subjudul: '',
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            for (final item
                                in KatalogLemariPetualang.daftarAksesorisPulau)
                              _KartuAksesorisPulau(
                                item: item,
                                terbuka: terbuka.contains(item.id),
                                dipakai: lemari.aksesorisPulauId == item.id,
                                onTap: () async {
                                  final target =
                                      lemari.aksesorisPulauId == item.id
                                      ? null
                                      : item.id;
                                  final ok = await ref
                                      .read(
                                        preferensiPetualanganProvider.notifier,
                                      )
                                      .pilihAksesorisPulau(target);
                                  if (ok && mounted) _reaksiGanti();
                                },
                              ),
                          ],
                        ),
                      ],
                    );

                    if (mendatar) {
                      return Row(
                        children: [
                          SizedBox(
                            width: 280,
                            child: Center(child: panggungNumi),
                          ),
                          Expanded(child: daftarKoleksi),
                        ],
                      );
                    }
                    return Column(
                      children: [
                        SizedBox(
                          height: 212,
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: panggungNumi,
                          ),
                        ),
                        Expanded(child: daftarKoleksi),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _JudulBagian extends StatelessWidget {
  const _JudulBagian({required this.judul, required this.subjudul});

  final String judul;
  final String subjudul;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(judul, style: Theme.of(context).textTheme.titleLarge),
      if (subjudul.isNotEmpty)
        Text(
          subjudul,
          style: const TextStyle(fontSize: 13, color: NumiWarna.tintaPudar),
        ),
    ],
  );
}

class _KartuSetPakaian extends StatelessWidget {
  const _KartuSetPakaian({
    required this.item,
    required this.terbuka,
    required this.dipakai,
    required this.onPilih,
  });

  final ItemLemari item;
  final bool terbuka;
  final bool dipakai;
  final VoidCallback onPilih;

  @override
  Widget build(BuildContext context) {
    final aksen = switch (item.temaPakaian) {
      TemaPakaian.pulauPelangi => const Color(0xFFC25C49),
      TemaPakaian.lautanBintang => const Color(0xFF344985),
      _ => const Color(0xFF6B948B),
    };
    return SizedBox(
      width: 158,
      child: Material(
        color: dipakai
            ? NumiWarna.cahayaMuda.withValues(alpha: 0.42)
            : NumiWarna.kartu,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: terbuka ? onPilih : null,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: dipakai
                    ? NumiWarna.cahaya
                    : (terbuka ? aksen.withValues(alpha: 0.5) : NumiWarna.garis),
                width: dipakai ? 2.5 : 1.5,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      terbuka ? item.ikon : '🔒',
                      style: const TextStyle(fontSize: 26),
                    ),
                    const Spacer(),
                    if (dipakai)
                      const Icon(
                        Icons.check_circle_rounded,
                        color: NumiWarna.benar,
                        size: 22,
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  item.nama,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: terbuka ? NumiWarna.tinta : NumiWarna.tintaPudar,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  terbuka ? (dipakai ? 'Sedang dipakai' : 'Ketuk untuk pakai') : item.syaratSingkat,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: NumiWarna.tintaPudar,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ChipPerlengkapan extends StatelessWidget {
  const _ChipPerlengkapan({
    required this.ikon,
    required this.label,
    required this.aktif,
    required this.onTap,
  });

  final String ikon;
  final String label;
  final bool aktif;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => FilterChip(
    selected: aktif,
    onSelected: (_) => onTap(),
    avatar: Text(ikon, style: const TextStyle(fontSize: 18)),
    label: Text(
      label,
      style: const TextStyle(
        fontWeight: FontWeight.w700,
        color: NumiWarna.tinta,
      ),
    ),
    selectedColor: NumiWarna.cahayaMuda,
    backgroundColor: NumiWarna.kartu,
    side: BorderSide(color: aktif ? NumiWarna.cahaya : NumiWarna.garis),
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
  );
}

class _KartuAksesorisPulau extends StatelessWidget {
  const _KartuAksesorisPulau({
    required this.item,
    required this.terbuka,
    required this.dipakai,
    required this.onTap,
  });

  final ItemLemari item;
  final bool terbuka;
  final bool dipakai;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 158,
    child: Material(
      color: dipakai
          ? NumiWarna.benarMuda
          : (terbuka
                ? NumiWarna.kartu
                : NumiWarna.kartu.withValues(alpha: 0.65)),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: (terbuka || dipakai) ? onTap : null,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: dipakai ? NumiWarna.benar : NumiWarna.garis,
              width: dipakai ? 2 : 1.2,
            ),
          ),
          child: Row(
            children: [
              Text(
                terbuka ? item.ikon : '🔒',
                style: const TextStyle(fontSize: 24),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.nama,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 12.5,
                        color: terbuka ? NumiWarna.tinta : NumiWarna.tintaPudar,
                      ),
                    ),
                    Text(
                      terbuka
                          ? (dipakai ? 'Terpasang' : 'Ketuk pasang')
                          : item.syaratSingkat,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10.5,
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
    ),
  );
}
