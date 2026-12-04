/// Fungsi murni tanpa dependensi plugin untuk menormalkan teks numerasi
/// Indonesia agar terdengar alami saat dibacakan TTS offline `id-ID`.
String normalisasiTeksNumerasi(String teks) {
  var hasil = teks.trim();
  if (hasil.isEmpty) return '';

  // Kotak kosong (U+2610) harus ditangani SEBELUM penghapusan rentang simbol U+2600-U+27BF.
  hasil = hasil.replaceAll('☐', ' titik titik ');

  // Hapus emoji dekoratif / simbol non-tutur yang membingungkan TTS.
  hasil = hasil.replaceAll(
    RegExp(r'[\u{1F300}-\u{1FAFF}\u{2600}-\u{27BF}]', unicode: true),
    ' ',
  );

  // Format mata uang Indonesia: Rp12.500 atau Rp 5.000 -> "12500 rupiah".
  hasil = hasil.replaceAllMapped(
    RegExp(r'Rp\.?\s*([0-9]{1,3}(?:\.[0-9]{3})+|[0-9]+)'),
    (m) {
      final angka = m.group(1)!.replaceAll('.', '');
      return '$angka rupiah';
    },
  );

  // Hilangkan pemisah ribuan titik pada angka (mis. 1.250 -> 1250), tanpa
  // menyentuh tanda titik akhir kalimat.
  hasil = hasil.replaceAllMapped(
    RegExp(r'\b([0-9]{1,3}(?:\.[0-9]{3})+)\b'),
    (m) => m.group(1)!.replaceAll('.', ''),
  );

  // Desimal koma Indonesia (mis. 2,5 -> 2 koma 5).
  hasil = hasil.replaceAllMapped(
    RegExp(r'(\d),(\d)'),
    (m) => '${m.group(1)} koma ${m.group(2)}',
  );

  // Pecahan umum & umum a/b.
  hasil = hasil.replaceAllMapped(
    RegExp(r'\b(\d+)\s*/\s*(\d+)\b'),
    (m) {
      final pembilang = m.group(1)!;
      final penyebut = m.group(2)!;
      if (pembilang == '1' && penyebut == '2') return 'setengah';
      if (pembilang == '1' && penyebut == '3') return 'sepertiga';
      if (pembilang == '1' && penyebut == '4') return 'seperempat';
      return '$pembilang per $penyebut';
    },
  );

  // Kotak kosong / elipsis dalam persamaan.
  hasil = hasil.replaceAll('☐', ' titik titik ');
  hasil = hasil.replaceAll(RegExp(r'_{2,}'), ' titik titik ');
  hasil = hasil.replaceAll('...', ' titik titik ');
  hasil = hasil.replaceAll('…', ' titik titik ');

  // Operator matematika.
  hasil = hasil.replaceAll('+', ' tambah ');
  hasil = hasil.replaceAll('−', ' kurang ');
  hasil = hasil.replaceAll(RegExp(r'(?<=\s)-(?=\s)|(?<=\d)-(?=\d)'), ' kurang ');
  hasil = hasil.replaceAll('×', ' kali ');
  hasil = hasil.replaceAllMapped(
    RegExp(r'(\d)\s*[xX]\s*(\d)'),
    (m) => '${m.group(1)} kali ${m.group(2)}',
  );
  hasil = hasil.replaceAll('÷', ' bagi ');
  hasil = hasil.replaceAllMapped(
    RegExp(r'(\d)\s*:\s*(\d)'),
    (m) => '${m.group(1)} bagi ${m.group(2)}',
  );
  hasil = hasil.replaceAll('=', ' sama dengan ');
  hasil = hasil.replaceAll('<', ' lebih kecil dari ');
  hasil = hasil.replaceAll('>', ' lebih besar dari ');

  // Tanda tanya tunggal di tengah persamaan (mis. "3 + ? = 7").
  hasil = hasil.replaceAllMapped(
    RegExp(r'(?<=\s)\?(?=\s)'),
    (_) => 'berapa',
  );

  // Rapikan spasi berlebih.
  hasil = hasil.replaceAll(RegExp(r'\s+'), ' ').trim();
  return hasil;
}
