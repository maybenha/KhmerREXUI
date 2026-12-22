// import 'package:flutter/material.dart';
// import 'package:flutter_riverpod/flutter_riverpod.dart';
// import '../../features/auth/providers/auth_provider.dart';
// import 'screens/admin_dashboard_screen.dart';
// import 'screens/admin_users_screen.dart';
// import 'screens/admin_ads_screen.dart';
//
// class AdminShell extends ConsumerStatefulWidget {
//   const AdminShell({super.key});
//
//   @override
//   ConsumerState<AdminShell> createState() => _AdminShellState();
// }
//
// class _AdminShellState extends ConsumerState<AdminShell> {
//   int _index = 0;
//   String? _comingSoonPage;
//
//   // Brand Colors (matching MainShell)
//   final Color _darkGreen = const Color(0xFF1B3A1B);
//   final Color _lightGreen = const Color(0xFF6BB558);
//   final Color _buttonGreen = const Color(0xFF7AC35D);
//
//   // Gradient Colors (matching page format)
//   final Color _gradientStart = const Color(0xFF41592B);
//   final Color _gradientEnd = const Color(0xFF334E32);
//
//   static const _pages = [
//     AdminDashboardScreen(),
//     AdminUsersScreen(),
//     AdminAdsScreen(),
//   ];
//
//   int get _activeVisualIndex {
//     if (_comingSoonPage == 'Logs') return 3;
//     if (_comingSoonPage == 'Profile') return 4;
//     return _index;
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     final auth = ref.watch(authControllerProvider);
//     final adminName = auth is AuthAuthenticated && auth.user.fullName.trim().isNotEmpty
//         ? auth.user.fullName.trim().split(' ').first
//         : 'Admin';
//
//     const double appBarHeight = 80.0;
//
//     return Scaffold(
//       backgroundColor: Colors.transparent,
//       extendBodyBehindAppBar: true,
//       appBar: PreferredSize(
//         preferredSize: const Size.fromHeight(appBarHeight),
//         child: AppBar(
//           toolbarHeight: appBarHeight,
//           flexibleSpace: Container(
//             decoration: BoxDecoration(
//               gradient: LinearGradient(
//                 begin: Alignment.topLeft,
//                 end: Alignment.bottomRight,
//                 colors: [_gradientStart, _gradientEnd],
//               ),
//             ),
//           ),
//           elevation: 0,
//           titleSpacing: 12,
//           title: Row(
//             children: [
//               ClipRRect(
//                 borderRadius: BorderRadius.circular(8),
//                 child: Image.asset(
//                   'assets/images/logo.png',
//                   height: 44,
//                   width: 44,
//                   fit: BoxFit.contain,
//                   errorBuilder: (context, error, stackTrace) =>
//                   const Icon(Icons.eco, color: Colors.white, size: 40),
//                 ),
//               ),
//               const SizedBox(width: 12),
//               Container(
//                 padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
//                 decoration: BoxDecoration(
//                   color: Colors.black.withOpacity(0.25),
//                   borderRadius: BorderRadius.circular(10),
//                   border: Border.all(
//                     color: Colors.white.withOpacity(0.15),
//                     width: 1,
//                   ),
//                 ),
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   mainAxisSize: MainAxisSize.min,
//                   children: [
//                     const Text(
//                       'KhmerREX',
//                       style: TextStyle(
//                         fontSize: 18,
//                         fontWeight: FontWeight.bold,
//                         letterSpacing: 0.5,
//                         color: Colors.white,
//                       ),
//                     ),
//                     Text(
//                       'Admin · $adminName',
//                       style: const TextStyle(
//                         fontSize: 12,
//                         fontWeight: FontWeight.w400,
//                         color: Colors.white70,
//                         letterSpacing: 0.5,
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//             ],
//           ),
//           actions: [
//             IconButton(
//               icon: const Icon(Icons.logout, color: Colors.white),
//               tooltip: 'Logout',
//               onPressed: () => _showLogoutPopup(context),
//             ),
//             const SizedBox(width: 4),
//           ],
//         ),
//       ),
//       extendBody: true,
//       body: MediaQuery(
//         data: MediaQuery.of(context).copyWith(
//           padding: MediaQuery.of(context).padding.copyWith(
//             top: MediaQuery.of(context).padding.top + appBarHeight,
//           ),
//         ),
//         child: _comingSoonPage != null
//             ? _buildComingSoonScreen(_comingSoonPage!)
//             : _pages[_index],
//       ),
//       bottomNavigationBar: SafeArea(
//         top: false,
//         child: Container(
//           height: 68,
//           margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
//           padding: const EdgeInsets.symmetric(horizontal: 10),
//           decoration: BoxDecoration(
//             gradient: LinearGradient(
//               begin: Alignment.topLeft,
//               end: Alignment.bottomRight,
//               colors: [_gradientStart, _gradientEnd],
//             ),
//             borderRadius: BorderRadius.circular(36),
//             border: Border.all(
//               color: Colors.white.withOpacity(0.8),
//               width: 1.5,
//             ),
//             boxShadow: [
//               BoxShadow(
//                 color: Colors.black.withOpacity(0.35),
//                 blurRadius: 20,
//                 offset: const Offset(0, 10),
//               ),
//             ],
//           ),
//           child: Row(
//             mainAxisAlignment: MainAxisAlignment.spaceAround,
//             children: [
//               _buildCircleNavItem(
//                 icon: Icons.home_outlined,
//                 activeIcon: Icons.home,
//                 label: 'Home',
//                 isSelected: _activeVisualIndex == 0,
//                 onTap: () => setState(() {
//                   _index = 0;
//                   _comingSoonPage = null;
//                 }),
//               ),
//               _buildCircleNavItem(
//                 icon: Icons.people_outline,
//                 activeIcon: Icons.people,
//                 label: 'Users',
//                 isSelected: _activeVisualIndex == 1,
//                 onTap: () => setState(() {
//                   _index = 1;
//                   _comingSoonPage = null;
//                 }),
//               ),
//               _buildCircleNavItem(
//                 icon: Icons.add_circle_outline,
//                 activeIcon: Icons.add_circle,
//                 label: 'Ads',
//                 isSelected: _activeVisualIndex == 2,
//                 onTap: () => setState(() {
//                   _index = 2;
//                   _comingSoonPage = null;
//                 }),
//               ),
//               _buildCircleNavItem(
//                 icon: Icons.receipt_long_outlined,
//                 activeIcon: Icons.receipt_long,
//                 label: 'Logs',
//                 isSelected: _activeVisualIndex == 3,
//                 onTap: () => setState(() => _comingSoonPage = 'Logs'),
//               ),
//               _buildCircleNavItem(
//                 icon: Icons.person_outline,
//                 activeIcon: Icons.person,
//                 label: 'Profile',
//                 isSelected: _activeVisualIndex == 4,
//                 onTap: () => setState(() => _comingSoonPage = 'Profile'),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
//
//   Widget _buildCircleNavItem({
//     required IconData icon,
//     required IconData activeIcon,
//     required String label,
//     required bool isSelected,
//     required VoidCallback onTap,
//   }) {
//     return Tooltip(
//       message: label,
//       child: GestureDetector(
//         onTap: onTap,
//         behavior: HitTestBehavior.opaque,
//         child: AnimatedContainer(
//           duration: const Duration(milliseconds: 240),
//           curve: Curves.easeOutCubic,
//           width: 48,
//           height: 48,
//           decoration: BoxDecoration(
//             shape: BoxShape.circle,
//             color: isSelected ? _buttonGreen : Colors.transparent,
//             border: isSelected
//                 ? Border.all(color: Colors.white, width: 1.5)
//                 : null,
//             boxShadow: isSelected
//                 ? [
//               BoxShadow(
//                 color: _buttonGreen.withOpacity(0.45),
//                 blurRadius: 10,
//                 offset: const Offset(0, 3),
//               ),
//             ]
//                 : null,
//           ),
//           child: Icon(
//             isSelected ? activeIcon : icon,
//             color: isSelected ? Colors.white : Colors.white.withOpacity(0.75),
//             size: 24,
//           ),
//         ),
//       ),
//     );
//   }
//
//   void _showLogoutPopup(BuildContext context) {
//     showDialog(
//       context: context,
//       barrierColor: Colors.black.withOpacity(0.6),
//       builder: (dialogContext) {
//         return Center(
//           child: Material(
//             color: Colors.transparent,
//             child: Container(
//               margin: const EdgeInsets.symmetric(horizontal: 32),
//               padding: const EdgeInsets.all(28),
//               decoration: BoxDecoration(
//                 gradient: LinearGradient(
//                   begin: Alignment.topLeft,
//                   end: Alignment.bottomRight,
//                   colors: [_gradientStart, _gradientEnd],
//                 ),
//                 borderRadius: BorderRadius.circular(30),
//                 border: Border.all(color: Colors.white.withOpacity(0.8), width: 1.5),
//                 boxShadow: [
//                   BoxShadow(
//                     color: Colors.black.withOpacity(0.4),
//                     blurRadius: 30,
//                     offset: const Offset(0, 15),
//                   )
//                 ],
//               ),
//               child: Column(
//                 mainAxisSize: MainAxisSize.min,
//                 children: [
//                   Container(
//                     padding: const EdgeInsets.all(20),
//                     decoration: BoxDecoration(
//                       color: Colors.white.withOpacity(0.15),
//                       shape: BoxShape.circle,
//                       border: Border.all(color: Colors.white.withOpacity(0.3), width: 1.5),
//                       boxShadow: [
//                         BoxShadow(
//                           color: Colors.white.withOpacity(0.1),
//                           blurRadius: 20,
//                           spreadRadius: 2,
//                         )
//                       ],
//                     ),
//                     child: const Icon(
//                       Icons.logout_rounded,
//                       color: Colors.white,
//                       size: 42,
//                     ),
//                   ),
//                   const SizedBox(height: 24),
//                   const Text(
//                     'Logout',
//                     style: TextStyle(
//                       fontSize: 24,
//                       fontWeight: FontWeight.bold,
//                       color: Colors.white,
//                       letterSpacing: 0.5,
//                     ),
//                   ),
//                   const SizedBox(height: 10),
//                   Text(
//                     'Are you sure you want to log out of the admin panel?',
//                     textAlign: TextAlign.center,
//                     style: TextStyle(
//                       fontSize: 14,
//                       color: Colors.white.withOpacity(0.75),
//                       height: 1.4,
//                     ),
//                   ),
//                   const SizedBox(height: 28),
//                   Row(
//                     children: [
//                       Expanded(
//                         child: TextButton(
//                           onPressed: () => Navigator.pop(dialogContext),
//                           style: TextButton.styleFrom(
//                             padding: const EdgeInsets.symmetric(vertical: 14),
//                             shape: RoundedRectangleBorder(
//                               borderRadius: BorderRadius.circular(16),
//                               side: BorderSide(color: Colors.white.withOpacity(0.4), width: 1.5),
//                             ),
//                             backgroundColor: Colors.transparent,
//                           ),
//                           child: const Text(
//                             'Cancel',
//                             style: TextStyle(
//                               color: Colors.white,
//                               fontWeight: FontWeight.w600,
//                               fontSize: 15,
//                             ),
//                           ),
//                         ),
//                       ),
//                       const SizedBox(width: 12),
//                       Expanded(
//                         child: FilledButton(
//                           onPressed: () {
//                             Navigator.pop(dialogContext);
//                             ref.read(authControllerProvider.notifier).logout();
//                           },
//                           style: FilledButton.styleFrom(
//                             backgroundColor: Colors.red.shade700,
//                             padding: const EdgeInsets.symmetric(vertical: 14),
//                             shape: RoundedRectangleBorder(
//                               borderRadius: BorderRadius.circular(16),
//                             ),
//                             side: const BorderSide(color: Colors.white, width: 1.5),
//                           ),
//                           child: const Text(
//                             'Logout',
//                             style: TextStyle(
//                               color: Colors.white,
//                               fontWeight: FontWeight.bold,
//                               fontSize: 15,
//                             ),
//                           ),
//                         ),
//                       ),
//                     ],
//                   ),
//                 ],
//               ),
//             ),
//           ),
//         );
//       },
//     );
//   }
//
//   Widget _buildComingSoonScreen(String pageName) {
//     return Stack(
//       fit: StackFit.expand,
//       children: [
//         Image.asset(
//           'assets/images/farm_background.png',
//           fit: BoxFit.cover,
//           errorBuilder: (_, __, ___) => Container(color: _darkGreen),
//         ),
//         Container(
//           decoration: BoxDecoration(
//             gradient: LinearGradient(
//               begin: Alignment.topCenter,
//               end: Alignment.bottomCenter,
//               colors: [
//                 _darkGreen.withOpacity(0.90),
//                 _darkGreen.withOpacity(0.75),
//                 _lightGreen.withOpacity(0.45),
//               ],
//               stops: const [0.0, 0.5, 1.0],
//             ),
//           ),
//         ),
//         Center(
//           child: Container(
//             padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 40),
//             margin: const EdgeInsets.all(24),
//             decoration: BoxDecoration(
//               gradient: LinearGradient(
//                 begin: Alignment.topLeft,
//                 end: Alignment.bottomRight,
//                 colors: [_gradientStart, _gradientEnd],
//               ),
//               borderRadius: BorderRadius.circular(30),
//               border: Border.all(color: Colors.white.withOpacity(0.8), width: 1.5),
//               boxShadow: [
//                 BoxShadow(
//                   color: Colors.black.withOpacity(0.3),
//                   blurRadius: 20,
//                   offset: const Offset(0, 10),
//                 )
//               ],
//             ),
//             child: Column(
//               mainAxisSize: MainAxisSize.min,
//               children: [
//                 Icon(Icons.construction_rounded, size: 70, color: _buttonGreen),
//                 const SizedBox(height: 24),
//                 Text(
//                   '$pageName Page',
//                   style: const TextStyle(
//                     fontSize: 26,
//                     fontWeight: FontWeight.bold,
//                     color: Colors.white,
//                     letterSpacing: 0.8,
//                   ),
//                 ),
//                 const SizedBox(height: 12),
//                 Text(
//                   'The $pageName section is coming soon!',
//                   textAlign: TextAlign.center,
//                   style: TextStyle(
//                     fontSize: 15,
//                     color: Colors.white.withOpacity(0.8),
//                     height: 1.5,
//                   ),
//                 ),
//                 const SizedBox(height: 30),
//                 FilledButton(
//                   onPressed: () {
//                     setState(() {
//                       _comingSoonPage = null;
//                       _index = 0;
//                     });
//                   },
//                   style: FilledButton.styleFrom(
//                     backgroundColor: _buttonGreen,
//                     foregroundColor: Colors.white,
//                     padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 14),
//                     shape: RoundedRectangleBorder(
//                       borderRadius: BorderRadius.circular(30),
//                     ),
//                     side: const BorderSide(color: Colors.white, width: 1.5),
//                   ),
//                   child: const Text('Go Back Home', style: TextStyle(fontWeight: FontWeight.bold)),
//                 ),
//               ],
//             ),
//           ),
//         ),
//       ],
//     );
//   }
// }




import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/auth/providers/auth_provider.dart';
import 'screens/admin_dashboard_screen.dart';
import 'screens/admin_users_screen.dart';
import 'screens/admin_ads_screen.dart';
import 'screens/admin_logs_screen.dart';
import 'screens/admin_account_screen.dart';

class AdminShell extends ConsumerStatefulWidget {
  const AdminShell({super.key});

  @override
  ConsumerState<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends ConsumerState<AdminShell> {
  int _index = 0;

  final Color _buttonGreen = const Color(0xFF7AC35D);
  final Color _gradientStart = const Color(0xFF41592B);
  final Color _gradientEnd = const Color(0xFF334E32);

  Widget _buildPage(int index) {
    switch (index) {
      case 0:
        return AdminDashboardScreen(
          onSelectTab: (tab) => setState(() => _index = tab),
        );
      case 1:
        return const AdminUsersScreen();
      case 2:
        return const AdminAdsScreen();
      case 3:
        return const AdminLogsScreen();
      case 4:
        return AdminAccountScreen(
          onOpenLogs: () => setState(() => _index = 3),
        );
      default:
        return AdminDashboardScreen(
          onSelectTab: (tab) => setState(() => _index = tab),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider);
    final adminName = auth is AuthAuthenticated && auth.user.fullName.trim().isNotEmpty
        ? auth.user.fullName.trim().split(' ').first
        : 'Admin';

    const double appBarHeight = 80.0;

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(appBarHeight),
        child: AppBar(
          toolbarHeight: appBarHeight,
          flexibleSpace: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [_gradientStart, _gradientEnd],
              ),
            ),
          ),
          elevation: 0,
          titleSpacing: 12,
          title: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.asset(
                  'assets/images/logo.png',
                  height: 44,
                  width: 44,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) =>
                  const Icon(Icons.eco, color: Colors.white, size: 40),
                ),
              ),
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.25),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: Colors.white.withOpacity(0.15),
                    width: 1,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'KhmerREX',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      'Admin · $adminName',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                        color: Colors.white70,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.logout, color: Colors.white),
              tooltip: 'Logout',
              onPressed: () => _showLogoutPopup(context),
            ),
            const SizedBox(width: 4),
          ],
        ),
      ),
      extendBody: true,
      body: MediaQuery(
        data: MediaQuery.of(context).copyWith(
          padding: MediaQuery.of(context).padding.copyWith(
            top: MediaQuery.of(context).padding.top + appBarHeight,
          ),
        ),
        child: _buildPage(_index),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          height: 68,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [_gradientStart, _gradientEnd],
            ),
            borderRadius: BorderRadius.circular(36),
            border: Border.all(
              color: Colors.white.withOpacity(0.8),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.35),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildCircleNavItem(
                icon: Icons.home_outlined,
                activeIcon: Icons.home,
                label: 'Home',
                isSelected: _index == 0,
                onTap: () => setState(() => _index = 0),
              ),
              _buildCircleNavItem(
                icon: Icons.people_outline,
                activeIcon: Icons.people,
                label: 'Users',
                isSelected: _index == 1,
                onTap: () => setState(() => _index = 1),
              ),
              _buildCircleNavItem(
                icon: Icons.add_circle_outline,
                activeIcon: Icons.add_circle,
                label: 'Ads',
                isSelected: _index == 2,
                onTap: () => setState(() => _index = 2),
              ),
              _buildCircleNavItem(
                icon: Icons.receipt_long_outlined,
                activeIcon: Icons.receipt_long,
                label: 'Logs',
                isSelected: _index == 3,
                onTap: () => setState(() => _index = 3),
              ),
              _buildCircleNavItem(
                icon: Icons.person_outline,
                activeIcon: Icons.person,
                label: 'Profile',
                isSelected: _index == 4,
                onTap: () => setState(() => _index = 4),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCircleNavItem({
    required IconData icon,
    required IconData activeIcon,
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: label,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isSelected ? _buttonGreen : Colors.transparent,
            border: isSelected
                ? Border.all(color: Colors.white, width: 1.5)
                : null,
            boxShadow: isSelected
                ? [
              BoxShadow(
                color: _buttonGreen.withOpacity(0.45),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ]
                : null,
          ),
          child: Icon(
            isSelected ? activeIcon : icon,
            color: isSelected ? Colors.white : Colors.white.withOpacity(0.75),
            size: 24,
          ),
        ),
      ),
    );
  }

  void _showLogoutPopup(BuildContext context) {
    showDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(0.6),
      builder: (dialogContext) {
        return Center(
          child: Material(
            color: Colors.transparent,
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 32),
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [_gradientStart, _gradientEnd],
                ),
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: Colors.white.withOpacity(0.8), width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.4),
                    blurRadius: 30,
                    offset: const Offset(0, 15),
                  )
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.15),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white.withOpacity(0.3), width: 1.5),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.white.withOpacity(0.1),
                          blurRadius: 20,
                          spreadRadius: 2,
                        )
                      ],
                    ),
                    child: const Icon(
                      Icons.logout_rounded,
                      color: Colors.white,
                      size: 42,
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Logout',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Are you sure you want to log out of the admin panel?',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.white.withOpacity(0.75),
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 28),
                  Row(
                    children: [
                      Expanded(
                        child: TextButton(
                          onPressed: () => Navigator.pop(dialogContext),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                              side: BorderSide(color: Colors.white.withOpacity(0.4), width: 1.5),
                            ),
                            backgroundColor: Colors.transparent,
                          ),
                          child: const Text(
                            'Cancel',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          onPressed: () {
                            Navigator.pop(dialogContext);
                            ref.read(authControllerProvider.notifier).logout();
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.red.shade700,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            side: const BorderSide(color: Colors.white, width: 1.5),
                          ),
                          child: const Text(
                            'Logout',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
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
  }
}