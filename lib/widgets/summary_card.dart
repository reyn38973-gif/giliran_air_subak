import 'package:flutter/material.dart';

import '../theme/subak_theme.dart';

enum BentoVariant { sage, forest, white }

/// Kartu ringkasan Bento (berpasangan soft sage & deep forest) sesuai referensi.
class SummaryCard extends StatelessWidget {
  const SummaryCard({
    super.key,
    required this.judul,
    required this.nilai,
    required this.icon,
    this.subjudul,
    this.variant = BentoVariant.sage,
  });

  final String judul;
  final String nilai;
  final IconData icon;
  final String? subjudul;
  final BentoVariant variant;

  @override
  Widget build(BuildContext context) {
    final bool isDark = variant == BentoVariant.forest;
    final Color bgColor = switch (variant) {
      BentoVariant.sage => SubakColors.softSage,
      BentoVariant.forest => SubakColors.forest,
      BentoVariant.white => SubakColors.surface,
    };
    final Color primaryText = isDark ? Colors.white : SubakColors.textPrimary;
    final Color secondaryText = isDark
        ? Colors.white.withValues(alpha: 0.72)
        : SubakColors.textSecondary;
    final Color iconColor = isDark
        ? Colors.white.withValues(alpha: 0.85)
        : SubakColors.forest;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  judul,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: secondaryText,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Icon(icon, size: 18, color: iconColor),
            ],
          ),
          const SizedBox(height: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  nilai,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: primaryText,
                    letterSpacing: -0.5,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              if (subjudul != null) ...[
                const SizedBox(height: 4),
                Text(
                  subjudul!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: secondaryText,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
