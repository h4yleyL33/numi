import '../data/content/daftar_lesson.dart';
import '../data/content/paket_kelas.dart';
import '../data/models/catatan_belajar.dart';
import '../data/models/data_belajar.dart';
import '../data/models/lesson.dart';
import '../data/models/topik.dart';

class Rekomendasi {
  const Rekomendasi({
    required this.topik,
    this.lesson,
    this.alasan = '',
    this.jelajahUlang = false,
  });

  final Topik topik;
  final String alasan;

  /// Kosong berarti semua lesson topik ini selesai dan siswa siap mastery test.
  final Lesson? lesson;

  /// Aktif saat seluruh 12/12 `Mercusuar` sudah menyala (`Jelajah Ulang`).
  final bool jelajahUlang;

  bool get siapMastery => lesson == null && !jelajahUlang;

  /// Sublabel singkat yang ditampilkan pada tombol utama `MAIN`.
  String get sublabelMisi {
    if (jelajahUlang) return '${topik.namaPulau} · Jelajah Ulang';
    final l = lesson;
    if (l != null) return '${topik.namaPulau} · ${l.tipe.label}';
    return '${topik.namaPulau} · Mercusuar';
  }
}

/// Menentukan satu sumber kebenaran untuk target tombol `MAIN`, posisi perahu,
/// kartu `Pulau`, dan mode `Jelajah Ulang` (FR-003).
class LearningPathService {
  const LearningPathService(this.topik);

  final List<Topik> topik;

  DateTime? jadwalPeriksaUlang(String topikId, DataBelajar data) {
    final tes = data.hasilMastery.where((h) => h.topikId == topikId).lastOrNull;
    if (tes == null || !tes.lulus) return null;
    final waktu = tes.waktu.toLocal();
    return DateTime(waktu.year, waktu.month, waktu.day + 5);
  }

  bool _terbukaUntukBelajar(DataBelajar data, String topikId) {
    final status = data.statusTopik(topikId);
    return status != StatusTopik.terkunci &&
        status != StatusTopik.belumTersedia;
  }

  /// Prioritas target `MAIN`:
  /// 1. Lanjutkan `sesiLesson` / `sesiMastery` yang belum selesai.
  /// 2. `Pulau` berstatus `perluLatihan` ber-urutan terendah.
  /// 3. `Pulau` terbuka (`belumDiuji` / `siapLanjut`) mulai dari jangkar
  ///    `PaketKelas.untuk(kelas)` ke atas terlebih dahulu, lalu sisir ke bawah.
  /// 4. Jika semua `Mercusuar` sudah menyala (`12/12`), masuk mode `Jelajah Ulang`.
  Rekomendasi? rekomendasi(DataBelajar data) {
    final urut = [...topik]..sort((a, b) => a.urutan.compareTo(b.urutan));
    if (urut.isEmpty) return null;

    // 1a. Lanjutkan lesson tertunda (hanya bila pulau masih terbuka).
    final lessonTertunda = data.sesiLesson.values
        .where((s) => !s.selesai && _terbukaUntukBelajar(data, s.topikId))
        .firstOrNull;
    if (lessonTertunda != null) {
      final lesson = lessonUntuk(lessonTertunda.topikId)
          .where((l) => l.id == lessonTertunda.lessonId)
          .firstOrNull;
      final t = urut
          .where((x) => x.id == lessonTertunda.topikId)
          .firstOrNull;
      if (lesson != null && t != null) {
        return Rekomendasi(
          topik: t,
          lesson: lesson,
          alasan:
              'Lanjutkan lesson tersimpan: ${lessonTertunda.jawaban.length}/5 jawaban.',
        );
      }
    }

    // 1b. Lanjutkan mastery tertunda (hanya bila pulau masih terbuka).
    final tertunda = data.sesiMastery.values
        .where((s) => !s.selesai && _terbukaUntukBelajar(data, s.topikId))
        .firstOrNull;
    if (tertunda != null) {
      final t = urut.where((x) => x.id == tertunda.topikId).firstOrNull;
      if (t != null) {
        return Rekomendasi(
          topik: t,
          alasan:
              'Lanjutkan test tersimpan: ${tertunda.jawaban.length}/5 jawaban.',
        );
      }
    }

    // 2. Topik perluLatihan urutan terendah.
    Topik? pilihan;
    for (final t in urut) {
      if (data.statusTopik(t.id) == StatusTopik.perluLatihan) {
        pilihan = t;
        break;
      }
    }

    // 3. Topik terbuka mulai dari jangkar kelas ke atas terlebih dahulu.
    if (pilihan == null) {
      final terbuka = urut
          .where(
            (t) =>
                data.statusTopik(t.id) == StatusTopik.belumDiuji ||
                data.statusTopik(t.id) == StatusTopik.siapLanjut,
          )
          .toList();
      if (terbuka.isNotEmpty) {
        final kelas = data.siswa?.kelas;
        if (kelas != null) {
          final idJangkar = PaketKelas.untuk(kelas).topikAwal;
          final urutanJangkar =
              urut.where((t) => t.id == idJangkar).firstOrNull?.urutan ?? 1;
          pilihan =
              terbuka.where((t) => t.urutan >= urutanJangkar).firstOrNull ??
              terbuka.first;
        } else {
          pilihan = terbuka.first;
        }
      }
    }

    if (pilihan != null) {
      final status = data.buktiSkill[pilihan.id];
      return Rekomendasi(
        topik: pilihan,
        lesson: lessonBerikutnya(pilihan.id, data),
        alasan: status == null
            ? 'Jangkar ini belum dicoba.'
            : 'Hasil sampel ${status.benar}/${status.total} menjadi dasar latihan berikutnya.',
      );
    }

    // 4. Kondisi seluruh Pulau sudah mastered -> mode Jelajah Ulang (rotasi).
    final semuaMastered = urut.every(
      (t) => data.statusTopik(t.id) == StatusTopik.mastered,
    );
    if (semuaMastered) {
      final totalUlang =
          data.hasilMastery.length +
          data.progresLesson.values.fold<int>(
            0,
            (total, p) => total + p.jumlahPercobaan,
          );
      final rotasi = totalUlang % urut.length;
      final t = urut[rotasi];
      final daftar = lessonUntuk(t.id);
      return Rekomendasi(
        topik: t,
        lesson: daftar.isEmpty ? null : daftar.last,
        alasan: 'Semua Mercusuar sudah menyala! Ayo jelajah ulang.',
        jelajahUlang: true,
      );
    }

    return null;
  }

  Lesson? lessonBerikutnya(String topikId, DataBelajar data) {
    final daftar = lessonUntuk(topikId);
    final berikutnya =
        daftar
            .where((l) => data.sesiLesson[l.id]?.selesai == false)
            .firstOrNull ??
        daftar.where((l) => !data.lessonSelesai(l.id)).firstOrNull;
    if (berikutnya != null || daftar.isEmpty) return berikutnya;
    final tes = data.hasilMastery.where((h) => h.topikId == topikId).lastOrNull;
    final remedial = daftar.last;
    final waktuLesson = data.progresLesson[remedial.id]?.waktu;
    if (tes != null &&
        !tes.lulus &&
        waktuLesson != null &&
        waktuLesson.isBefore(tes.waktu)) {
      return remedial;
    }
    return null;
  }

  bool siapMastery(String topikId, DataBelajar data) =>
      lessonUntuk(topikId).every((l) => data.lessonSelesai(l.id));
}
