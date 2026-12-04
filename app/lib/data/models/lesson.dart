import 'penjelasan_interaktif.dart';

enum TipeLesson {
  kenalan('Kenalan'),
  latihan('Latihan');

  const TipeLesson(this.label);
  final String label;
}

/// Entitas Lesson. Lesson kenalan diawali `Penjelasan Interaktif` 3 langkah
/// bersama Numi, lesson latihan langsung ke soal.
class Lesson {
  const Lesson({
    required this.id,
    required this.topikId,
    required this.judul,
    required this.tipe,
    this.penjelasan = const [],
    this.langkahKenalan = const [],
    this.contoh,
  });

  final String id;
  final String topikId;
  final String judul;
  final TipeLesson tipe;
  final List<String> penjelasan;

  /// 2–3 langkah mini-eksperimen interaktif untuk tahap `Kenalan`.
  final List<LangkahPenjelasan> langkahKenalan;

  /// Contoh kalimat matematika yang ditampilkan besar di kartu penjelasan.
  final String? contoh;
}
