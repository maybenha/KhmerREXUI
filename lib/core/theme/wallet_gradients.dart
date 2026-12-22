import 'package:flutter/material.dart';

class WalletGradients {
  static const Map<String, LinearGradient> gradients = {
    'OCEAN_BLUE': LinearGradient(
      colors: [Color(0xFF1E3A8A), Color(0xFF3B82F6)],
      begin: Alignment.topLeft, end: Alignment.bottomRight,
    ),
    'ROYAL_PURPLE': LinearGradient(
      colors: [Color(0xFF4C1D95), Color(0xFF8B5CF6)],
      begin: Alignment.topLeft, end: Alignment.bottomRight,
    ),
    'EMERALD_GREEN': LinearGradient(
      colors: [Color(0xFF064E3B), Color(0xFF10B981)],
      begin: Alignment.topLeft, end: Alignment.bottomRight,
    ),
    'SUNSET_ORANGE': LinearGradient(
      colors: [Color(0xFF7C2D12), Color(0xFFF97316)],
      begin: Alignment.topLeft, end: Alignment.bottomRight,
    ),
    'ROSE_PINK': LinearGradient(
      colors: [Color(0xFF831843), Color(0xFFEC4899)],
      begin: Alignment.topLeft, end: Alignment.bottomRight,
    ),
    'MIDNIGHT_DARK': LinearGradient(
      colors: [Color(0xFF0F172A), Color(0xFF334155)],
      begin: Alignment.topLeft, end: Alignment.bottomRight,
    ),
  };

  static LinearGradient resolve(String? key) =>
      gradients[key] ?? gradients['OCEAN_BLUE']!;
}