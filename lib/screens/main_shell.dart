import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_provider.dart';
import '../widgets/custom_bottom_navigation.dart';
import 'home/home_screen.dart';
import 'implements/implements_screen.dart';
import 'invoice/invoice_screen.dart';
import 'more/more_screen.dart';
import 'party/party_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  final List<GlobalKey<NavigatorState>> _navigatorKeys = List.generate(
    5,
    (_) => GlobalKey<NavigatorState>(),
  );

  void _onTabTapped(int index, AppProvider provider) {
    if (provider.currentTabIndex == index) {
      // Pop back to root of the current tab when tapping the active tab
      _navigatorKeys[index].currentState?.popUntil((route) => route.isFirst);
    } else {
      provider.setTabIndex(index);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(
      builder: (context, provider, _) {
        final currentIndex = provider.currentTabIndex;
        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) async {
            if (didPop) return;
            final currentNav = _navigatorKeys[currentIndex].currentState;
            if (currentNav != null && currentNav.canPop()) {
              FocusManager.instance.primaryFocus?.unfocus();
              currentNav.pop();
              return;
            }
            if (currentIndex != 0) {
              provider.setTabIndex(0);
            }
          },
          child: Scaffold(
            body: IndexedStack(
              index: currentIndex,
              children: [
                _TabNavigator(
                  navigatorKey: _navigatorKeys[0],
                  root: const HomeScreen(),
                ),
                _TabNavigator(
                  navigatorKey: _navigatorKeys[1],
                  root: const ImplementsScreen(),
                ),
                _TabNavigator(
                  navigatorKey: _navigatorKeys[2],
                  root: const PartyScreen(),
                ),
                _TabNavigator(
                  navigatorKey: _navigatorKeys[3],
                  root: const InvoiceScreen(),
                ),
                _TabNavigator(
                  navigatorKey: _navigatorKeys[4],
                  root: const MoreScreen(),
                ),
              ],
            ),
            bottomNavigationBar: CustomBottomNavigation(
              currentIndex: currentIndex,
              onTap: (idx) => _onTabTapped(idx, provider),
            ),
          ),
        );
      },
    );
  }
}

class _TabNavigator extends StatelessWidget {
  final GlobalKey<NavigatorState> navigatorKey;
  final Widget root;

  const _TabNavigator({required this.navigatorKey, required this.root});

  @override
  Widget build(BuildContext context) {
    return Navigator(
      key: navigatorKey,
      onGenerateRoute: (_) => MaterialPageRoute(builder: (_) => root),
    );
  }
}
