import 'package:flutter/material.dart';

/// Tombol "Lanjut" bergaya transparan dengan animasi tekan (scale).
/// Dipakai di alur onboarding (pilih bahasa, alasan/beranda, tujuan belajar).
class TombolLanjut extends StatefulWidget {
  final String label;
  final VoidCallback? onPressed;

  const TombolLanjut({super.key, required this.label, this.onPressed});

  @override
  State<TombolLanjut> createState() => _TombolLanjutState();
}

class _TombolLanjutState extends State<TombolLanjut>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 120),
    );
    _scale = Tween<double>(
      begin: 1,
      end: 0.97,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isDisabled = widget.onPressed == null;
    return ScaleTransition(
      scale: _scale,
      child: GestureDetector(
        onTapDown: isDisabled ? null : (_) => _ctrl.forward(),
        onTapUp: isDisabled
            ? null
            : (_) {
                _ctrl.reverse();
                widget.onPressed?.call();
              },
        onTapCancel: isDisabled ? null : () => _ctrl.reverse(),
        child: Opacity(
          opacity: isDisabled ? 0.5 : 1.0,
          child: Container(
            width: double.infinity,
            height: 52,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
            ),
            child: Center(
              child: Text(
                widget.label.toUpperCase(),
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  letterSpacing: 1.2,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
