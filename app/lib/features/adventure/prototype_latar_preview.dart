// PROTOTYPE THROWAWAY — Tiket 05 (Prototipe Visual 3 Pulau Percontohan & Bioma Peta).
//
// Hanya aktif saat `kDebugMode` dengan `--dart-define=NUMI_PROTOTYPE_LATAR=true`
// agar tidak pernah masuk ke build rilis atau mengubah persistensi pengguna.
//
// Pertanyaan yang diuji:
// "Apakah latar kaya multi-lapis ter-cache T01, T07, T12 + scrim tipis + bioma
//  3 Wilayah peta terlihat indah, tidak monoton, mudah dibaca saat mengerjakan
//  soal di Portrait & Landscape, dan tetap 60 fps?"

import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/latar_samudra_hidup.dart';
import '../../data/content/daftar_topik.dart';
import '../../data/content/generator_soal.dart';
import '../../data/models/bukti_skill.dart';
import '../../data/models/catatan_belajar.dart';
import '../../data/models/data_belajar.dart';
import '../../data/models/siswa.dart';
import '../../data/models/soal.dart';
import '../../data/models/topik.dart';
import '../../data/repositories/numi_repository.dart';
import '../../data/repositories/preferensi_petualangan_repository.dart';
import '../../state/numi_controller.dart';
import '../../state/preferensi_petualangan_controller.dart';
import '../home/home_shell.dart';
import '../mascot/numi_mascot_contract.dart';
import '../quiz/pemutar_soal.dart';
import 'daftar_intro_pulau.dart';
import 'panggung_intro_pulau.dart';

class _RepositoryPrototipeMemori implements NumiRepository {
  _RepositoryPrototipeMemori(this._data);
  DataBelajar _data;

  @override
  Future<DataBelajar> muat() async => _data;

  @override
  Future<void> simpan(DataBelajar data) async {
    _data = data;
  }

  @override
  Future<void> hapus() async {}
}

enum _ModePreview {
  petaBioma('Peta Samudra Angka · 3 Bioma'),
  t01Intro('T01 Pulau Kerikil · Intro (0% scrim)'),
  t01Soal('T01 Pulau Kerikil · Soal (24% scrim)'),
  t07Intro('T07 Pulau Kupu-kupu · Intro (0% scrim)'),
  t07Soal('T07 Pulau Kupu-kupu · Soal (24% scrim)'),
  t12Intro('T12 Pulau Mercusuar · Intro (0% scrim)'),
  t12Soal('T12 Pulau Mercusuar · Soal (34% scrim)');

  const _ModePreview(this.label);
  final String label;
}

/// Layar prototipe interaktif dengan bilah pemindah melayang di bawah untuk
/// meninjau Peta 3 Bioma serta `T01`, `T07`, dan `T12` (Intro & Soal, Portrait & Landscape).
class PrototypeLatarPreviewApp extends StatefulWidget {
  const PrototypeLatarPreviewApp({super.key});

  @override
  State<PrototypeLatarPreviewApp> createState() =>
      _PrototypeLatarPreviewAppState();
}

class _PrototypeLatarPreviewAppState extends State<PrototypeLatarPreviewApp> {
  int _indeks = 0;
  bool _modePortrait = false;
  bool _mercusuarMenyala = true;

  late final DataBelajar _dataDemo = DataBelajar(
    siswa: Siswa(
      id: 'proto-latar',
      nama: 'Nadia',
      kelas: 3,
      dibuatPada: DateTime(2026, 12, 4),
    ),
    aksesMateri: {
      for (final t in daftarTopik)
        t.id: AksesMateri(
          topikId: t.id,
          terbuka: true,
          alasan: 'Terbuka (Prototipe)',
        ),
    },
    buktiSkill: {
      'T01': BuktiSkill(
        topikId: 'T01',
        skillId: 'T01.1',
        status: StatusBukti.buktiAwal,
        benar: 5,
        total: 5,
        bantuan: 0,
        sumberSesi: 'proto-1',
        waktu: DateTime(2026, 12, 4),
        versiKebijakan: 'v1',
        versiButir: const ['v1'],
      ),
      'T02': BuktiSkill(
        topikId: 'T02',
        skillId: 'T02.1',
        status: StatusBukti.buktiAwal,
        benar: 5,
        total: 5,
        bantuan: 0,
        sumberSesi: 'proto-2',
        waktu: DateTime(2026, 12, 4),
        versiKebijakan: 'v1',
        versiButir: const ['v1'],
      ),
      'T07': BuktiSkill(
        topikId: 'T07',
        skillId: 'T07.1',
        status: StatusBukti.indikasiLatihan,
        benar: 3,
        total: 5,
        bantuan: 0,
        sumberSesi: 'proto-3',
        waktu: DateTime(2026, 12, 4),
        versiKebijakan: 'v1',
        versiButir: const ['v1'],
      ),
    },
    xp: 480,
  );

  late final _RepositoryPrototipeMemori _repo = _RepositoryPrototipeMemori(
    _dataDemo,
  );
  late final MemoriPreferensiPetualanganRepository _prefRepo =
      MemoriPreferensiPetualanganRepository();

  late final Map<String, List<Soal>> _soalDemo = {
    'T01': GeneratorSoal(Random(7)).buat('T01', 5, tingkat: 1),
    'T07': GeneratorSoal(Random(11)).buat('T07', 5, tingkat: 1),
    'T12': GeneratorSoal(Random(13)).buat('T12', 5, tingkat: 1),
  };

  _ModePreview get _mode => _ModePreview.values[_indeks];

  void _geser(int delta) {
    setState(() {
      _indeks =
          (_indeks + delta + _ModePreview.values.length) %
          _ModePreview.values.length;
    });
  }

  Widget _bangunLayarAktif() {
    return switch (_mode) {
      _ModePreview.petaBioma => const HomeShell(key: ValueKey('peta')),
      _ModePreview.t01Intro => PanggungIntroPulau(
        key: const ValueKey('t01-intro'),
        spec: introPulauUntuk('T01'),
        namaPanggilan: 'Nadia',
        fase: Fase.a,
        onSelesai: () => _geser(1),
      ),
      _ModePreview.t01Soal => _LayarSoalPrototipe(
        key: ValueKey('t01-soal-$_mercusuarMenyala'),
        topikId: 'T01',
        judul: 'T01 · Pulau Kerikil',
        soal: _soalDemo['T01']!,
        mercusuarMenyala: _mercusuarMenyala,
      ),
      _ModePreview.t07Intro => PanggungIntroPulau(
        key: const ValueKey('t07-intro'),
        spec: introPulauUntuk('T07'),
        namaPanggilan: 'Nadia',
        fase: Fase.b,
        onSelesai: () => _geser(1),
      ),
      _ModePreview.t07Soal => _LayarSoalPrototipe(
        key: const ValueKey('t07-soal'),
        topikId: 'T07',
        judul: 'T07 · Pulau Kupu-kupu',
        soal: _soalDemo['T07']!,
        mercusuarMenyala: false,
      ),
      _ModePreview.t12Intro => PanggungIntroPulau(
        key: const ValueKey('t12-intro'),
        spec: introPulauUntuk('T12'),
        namaPanggilan: 'Nadia',
        fase: Fase.c,
        onSelesai: () => _geser(1),
      ),
      _ModePreview.t12Soal => _LayarSoalPrototipe(
        key: const ValueKey('t12-soal'),
        topikId: 'T12',
        judul: 'T12 · Pulau Mercusuar',
        soal: _soalDemo['T12']!,
        mercusuarMenyala: true,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    return ProviderScope(
      overrides: [
        repositoryProvider.overrideWithValue(_repo),
        dataAwalProvider.overrideWithValue(_dataDemo),
        preferensiPetualanganRepositoryProvider.overrideWithValue(_prefRepo),
      ],
      child: NumiWardrobeScope(
        lemari: const NumiWardrobeState(),
        child: MaterialApp(
          title: 'Numi · Prototipe Latar Kaya (Tiket 05)',
        debugShowCheckedModeBanner: false,
        theme: NumiTema.terang,
        home: CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
                _geser(-1),
            const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
                _geser(1),
          },
          child: Focus(
            autofocus: true,
            child: Scaffold(
              backgroundColor: const Color(0xFF0E1B2A),
              body: Stack(
                fit: StackFit.expand,
                children: [
                  if (_modePortrait)
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 12, bottom: 72),
                        child: Container(
                          width: 390,
                          height: 844,
                          clipBehavior: Clip.antiAlias,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(32),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.25),
                              width: 4,
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x66000000),
                                blurRadius: 32,
                                offset: Offset(0, 12),
                              ),
                            ],
                          ),
                          child: MediaQuery(
                            data: MediaQuery.of(
                              context,
                            ).copyWith(size: const Size(390, 844)),
                            child: _bangunLayarAktif(),
                          ),
                        ),
                      ),
                    )
                  else
                    _bangunLayarAktif(),
                  // Bilah pemindah prototipe melayang (UI.md).
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 12,
                    child: Center(
                      child: Material(
                        color: const Color(0xEE142336),
                        elevation: 10,
                        borderRadius: BorderRadius.circular(999),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: NumiWarna.cahaya.withValues(alpha: 0.55),
                              width: 1.4,
                            ),
                          ),
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: 'Varian sebelumnya (←)',
                                  icon: const Icon(
                                    Icons.chevron_left_rounded,
                                    color: Colors.white,
                                  ),
                                  onPressed: () => _geser(-1),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: NumiWarna.cahaya.withValues(
                                      alpha: 0.18,
                                    ),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    '${_indeks + 1}/${_ModePreview.values.length} · ${_mode.label}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Varian berikutnya (→)',
                                  icon: const Icon(
                                    Icons.chevron_right_rounded,
                                    color: Colors.white,
                                  ),
                                  onPressed: () => _geser(1),
                                ),
                                const SizedBox(width: 4),
                                FilterChip(
                                  selected: _modePortrait,
                                  onSelected: (v) =>
                                      setState(() => _modePortrait = v),
                                  label: Text(
                                    _modePortrait ? '390×844' : 'Layar Penuh',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: _modePortrait
                                          ? const Color(0xFF142336)
                                          : Colors.white,
                                    ),
                                  ),
                                  backgroundColor: const Color(0xFF233954),
                                  selectedColor: NumiWarna.cahaya,
                                  checkmarkColor: const Color(0xFF142336),
                                  side: BorderSide.none,
                                ),
                                if (_mode == _ModePreview.t01Soal) ...[
                                  const SizedBox(width: 6),
                                  FilterChip(
                                    selected: _mercusuarMenyala,
                                    onSelected: (v) =>
                                        setState(() => _mercusuarMenyala = v),
                                    label: Text(
                                      _mercusuarMenyala
                                          ? 'Mercusuar Menyala'
                                          : 'Mercusuar Padam',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: _mercusuarMenyala
                                            ? const Color(0xFF142336)
                                            : Colors.white,
                                      ),
                                    ),
                                    backgroundColor: const Color(0xFF233954),
                                    selectedColor: NumiWarna.cahaya,
                                    checkmarkColor: const Color(0xFF142336),
                                    side: BorderSide.none,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LayarSoalPrototipe extends StatelessWidget {
  const _LayarSoalPrototipe({
    super.key,
    required this.topikId,
    required this.judul,
    required this.soal,
    required this.mercusuarMenyala,
  });

  final String topikId;
  final String judul;
  final List<Soal> soal;
  final bool mercusuarMenyala;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LatarSamudraHidup(
        topikId: topikId,
        scrimKontras: true,
        mercusuarMenyala: mercusuarMenyala,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 58),
          child: PemutarSoal(
            soal: soal,
            konteks: KonteksJawaban.lesson,
            judul: judul,
            onSelesai: (_) {},
          ),
        ),
      ),
    );
  }
}
