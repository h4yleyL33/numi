import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/companion_message.dart';
import 'numi_mascot.dart';

/// Karakter **Numi** dengan balon kata. Teksnya muncul huruf demi huruf dan
/// menggerakkan mulut `Numi` secara sinkron saat sedang berbicara.
class MascotBubble extends StatefulWidget {
  const MascotBubble({
    super.key,
    required this.teks,
    this.ekspresi = EkspresiMaskot.senang,
    this.ukuranMaskot = 84,
    this.gelap = false,
    this.sedangBicara,
  });

  final String teks;
  final EkspresiMaskot ekspresi;
  final double ukuranMaskot;
  final bool gelap;
  final ValueListenable<bool>? sedangBicara;

  @override
  State<MascotBubble> createState() => _MascotBubbleState();
}

class _MascotBubbleState extends State<MascotBubble> {
  final ValueNotifier<bool> _mengetik = ValueNotifier<bool>(true);

  @override
  void dispose() {
    _mengetik.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dengarBicara = widget.sedangBicara ?? _mengetik;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        ValueListenableBuilder<bool>(
          valueListenable: dengarBicara,
          builder: (context, bicara, _) => NumiMascot(
            ekspresi: widget.ekspresi,
            ukuran: widget.ukuranMaskot,
            sedangBicara: bicara,
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Container(
            margin: EdgeInsets.only(bottom: widget.ukuranMaskot * 0.25),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            decoration: BoxDecoration(
              color: widget.gelap ? NumiWarna.malamTerang : Colors.white,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(22),
                topRight: Radius.circular(22),
                bottomRight: Radius.circular(22),
                bottomLeft: Radius.circular(6),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: TeksMengetik(
              widget.teks,
              key: ValueKey(widget.teks),
              onStatusMengetik: (aktif) {
                if (_mengetik.value != aktif) _mengetik.value = aktif;
              },
              gaya: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: widget.gelap ? Colors.white : NumiWarna.tinta,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class TeksMengetik extends StatefulWidget {
  const TeksMengetik(
    this.teks, {
    super.key,
    this.gaya,
    this.onStatusMengetik,
  });

  final String teks;
  final TextStyle? gaya;
  final ValueChanged<bool>? onStatusMengetik;

  @override
  State<TeksMengetik> createState() => _TeksMengetikState();
}

class _TeksMengetikState extends State<TeksMengetik>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: 22 * widget.teks.length + 150),
  );

  @override
  void initState() {
    super.initState();
    _c.addStatusListener(_statusBerubah);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      widget.onStatusMengetik?.call(true);
    });
    _c.forward();
  }

  void _statusBerubah(AnimationStatus status) {
    if (status == AnimationStatus.completed ||
        status == AnimationStatus.dismissed) {
      widget.onStatusMengetik?.call(false);
    }
  }

  @override
  void dispose() {
    _c.removeStatusListener(_statusBerubah);
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final n = (widget.teks.length * _c.value).round();
        // Sisa teks tetap digambar transparan supaya ukuran balon tidak melompat.
        return Text.rich(
          TextSpan(
            children: [
              TextSpan(text: widget.teks.substring(0, n)),
              TextSpan(
                text: widget.teks.substring(n),
                style: const TextStyle(color: Colors.transparent),
              ),
            ],
          ),
          style: widget.gaya,
        );
      },
    );
  }
}
