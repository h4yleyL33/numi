import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/permukaan_kontras.dart';
import '../../core/widgets/tombol_numi.dart';

class GagalSimpanSesi extends StatelessWidget {
  const GagalSimpanSesi({super.key, required this.onCobaLagi});
  final VoidCallback onCobaLagi;
  @override
  Widget build(BuildContext context) => SafeArea(
    child: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const KartuPertanyaanKontras(
                child: Text(
                  'Sesi belum berhasil disimpan. Coba lagi. '
                  'Jika tetap gagal, buka ulang profil untuk memuat data terbaru.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: NumiWarna.tinta,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TombolNumi(
                label: 'Coba simpan lagi',
                lebar: double.infinity,
                onTap: onCobaLagi,
              ),
              const SizedBox(height: 10),
              TombolNumi(
                label: 'Kembali',
                warna: NumiWarna.kartu,
                lebar: double.infinity,
                onTap: () => Navigator.of(context).maybePop(),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
