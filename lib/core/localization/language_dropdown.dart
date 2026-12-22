import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'translation_provider.dart';

class LanguageDropdownCard extends ConsumerWidget {
  const LanguageDropdownCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentLang = ref.watch(localeProvider).languageCode;
    final isKhmer = currentLang == 'km';

    final currentImage =
    isKhmer ? 'assets/images/khmer.png' : 'assets/images/english.png';
    final currentLabel = isKhmer ? 'Khmer' : 'English';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(bottom: 8),
          child: TrText(
            'Language',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        PopupMenuButton<String>(
          initialValue: currentLang,
          offset: const Offset(0, 52),
          color: Colors.white,
          elevation: 8,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: Colors.grey.shade300),
          ),
          onSelected: (langCode) {
            ref.read(localeProvider.notifier).setLanguage(langCode);
          },
          itemBuilder: (context) => [
            _buildMenuItem(
              value: 'en',
              imagePath: 'assets/images/english.png',
              label: 'English',
              selected: currentLang == 'en',
            ),
            _buildMenuItem(
              value: 'km',
              imagePath: 'assets/images/khmer.png',
              label: 'Khmer',
              selected: currentLang == 'km',
            ),
          ],
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade300, width: 1.2),
            ),
            child: Row(
              children: [
                _flagImage(currentImage),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    currentLabel,
                    style: const TextStyle(
                      color: Color(0xFF1B3A1B),
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const Icon(
                  Icons.arrow_drop_down_rounded,
                  color: Color(0xFF1B3A1B),
                  size: 24,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  PopupMenuItem<String> _buildMenuItem({
    required String value,
    required String imagePath,
    required String label,
    required bool selected,
  }) {
    return PopupMenuItem<String>(
      value: value,
      padding: EdgeInsets.zero,
      child: Container(
        width: 220,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        color: selected ? const Color(0xFF1976D2) : Colors.transparent,
        child: Row(
          children: [
            _flagImage(imagePath),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: selected ? Colors.white : Colors.black87,
                  fontSize: 14.5,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ),
            if (selected)
              const Icon(
                Icons.check_rounded,
                color: Colors.white,
                size: 18,
              ),
          ],
        ),
      ),
    );
  }

  Widget _flagImage(String path) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(3),
      child: Image.asset(
        path,
        width: 26,
        height: 18,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const Icon(
          Icons.flag_rounded,
          size: 18,
          color: Colors.grey,
        ),
      ),
    );
  }
}