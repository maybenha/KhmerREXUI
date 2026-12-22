import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/api/api_client.dart';
import '../models/notification_model.dart';

enum VoiceLanguage { english, khmer }

class VoiceSettings {
  final bool enabled;
  final VoiceLanguage language;

  const VoiceSettings({
    this.enabled = true,
    this.language = VoiceLanguage.khmer,
  });

  VoiceSettings copyWith({bool? enabled, VoiceLanguage? language}) =>
      VoiceSettings(
        enabled: enabled ?? this.enabled,
        language: language ?? this.language,
      );
}

class VoiceSettingsNotifier extends StateNotifier<VoiceSettings> {
  static const _kEnabledKey = 'khmerrex_voice_enabled';
  static const _kLangKey = 'khmerrex_voice_lang';

  VoiceSettingsNotifier() : super(const VoiceSettings()) {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final enabled = prefs.getBool(_kEnabledKey) ?? true;
    final langStr = prefs.getString(_kLangKey) ?? 'km';
    state = VoiceSettings(
      enabled: enabled,
      language: langStr == 'km' ? VoiceLanguage.khmer : VoiceLanguage.english,
    );
  }

  Future<void> setEnabled(bool enabled) async {
    state = state.copyWith(enabled: enabled);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kEnabledKey, enabled);
  }

  Future<void> setLanguage(VoiceLanguage lang) async {
    state = state.copyWith(language: lang);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kLangKey, lang == VoiceLanguage.khmer ? 'km' : 'en');
  }
}

final voiceSettingsProvider =
StateNotifierProvider<VoiceSettingsNotifier, VoiceSettings>((ref) {
  return VoiceSettingsNotifier();
});

class NotificationVoiceService {
  // Set true only if you upgrade Kiri TTS to Starter plan (API access)
  static const bool _useBackendVoiceApi = false;

  final Ref _ref;
  final AudioPlayer _player = AudioPlayer();
  final FlutterTts _fallbackTts = FlutterTts();
  final Map<String, Uint8List> _memoryCache = <String, Uint8List>{};

  bool _playerConfigured = false;
  bool _ttsConfigured = false;

  // Track last locally announced action so we only skip its own duplicate
  // server notification—never block separate BUDGET/GOAL/SECURITY alerts.
  DateTime? _lastInstantAt;
  String? _lastInstantType;
  String? _lastInstantTitle;

  NotificationVoiceService(this._ref);

  /// Speaks immediately right when the user completes an action
  /// (Income, Expense, QR Transfer, Budget, Goal).
  Future<void> announceIfEnabled(
      VoiceSettings settings, {
        required String title,
        required String body,
        String type = 'TRANSACTION',
      }) async {
    if (!settings.enabled) return;
    _lastInstantAt = DateTime.now();
    _lastInstantType = type.toUpperCase();
    _lastInstantTitle = title.toLowerCase();

    final temp = AppNotification(
      id: 0,
      type: type,
      title: title,
      body: body,
      read: false,
      createdAt: DateTime.now(),
    );
    await speakNotification(temp, settings.language);
  }

  /// Speaks new server notifications (including BUDGET alerts triggered by expenses)
  /// while only skipping the exact duplicate of an instant local announcement.
  Future<void> handleNewServerNotification(
      AppNotification newest,
      VoiceSettings settings,
      ) async {
    if (!settings.enabled || newest.read) return;

    final titleLower = newest.title.toLowerCase();
    final typeUpper = newest.type.toUpperCase();
    final isIncomingTransfer = titleLower.contains('received');

    // Never suppress incoming QR transfers or threshold/over-budget alerts
    final isBudgetAlert = typeUpper == 'BUDGET' &&
        (titleLower.contains('over budget') ||
            titleLower.contains('budget complete') ||
            titleLower.contains('budget progress') ||
            titleLower.contains('no budget planned'));

    if (!isIncomingTransfer && !isBudgetAlert && _lastInstantAt != null) {
      final withinCooldown =
          DateTime.now().difference(_lastInstantAt!) < const Duration(seconds: 6);
      final sameCategory = _lastInstantType == typeUpper ||
          (_lastInstantTitle != null &&
              titleLower.contains(_lastInstantTitle!.split(' ').first));
      if (withinCooldown && sameCategory) {
        return; // Already spoken instantly when the action finished
      }
    }

    await speakNotification(newest, settings.language);
  }

  Future<bool> speakSample(VoiceLanguage language) async {
    final suffix = language == VoiceLanguage.khmer ? 'km' : 'en';
    final sample = language == VoiceLanguage.khmer
        ? 'សួស្តី! ការចំណាយរបស់អ្នកត្រូវបានរក្សាទុកដោយជោគជ័យ។'
        : 'Hello! Your expense has been recorded successfully.';
    return _playAssetOrSpeak('sample_$suffix.mp3', sample, language);
  }

  Future<bool> speakNotification(
      AppNotification n, VoiceLanguage language) async {
    final assetFile = _resolveAssetFile(n, language);
    final phrase = buildSpokenPhrase(n, language);
    return _playAssetOrSpeak(assetFile, phrase, language);
  }

  Future<void> stop() async {
    await _player.stop();
    await _fallbackTts.stop();
  }

  Future<void> dispose() async {
    await stop();
    await _player.dispose();
  }

  Future<void> _ensurePlayerReady() async {
    if (_playerConfigured) return;
    _playerConfigured = true;
    await _player.setReleaseMode(ReleaseMode.stop);
    await _player.setVolume(1.0);
  }

  Future<bool> _playAssetOrSpeak(
      String? assetFileName,
      String fallbackText,
      VoiceLanguage language,
      ) async {
    // 1. Play bundled Maly MP3 from assets/audio/
    if (assetFileName != null) {
      try {
        final data = await rootBundle.load('assets/audio/$assetFileName');
        final bytes =
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
        await _ensurePlayerReady();
        await _player.stop();
        await _player.play(BytesSource(bytes));
        return true;
      } catch (e) {
        debugPrint('Bundled asset not used ($assetFileName): $e');
      }
    }

    // 2. Optional backend voice API (only if _useBackendVoiceApi = true)
    if (_useBackendVoiceApi) {
      final langCode = language == VoiceLanguage.khmer ? 'km' : 'en';
      try {
        await _ensurePlayerReady();
        final cacheKey = _stableHash('$langCode|$fallbackText');

        if (kIsWeb) {
          final bytes =
          await _getOrFetchBytesMemory(cacheKey, fallbackText, langCode);
          await _player.stop();
          await _player.play(BytesSource(bytes));
          return true;
        } else {
          final file = await _getOrFetchFile(cacheKey, fallbackText, langCode);
          await _player.stop();
          await _player.play(DeviceFileSource(file.path));
          return true;
        }
      } catch (e) {
        debugPrint('Voice API unavailable, using fallback TTS: $e');
      }
    }

    // 3. Final fallback: device TTS
    return _speakWithFallbackTts(fallbackText, language);
  }

  String? _resolveAssetFile(AppNotification n, VoiceLanguage language) {
    final suffix = language == VoiceLanguage.khmer ? 'km' : 'en';
    final title = n.title.toLowerCase();
    final type = n.type.toUpperCase();

    if (type == 'MESSAGE') {
      return null; // Custom admin messages use dynamic text
    }

    if (title.contains('expense')) return 'expense_$suffix.mp3';
    if (title.contains('income')) return 'income_$suffix.mp3';
    if (title.contains('deposit')) return 'deposit_$suffix.mp3';
    if (title.contains('withdrawal')) return 'withdrawal_$suffix.mp3';
    if (title.contains('received')) return 'qr_received_$suffix.mp3';
    if (title.contains('transfer') || title.contains('qr payment')) {
      return 'transfer_$suffix.mp3';
    }

    if (title.contains('over budget')) return 'budget_over_$suffix.mp3';
    if (title.contains('budget complete')) return 'budget_complete_$suffix.mp3';
    if (type == 'BUDGET' ||
        title.contains('budget progress') ||
        title.contains('no budget planned') ||
        title.contains('budget')) {
      return 'budget_saved_$suffix.mp3';
    }

    if (title.contains('goal completed')) return 'goal_done_$suffix.mp3';
    if (type == 'GOAL' || title.contains('goal')) return 'goal_saved_$suffix.mp3';

    return 'general_$suffix.mp3';
  }

  Future<Uint8List> _getOrFetchBytesMemory(
      String cacheKey,
      String text,
      String langCode,
      ) async {
    final cached = _memoryCache[cacheKey];
    if (cached != null && cached.isNotEmpty) return cached;

    final api = await _ref.read(apiClientProvider.future);
    final raw = await api.postForBytes('/api/voice/speak', data: {
      'text': text,
      'lang': langCode,
    });
    final bytes = Uint8List.fromList(raw);
    _memoryCache[cacheKey] = bytes;
    return bytes;
  }

  Future<File> _getOrFetchFile(
      String cacheKey,
      String text,
      String langCode,
      ) async {
    final tempDir = await getTemporaryDirectory();
    final cacheDir = Directory('${tempDir.path}/voice_cache');
    if (!await cacheDir.exists()) {
      await cacheDir.create(recursive: true);
    }

    final file = File('${cacheDir.path}/$cacheKey.mp3');
    if (await file.exists() && await file.length() > 0) {
      return file;
    }

    final api = await _ref.read(apiClientProvider.future);
    final bytes = await api.postForBytes('/api/voice/speak', data: {
      'text': text,
      'lang': langCode,
    });

    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  /// Collision-resistant deterministic hex hash without external dependencies.
  String _stableHash(String input) {
    final bytes = utf8.encode(input);
    var h1 = 0x811c9dc5;
    var h2 = 0x9e3779b9;
    for (final b in bytes) {
      h1 ^= b;
      h1 = (h1 * 0x01000193) & 0xffffffff;
      h2 = ((h2 << 5) - h2 + b) & 0xffffffff;
    }
    return '${h1.toRadixString(16).padLeft(8, '0')}'
        '${h2.toRadixString(16).padLeft(8, '0')}'
        '_${bytes.length}';
  }

  Future<bool> _speakWithFallbackTts(
      String text, VoiceLanguage language) async {
    try {
      if (!_ttsConfigured) {
        _ttsConfigured = true;
        await _fallbackTts.setVolume(1.0);
        await _fallbackTts.setSpeechRate(0.48);
        await _fallbackTts.setPitch(1.0);
        await _fallbackTts.awaitSpeakCompletion(true);
      }

      final locale = language == VoiceLanguage.khmer ? 'km-KH' : 'en-US';
      final available = await _fallbackTts.isLanguageAvailable(locale);
      if (available == true) {
        await _fallbackTts.setLanguage(locale);
      } else if (language == VoiceLanguage.khmer) {
        final kmOk = await _fallbackTts.isLanguageAvailable('km');
        if (kmOk == true) {
          await _fallbackTts.setLanguage('km');
        } else {
          return false;
        }
      } else {
        await _fallbackTts.setLanguage('en-US');
      }

      await _fallbackTts.stop();
      await _fallbackTts.speak(text);
      return true;
    } catch (e) {
      debugPrint('Fallback TTS error: $e');
      return false;
    }
  }

  String? _extractAmount(String body) {
    final m = RegExp(r'(\d+(?:\.\d{1,2})?)').firstMatch(body);
    if (m == null) return null;
    final raw = m.group(1)!;
    return raw.endsWith('.00') ? raw.substring(0, raw.length - 3) : raw;
  }

  bool _isRiel(String body) {
    final lower = body.toLowerCase();
    return lower.contains('khr') ||
        lower.contains('riel') ||
        body.contains('៛');
  }

  String buildSpokenPhrase(AppNotification n, VoiceLanguage language) {
    final title = n.title.toLowerCase();
    final type = n.type.toUpperCase();
    final amount = _extractAmount(n.body);
    final isRiel = _isRiel(n.body);
    final isKm = language == VoiceLanguage.khmer;
    final unitKm = isRiel ? 'រៀល' : 'ដុល្លារ';
    final unitEn = isRiel ? 'riel' : 'dollars';

    if (title.contains('expense')) {
      if (isKm) {
        return amount != null
            ? 'ការចំណាយចំនួន $amount $unitKm របស់អ្នកត្រូវបានរក្សាទុកដោយជោគជ័យ។'
            : 'ការចំណាយរបស់អ្នកត្រូវបានរក្សាទុកដោយជោគជ័យ។';
      }
      return amount != null
          ? 'Your expense of $amount $unitEn has been recorded successfully.'
          : 'Your expense has been recorded successfully.';
    }

    if (title.contains('income')) {
      if (isKm) {
        return amount != null
            ? 'ប្រាក់ចំណូលចំនួន $amount $unitKm របស់អ្នកត្រូវបានបន្ថែមដោយជោគជ័យ។'
            : 'ប្រាក់ចំណូលរបស់អ្នកត្រូវបានបន្ថែមដោយជោគជ័យ។';
      }
      return amount != null
          ? 'Your income of $amount $unitEn has been added successfully.'
          : 'Your income has been added successfully.';
    }

    if (title.contains('deposit')) {
      if (isKm) {
        return amount != null
            ? 'ការដាក់ប្រាក់ចំនួន $amount $unitKm បានជោគជ័យ។'
            : 'ការដាក់ប្រាក់របស់អ្នកបានជោគជ័យ។';
      }
      return amount != null
          ? 'Your deposit of $amount $unitEn was successful.'
          : 'Your deposit was successful.';
    }

    if (title.contains('withdrawal')) {
      if (isKm) {
        return amount != null
            ? 'ការដកប្រាក់ចំនួន $amount $unitKm បានជោគជ័យ។'
            : 'ការដកប្រាក់របស់អ្នកបានជោគជ័យ។';
      }
      return amount != null
          ? 'Your withdrawal of $amount $unitEn was successful.'
          : 'Your withdrawal was successful.';
    }

    if (title.contains('received')) {
      if (isKm) {
        return amount != null
            ? 'អ្នកបានទទួលប្រាក់ចំនួន $amount $unitKm តាមរយៈ QR ដោយជោគជ័យ។'
            : 'អ្នកបានទទួលប្រាក់តាមរយៈ QR ដោយជោគជ័យ។';
      }
      return amount != null
          ? 'You have received $amount $unitEn via QR transfer.'
          : 'You have received money via QR transfer.';
    }

    if (title.contains('transfer') || title.contains('qr payment')) {
      if (isKm) {
        return amount != null
            ? 'ការផ្ទេរប្រាក់ចំនួន $amount $unitKm របស់អ្នកត្រូវបានផ្ញើដោយជោគជ័យ។'
            : 'ការផ្ទេរប្រាក់របស់អ្នកត្រូវបានផ្ញើដោយជោគជ័យ។';
      }
      return amount != null
          ? 'Your transfer of $amount $unitEn has been sent successfully.'
          : 'Your transfer has been sent successfully.';
    }

    // Specific budget notifications MUST come BEFORE generic 'budget'
    if (title.contains('over budget')) {
      return isKm
          ? 'អ្នកបានចំណាយលើសថវិកា ${n.body}។ សូមចំណាយតិចជាង ឬស្មើនឹងថវិកាដែលបានកំណត់។'
          : 'You have gone over budget. ${n.body} Please keep spending within your limit.';
    }

    if (title.contains('budget complete')) {
      return isKm
          ? 'អបអរសាទរ! ថវិការបស់អ្នកបានសម្រេច។ ${n.body}'
          : 'Great job! Your budget is complete. ${n.body}';
    }

    if (title.contains('budget progress')) {
      return isKm ? 'វឌ្ឍនភាពថវិកា។ ${n.body}' : n.body;
    }

    if (title.contains('no budget planned')) {
      return isKm
          ? 'អ្នកមិនបានកំណត់ថវិកាសម្រាប់ការចំណាយនេះទេ។ សូមពិចារណាកំណត់ថវិកាជាមុន។'
          : 'You spent without a planned budget. Consider setting one to spend wisely.';
    }

    if (title.contains('budget deleted')) {
      return isKm
          ? 'ថវិការបស់អ្នកត្រូវបានលុបដោយជោគជ័យ។'
          : 'Your budget has been deleted successfully.';
    }

    if (type == 'BUDGET' || title.contains('budget')) {
      return isKm
          ? 'ថវិការបស់អ្នកត្រូវបានកំណត់ដោយជោគជ័យ។'
          : 'Your budget has been updated successfully.';
    }

    if (title.contains('goal completed')) {
      return isKm
          ? 'សូមអបអរសាទរ! គោលដៅសន្សំរបស់អ្នកបានសម្រេចដោយជោគជ័យ។'
          : 'Congratulations! You reached your saving goal.';
    }

    if (type == 'GOAL' || title.contains('goal')) {
      return isKm
          ? 'គោលដៅសន្សំរបស់អ្នកត្រូវបានរក្សាទុកដោយជោគជ័យ។'
          : 'Your saving goal has been updated successfully.';
    }

    return isKm ? 'ការជូនដំណឹងថ្មី។ ${n.title}' : '${n.title}. ${n.body}';
  }

  (String, String) localizedDisplay(
      AppNotification n, VoiceLanguage language) {
    if (language == VoiceLanguage.english) return (n.title, n.body);

    final titleLower = n.title.toLowerCase();
    final typeUpper = n.type.toUpperCase();
    final amount = _extractAmount(n.body);
    final unitKm = _isRiel(n.body) ? 'រៀល' : 'ដុល្លារ';

    if (titleLower.contains('expense')) {
      return (
      'ការចំណាយត្រូវបានរក្សាទុកដោយជោគជ័យ!',
      amount != null
          ? 'ការចំណាយចំនួន $amount $unitKm របស់អ្នកត្រូវបានរក្សាទុក។'
          : 'ការចំណាយរបស់អ្នកត្រូវបានរក្សាទុក។',
      );
    }
    if (titleLower.contains('income')) {
      return (
      'ប្រាក់ចំណូលត្រូវបានបន្ថែមដោយជោគជ័យ!',
      amount != null
          ? 'ប្រាក់ចំណូលចំនួន $amount $unitKm របស់អ្នកត្រូវបានបន្ថែម។'
          : 'ប្រាក់ចំណូលរបស់អ្នកត្រូវបានបន្ថែម។',
      );
    }
    if (titleLower.contains('received')) {
      return (
      'បានទទួលប្រាក់តាម QR ដោយជោគជ័យ!',
      amount != null
          ? 'អ្នកបានទទួលប្រាក់ចំនួន $amount $unitKm ។'
          : 'អ្នកបានទទួលប្រាក់តាម QR ។',
      );
    }
    if (titleLower.contains('transfer') || titleLower.contains('qr payment')) {
      return (
      'ការផ្ទេរប្រាក់បានជោគជ័យ!',
      amount != null
          ? 'អ្នកបានផ្ទេរប្រាក់ចំនួន $amount $unitKm ដោយជោគជ័យ។'
          : 'ការផ្ទេរប្រាក់របស់អ្នកបានជោគជ័យ។',
      );
    }
    if (titleLower.contains('over budget')) {
      return ('ចំណាយលើសថវិកា!', n.body);
    }
    if (titleLower.contains('budget complete')) {
      return ('ថវិកាបានសម្រេច!', n.body);
    }
    if (titleLower.contains('budget progress')) {
      return ('វឌ្ឍនភាពថវិកា', n.body);
    }
    if (titleLower.contains('no budget planned')) {
      return ('គ្មានថវិកាត្រូវបានកំណត់', n.body);
    }
    if (titleLower.contains('budget deleted')) {
      return ('ថវិកាត្រូវបានលុប!', n.body);
    }
    if (typeUpper == 'BUDGET' || titleLower.contains('budget')) {
      return (
      'ថវិកាត្រូវបានរក្សាទុកដោយជោគជ័យ!',
      amount != null ? 'ថវិកាចំនួន $amount $unitKm ត្រូវបានកំណត់។' : n.body,
      );
    }
    if (titleLower.contains('goal completed')) {
      return ('គោលដៅសន្សំបានសម្រេច!', n.body);
    }
    if (typeUpper == 'GOAL' || titleLower.contains('goal')) {
      return (
      'គោលដៅសន្សំត្រូវបានរក្សាទុក!',
      amount != null
          ? 'ចំនួន $amount $unitKm សម្រាប់គោលដៅសន្សំ។'
          : n.body,
      );
    }
    return (n.title, n.body);
  }
}

final notificationVoiceServiceProvider =
Provider<NotificationVoiceService>((ref) {
  final svc = NotificationVoiceService(ref);
  ref.onDispose(svc.dispose);
  return svc;
});