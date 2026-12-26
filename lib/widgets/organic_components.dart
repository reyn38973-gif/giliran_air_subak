import 'package:flutter/material.dart';

import '../theme/subak_theme.dart';

/// Header bergaya editorial: baris label tipis di atas judul besar & tebal.
class EditorialHeader extends StatelessWidget {
  const EditorialHeader({
    super.key,
    required this.subjudulAtas,
    required this.judulUtama,
    this.deskripsi,
    this.trailing,
  });

  final String subjudulAtas;
  final String judulUtama;
  final String? deskripsi;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    subjudulAtas,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w400,
                      color: SubakColors.textPrimary,
                      letterSpacing: -0.2,
                    ),
                  ),
                  Text(
                    judulUtama,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                      color: SubakColors.textPrimary,
                      height: 1.08,
                      letterSpacing: -0.9,
                    ),
                  ),
                ],
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: 12), trailing!],
          ],
        ),
        if (deskripsi != null) ...[
          const SizedBox(height: 6),
          Text(
            deskripsi!,
            style: const TextStyle(
              fontSize: 13.5,
              color: SubakColors.textSecondary,
              height: 1.35,
            ),
          ),
        ],
      ],
    );
  }
}

/// Tombol CTA utama berbentuk pill hijau hutan dengan lingkaran ikon putih di kanan.
class SubakPillButton extends StatelessWidget {
  const SubakPillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon = Icons.arrow_forward_rounded,
    this.isLoading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData icon;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final bool enabled = onPressed != null && !isLoading;
    return Material(
      color: enabled
          ? SubakColors.forest
          : SubakColors.forest.withValues(alpha: 0.45),
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: enabled ? onPressed : null,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 8, 8, 8),
          child: Row(
            children: [
              const SizedBox(width: 36),
              Expanded(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: isLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: SubakColors.forest,
                        ),
                      )
                    : Icon(icon, size: 19, color: SubakColors.forest),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tombol sekunder berbentuk pill warna soft sage (mirip "View Details >").
class SubakSoftPillButton extends StatelessWidget {
  const SubakSoftPillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.trailingIcon = Icons.chevron_right_rounded,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData trailingIcon;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: SubakColors.softSage,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: SubakColors.textPrimary,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Icon(trailingIcon, size: 18, color: SubakColors.forest),
            ],
          ),
        ),
      ),
    );
  }
}

/// Chip filter berbentuk pill (aktif = hijau hutan solid, nonaktif = putih).
class SubakFilterPill extends StatelessWidget {
  const SubakFilterPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? SubakColors.forest : SubakColors.surface,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.white : SubakColors.textPrimary,
              fontSize: 13,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

/// Toggle pill 2 pilihan bergaya "Map | Gallery" untuk Iuran & Pelanggaran.
class SubakPillToggle<T> extends StatelessWidget {
  const SubakPillToggle({
    super.key,
    required this.firstValue,
    required this.firstLabel,
    required this.secondValue,
    required this.secondLabel,
    required this.selectedValue,
    required this.onChanged,
  });

  final T firstValue;
  final String firstLabel;
  final T secondValue;
  final String secondLabel;
  final T selectedValue;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: SubakColors.surface,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        children: [
          Expanded(
            child: _SegmentItem(
              label: firstLabel,
              selected: selectedValue == firstValue,
              onTap: () => onChanged(firstValue),
            ),
          ),
          Expanded(
            child: _SegmentItem(
              label: secondLabel,
              selected: selectedValue == secondValue,
              onTap: () => onChanged(secondValue),
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentItem extends StatelessWidget {
  const _SegmentItem({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? SubakColors.forest : Colors.transparent,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: selected ? Colors.white : SubakColors.textPrimary,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              fontSize: 13.5,
            ),
          ),
        ),
      ),
    );
  }
}

/// Progress bar kapsul tebal (10 px) beraksen hijau zaitun.
class SubakProgressBar extends StatelessWidget {
  const SubakProgressBar({
    super.key,
    required this.label,
    required this.persenText,
    required this.value,
  });

  final String label;
  final String persenText;
  final double value;

  @override
  Widget build(BuildContext context) {
    final double clamped = value.clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: SubakColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              persenText,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: SubakColors.textSecondary,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: SizedBox(
            height: 10,
            child: LinearProgressIndicator(
              value: clamped,
              backgroundColor: SubakColors.softSage,
              valueColor: const AlwaysStoppedAnimation<Color>(
                SubakColors.olive,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Ikon aksi cepat dalam lingkaran soft sage (48 px) dengan label ringkas.
class SubakQuickActionCircle extends StatelessWidget {
  const SubakQuickActionCircle({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: const BoxDecoration(
                color: SubakColors.softSage,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 22, color: SubakColors.forest),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                color: SubakColors.textPrimary,
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Badge status organik bersudut kapsul penuh.
class SubakStatusBadge extends StatelessWidget {
  const SubakStatusBadge({
    super.key,
    required this.label,
    required this.backgroundColor,
    required this.textColor,
    this.icon,
  });

  final String label;
  final Color backgroundColor;
  final Color textColor;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: textColor),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              color: textColor,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Dekorasi garis kontur halus menyerupai terasering sawah untuk kartu hero
/// (100% offline-safe tanpa aset/URL eksternal).
class TerraceHeroPainter extends CustomPainter {
  const TerraceHeroPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final Paint linePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;

    final Paint fillPaint = Paint()
      ..color = SubakColors.olive.withValues(alpha: 0.14)
      ..style = PaintingStyle.fill;

    // Lengkungan organik terasering di kanan bawah
    final Path wave1 = Path()
      ..moveTo(size.width * 0.35, size.height)
      ..quadraticBezierTo(
        size.width * 0.62,
        size.height * 0.55,
        size.width,
        size.height * 0.65,
      )
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(wave1, fillPaint);

    for (int i = 0; i < 4; i++) {
      final double offset = i * 18.0;
      final Path contour = Path()
        ..moveTo(size.width * 0.25 + offset * 0.4, size.height)
        ..quadraticBezierTo(
          size.width * 0.58,
          size.height * 0.22 + offset,
          size.width + 10,
          size.height * 0.30 + offset,
        );
      canvas.drawPath(contour, linePaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
