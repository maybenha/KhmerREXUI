import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'core/localization/translation_provider.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';

class KhmerRexApp extends ConsumerWidget {
  const KhmerRexApp({super.key});

  ThemeData _withPoppinsAndKhmerFallback(ThemeData base) {
    const fallback = ['Kantumruy'];
    return base.copyWith(
      textTheme: GoogleFonts.poppinsTextTheme(base.textTheme)
          .apply(fontFamilyFallback: fallback),
      primaryTextTheme: GoogleFonts.poppinsTextTheme(base.primaryTextTheme)
          .apply(fontFamilyFallback: fallback),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentLocale = ref.watch(localeProvider);

    return MaterialApp(
      title: 'KhmerREX',
      debugShowCheckedModeBanner: false,
      locale: currentLocale,
      supportedLocales: const [
        Locale('en'),
        Locale('km'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: _withPoppinsAndKhmerFallback(AppTheme.light()),
      darkTheme: _withPoppinsAndKhmerFallback(AppTheme.dark()),
      themeMode: ThemeMode.system,
      builder: (context, child) {
        return DefaultTextStyle.merge(
          style: TextStyle(
            fontFamily: GoogleFonts.poppins().fontFamily,
            fontFamilyFallback: const ['Kantumruy'],
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: const AppGate(),
    );
  }
}