import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/preferensi_petualangan_repository.dart';
import '../domain/katalog_lemari_petualang.dart';
import '../features/mascot/numi_mascot_contract.dart';
import 'numi_controller.dart';

/// Repository preferensi lokal petualangan per profil.
/// Di-override di `main.dart` / `akun_app.dart` memakai Sembast; default memori
/// menjaga seluruh tes widget lama tetap mandiri tanpa setup ekstra.
final preferensiPetualanganRepositoryProvider =
    Provider<PreferensiPetualanganRepository>(
      (ref) => MemoriPreferensiPetualanganRepository(),
    );

final preferensiPetualanganProvider =
    NotifierProvider<PreferensiPetualanganController, PreferensiPetualangan>(
      PreferensiPetualanganController.new,
    );

class PreferensiPetualanganController extends Notifier<PreferensiPetualangan> {
  String _profilAktifId = '';
  int _generasiMuat = 0;
  Future<void> _antrean = Future.value();

  PreferensiPetualanganRepository get _repo =>
      ref.read(preferensiPetualanganRepositoryProvider);

  Future<T> _antrekan<T>(Future<T> Function() aksi) {
    final hasil = _antrean.then((_) => aksi());
    _antrean = hasil.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return hasil;
  }

  @override
  PreferensiPetualangan build() {
    final profilId =
        ref.watch(numiControllerProvider.select((d) => d.siswa?.id)) ?? '';
    _profilAktifId = profilId;
    final gen = ++_generasiMuat;
    _antrean = Future.value();
    if (profilId.isNotEmpty) {
      unawaited(
        _antrekan(() async {
          final pref = await _repo.muat(profilId);
          if (!ref.mounted ||
              gen != _generasiMuat ||
              _profilAktifId != profilId) {
            return;
          }
          state = pref;
        }),
      );
    }
    return const PreferensiPetualangan();
  }

  Future<void> _ubah(
    PreferensiPetualangan Function(PreferensiPetualangan saatIni) transform,
  ) => _antrekan(() async {
    if (!ref.mounted) return;
    final baru = transform(state);
    if (baru == state) return;
    state = baru;
    final id = _profilAktifId;
    if (id.isEmpty) return;
    await _repo.simpan(id, baru);
  });

  /// Pasang `Set Pakaian` hanya jika sudah terbuka oleh progres [DataBelajar].
  Future<bool> pakaiSetPakaian(TemaPakaian tema) => _antrekan(() async {
    if (!ref.mounted) return false;
    final data = ref.read(numiControllerProvider);
    final terbuka = KatalogLemariPetualang.hitungKoleksiTerbuka(data);
    final idSet = KatalogLemariPetualang.idSetUntukTema(tema);
    if (!terbuka.contains(idSet)) return false;
    final baru = state.copyWith(lemari: state.lemari.copyWith(tema: tema));
    state = baru;
    if (_profilAktifId.isNotEmpty) await _repo.simpan(_profilAktifId, baru);
    return true;
  });

  Future<void> ubahAksesorisDasar({
    bool? pakaiTopiBintang,
    bool? pakaiRanselPeta,
    bool? pakaiLenteraPijar,
  }) => _ubah(
    (s) => s.copyWith(
      lemari: s.lemari.copyWith(
        pakaiTopiBintang: pakaiTopiBintang,
        pakaiRanselPeta: pakaiRanselPeta,
        pakaiLenteraPijar: pakaiLenteraPijar,
      ),
    ),
  );

  /// Pasang atau lepas `Aksesoris Pulau` (divalidasi terhadap koleksi terbuka).
  Future<bool> pilihAksesorisPulau(String? itemId) => _antrekan(() async {
    if (!ref.mounted) return false;
    if (itemId == null) {
      final baru = state.copyWith(
        lemari: state.lemari.copyWith(hapusAksesorisPulau: true),
      );
      state = baru;
      if (_profilAktifId.isNotEmpty) await _repo.simpan(_profilAktifId, baru);
      return true;
    }
    final data = ref.read(numiControllerProvider);
    final terbuka = KatalogLemariPetualang.hitungKoleksiTerbuka(data);
    if (!terbuka.contains(itemId)) return false;
    final baru = state.copyWith(
      lemari: state.lemari.copyWith(aksesorisPulauId: itemId),
    );
    state = baru;
    if (_profilAktifId.isNotEmpty) await _repo.simpan(_profilAktifId, baru);
    return true;
  });

  Future<void> tandaiIntroPulauDitonton(String topikId) {
    final id = topikId.toUpperCase();
    return _ubah(
      (s) => s.introPulauDitonton.contains(id)
          ? s
          : s.copyWith(introPulauDitonton: {...s.introPulauDitonton, id}),
    );
  }

  Future<void> tandaiKoleksiDilihat(Set<String> ids) => _ubah(
    (s) => ids.difference(s.koleksiDilihat).isEmpty
        ? s
        : s.copyWith(koleksiDilihat: {...s.koleksiDilihat, ...ids}),
  );
}
