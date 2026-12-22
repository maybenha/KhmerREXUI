import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/api/api_client.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/wallet_provider.dart';
import '../widgets/wallet_card.dart';
import 'create_wallet_screen.dart';
import 'wallet_detail_screen.dart';

/// Toggles HomeScreen balance visibility. Uses an on-screen 0-9 keypad (no phone keyboard).
Future<void> toggleHomeBalanceVisibility(BuildContext context, WidgetRef ref) async {
  final isVisible = ref.read(homeBalanceVisibleProvider);
  if (isVisible) {
    ref.read(homeBalanceVisibleProvider.notifier).state = false;
    return;
  }

  final auth = ref.read(authControllerProvider);
  if (auth is! AuthAuthenticated) return;

  String entered = '';
  bool obscure = true;
  bool loading = false;
  String? errorMsg;

  await showDialog<void>(
    context: context,
    barrierColor: Colors.black.withOpacity(0.65),
    builder: (dialogCtx) {
      return StatefulBuilder(
        builder: (ctx, setDialogState) {
          void tapDigit(String d) {
            if (loading || entered.length >= 20) return;
            setDialogState(() {
              entered += d;
              errorMsg = null;
            });
          }

          void tapBackspace() {
            if (loading || entered.isEmpty) return;
            setDialogState(() {
              entered = entered.substring(0, entered.length - 1);
              errorMsg = null;
            });
          }

          void tapClear() {
            if (loading || entered.isEmpty) return;
            setDialogState(() {
              entered = '';
              errorMsg = null;
            });
          }

          Widget numKey(String digit) {
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Material(
                  color: Colors.black.withOpacity(0.24),
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => tapDigit(digit),
                    child: Container(
                      height: 52,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.white.withOpacity(0.28)),
                      ),
                      child: Text(
                        digit,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          }

          Widget actionKey({
            required Widget child,
            required VoidCallback onTap,
            VoidCallback? onLongPress,
          }) {
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Material(
                  color: Colors.white.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: onTap,
                    onLongPress: onLongPress,
                    child: Container(
                      height: 52,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.white.withOpacity(0.28)),
                      ),
                      child: child,
                    ),
                  ),
                ),
              ),
            );
          }

          final displayText = entered.isEmpty
              ? 'Tap digits below'
              : (obscure ? List.filled(entered.length, '•').join(' ') : entered);

          return Dialog(
            backgroundColor: Colors.transparent,
            elevation: 0,
            insetPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
            child: SingleChildScrollView(
              child: Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF41592B), Color(0xFF334E32)],
                  ),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: Colors.white.withOpacity(0.85), width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.45),
                      blurRadius: 24,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.14),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white.withOpacity(0.3)),
                        ),
                        child: const Icon(Icons.lock_outline, color: Colors.white, size: 28),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Enter Password',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Enter your numeric password to view balance',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white.withOpacity(0.75), fontSize: 12.5),
                    ),
                    const SizedBox(height: 16),

                    // Display box (read-only, no phone keyboard)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.28),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: errorMsg != null ? Colors.redAccent : const Color(0xFF7AC35D),
                          width: 1.6,
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.key_outlined, color: Colors.white70, size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              displayText,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: entered.isEmpty ? Colors.white54 : Colors.white,
                                fontSize: entered.isEmpty ? 14 : 20,
                                fontWeight: entered.isEmpty ? FontWeight.normal : FontWeight.bold,
                                letterSpacing: obscure && entered.isNotEmpty ? 2.5 : 1.2,
                              ),
                            ),
                          ),
                          GestureDetector(
                            onTap: () => setDialogState(() => obscure = !obscure),
                            child: Icon(
                              obscure ? Icons.visibility_off : Icons.visibility,
                              color: Colors.white70,
                              size: 20,
                            ),
                          ),
                        ],
                      ),
                    ),

                    if (errorMsg != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        errorMsg!,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.red.shade300, fontSize: 12),
                      ),
                    ],
                    const SizedBox(height: 14),

                    // Custom On-Screen Numeric Keypad (0-9 + Clear + Backspace)
                    Column(
                      children: [
                        Row(children: [numKey('1'), numKey('2'), numKey('3')]),
                        Row(children: [numKey('4'), numKey('5'), numKey('6')]),
                        Row(children: [numKey('7'), numKey('8'), numKey('9')]),
                        Row(
                          children: [
                            actionKey(
                              onTap: tapClear,
                              child: const Text(
                                'C',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            numKey('0'),
                            actionKey(
                              onTap: tapBackspace,
                              onLongPress: tapClear,
                              child: const Icon(
                                Icons.backspace_outlined,
                                color: Colors.white,
                                size: 22,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    Row(
                      children: [
                        Expanded(
                          child: TextButton(
                            onPressed: loading ? null : () => Navigator.pop(dialogCtx),
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                                side: BorderSide(color: Colors.white.withOpacity(0.45)),
                              ),
                            ),
                            child: const Text('Cancel', style: TextStyle(color: Colors.white)),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFF7AC35D),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                                side: const BorderSide(color: Colors.white, width: 1.5),
                              ),
                            ),
                            onPressed: loading
                                ? null
                                : () async {
                              if (entered.isEmpty) {
                                setDialogState(() => errorMsg = 'Please enter your password');
                                return;
                              }
                              setDialogState(() {
                                loading = true;
                                errorMsg = null;
                              });
                              try {
                                final api = await ref.read(apiClientProvider.future);
                                final res = await api.post('/api/auth/login', data: {
                                  'usernameOrPhone': auth.user.username,
                                  'password': entered,
                                });
                                final code = res.statusCode ?? 500;
                                if (code >= 200 && code < 300) {
                                  ref.read(homeBalanceVisibleProvider.notifier).state = true;
                                  if (dialogCtx.mounted) Navigator.pop(dialogCtx);
                                } else {
                                  final msg = (res.data is Map && res.data['error'] != null)
                                      ? res.data['error'].toString()
                                      : 'Incorrect password';
                                  setDialogState(() {
                                    loading = false;
                                    errorMsg = msg;
                                    entered = '';
                                  });
                                }
                              } catch (e) {
                                setDialogState(() {
                                  loading = false;
                                  errorMsg = 'Verification failed: $e';
                                });
                              }
                            },
                            child: loading
                                ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                                : const Text(
                              'Unlock',
                              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    },
  );
}

class WalletCarousel extends ConsumerWidget {
  const WalletCarousel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final walletsAsync = ref.watch(walletsProvider);
    final isBalanceVisible = ref.watch(homeBalanceVisibleProvider);
    final selectedCurrency = ref.watch(homeDisplayCurrencyProvider);
    final Color darkGreen = const Color(0xFF1B3A1B);
    final Color buttonGreen = const Color(0xFF7AC35D);

    return SizedBox(
      height: 214,
      child: walletsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator(color: Colors.white)),
        error: (e, _) => Center(child: Text('Failed: $e', style: const TextStyle(color: Colors.white))),
        data: (wallets) {
          if (wallets.isEmpty) {
            return Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    darkGreen.withOpacity(0.9),
                    const Color(0xFF0F1C0F).withOpacity(0.95),
                  ],
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Colors.white.withOpacity(0.3), width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.3),
                    blurRadius: 15,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        width: 40,
                        height: 30,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                      const Icon(Icons.wifi_rounded, color: Colors.white54, size: 24),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    '••••  ••••  ••••  ••••',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      letterSpacing: 2.0,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  SizedBox(
                    width: double.infinity,
                    height: 42,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const CreateWalletScreen()),
                        );
                      },
                      icon: const Icon(Icons.add, color: Colors.white, size: 20),
                      label: const Text(
                        'Create Main Card',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: buttonGreen,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        elevation: 0,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }

          final mainCard = wallets.first;
          final activeCurrency =
          (selectedCurrency ?? mainCard.currency).toUpperCase();

          return WalletCard(
            wallet: mainCard,
            selected: true,
            hideBalance: !isBalanceVisible,
            displayCurrency: activeCurrency,
            onDisplayCurrencyChanged: (cur) {
              ref.read(homeDisplayCurrencyProvider.notifier).state = cur;
            },
            onToggleVisibility: () => toggleHomeBalanceVisibility(context, ref),
            onTap: () {
              Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => WalletDetailScreen(walletId: mainCard.id),
              ));
            },
          );
        },
      ),
    );
  }
}