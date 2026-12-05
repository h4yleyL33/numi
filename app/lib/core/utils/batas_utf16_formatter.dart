import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';

/// Membatasi panjang teks berdasarkan jumlah kode unit UTF-16 (`text.length`),
/// selaras dengan validasi nama profil lokal (`<= 30`) dan Firestore Rules
/// (`siswa.nama.size() <= 30`) tanpa memotong karakter emoji di tengah *grapheme*.
class BatasUtf16Formatter extends TextInputFormatter {
  const BatasUtf16Formatter(this.maksKodeUnit);

  final int maksKodeUnit;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.length <= maksKodeUnit) return newValue;
    final buf = StringBuffer();
    for (final kluster in Characters(newValue.text)) {
      if (buf.length + kluster.length > maksKodeUnit) break;
      buf.write(kluster);
    }
    final hasil = buf.toString();
    final posisi = newValue.selection.end.clamp(0, hasil.length);
    return TextEditingValue(
      text: hasil,
      selection: TextSelection.collapsed(offset: posisi),
    );
  }
}
