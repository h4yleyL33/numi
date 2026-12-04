import 'package:flutter/material.dart';

import 'lapisan_vfx_numi.dart';

/// Pembungkus kompatibel-mundur untuk efek perayaan sesi non-blocking ≤ 1,5 dtk
/// yang kini dijalankan oleh [LapisanVfxNumi].
class Konfeti extends StatelessWidget {
  const Konfeti({super.key, this.jumlah = 22});

  final int jumlah;

  @override
  Widget build(BuildContext context) => const LapisanVfxNumi.perayaanSesi();
}
