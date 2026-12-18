import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/map_pin_icon.dart';
import '../../core/update/update_checker.dart';
import '../accounts/account_hub.dart';
import '../compare/compare_controller.dart';
import '../compare/presentation/compare_screen.dart';
import '../discover/presentation/discover_screen.dart';
import '../favorites/presentation/favorites_screen.dart';
import '../home/presentation/home_screen.dart';
import '../tours/tours_screen.dart';

/// The five top-level destinations.
enum ShellTab { home, map, reels, saved, me }

/// Lets any screen inside the shell switch tabs, e.g. Home's Reels banner.
class ShellScope extends InheritedWidget {
  const ShellScope({super.key, required this.select, required super.child});
  final ValueChanged<ShellTab> select;

  static ShellScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ShellScope>();

  @override
  bool updateShouldNotify(ShellScope oldWidget) => false;
}

class AppShell extends StatefulWidget {
  const AppShell({super.key});
  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  ShellTab tab = ShellTab.home;
  final visited = <ShellTab>{ShellTab.home};

  @override
  void initState() {
    super.initState();
    // Give Home its first frame before asking about updates.
    if (UpdateChecker.enabled) {
      Future.delayed(const Duration(seconds: 3), () {
        if (mounted) UpdateChecker.maybePrompt(context);
      });
    }
  }

  void select(ShellTab value) => setState(() {
        visited.add(value);
        tab = value;
      });

  Widget _page(ShellTab value) {
    if (!visited.contains(value)) return const SizedBox.shrink();
    final active = tab == value;
    return switch (value) {
      ShellTab.home => HomeScreen(active: active),
      ShellTab.map =>
        DiscoverScreen(active: active, startOnMap: true, title: 'Explore'),
      ShellTab.reels => ToursScreen(embedded: true, active: active),
      ShellTab.saved => const FavoritesScreen(),
      ShellTab.me => const AccountHub(),
    };
  }

  @override
  Widget build(BuildContext context) {
    final compare = context.watch<CompareController>();
    final theme = Theme.of(context);
    final palette = HomesPalette.of(context);
    final onReels = tab == ShellTab.reels;
    final dark = theme.brightness == Brightness.dark;
    // Over Reels the bar turns dark in both themes, as in the design.
    final barTheme = onReels
        ? theme.navigationBarTheme.copyWith(
            backgroundColor: dark ? Colors.black : AppColors.deep,
            iconTheme: WidgetStateProperty.resolveWith((states) =>
                IconThemeData(
                    size: 24,
                    color: states.contains(WidgetState.selected)
                        ? palette.accent
                        : const Color(0xFFA7B3AD))),
            labelTextStyle: WidgetStateProperty.resolveWith((states) =>
                TextStyle(
                    fontFamily: AppFonts.body,
                    fontSize: 11,
                    fontWeight: states.contains(WidgetState.selected)
                        ? FontWeight.w700
                        : FontWeight.w500,
                    color: states.contains(WidgetState.selected)
                        ? Colors.white
                        : const Color(0xFFA7B3AD))))
        : theme.navigationBarTheme;
    return ShellScope(
      select: select,
      child: Scaffold(
        body: IndexedStack(
          index: tab.index,
          children: [for (final value in ShellTab.values) _page(value)],
        ),
        bottomNavigationBar: DecoratedBox(
          decoration: BoxDecoration(
              border: Border(
                  top: BorderSide(
                      color: onReels ? Colors.transparent : palette.line))),
          child: NavigationBarTheme(
            data: barTheme,
            child: NavigationBar(
              selectedIndex: tab.index,
              onDestinationSelected: (value) => select(ShellTab.values[value]),
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home_rounded),
                  label: 'Home',
                ),
                NavigationDestination(
                  icon: MapPinIcon(),
                  selectedIcon: MapPinIcon(filled: true),
                  label: 'Map',
                ),
                NavigationDestination(
                  icon: Icon(Icons.smart_display_outlined),
                  selectedIcon: Icon(Icons.smart_display_rounded),
                  label: 'Reels',
                ),
                NavigationDestination(
                  icon: Icon(Icons.favorite_outline_rounded),
                  selectedIcon: Icon(Icons.favorite_rounded),
                  label: 'Saved',
                ),
                NavigationDestination(
                  icon: Icon(Icons.person_outline_rounded),
                  selectedIcon: Icon(Icons.person_rounded),
                  label: 'Me',
                ),
              ],
            ),
          ),
        ),
        floatingActionButton: compare.ids.length == 2 &&
                (tab == ShellTab.home || tab == ShellTab.saved)
            ? FloatingActionButton.extended(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const CompareScreen()),
                ),
                icon: const Icon(Icons.balance_outlined),
                label: const Text('Compare 2 homes'),
                elevation: 2,
              )
            : null,
      ),
    );
  }
}
