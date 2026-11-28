import 'package:flutter/material.dart';

class LuxuryColors {
  static const Color bgDark = Color(0xFF0B0B0E);
  static const Color cardDark = Color(0xFF14141A);
  static const Color cardInner = Color(0xFF0E0E13);
  static const Color gold = Color(0xFFD4AF37);
  static const Color goldBright = Color(0xFFF3D066);
  static const Color goldDark = Color(0xFF9E7B1C);
  static const Color crimson = Color(0xFFD91622);
  static const Color crimsonDark = Color(0xFF7A0910);
  static const Color emerald = Color(0xFF10B981);
}

class Card3D extends StatelessWidget {
  final Widget child;
  final bool isAlert;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;

  const Card3D({
    super.key,
    required this.child,
    this.isAlert = false,
    this.padding = const EdgeInsets.all(16),
    this.margin,
  });

  @override
  Widget build(BuildContext context) {
    final borderColor = isAlert
        ? LuxuryColors.crimson.withOpacity(0.85)
        : LuxuryColors.gold.withOpacity(0.32);

    return Container(
      margin: margin ?? const EdgeInsets.only(bottom: 14),
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isAlert
              ? [const Color(0xFF261014), const Color(0xFF140B0E)]
              : [const Color(0xFF1B1B23), const Color(0xFF101015)],
        ),
        border: Border.all(color: borderColor, width: isAlert ? 1.5 : 1.0),
        boxShadow: [
          BoxShadow(
            color: isAlert
                ? LuxuryColors.crimson.withOpacity(0.28)
                : LuxuryColors.gold.withOpacity(0.08),
            blurRadius: isAlert ? 18 : 14,
            spreadRadius: isAlert ? 1 : 0,
            offset: const Offset(0, 4),
          ),
          const BoxShadow(
            color: Colors.black87,
            blurRadius: 10,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }
}

class GoldButton3D extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final double fontSize;

  const GoldButton3D({
    super.key,
    required this.label,
    this.icon,
    required this.onTap,
    this.padding = const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
    this.fontSize = 13,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              LuxuryColors.goldBright,
              LuxuryColors.gold,
              LuxuryColors.goldDark,
            ],
          ),
          border: Border.all(color: const Color(0xFFFFE89E), width: 0.8),
          boxShadow: [
            BoxShadow(
              color: LuxuryColors.gold.withOpacity(0.45),
              blurRadius: 12,
              offset: const Offset(0, 3),
            ),
            const BoxShadow(
              color: Colors.black54,
              blurRadius: 4,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(icon, color: Colors.black, size: fontSize + 4),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                color: Colors.black,
                fontWeight: FontWeight.w800,
                fontSize: fontSize,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class RedButton3D extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  const RedButton3D({
    super.key,
    required this.label,
    this.icon,
    required this.onTap,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFFF3B47),
              LuxuryColors.crimson,
              LuxuryColors.crimsonDark,
            ],
          ),
          border: Border.all(color: const Color(0xFFFF7A82), width: 0.7),
          boxShadow: [
            BoxShadow(
              color: LuxuryColors.crimson.withOpacity(0.5),
              blurRadius: 14,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(icon, color: Colors.white, size: 18),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class DarkPill3D extends StatelessWidget {
  final Widget child;
  final bool isActiveRed;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  const DarkPill3D({
    super.key,
    required this.child,
    this.isActiveRed = false,
    this.onTap,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isActiveRed
                ? [const Color(0xFFFF3B47), LuxuryColors.crimson, LuxuryColors.crimsonDark]
                : [const Color(0xFF1F1F28), const Color(0xFF121217)],
          ),
          border: Border.all(
            color: isActiveRed
                ? const Color(0xFFFF7A82)
                : LuxuryColors.gold.withOpacity(0.35),
            width: 0.9,
          ),
          boxShadow: [
            if (isActiveRed)
              BoxShadow(
                color: LuxuryColors.crimson.withOpacity(0.5),
                blurRadius: 12,
                offset: const Offset(0, 3),
              )
            else
              const BoxShadow(
                color: Colors.black54,
                blurRadius: 6,
                offset: Offset(0, 3),
              ),
          ],
        ),
        child: child,
      ),
    );
  }
}
