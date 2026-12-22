import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/wallet_gradients.dart';
import '../data/wallet_repository.dart';
import '../models/wallet_model.dart';
import '../providers/wallet_provider.dart';

const double _walletKhrPerUsd = 4000.0;

String _fmtWalletMoney(double amount, String currency) {
  if (currency.toUpperCase() == 'KHR') {
    return '${NumberFormat('#,##0', 'en_US').format(amount)} ៛';
  }
  return NumberFormat.currency(symbol: '\$', decimalDigits: 2).format(amount);
}

class CreateWalletScreen extends ConsumerStatefulWidget {
  final Wallet? wallet;
  const CreateWalletScreen({super.key, this.wallet});

  @override
  ConsumerState<CreateWalletScreen> createState() => _CreateWalletScreenState();
}

class _CreateWalletScreenState extends ConsumerState<CreateWalletScreen> {
  final _name = TextEditingController();
  final _desc = TextEditingController();
  final _initialBalance = TextEditingController(text: '0.00');

  String _type = 'SAVING';
  String _theme = 'OCEAN_BLUE';
  String _currency = 'USD';
  bool _convertToUsd = true;
  bool _loading = false;
  bool _initialized = false;

  final Color _darkGreen = const Color(0xFF1B3A1B);
  final Color _lightGreen = const Color(0xFF6BB558);
  final Color _buttonGreen = const Color(0xFF7AC35D);
  final Color _gradientStart = const Color(0xFF41592B);
  final Color _gradientEnd = const Color(0xFF334E32);

  @override
  void dispose() {
    _name.dispose();
    _desc.dispose();
    _initialBalance.dispose();
    super.dispose();
  }

  void _initFromExisting(Wallet? existing) {
    if (_initialized) return;
    _initialized = true;
    if (existing != null) {
      _name.text = existing.name;
      _desc.text = existing.description ?? '';
      _type = existing.cardType;
      _theme = WalletGradients.gradients.containsKey(existing.gradientTheme)
          ? existing.gradientTheme
          : WalletGradients.gradients.keys.first;
      _currency = existing.currency;
    }
  }

  String get _finalCardCurrency {
    if (_currency == 'USD') return 'USD';
    return _convertToUsd ? 'USD' : 'KHR';
  }

  double _computeFinalInitialBalance(double entered) {
    if (_currency == 'KHR' && _convertToUsd) {
      return double.parse((entered / _walletKhrPerUsd).toStringAsFixed(2));
    }
    return entered;
  }

  Widget _topSpanLabel(String text, {String? rightTag}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6, left: 2, right: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            text,
            style: TextStyle(
              color: Colors.white.withOpacity(0.9),
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (rightTag != null)
            Text(
              rightTag,
              style: TextStyle(
                color: _buttonGreen,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
        ],
      ),
    );
  }

  Widget _gradientField({required Widget child, double radius = 14}) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _gradientStart.withOpacity(0.95),
            _gradientEnd.withOpacity(0.95),
          ],
        ),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: Colors.white, width: 1.2),
      ),
      child: child,
    );
  }

  InputDecoration _cleanDecoration(String hint, {IconData? icon}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Colors.white54, fontSize: 13),
      prefixIcon: icon != null
          ? Icon(icon, color: Colors.white.withOpacity(0.75), size: 20)
          : null,
      filled: true,
      fillColor: Colors.transparent,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: InputBorder.none,
      enabledBorder: InputBorder.none,
      focusedBorder: InputBorder.none,
      errorBorder: InputBorder.none,
      focusedErrorBorder: InputBorder.none,
    );
  }

  Future<void> _submit(Wallet? existing) async {
    if (_name.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a card name'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    setState(() => _loading = true);
    try {
      final repo = await ref.read(walletRepositoryProvider.future);
      if (existing != null) {
        await repo.update(
          cardId: existing.id,
          name: _name.text.trim(),
          cardType: _type,
          gradientTheme: _theme,
          description: _desc.text.trim().isEmpty ? null : _desc.text.trim(),
        );
      } else {
        final rawBalance = double.tryParse(_initialBalance.text.trim()) ?? 0.0;
        final resolvedBalance = _computeFinalInitialBalance(rawBalance);
        final resolvedCurrency = _finalCardCurrency;
        final userDesc = _desc.text.trim();
        final resolvedDesc = (_currency == 'KHR' &&
            _convertToUsd &&
            rawBalance > 0)
            ? (userDesc.isEmpty
            ? 'Initial ${NumberFormat('#,##0').format(rawBalance)} KHR converted to USD'
            : '$userDesc (${NumberFormat('#,##0').format(rawBalance)} KHR)')
            : userDesc;

        await repo.create(
          name: _name.text.trim(),
          cardType: _type,
          gradientTheme: _theme,
          currency: resolvedCurrency,
          description: resolvedDesc,
          initialBalance: resolvedBalance,
        );
      }
      ref.invalidate(walletsProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content:
            Text(existing != null ? 'Card updated' : 'Main card created'),
            backgroundColor: _buttonGreen,
          ),
        );
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Failed: $e'), backgroundColor: Colors.redAccent),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final wallets = ref.watch(walletsProvider).valueOrNull ?? const <Wallet>[];
    final existing =
        widget.wallet ?? (wallets.isNotEmpty ? wallets.first : null);
    final isEdit = existing != null;

    _initFromExisting(existing);

    final rawEntered = double.tryParse(_initialBalance.text.trim()) ?? 0.0;
    final convertedUsd = rawEntered / _walletKhrPerUsd;
    final convertedKhr = rawEntered * _walletKhrPerUsd;

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(
          isEdit ? 'Edit Card' : 'Create Main Card',
          style:
          const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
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
                  _darkGreen.withOpacity(0.75),
                  _lightGreen.withOpacity(0.45),
                ],
                stops: const [0.0, 0.5, 1.0],
              ),
            ),
          ),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(
                  left: 18, right: 18, top: 10, bottom: 40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [_gradientStart, _gradientEnd],
                      ),
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(
                        color: Colors.white.withOpacity(0.85),
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.3),
                          blurRadius: 25,
                          offset: const Offset(0, 15),
                        )
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.22),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                                color: Colors.white.withOpacity(0.25)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.credit_card,
                                  color: Colors.white70, size: 18),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  isEdit
                                      ? 'Single Main Card · ${existing.currency} · Balance ${_fmtWalletMoney(existing.displayBalance, existing.currency)}'
                                      : 'Single Main Card for Saving, Daily, Goals & Budgets',
                                  style: const TextStyle(
                                      color: Colors.white70, fontSize: 12),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        _topSpanLabel('Card Name'),
                        _gradientField(
                          child: TextField(
                            controller: _name,
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w500),
                            decoration: _cleanDecoration(
                              'e.g. My Main Card',
                              icon: Icons.wallet,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),

                        _topSpanLabel('Description (Optional)'),
                        _gradientField(
                          child: TextField(
                            controller: _desc,
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w500),
                            decoration: _cleanDecoration(
                              'e.g. Primary daily & saving card',
                              icon: Icons.description_outlined,
                            ),
                          ),
                        ),

                        if (!isEdit) ...[
                          const SizedBox(height: 14),
                          // Budget-style Initial Balance + Currency Row
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 3,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _topSpanLabel('Initial Balance'),
                                    _gradientField(
                                      child: TextField(
                                        controller: _initialBalance,
                                        onChanged: (_) => setState(() {}),
                                        keyboardType: const TextInputType
                                            .numberWithOptions(decimal: true),
                                        inputFormatters: [
                                          FilteringTextInputFormatter.allow(
                                              RegExp(r'^\d+\.?\d{0,2}')),
                                        ],
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 18,
                                        ),
                                        decoration: _cleanDecoration(
                                          _currency == 'KHR'
                                              ? 'e.g. 400000'
                                              : '0.00',
                                          icon: Icons.payments_outlined,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                flex: 2,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _topSpanLabel('Currency'),
                                    _gradientField(
                                      child: DropdownButtonFormField<String>(
                                        value: _currency,
                                        dropdownColor: _darkGreen,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                        ),
                                        isExpanded: true,
                                        icon: const Icon(Icons.arrow_drop_down,
                                            color: Colors.white70),
                                        decoration:
                                        _cleanDecoration('Currency'),
                                        items: const [
                                          DropdownMenuItem(
                                              value: 'USD', child: Text('USD')),
                                          DropdownMenuItem(
                                              value: 'KHR', child: Text('KHR')),
                                        ],
                                        onChanged: (v) {
                                          if (v != null) {
                                            setState(() => _currency = v);
                                          }
                                        },
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),

                          if (_currency == 'KHR') ...[
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.black.withOpacity(0.24),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                    color: _buttonGreen.withOpacity(0.7)),
                              ),
                              child: Column(
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                    children: [
                                      const Text(
                                        'Converted to USD (4,000 KHR = \$1):',
                                        style: TextStyle(
                                            color: Colors.white70,
                                            fontSize: 11.5),
                                      ),
                                      Text(
                                        _fmtWalletMoney(convertedUsd, 'USD'),
                                        style: TextStyle(
                                          color: _buttonGreen,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _modePill(
                                          label: 'Convert to USD (\$)',
                                          selected: _convertToUsd,
                                          onTap: () => setState(
                                                  () => _convertToUsd = true),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: _modePill(
                                          label: 'Keep in KHR (៛)',
                                          selected: !_convertToUsd,
                                          onTap: () => setState(
                                                  () => _convertToUsd = false),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ] else if (rawEntered > 0) ...[
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 7),
                              decoration: BoxDecoration(
                                color: Colors.black.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'Equivalent in Khmer Riel:',
                                    style: TextStyle(
                                        color: Colors.white70, fontSize: 11.5),
                                  ),
                                  Text(
                                    _fmtWalletMoney(convertedKhr, 'KHR'),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],

                        const SizedBox(height: 22),
                        Divider(color: Colors.white.withOpacity(0.2)),
                        const SizedBox(height: 14),

                        _buildSectionTitle(
                            'Card Mode (All amounts stay in this card)'),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final t in [
                              'SAVING',
                              'DAILY_EXPENSE',
                              'PERSONAL_GOAL'
                            ])
                              _buildCustomChip(
                                label: t.replaceAll('_', ' '),
                                isSelected: _type == t,
                                onSelected: () => setState(() => _type = t),
                              ),
                          ],
                        ),

                        const SizedBox(height: 20),

                        _buildSectionTitle('Card Theme'),
                        const SizedBox(height: 8),
                        GridView.count(
                          crossAxisCount: 3,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          mainAxisSpacing: 10,
                          crossAxisSpacing: 10,
                          childAspectRatio: 2.0,
                          children: WalletGradients.gradients.entries.map((e) {
                            final selected = _theme == e.key;
                            return GestureDetector(
                              onTap: () => setState(() => _theme = e.key),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                decoration: BoxDecoration(
                                  gradient: e.value,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: selected
                                        ? Colors.white
                                        : Colors.transparent,
                                    width: 2.5,
                                  ),
                                  boxShadow: selected
                                      ? [
                                    BoxShadow(
                                      color:
                                      Colors.black.withOpacity(0.3),
                                      blurRadius: 8,
                                      offset: const Offset(0, 4),
                                    )
                                  ]
                                      : [],
                                ),
                                alignment: Alignment.center,
                                child: selected
                                    ? const Icon(Icons.check_circle,
                                    color: Colors.white, size: 20)
                                    : const SizedBox.shrink(),
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: _loading ? null : () => _submit(existing),
                    style: FilledButton.styleFrom(
                      backgroundColor: _buttonGreen,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                      side: const BorderSide(color: Colors.white, width: 1.5),
                      elevation: 5,
                      shadowColor: _darkGreen.withOpacity(0.5),
                    ),
                    child: _loading
                        ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                          strokeWidth: 2.5, color: Colors.white),
                    )
                        : Text(
                      isEdit
                          ? 'Save Card Changes'
                          : 'Create Main Card (${_finalCardCurrency})',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _modePill({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? _buttonGreen : Colors.black.withOpacity(0.25),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? Colors.white : Colors.white.withOpacity(0.35),
            width: selected ? 1.4 : 1.0,
          ),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            style: TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: selected ? FontWeight.bold : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCustomChip({
    required String label,
    required bool isSelected,
    required VoidCallback onSelected,
  }) {
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => onSelected(),
      backgroundColor: _darkGreen,
      selectedColor: Colors.white,
      labelStyle: TextStyle(
        color: isSelected ? _darkGreen : Colors.white,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: Colors.white.withOpacity(0.5),
          width: 1,
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.bold,
        color: Colors.white,
        letterSpacing: 0.5,
      ),
    );
  }
}