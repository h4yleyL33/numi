import 'dart:async';

import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_soloud/flutter_soloud.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/models/topik.dart';
import 'normalisasi_teks_numerasi.dart';

/// 12 efek suara inti Numi (Ogg Opus 48 kHz mono, tanpa buzzer keras).
enum SfxNumi {
  tombolKetuk('tombol_ketuk'),
  pilihanPilih('pilihan_pilih'),
  jawabanBenar('jawaban_benar'),
  jawabanSalahLembut('jawaban_salah_lembut'),
  comboPijar('combo_pijar'),
  langkahManipulatif('langkah_manipulatif'),
  kenalanSelesai('kenalan_selesai'),
  sesiLulus('sesi_lulus'),
  mercusuarNyala('mercusuar_nyala'),
  perahuBerlayar('perahu_berlayar'),
  numiKetuk('numi_ketuk'),
  lemariPasang('lemari_pasang');

  const SfxNumi(this.namaBerkas);

  final String namaBerkas;

  String get assetPath => 'assets/audio/sfx/$namaBerkas.ogg';
}

/// Status deteksi paket suara offline `id-ID` pada perangkat.
enum StatusTtsOffline { memeriksa, tersedia, tidakTersedia }

/// Preferensi audio lokal per perangkat (disimpan di `SharedPreferences`,
/// tidak pernah disinkronkan ke Firestore).
@immutable
class PreferensiAudio {
  const PreferensiAudio({
    this.muteAnak = false,
    this.bgmAktif = true,
    this.volumeBgm = 0.50,
    this.sfxAktif = true,
    this.volumeSfx = 1.00,
    this.suaraAktif = true,
    this.volumeSuara = 1.00,
  });

  final bool muteAnak;
  final bool bgmAktif;
  final double volumeBgm;
  final bool sfxAktif;
  final double volumeSfx;
  final bool suaraAktif;
  final double volumeSuara;

  double get bgmEfektif => muteAnak || !bgmAktif ? 0.0 : volumeBgm.clamp(0.0, 1.0);
  double get sfxEfektif => muteAnak || !sfxAktif ? 0.0 : volumeSfx.clamp(0.0, 1.0);
  double get suaraEfektif =>
      muteAnak || !suaraAktif ? 0.0 : volumeSuara.clamp(0.0, 1.0);

  PreferensiAudio copyWith({
    bool? muteAnak,
    bool? bgmAktif,
    double? volumeBgm,
    bool? sfxAktif,
    double? volumeSfx,
    bool? suaraAktif,
    double? volumeSuara,
  }) => PreferensiAudio(
    muteAnak: muteAnak ?? this.muteAnak,
    bgmAktif: bgmAktif ?? this.bgmAktif,
    volumeBgm: (volumeBgm ?? this.volumeBgm).clamp(0.0, 1.0),
    sfxAktif: sfxAktif ?? this.sfxAktif,
    volumeSfx: (volumeSfx ?? this.volumeSfx).clamp(0.0, 1.0),
    suaraAktif: suaraAktif ?? this.suaraAktif,
    volumeSuara: (volumeSuara ?? this.volumeSuara).clamp(0.0, 1.0),
  );

  @override
  bool operator ==(Object other) =>
      other is PreferensiAudio &&
      other.muteAnak == muteAnak &&
      other.bgmAktif == bgmAktif &&
      other.volumeBgm == volumeBgm &&
      other.sfxAktif == sfxAktif &&
      other.volumeSfx == volumeSfx &&
      other.suaraAktif == suaraAktif &&
      other.volumeSuara == volumeSuara;

  @override
  int get hashCode => Object.hash(
    muteAnak,
    bgmAktif,
    volumeBgm,
    sfxAktif,
    volumeSfx,
    suaraAktif,
    volumeSuara,
  );
}

/// Kontrak *backend* internal agar `LayananAudioNumi` dapat diuji secara
/// deterministik tanpa bergantung pada pustaka native FFI / kanal platform.
abstract class BackendAudioNumi {
  Future<bool> inisialisasi({
    required VoidCallback onInterupsiJeda,
    required VoidCallback onInterupsiDuck,
    required VoidCallback onInterupsiPulih,
  });

  void aturVolumeGlobal(double volume);

  void aturVolumeBgm(
    double volume, {
    Duration durasiFade = const Duration(milliseconds: 200),
  });

  void aturVolumeSfx(double volume);

  void aturVolumeSuara(double volume);

  Future<void> putarBgm(String assetPath, {required double volume});

  void jedaBgm(bool jeda);

  Future<void> putarSfx(SfxNumi sfx, {required double volume});

  Future<bool> putarNarasi(
    String assetPath, {
    required double volume,
    required VoidCallback onSelesai,
  });

  Future<void> hentikanNarasi();

  Future<bool> deteksiTtsOfflineId();

  Future<bool> mulaiTts(
    String teks, {
    required double volume,
    required double kecepatan,
    required VoidCallback onSelesai,
  });

  Future<void> hentikanTts();

  void dispose();
}

/// Backend senyap aman untuk lingkungan `flutter test` atau perangkat tanpa
/// perangkat keras audio.
class BackendAudioSenyap implements BackendAudioNumi {
  const BackendAudioSenyap();

  @override
  Future<bool> inisialisasi({
    required VoidCallback onInterupsiJeda,
    required VoidCallback onInterupsiDuck,
    required VoidCallback onInterupsiPulih,
  }) async => true;

  @override
  void aturVolumeGlobal(double volume) {}

  @override
  void aturVolumeBgm(
    double volume, {
    Duration durasiFade = const Duration(milliseconds: 200),
  }) {}

  @override
  void aturVolumeSfx(double volume) {}

  @override
  void aturVolumeSuara(double volume) {}

  @override
  Future<void> putarBgm(String assetPath, {required double volume}) async {}

  @override
  void jedaBgm(bool jeda) {}

  @override
  Future<void> putarSfx(SfxNumi sfx, {required double volume}) async {}

  @override
  Future<bool> putarNarasi(
    String assetPath, {
    required double volume,
    required VoidCallback onSelesai,
  }) async => false;

  @override
  Future<void> hentikanNarasi() async {}

  @override
  Future<bool> deteksiTtsOfflineId() async => false;

  @override
  Future<bool> mulaiTts(
    String teks, {
    required double volume,
    required double kecepatan,
    required VoidCallback onSelesai,
  }) async => false;

  @override
  Future<void> hentikanTts() async {}

  @override
  void dispose() {}
}

/// Backend produksi 3 bus `flutter_soloud` + `audio_session` + `flutter_tts`.
class _BackendSoLoudTts implements BackendAudioNumi {
  bool _siap = false;
  Bus? _bgmBus;
  Bus? _sfxBus;
  Bus? _voiceBus;

  final Map<SfxNumi, AudioSource> _sumberSfx = {};
  AudioSource? _sumberBgmAktif;
  SoundHandle? _handleBgmAktif;
  String? _pathBgmAktif;

  AudioSource? _sumberVoiceAktif;
  SoundHandle? _handleVoiceAktif;
  StreamSubscription<StreamSoundEvent>? _subVoiceEvent;

  StreamSubscription<AudioInterruptionEvent>? _subInterupsi;
  StreamSubscription<void>? _subNoisy;

  FlutterTts? _tts;
  int _ttsEpoch = 0;
  bool _sedangDijedaBgm = false;

  @override
  Future<bool> inisialisasi({
    required VoidCallback onInterupsiJeda,
    required VoidCallback onInterupsiDuck,
    required VoidCallback onInterupsiPulih,
  }) async {
    if (_siap) return true;
    try {
      await _aturAudioSession(
        onInterupsiJeda: onInterupsiJeda,
        onInterupsiDuck: onInterupsiDuck,
        onInterupsiPulih: onInterupsiPulih,
      );
      if (!SoLoud.instance.isInitialized) {
        await SoLoud.instance.init();
      }
      _bgmBus = SoLoud.instance.createMixingBus(name: 'bgmBus');
      _bgmBus!.playOnEngine(volume: 0.5);
      _sfxBus = SoLoud.instance.createMixingBus(name: 'sfxBus');
      _sfxBus!.playOnEngine(volume: 1.0);
      _voiceBus = SoLoud.instance.createMixingBus(name: 'voiceBus');
      _voiceBus!.playOnEngine(volume: 1.0);
      _siap = true;
      unawaited(_preloadSfx());
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> _aturAudioSession({
    required VoidCallback onInterupsiJeda,
    required VoidCallback onInterupsiDuck,
    required VoidCallback onInterupsiPulih,
  }) async {
    try {
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration.music());
      _subInterupsi?.cancel();
      _subInterupsi = session.interruptionEventStream.listen((event) {
        if (event.begin) {
          switch (event.type) {
            case AudioInterruptionType.duck:
              onInterupsiDuck();
            case AudioInterruptionType.pause:
            case AudioInterruptionType.unknown:
              onInterupsiJeda();
          }
        } else {
          onInterupsiPulih();
        }
      });
      _subNoisy?.cancel();
      _subNoisy = session.becomingNoisyEventStream.listen((_) {
        onInterupsiJeda();
      });
    } catch (_) {
      // Di Web / platform tanpa dukungan AudioSession penuh, abaikan dengan aman.
    }
  }

  Future<void> _preloadSfx() async {
    if (!_siap) return;
    for (final sfx in SfxNumi.values) {
      if (_sumberSfx.containsKey(sfx)) continue;
      try {
        final sumber = await SoLoud.instance.loadAsset(
          sfx.assetPath,
          mode: LoadMode.memory,
        );
        _sumberSfx[sfx] = sumber;
      } catch (_) {
        // Tetap aman meski satu aset gagal dimuat.
      }
    }
  }

  @override
  void aturVolumeGlobal(double volume) {
    if (!_siap) return;
    try {
      SoLoud.instance.setGlobalVolume(volume.clamp(0.0, 1.0));
    } catch (_) {}
  }

  @override
  void aturVolumeBgm(
    double volume, {
    Duration durasiFade = const Duration(milliseconds: 200),
  }) {
    if (!_siap) return;
    final handle = _bgmBus?.soundHandle;
    if (handle == null) return;
    try {
      SoLoud.instance.fadeVolume(handle, volume.clamp(0.0, 1.0), durasiFade);
    } catch (_) {}
  }

  @override
  void aturVolumeSfx(double volume) {
    if (!_siap) return;
    final handle = _sfxBus?.soundHandle;
    if (handle == null) return;
    try {
      SoLoud.instance.setVolume(handle, volume.clamp(0.0, 1.0));
    } catch (_) {}
  }

  @override
  void aturVolumeSuara(double volume) {
    if (!_siap) return;
    final handle = _voiceBus?.soundHandle;
    if (handle == null) return;
    try {
      SoLoud.instance.setVolume(handle, volume.clamp(0.0, 1.0));
    } catch (_) {}
  }

  @override
  Future<void> putarBgm(String assetPath, {required double volume}) async {
    if (!_siap || _bgmBus == null) return;
    if (_pathBgmAktif == assetPath && _handleBgmAktif != null) {
      aturVolumeBgm(volume);
      jedaBgm(false);
      return;
    }
    try {
      final sumberBaru = await SoLoud.instance.loadAsset(
        assetPath,
        mode: LoadMode.disk,
      );
      final sumberLama = _sumberBgmAktif;
      final handleLama = _handleBgmAktif;

      final handleBaru = _bgmBus!.play(
        sumberBaru,
        volume: 0.01,
        looping: true,
      );
      SoLoud.instance.setProtectVoice(handleBaru, true);
      SoLoud.instance.fadeVolume(
        handleBaru,
        1.0,
        const Duration(milliseconds: 420),
      );
      aturVolumeBgm(volume, durasiFade: const Duration(milliseconds: 300));

      _sumberBgmAktif = sumberBaru;
      _handleBgmAktif = handleBaru;
      _pathBgmAktif = assetPath;
      _sedangDijedaBgm = false;

      if (handleLama != null) {
        try {
          SoLoud.instance.fadeVolume(
            handleLama,
            0.0,
            const Duration(milliseconds: 320),
          );
          SoLoud.instance.scheduleStop(
            handleLama,
            const Duration(milliseconds: 350),
          );
        } catch (_) {}
      }
      if (sumberLama != null) {
        Future<void>.delayed(const Duration(milliseconds: 450), () async {
          try {
            await SoLoud.instance.disposeSource(sumberLama);
          } catch (_) {}
        });
      }
    } catch (_) {
      // Jangan pernah memblokir layar saat BGM gagal dimuat.
    }
  }

  @override
  void jedaBgm(bool jeda) {
    if (!_siap || _handleBgmAktif == null || _sedangDijedaBgm == jeda) return;
    try {
      SoLoud.instance.setPause(_handleBgmAktif!, jeda);
      _sedangDijedaBgm = jeda;
    } catch (_) {}
  }

  @override
  Future<void> putarSfx(SfxNumi sfx, {required double volume}) async {
    if (!_siap || _sfxBus == null || volume <= 0) return;
    try {
      var sumber = _sumberSfx[sfx];
      if (sumber == null) {
        sumber = await SoLoud.instance.loadAsset(
          sfx.assetPath,
          mode: LoadMode.memory,
        );
        _sumberSfx[sfx] = sumber;
      }
      aturVolumeSfx(volume);
      _sfxBus!.play(sumber, volume: 1.0);
    } catch (_) {}
  }

  @override
  Future<bool> putarNarasi(
    String assetPath, {
    required double volume,
    required VoidCallback onSelesai,
  }) async {
    if (!_siap || _voiceBus == null || volume <= 0) return false;
    await hentikanNarasi();
    try {
      // Pastikan aset benar-benar tersedia di bundle sebelum memuat ke SoLoud.
      await rootBundle.load(assetPath);
      final sumber = await SoLoud.instance.loadAsset(
        assetPath,
        mode: LoadMode.disk,
      );
      aturVolumeSuara(volume);
      final handle = _voiceBus!.play(sumber, volume: 1.0);
      SoLoud.instance.setProtectVoice(handle, true);
      _sumberVoiceAktif = sumber;
      _handleVoiceAktif = handle;
      _subVoiceEvent = sumber.soundEvents.listen((event) {
        if (event.event == SoundEventType.handleIsNoMoreValid &&
            event.handle == handle) {
          unawaited(_bersihkanVoiceAktif(sumber));
          onSelesai();
        }
      });
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> _bersihkanVoiceAktif(AudioSource sumber) async {
    await _subVoiceEvent?.cancel();
    _subVoiceEvent = null;
    if (_sumberVoiceAktif == sumber) {
      _sumberVoiceAktif = null;
      _handleVoiceAktif = null;
    }
    try {
      await SoLoud.instance.disposeSource(sumber);
    } catch (_) {}
  }

  @override
  Future<void> hentikanNarasi() async {
    final handle = _handleVoiceAktif;
    final sumber = _sumberVoiceAktif;
    await _subVoiceEvent?.cancel();
    _subVoiceEvent = null;
    _handleVoiceAktif = null;
    _sumberVoiceAktif = null;
    if (handle != null) {
      try {
        await SoLoud.instance.stop(handle);
      } catch (_) {}
    }
    if (sumber != null) {
      try {
        await SoLoud.instance.disposeSource(sumber);
      } catch (_) {}
    }
  }

  @override
  Future<bool> deteksiTtsOfflineId() async {
    try {
      final tts = _tts ??= FlutterTts();
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        final terpasang = await tts.isLanguageInstalled('id-ID');
        final bool bahasaAda = terpasang == true || terpasang == 1;
        if (!bahasaAda) return false;
      }
      final dynamic rawVoices = await tts.getVoices;
      if (rawVoices is List) {
        Map<String, String>? pilihanTerbaik;
        for (final item in rawVoices) {
          if (item is! Map) continue;
          final locale = (item['locale'] ?? item['lang'] ?? '')
              .toString()
              .toLowerCase();
          if (!locale.startsWith('id')) continue;
          final netReq = item['network_required'];
          final localService = item['localService'];
          final wajibOnline =
              netReq == true || netReq?.toString().toLowerCase() == 'true';
          final bukanLokal = localService == false;
          if (wajibOnline) continue;
          if (!kIsWeb && bukanLokal) continue;
          final nama = item['name']?.toString();
          final locAsli = (item['locale'] ?? item['lang'])?.toString();
          if (nama != null && locAsli != null) {
            pilihanTerbaik = {'name': nama, 'locale': locAsli};
            if (!bukanLokal) break;
          }
        }
        if (pilihanTerbaik != null) {
          await tts.setLanguage('id-ID');
          try {
            await tts.setVoice(pilihanTerbaik);
          } catch (_) {}
          return true;
        }
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> mulaiTts(
    String teks, {
    required double volume,
    required double kecepatan,
    required VoidCallback onSelesai,
  }) async {
    try {
      final tts = _tts ??= FlutterTts();
      final epoch = ++_ttsEpoch;
      void selesaiAman() {
        if (_ttsEpoch == epoch) onSelesai();
      }

      tts.setCompletionHandler(selesaiAman);
      tts.setCancelHandler(selesaiAman);
      tts.setErrorHandler((_) => selesaiAman());
      await tts.setLanguage('id-ID');
      await tts.setVolume(volume.clamp(0.0, 1.0));
      await tts.setSpeechRate(kecepatan.clamp(0.2, 1.0));
      await tts.stop();
      await tts.speak(teks);
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> hentikanTts() async {
    _ttsEpoch++;
    try {
      await _tts?.stop();
    } catch (_) {}
  }

  @override
  void dispose() {
    unawaited(_subInterupsi?.cancel());
    unawaited(_subNoisy?.cancel());
    unawaited(hentikanNarasi());
    unawaited(hentikanTts());
    if (_siap) {
      try {
        _bgmBus?.dispose();
        _sfxBus?.dispose();
        _voiceBus?.dispose();
      } catch (_) {}
      _siap = false;
    }
  }
}

/// Satu *seam* tunggal untuk seluruh audio Numi: 3 bus (`bgmBus`, `sfxBus`,
/// `voiceBus`), *ducking* BGM otomatis, TTS offline `id-ID`, `AppLifecycleListener`,
/// dan preferensi lokal `SharedPreferences`.
class LayananAudioNumi extends ChangeNotifier {
  LayananAudioNumi({
    BackendAudioNumi? backend,
    bool? modeWeb,
    bool aktifkanLifecycle = true,
  }) : _backend = backend ?? _pilihBackendBawaan(),
       _modeWeb = modeWeb ?? kIsWeb {
    if (aktifkanLifecycle) {
      try {
        _lifecycle = AppLifecycleListener(
          onPause: _saatAplikasiDijeda,
          onHide: _saatAplikasiDijeda,
          onResume: _saatAplikasiDilanjutkan,
        );
      } catch (_) {
        // Aman bila dibuat sebelum WidgetsBinding siap.
      }
    }
  }

  static BackendAudioNumi _pilihBackendBawaan() {
    final namaBinding = WidgetsBinding.instance.runtimeType.toString();
    if (namaBinding.contains('Test')) {
      return const BackendAudioSenyap();
    }
    return _BackendSoLoudTts();
  }

  static const _kMuteAnak = 'numi.audio.mute_anak';
  static const _kBgmAktif = 'numi.audio.bgm_aktif';
  static const _kVolumeBgm = 'numi.audio.volume_bgm';
  static const _kSfxAktif = 'numi.audio.sfx_aktif';
  static const _kVolumeSfx = 'numi.audio.volume_sfx';
  static const _kSuaraAktif = 'numi.audio.suara_aktif';
  static const _kVolumeSuara = 'numi.audio.volume_suara';

  static const double _faktorDuckBgm = 0.20;
  static const Duration _durasiFadeDuck = Duration(milliseconds: 250);
  static const Duration _durasiFadePulih = Duration(milliseconds: 400);

  final BackendAudioNumi _backend;
  final bool _modeWeb;
  AppLifecycleListener? _lifecycle;

  PreferensiAudio _preferensi = const PreferensiAudio();
  StatusTtsOffline _statusTts = StatusTtsOffline.memeriksa;
  final ValueNotifier<bool> _sedangBicara = ValueNotifier<bool>(false);

  bool _sudahInisialisasi = false;
  bool _sudahAdaGestur = false;
  bool _voiceAktif = false;
  bool _ttsAktif = false;
  bool _interupsiDuck = false;
  bool _interupsiJeda = false;
  bool _sudahMuatPreferensi = false;
  bool _punyaTargetBgm = false;
  Wilayah? _wilayahAktif;
  bool _disposed = false;

  PreferensiAudio get preferensi => _preferensi;
  StatusTtsOffline get statusTtsOffline => _statusTts;
  bool get ttsOfflineTersedia => _statusTts == StatusTtsOffline.tersedia;

  /// Dibaca oleh `NumiMascotStage` (via `NumiWardrobeScope`) untuk lip-sync
  /// mulut Numi secara otomatis saat narasi/TTS aktif.
  ValueListenable<bool> get sedangBicara => _sedangBicara;

  /// Mengembalikan path aset BGM Ogg Opus untuk `Samudra Angka` (`null`) atau
  /// masing-masing 3 `Wilayah`.
  static String assetBgmUntuk(Wilayah? wilayah) => switch (wilayah) {
    null => 'assets/audio/bgm/bgm_samudra.ogg',
    Wilayah.telukPagi => 'assets/audio/bgm/bgm_teluk_pagi.ogg',
    Wilayah.selatRamai => 'assets/audio/bgm/bgm_selat_ramai.ogg',
    Wilayah.lautanBintang => 'assets/audio/bgm/bgm_lautan_bintang.ogg',
  };

  /// Memetakan kunci audio (`intro_t01_1`, `kenalan_t01_1`, dll.) ke aset Ogg.
  static String assetNarasiUntuk(String kunciAudio) {
    if (kunciAudio.startsWith('intro_')) {
      return 'assets/audio/intro/$kunciAudio.ogg';
    }
    if (kunciAudio.startsWith('kenalan_')) {
      return 'assets/audio/kenalan/$kunciAudio.ogg';
    }
    return 'assets/audio/voice/$kunciAudio.ogg';
  }

  /// Memuat preferensi lokal dan mengecek ketersediaan TTS offline `id-ID`.
  Future<void> muatPreferensi() async {
    if (_sudahMuatPreferensi || _disposed) return;
    _sudahMuatPreferensi = true;
    try {
      final sp = await SharedPreferences.getInstance();
      _preferensi = PreferensiAudio(
        muteAnak: sp.getBool(_kMuteAnak) ?? false,
        bgmAktif: sp.getBool(_kBgmAktif) ?? true,
        volumeBgm: sp.getDouble(_kVolumeBgm) ?? 0.50,
        sfxAktif: sp.getBool(_kSfxAktif) ?? true,
        volumeSfx: sp.getDouble(_kVolumeSfx) ?? 1.00,
        suaraAktif: sp.getBool(_kSuaraAktif) ?? true,
        volumeSuara: sp.getDouble(_kVolumeSuara) ?? 1.00,
      );
      _beritahu();
    } catch (_) {}

    await periksaTtsOffline();

    // Di non-Web, mesin audio bisa langsung siap; di Web tunggu gestur pertama.
    if (!_modeWeb) {
      await _pastikanSiap();
    }
  }

  /// Mengecek ketersediaan paket suara offline `id-ID` secara ketat.
  Future<bool> periksaTtsOffline() async {
    final tersedia = await _backend.deteksiTtsOfflineId();
    _statusTts = tersedia
        ? StatusTtsOffline.tersedia
        : StatusTtsOffline.tidakTersedia;
    _beritahu();
    return tersedia;
  }

  /// Dipanggil saat gestur pengguna pertama (penting untuk kebijakan autoplay Web).
  void tandaiGesturPengguna() {
    if (_sudahAdaGestur || _disposed) return;
    _sudahAdaGestur = true;
    unawaited(_aktifkanSetelahGestur());
  }

  Future<void> _aktifkanSetelahGestur() async {
    final siap = await _pastikanSiap();
    if (!siap || _disposed) return;
    if (_punyaTargetBgm && !_preferensi.muteAnak && _preferensi.bgmEfektif > 0) {
      await _backend.putarBgm(
        assetBgmUntuk(_wilayahAktif),
        volume: _volumeBgmSaatIni(),
      );
    }
  }

  Future<bool> _pastikanSiap() async {
    if (_disposed) return false;
    if (_sudahInisialisasi) return true;
    if (_modeWeb && !_sudahAdaGestur) return false;
    final ok = await _backend.inisialisasi(
      onInterupsiJeda: _saatInterupsiJeda,
      onInterupsiDuck: _saatInterupsiDuck,
      onInterupsiPulih: _saatInterupsiPulih,
    );
    if (!ok || _disposed) return false;
    _sudahInisialisasi = true;
    _terapkanSemuaVolume(durasiFadeBgm: const Duration(milliseconds: 120));
    return true;
  }

  /// Memutar BGM `Samudra Angka` (`wilayah == null`) atau BGM khas `Wilayah`.
  Future<void> putarBgmWilayah(Wilayah? wilayah) async {
    if (_disposed) return;
    _punyaTargetBgm = true;
    _wilayahAktif = wilayah;
    if (!await _pastikanSiap()) return;
    if (_preferensi.muteAnak || _preferensi.bgmEfektif <= 0) {
      _backend.jedaBgm(true);
      return;
    }
    await _backend.putarBgm(
      assetBgmUntuk(wilayah),
      volume: _volumeBgmSaatIni(),
    );
  }

  /// Memutar 1 dari 12 efek suara inti secara instan pada `sfxBus`.
  Future<void> putarSfx(SfxNumi sfx) async {
    if (_disposed) return;
    if (_modeWeb) _sudahAdaGestur = true;
    if (_preferensi.muteAnak || _preferensi.sfxEfektif <= 0) return;
    if (!await _pastikanSiap()) return;
    await _backend.putarSfx(sfx, volume: _preferensi.sfxEfektif);
  }

  /// Memutar klip narasi pra-rekam Ogg Opus pada `voiceBus` (mis. `intro_t01_1`
  /// atau `kenalan_t01_1`). Bila berkas narasi belum dibundel, aman tanpa error
  /// dan secara opsional jatuh ke TTS offline `id-ID` pada Android `Fase A`.
  Future<bool> putarNarasiOgg(
    String kunciAudio, {
    String? teksFallback,
    Fase? fase,
  }) async {
    if (_disposed) return false;
    if (_preferensi.muteAnak || _preferensi.suaraEfektif <= 0) return false;
    await hentikanSuara();
    if (await _pastikanSiap()) {
      final path = assetNarasiUntuk(kunciAudio);
      final berhasil = await _backend.putarNarasi(
        path,
        volume: _preferensi.suaraEfektif,
        onSelesai: () {
          _voiceAktif = false;
          _perbaruiStatusBicaraDanDucking();
        },
      );
      if (berhasil) {
        _voiceAktif = true;
        _perbaruiStatusBicaraDanDucking();
        return true;
      }
    }
    if (teksFallback != null && fase != null) {
      return bacakanTeks(teksFallback, fase: fase);
    }
    return false;
  }

  /// Membacakan teks soal/panduan memakai `flutter_tts` offline `id-ID`.
  ///
  /// - Di Web: tidak pernah auto-baca (hanya bila `paksaManual: true`).
  /// - Pada `Fase B–C` atau `Diagnostic`: hanya manual (`paksaManual: true`).
  /// - Bila paket suara offline `id-ID` tidak ada: diam tanpa error.
  Future<bool> bacakanTeks(
    String teks, {
    required Fase fase,
    bool paksaManual = false,
    bool dariDiagnostic = false,
  }) async {
    if (_disposed) return false;
    if (paksaManual && _modeWeb) _sudahAdaGestur = true;
    if (_preferensi.muteAnak || _preferensi.suaraEfektif <= 0) return false;
    if (!ttsOfflineTersedia) return false;
    if (_modeWeb && !paksaManual) return false;
    if (!paksaManual && (fase != Fase.a || dariDiagnostic)) return false;

    final dinormalkan = normalisasiTeksNumerasi(teks);
    if (dinormalkan.isEmpty) return false;

    await hentikanSuara();
    final ok = await _backend.mulaiTts(
      dinormalkan,
      volume: _preferensi.suaraEfektif,
      kecepatan: 0.45,
      onSelesai: () {
        _ttsAktif = false;
        _perbaruiStatusBicaraDanDucking();
      },
    );
    if (ok) {
      _ttsAktif = true;
      _perbaruiStatusBicaraDanDucking();
    }
    return ok;
  }

  /// Anti-tumpang-tindih (*instant cancel*): hentikan seketika narasi Ogg & TTS
  /// dan pulihkan BGM dari posisi ducking.
  Future<void> hentikanSuara() async {
    if (_disposed) return;
    final adaSuara = _voiceAktif || _ttsAktif;
    _voiceAktif = false;
    _ttsAktif = false;
    await _backend.hentikanNarasi();
    await _backend.hentikanTts();
    if (adaSuara || _sedangBicara.value) {
      _perbaruiStatusBicaraDanDucking();
    }
  }

  /// Tombol mute cepat anak (**non-destruktif**): membisukan semua kanal tanpa
  /// mengubah setelan 3 slider Ruang Wali, dan memulihkan komposisi persis sama
  /// ketika dibuka kembali.
  Future<void> toggleMuteAnak() async {
    if (_disposed) return;
    if (_modeWeb) _sudahAdaGestur = true;
    final muteBaru = !_preferensi.muteAnak;
    _preferensi = _preferensi.copyWith(muteAnak: muteBaru);
    if (muteBaru) {
      _backend.aturVolumeGlobal(0.0);
      await hentikanSuara();
      _backend.jedaBgm(true);
    } else {
      await _pastikanSiap();
      _backend.aturVolumeGlobal(1.0);
      _terapkanSemuaVolume(durasiFadeBgm: _durasiFadePulih);
      if (_punyaTargetBgm && _preferensi.bgmEfektif > 0) {
        await _backend.putarBgm(
          assetBgmUntuk(_wilayahAktif),
          volume: _volumeBgmSaatIni(),
        );
      }
    }
    _beritahu();
    await _simpanPreferensi();
  }

  /// Pengaturan terpisah 3 kanal dari Ruang Wali (`Musik Latar`, `Efek Suara`,
  /// `Suara Narasi & Baca Soal`).
  Future<void> aturVolumeWali({
    bool? bgmAktif,
    double? volumeBgm,
    bool? sfxAktif,
    double? volumeSfx,
    bool? suaraAktif,
    double? volumeSuara,
  }) async {
    if (_disposed) return;
    if (_modeWeb) _sudahAdaGestur = true;
    _preferensi = _preferensi.copyWith(
      bgmAktif: bgmAktif,
      volumeBgm: volumeBgm,
      sfxAktif: sfxAktif,
      volumeSfx: volumeSfx,
      suaraAktif: suaraAktif,
      volumeSuara: volumeSuara,
    );
    if (_preferensi.suaraEfektif <= 0) {
      await hentikanSuara();
    }
    await _pastikanSiap();
    _terapkanSemuaVolume(durasiFadeBgm: const Duration(milliseconds: 160));
    if (!_preferensi.muteAnak && _punyaTargetBgm) {
      if (_preferensi.bgmEfektif > 0) {
        await _backend.putarBgm(
          assetBgmUntuk(_wilayahAktif),
          volume: _volumeBgmSaatIni(),
        );
      } else {
        _backend.jedaBgm(true);
      }
    }
    _beritahu();
    await _simpanPreferensi();
  }

  double _volumeBgmSaatIni() {
    final dasar = _preferensi.bgmEfektif;
    if (dasar <= 0) return 0.0;
    final perluDuck = _voiceAktif || _ttsAktif || _interupsiDuck;
    return perluDuck ? dasar * _faktorDuckBgm : dasar;
  }

  void _terapkanSemuaVolume({required Duration durasiFadeBgm}) {
    _backend.aturVolumeGlobal(_preferensi.muteAnak ? 0.0 : 1.0);
    _backend.aturVolumeBgm(_volumeBgmSaatIni(), durasiFade: durasiFadeBgm);
    _backend.aturVolumeSfx(_preferensi.sfxEfektif);
    _backend.aturVolumeSuara(_preferensi.suaraEfektif);
  }

  void _perbaruiStatusBicaraDanDucking() {
    final aktif = (_voiceAktif || _ttsAktif) && !_preferensi.muteAnak;
    if (_sedangBicara.value != aktif) {
      _sedangBicara.value = aktif;
    }
    _backend.aturVolumeBgm(
      _volumeBgmSaatIni(),
      durasiFade: aktif ? _durasiFadeDuck : _durasiFadePulih,
    );
  }

  void _saatInterupsiJeda() {
    _interupsiJeda = true;
    _backend.jedaBgm(true);
    unawaited(hentikanSuara());
  }

  void _saatInterupsiDuck() {
    _interupsiDuck = true;
    _backend.aturVolumeBgm(_volumeBgmSaatIni(), durasiFade: _durasiFadeDuck);
  }

  void _saatInterupsiPulih() {
    _interupsiDuck = false;
    _interupsiJeda = false;
    if (!_preferensi.muteAnak && _preferensi.bgmEfektif > 0) {
      _backend.jedaBgm(false);
      _backend.aturVolumeBgm(_volumeBgmSaatIni(), durasiFade: _durasiFadePulih);
    }
  }

  void _saatAplikasiDijeda() {
    _backend.jedaBgm(true);
    unawaited(hentikanSuara());
  }

  void _saatAplikasiDilanjutkan() {
    if (_interupsiJeda) return;
    if (!_preferensi.muteAnak && _preferensi.bgmEfektif > 0) {
      _backend.jedaBgm(false);
      _backend.aturVolumeBgm(_volumeBgmSaatIni(), durasiFade: _durasiFadePulih);
    }
  }

  Future<void> _simpanPreferensi() async {
    try {
      final sp = await SharedPreferences.getInstance();
      await sp.setBool(_kMuteAnak, _preferensi.muteAnak);
      await sp.setBool(_kBgmAktif, _preferensi.bgmAktif);
      await sp.setDouble(_kVolumeBgm, _preferensi.volumeBgm);
      await sp.setBool(_kSfxAktif, _preferensi.sfxAktif);
      await sp.setDouble(_kVolumeSfx, _preferensi.volumeSfx);
      await sp.setBool(_kSuaraAktif, _preferensi.suaraAktif);
      await sp.setDouble(_kVolumeSuara, _preferensi.volumeSuara);
    } catch (_) {}
  }

  void _beritahu() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _lifecycle?.dispose();
    _sedangBicara.dispose();
    _backend.dispose();
    super.dispose();
  }
}

/// Provider tunggal `LayananAudioNumi` di tingkat aplikasi.
final layananAudioProvider = Provider<LayananAudioNumi>((ref) {
  final layanan = LayananAudioNumi();
  unawaited(layanan.muatPreferensi());
  ref.onDispose(layanan.dispose);
  return layanan;
});

/// InheritedWidget ringan agar layar fitur & widget sesi dapat mengakses
/// `LayananAudioNumi` secara aman meski diuji terisolasi tanpa `ProviderScope`.
class AudioNumiScope extends InheritedWidget {
  const AudioNumiScope({
    super.key,
    required this.layanan,
    required super.child,
  });

  final LayananAudioNumi layanan;

  static LayananAudioNumi? mungkinDari(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AudioNumiScope>()?.layanan;

  @override
  bool updateShouldNotify(covariant AudioNumiScope oldWidget) =>
      oldWidget.layanan != layanan;
}
