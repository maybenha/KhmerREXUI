import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:translator/translator.dart';

const _kLocaleKey = 'app_locale_code';

/// Holds current app language: 'en' or 'km'
final localeProvider = StateNotifierProvider<LocaleController, Locale>((ref) {
  return LocaleController();
});

class LocaleController extends StateNotifier<Locale> {
  LocaleController() : super(const Locale('en')) {
    _loadSaved();
  }

  Future<void> _loadSaved() async {
    final prefs = await SharedPreferences.getInstance();
    final code = prefs.getString(_kLocaleKey);
    if (code == 'km' || code == 'en') {
      state = Locale(code!);
    }
  }

  Future<void> setLanguage(String langCode) async {
    if (state.languageCode == langCode) return;
    state = Locale(langCode);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kLocaleKey, langCode);
  }
}

/// Auto-translation service using Dio (GTX endpoint) + translator fallback + cache
final autoTranslateServiceProvider = Provider<AutoTranslateService>((ref) {
  return AutoTranslateService();
});

class AutoTranslateService {
  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 8),
      receiveTimeout: const Duration(seconds: 8),
      headers: const {
        'User-Agent': 'Mozilla/5.0',
      },
    ),
  );
  final GoogleTranslator _fallbackTranslator = GoogleTranslator();
  final Map<String, String> _memCache = {};
  final Map<String, Future<String>> _inFlight = {};
  final RegExp _khmerRegex = RegExp(r'[\u1780-\u17FF]');
  final RegExp _latinRegex = RegExp(r'[A-Za-z]');

  Future<String> translate(String text, String targetLang) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return text;

    final hasKhmer = _khmerRegex.hasMatch(trimmed);
    final hasLatin = _latinRegex.hasMatch(trimmed);

    // Skip network call if text is already in target language
    if (targetLang == 'en' && !hasKhmer) return text;
    if (targetLang == 'km' && hasKhmer && !hasLatin) return text;

    final cacheKey = 'tr_${targetLang}_$text';
    final cachedMem = _memCache[cacheKey];
    if (cachedMem != null && cachedMem.isNotEmpty) {
      return cachedMem;
    }

    final existingFuture = _inFlight[cacheKey];
    if (existingFuture != null) {
      return existingFuture;
    }

    final future = _fetchAndCache(
      text: text,
      targetLang: targetLang,
      sourceLang: hasKhmer && !hasLatin ? 'km' : (hasLatin && !hasKhmer ? 'en' : 'auto'),
      cacheKey: cacheKey,
    );

    _inFlight[cacheKey] = future;
    try {
      return await future;
    } finally {
      _inFlight.remove(cacheKey);
    }
  }

  Future<String> _fetchAndCache({
    required String text,
    required String targetLang,
    required String sourceLang,
    required String cacheKey,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(cacheKey);
    if (saved != null && saved.isNotEmpty) {
      _memCache[cacheKey] = saved;
      return saved;
    }

    // 1. Primary: Google Translate GTX endpoint via Dio
    try {
      final res = await _dio.get(
        'https://translate.googleapis.com/translate_a/single',
        queryParameters: {
          'client': 'gtx',
          'sl': sourceLang,
          'tl': targetLang,
          'dt': 't',
          'q': text,
        },
      );

      final data = res.data;
      if (data is List && data.isNotEmpty && data[0] is List) {
        final buffer = StringBuffer();
        for (final seg in data[0] as List) {
          if (seg is List && seg.isNotEmpty && seg[0] != null) {
            buffer.write(seg[0].toString());
          }
        }
        final translated = buffer.toString().trim();
        if (translated.isNotEmpty) {
          _memCache[cacheKey] = translated;
          await prefs.setString(cacheKey, translated);
          return translated;
        }
      }
    } catch (e) {
      debugPrint('GTX translate error ($sourceLang->$targetLang) "$text": $e');
    }

    // 2. Fallback: translator package
    try {
      final result = await _fallbackTranslator.translate(
        text,
        from: sourceLang,
        to: targetLang,
      );
      final translated = result.text.trim();
      if (translated.isNotEmpty) {
        _memCache[cacheKey] = translated;
        await prefs.setString(cacheKey, translated);
        return translated;
      }
    } catch (e) {
      debugPrint('Fallback translate error ($sourceLang->$targetLang) "$text": $e');
    }

    return text;
  }
}

/// FutureProvider family for translating any string reactively
final translatedTextProvider =
FutureProvider.family<String, String>((ref, text) async {
  final lang = ref.watch(localeProvider).languageCode;
  final service = ref.read(autoTranslateServiceProvider);
  return service.translate(text, lang);
});

/// Drop-in replacement for Text() that auto-translates based on localeProvider
class TrText extends ConsumerWidget {
  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  final bool? softWrap;

  const TrText(
      this.text, {
        super.key,
        this.style,
        this.textAlign,
        this.maxLines,
        this.overflow,
        this.softWrap,
      });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final translatedAsync = ref.watch(translatedTextProvider(text));
    final display = translatedAsync.valueOrNull ?? text;

    return Text(
      display,
      style: style,
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: overflow,
      softWrap: softWrap,
    );
  }
}