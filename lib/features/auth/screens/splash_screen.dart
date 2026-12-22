import 'dart:math';
import 'package:flutter/material.dart';
import '../../../core/widget/white_segmented_loader.dart';

class SplashScreen extends StatefulWidget {
  final String? subtitleOverride;

  const SplashScreen({super.key, this.subtitleOverride});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  static const List<String> _quotes = [
    'Track Every Cent. Control Your Future.',
    'Your Money, Your Control.',
    'Spend Smart. Save More.',
    'Every Transaction Tells a Story.',
    'Manage Money. Live Better.',
    'Know Where Your Money Goes.',
    'Small Savings, Bigger Futures.',
    'Take Control of Your Finances.',
    'Track Today. Grow Tomorrow.',
    'Your Daily Financial Companion.',
  ];

  late final String _currentQuote;

  final Color _darkGreen = const Color(0xFF1B3A1B);
  final Color _lightGreen = const Color(0xFF6BB558);

  @override
  void initState() {
    super.initState();
    _currentQuote = _quotes[Random().nextInt(_quotes.length)];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/farm_background.png',
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) =>
                Container(color: _darkGreen),
          ),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  _darkGreen.withOpacity(0.90),
                  _darkGreen.withOpacity(0.76),
                  _lightGreen.withOpacity(0.42),
                ],
                stops: const [0.0, 0.5, 1.0],
              ),
            ),
          ),
          Center(
            child: LogoRingLoader(
              ringSize: 178,
              title: 'KhmerREX',
              subtitle: widget.subtitleOverride ?? _currentQuote,
              showProgressBar: true,
            ),
          ),
        ],
      ),
    );
  }
}