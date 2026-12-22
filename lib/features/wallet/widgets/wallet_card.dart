// import 'package:flutter/material.dart';
// import 'package:intl/intl.dart';
// import '../../../core/theme/wallet_gradients.dart';
// import '../models/wallet_model.dart';
//
// class WalletCard extends StatelessWidget {
//   final Wallet wallet;
//   final bool selected;
//   final VoidCallback? onTap;
//
//   const WalletCard({
//     super.key,
//     required this.wallet,
//     this.selected = false,
//     this.onTap,
//   });
//
//   @override
//   Widget build(BuildContext context) {
//     final fmt = NumberFormat.currency(symbol: '\$', decimalDigits: 2);
//
//     return GestureDetector(
//       onTap: onTap,
//       child: AnimatedContainer(
//         duration: const Duration(milliseconds: 200),
//         width: 300,
//         // Set the total height. 190 gives plenty of room for padding + content
//         height: 190,
//         margin: const EdgeInsets.symmetric(horizontal: 8),
//         padding: const EdgeInsets.all(20),
//         decoration: BoxDecoration(
//           gradient: WalletGradients.resolve(wallet.gradientTheme),
//           borderRadius: BorderRadius.circular(24),
//           boxShadow: [
//             BoxShadow(
//               color: Colors.black.withOpacity(selected ? 0.3 : 0.1),
//               blurRadius: 20,
//               offset: const Offset(0, 10),
//             ),
//           ],
//           border: selected
//               ? Border.all(color: Colors.white, width: 2.5)
//               : Border.all(color: Colors.white.withOpacity(0.2), width: 1),
//         ),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           mainAxisAlignment: MainAxisAlignment.spaceBetween,
//           children: [
//             // Top Row
//             Row(
//               mainAxisAlignment: MainAxisAlignment.spaceBetween,
//               children: [
//                 Text(
//                   wallet.cardType.replaceAll('_', ' '),
//                   style: const TextStyle(
//                     color: Colors.white70,
//                     fontSize: 12,
//                     fontWeight: FontWeight.w600,
//                     letterSpacing: 1.0,
//                   ),
//                 ),
//                 Icon(
//                   wallet.cardType == 'SAVING'
//                       ? Icons.savings_outlined
//                       : wallet.cardType == 'DAILY_EXPENSE'
//                       ? Icons.local_cafe_outlined
//                       : Icons.flag_outlined,
//                   color: Colors.white,
//                   size: 22,
//                 ),
//               ],
//             ),
//
//             // Middle Section
//             Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 // Wrap name in FittedBox to prevent overflow on long names
//                 FittedBox(
//                   fit: BoxFit.scaleDown,
//                   child: Text(
//                     wallet.name,
//                     style: const TextStyle(
//                       color: Colors.white,
//                       fontSize: 22,
//                       fontWeight: FontWeight.bold,
//                     ),
//                     maxLines: 1,
//                   ),
//                 ),
//                 const SizedBox(height: 4),
//                 Text(
//                   wallet.maskedNumber,
//                   style: const TextStyle(
//                     color: Colors.white70,
//                     fontSize: 13,
//                     letterSpacing: 1.5,
//                   ),
//                 ),
//               ],
//             ),
//
//             // Bottom Section (Balance)
//             Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 FittedBox(
//                   fit: BoxFit.scaleDown,
//                   child: Text(
//                     fmt.format(wallet.displayBalance),
//                     style: const TextStyle(
//                       color: Colors.white,
//                       fontSize: 30,
//                       fontWeight: FontWeight.w900,
//                       letterSpacing: -0.5,
//                     ),
//                   ),
//                 ),
//                 const SizedBox(height: 2),
//                 Text(
//                   wallet.currency,
//                   style: const TextStyle(
//                     color: Colors.white70,
//                     fontSize: 11,
//                     fontWeight: FontWeight.w500,
//                   ),
//                 ),
//               ],
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }


import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/wallet_gradients.dart';
import '../models/wallet_model.dart';

const double _cardKhrPerUsd = 4000.0;

class WalletCard extends StatelessWidget {
  final Wallet wallet;
  final bool selected;
  final VoidCallback? onTap;
  final bool hideBalance;
  final VoidCallback? onToggleVisibility;
  final String? displayCurrency;
  final ValueChanged<String>? onDisplayCurrencyChanged;

  const WalletCard({
    super.key,
    required this.wallet,
    this.selected = false,
    this.onTap,
    this.hideBalance = false,
    this.onToggleVisibility,
    this.displayCurrency,
    this.onDisplayCurrencyChanged,
  });

  double _convertBalance(double amount, String from, String to) {
    final f = from.toUpperCase();
    final t = to.toUpperCase();
    if (f == t) return amount;
    if (f == 'USD' && t == 'KHR') return amount * _cardKhrPerUsd;
    if (f == 'KHR' && t == 'USD') return amount / _cardKhrPerUsd;
    return amount;
  }

  String _fmtBalance(double amount, String currency) {
    if (currency.toUpperCase() == 'KHR') {
      return '${NumberFormat('#,##0', 'en_US').format(amount)} KHR';
    }
    return NumberFormat.currency(symbol: '\$', decimalDigits: 2).format(amount);
  }

  Widget _currencyPill({
    required String label,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
        decoration: BoxDecoration(
          color: isActive
              ? Colors.white.withOpacity(0.92)
              : Colors.black.withOpacity(0.25),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isActive ? Colors.white : Colors.white.withOpacity(0.4),
            width: 1.0,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isActive ? const Color(0xFF1B3A1B) : Colors.white70,
            fontSize: 12.5,
            fontWeight: FontWeight.bold,
            height: 1.2,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final nativeCurrency = wallet.currency.toUpperCase();
    final activeCurrency = (displayCurrency ?? nativeCurrency).toUpperCase();
    final convertedBalance = _convertBalance(
      wallet.displayBalance,
      nativeCurrency,
      activeCurrency,
    );
    final hiddenSymbol = activeCurrency == 'KHR' ? 'KHR' : '\$';
    final last4 = wallet.cardNumber.length > 4
        ? wallet.cardNumber.substring(wallet.cardNumber.length - 4)
        : wallet.cardNumber;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: double.infinity,
        height: 214,
        padding: const EdgeInsets.fromLTRB(22, 18, 22, 16),
        decoration: BoxDecoration(
          gradient: WalletGradients.resolve(wallet.gradientTheme),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(selected ? 0.4 : 0.2),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
          border: Border.all(
            color: selected ? Colors.white : Colors.white.withOpacity(0.4),
            width: selected ? 2.0 : 1.2,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.25),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'MAIN · ${wallet.cardType.replaceAll('_', ' ')} · $nativeCurrency',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.0,
                    ),
                  ),
                ),
                const Icon(Icons.wifi_rounded, color: Colors.white, size: 24),
              ],
            ),
            const SizedBox(height: 10),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                wallet.name,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
                maxLines: 1,
              ),
            ),
            const Spacer(),
            Row(
              children: [
                Expanded(
                  child: FittedBox(
                    alignment: Alignment.centerLeft,
                    fit: BoxFit.scaleDown,
                    child: Text(
                      hideBalance
                          ? '$hiddenSymbol ••••••'
                          : _fmtBalance(convertedBalance, activeCurrency),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.5,
                      ),
                    ),
                  ),
                ),
                if (onToggleVisibility != null) ...[
                  const SizedBox(width: 8),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onToggleVisibility,
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.25),
                        shape: BoxShape.circle,
                        border:
                        Border.all(color: Colors.white.withOpacity(0.4)),
                      ),
                      child: Icon(
                        hideBalance
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '••••  ••••  ••••  $last4',
              style: TextStyle(
                color: Colors.white.withOpacity(0.75),
                fontSize: 14,
                letterSpacing: 2.0,
              ),
            ),
            if (onDisplayCurrencyChanged != null) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  _currencyPill(
                    label: '\$',
                    isActive: activeCurrency == 'USD',
                    onTap: () => onDisplayCurrencyChanged!('USD'),
                  ),
                  const SizedBox(width: 8),
                  _currencyPill(
                    label: 'KHR',
                    isActive: activeCurrency == 'KHR',
                    onTap: () => onDisplayCurrencyChanged!('KHR'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}