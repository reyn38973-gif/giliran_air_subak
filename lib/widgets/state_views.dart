import 'package:flutter/material.dart';

import '../theme/subak_theme.dart';
import 'organic_components.dart';

class LoadingView extends StatelessWidget {
  const LoadingView({super.key, this.pesan = 'Memuat data subak...'});

  final String pesan;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            padding: const EdgeInsets.all(14),
            decoration: const BoxDecoration(
              color: SubakColors.softSage,
              shape: BoxShape.circle,
            ),
            child: const CircularProgressIndicator(
              strokeWidth: 2.8,
              color: SubakColors.forest,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            pesan,
            style: const TextStyle(
              color: SubakColors.textSecondary,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class EmptyStateView extends StatelessWidget {
  const EmptyStateView({
    super.key,
    required this.icon,
    required this.judul,
    required this.deskripsi,
    this.labelAksi,
    this.onAksi,
  });

  final IconData icon;
  final String judul;
  final String deskripsi;
  final String? labelAksi;
  final VoidCallback? onAksi;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 28),
          decoration: BoxDecoration(
            color: SubakColors.surface,
            borderRadius: BorderRadius.circular(26),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 68,
                height: 68,
                decoration: const BoxDecoration(
                  color: SubakColors.softSage,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 32, color: SubakColors.forest),
              ),
              const SizedBox(height: 16),
              Text(
                judul,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: SubakColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                deskripsi,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: SubakColors.textSecondary,
                  height: 1.4,
                ),
              ),
              if (labelAksi != null && onAksi != null) ...[
                const SizedBox(height: 22),
                SubakPillButton(
                  label: labelAksi!,
                  onPressed: onAksi,
                  icon: Icons.add_rounded,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class ErrorStateView extends StatelessWidget {
  const ErrorStateView({
    super.key,
    required this.pesan,
    required this.onCobaLagi,
  });

  final String pesan;
  final VoidCallback onCobaLagi;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 28),
          decoration: BoxDecoration(
            color: SubakColors.surface,
            borderRadius: BorderRadius.circular(26),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 68,
                height: 68,
                decoration: const BoxDecoration(
                  color: SubakColors.dangerBg,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.error_outline_rounded,
                  size: 32,
                  color: SubakColors.dangerText,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Terjadi Kesalahan',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: SubakColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                pesan,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: SubakColors.textSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 22),
              SubakPillButton(
                label: 'Coba Lagi',
                onPressed: onCobaLagi,
                icon: Icons.refresh_rounded,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
