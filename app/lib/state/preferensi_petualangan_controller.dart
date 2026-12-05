import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/data_belajar.dart';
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

/// Sinyal satu arah (tanpa siklus provider) yang dinaikkan ketika profil
/// anak direset dari Ruang Orang Tua agar [PreferensiPetualanganController]
/// ikut membangun ulang state bersih.
class _ResetPreferensiEpoch extends Notifier<int> {
  @override
  int build() => 0;

  void naikkan() => state = state + 1;
}

final resetPreferensiEpochProvider =
    NotifierProvider<_ResetPreferensiEpoch, int>(_ResetPreferensiEpoch.new);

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
    ref.watch(resetPreferensiEpochProvider);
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
          final bersih = _bersihkanTerhadapProgres(
            pref,
            ref.read(numiControllerProvider),
          );
          state = bersih;
          if (bersih != pref) {
            await _repo.simpan(profilId, bersih);
          }
        }),
      );
    }
    return const PreferensiPetualangan();
  }

  PreferensiPetualangan _bersihkanTerhadapProgres(
    PreferensiPetualangan pref,
    DataBelajar data,
  ) {
    final terbuka = KatalogLemariPetualang.hitungKoleksiTerbuka(data);
    var lemari = pref.lemari;
    final idSet = KatalogLemariPetualang.idSetUntukTema(lemari.tema);
    if (!terbuka.contains(idSet)) {
      lemari = lemari.copyWith(tema: TemaPakaian.telukPagi);
    }
    final pin = lemari.aksesorisPulauId;
    if (pin != null && !terbuka.contains(pin)) {
      lemari = lemari.copyWith(hapusAksesorisPulau: true);
    }
    if (lemari == pref.lemari) return pref;
    return pref.copyWith(lemari: lemari);
  }

  /// Mereset seluruh preferensi kosmetik & status intro pulau untuk profil aktif
  /// (dipanggil ketika progres profil dihapus dari Ruang Orang Tua).
  Future<void> resetProfil() => _antrekan(() async {
    if (!ref.mounted) return;
    state = const PreferensiPetualangan();
    final id = _profilAktifId;
    if (id.isNotEmpty) {
      await _repo.reset(id);
    }
  });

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
