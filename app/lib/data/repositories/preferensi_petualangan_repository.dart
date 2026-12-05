import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:sembast/sembast.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/mascot/numi_mascot_contract.dart';

/// Preferensi lokal petualangan per `profilId` yang sengaja dipisahkan dari
/// `DataBelajar` (`versi: 5`) agar sinkronisasi Firestore 100% kompatibel mundur.
@immutable
class PreferensiPetualangan {
  const PreferensiPetualangan({
    this.lemari = const NumiWardrobeState(),
    this.introPulauDitonton = const {},
    this.koleksiDilihat = const {},
  });

  final NumiWardrobeState lemari;
  final Set<String> introPulauDitonton;
  final Set<String> koleksiDilihat;

  PreferensiPetualangan copyWith({
    NumiWardrobeState? lemari,
    Set<String>? introPulauDitonton,
    Set<String>? koleksiDilihat,
  }) => PreferensiPetualangan(
    lemari: lemari ?? this.lemari,
    introPulauDitonton: introPulauDitonton ?? this.introPulauDitonton,
    koleksiDilihat: koleksiDilihat ?? this.koleksiDilihat,
  );

  Map<String, dynamic> toJson() => {
    'lemari': lemari.toJson(),
    'introPulauDitonton': introPulauDitonton.toList()..sort(),
    'koleksiDilihat': koleksiDilihat.toList()..sort(),
  };

  factory PreferensiPetualangan.fromJson(Map<String, dynamic> json) {
    final lemariMap = json['lemari'] is Map
        ? Map<String, dynamic>.from(json['lemari'] as Map)
        : const <String, dynamic>{};
    return PreferensiPetualangan(
      lemari: NumiWardrobeState.fromJson(lemariMap),
      introPulauDitonton: (json['introPulauDitonton'] as List? ?? const [])
          .whereType<String>()
          .toSet(),
      koleksiDilihat: (json['koleksiDilihat'] as List? ?? const [])
          .whereType<String>()
          .toSet(),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is PreferensiPetualangan &&
      other.lemari == lemari &&
      setEquals(other.introPulauDitonton, introPulauDitonton) &&
      setEquals(other.koleksiDilihat, koleksiDilihat);

  @override
  int get hashCode => Object.hash(
    lemari,
    Object.hashAllUnordered(introPulauDitonton),
    Object.hashAllUnordered(koleksiDilihat),
  );
}

/// Kontrak persistensi lokal preferensi petualangan (`Lemari Petualang` &
/// status `Intro Pulau` yang sudah ditonton) per `profilId`.
abstract class PreferensiPetualanganRepository {
  Future<PreferensiPetualangan> muat(String profilId);
  Future<void> simpan(String profilId, PreferensiPetualangan pref);
  Future<void> reset(String profilId);
}

/// Implementasi produksi memakai store Sembast lokal **`preferensi-petualangan`**
/// (identik pola `sinkron-profil`) dengan fallback `SharedPreferences`.
class LocalPreferensiPetualanganRepository
    implements PreferensiPetualanganRepository {
  LocalPreferensiPetualanganRepository({
    this.database,
    this.databaseUntuk,
    this.prefs,
  });

  final Database? database;
  final Future<Database> Function()? databaseUntuk;
  final SharedPreferences? prefs;
  Database? _terbuka;

  static const namaStore = 'preferensi-petualangan';
  final _store = stringMapStoreFactory.store(namaStore);

  Future<Database?> _db() async {
    if (database != null) return database;
    final buka = databaseUntuk;
    if (buka == null) return null;
    return _terbuka ??= await buka();
  }

  String _kunciPrefs(String profilId) =>
      'numi.preferensi_petualangan.v1.$profilId';

  @override
  Future<PreferensiPetualangan> muat(String profilId) async {
    if (profilId.isEmpty) return const PreferensiPetualangan();
    try {
      final db = await _db();
      if (db != null) {
        final raw = await _store.record(profilId).get(db);
        if (raw != null) {
          return PreferensiPetualangan.fromJson(Map<String, dynamic>.from(raw));
        }
      }
    } catch (_) {
      // Jatuh kembali ke SharedPreferences bila database tidak tersedia.
    }
    try {
      final p = prefs ?? await SharedPreferences.getInstance();
      final teks = p.getString(_kunciPrefs(profilId));
      if (teks != null && teks.isNotEmpty) {
        final decoded = jsonDecode(teks);
        if (decoded is Map) {
          return PreferensiPetualangan.fromJson(
            Map<String, dynamic>.from(decoded),
          );
        }
      }
    } catch (_) {
      // Fallback aman ke default.
    }
    return const PreferensiPetualangan();
  }

  @override
  Future<void> simpan(String profilId, PreferensiPetualangan pref) async {
    if (profilId.isEmpty) return;
    final json = pref.toJson();
    var tersimpanDb = false;
    try {
      final db = await _db();
      if (db != null) {
        await _store.record(profilId).put(db, json);
        tersimpanDb = true;
      }
    } catch (_) {
      tersimpanDb = false;
    }
    if (!tersimpanDb || prefs != null) {
      try {
        final p = prefs ?? await SharedPreferences.getInstance();
        await p.setString(_kunciPrefs(profilId), jsonEncode(json));
      } catch (_) {
        // Preferensi kosmetik lokal tidak boleh memblokir alur belajar.
      }
    }
  }

  @override
  Future<void> reset(String profilId) async {
    if (profilId.isEmpty) return;
    try {
      final db = await _db();
      if (db != null) {
        await _store.record(profilId).delete(db);
      }
    } catch (_) {}
    try {
      final p = prefs ?? await SharedPreferences.getInstance();
      await p.remove(_kunciPrefs(profilId));
    } catch (_) {}
  }
}

/// Implementasi memori untuk unit & widget test.
class MemoriPreferensiPetualanganRepository
    implements PreferensiPetualanganRepository {
  final Map<String, PreferensiPetualangan> _data = {};

  @override
  Future<PreferensiPetualangan> muat(String profilId) async =>
      _data[profilId] ?? const PreferensiPetualangan();

  @override
  Future<void> simpan(String profilId, PreferensiPetualangan pref) async {
    _data[profilId] = pref;
  }

  @override
  Future<void> reset(String profilId) async {
    _data.remove(profilId);
  }
}
