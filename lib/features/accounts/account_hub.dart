import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../bookings/presentation/bookings_screen.dart';
import '../compare/presentation/compare_screen.dart';
import '../settings/presentation/settings_screen.dart';
import 'account_screen.dart';
import 'consumer_controller.dart';
import 'recent_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/theme/tokens.dart';

class AccountHub extends StatelessWidget {
  const AccountHub({super.key});
  @override
  Widget build(BuildContext context) {
    final account = context.watch<ConsumerController>();
    void open(Widget screen) =>
        Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    final palette = HomesPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    Widget row(
            IconData icon, String title, String subtitle, VoidCallback onTap) =>
        ListTile(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            leading: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                    color: palette.softAccent,
                    borderRadius: BorderRadius.circular(AppRadius.md)),
                child: Icon(icon, size: 20, color: palette.accentText)),
            title: Text(title,
                style: textTheme.titleMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontWeight: FontWeight.w600)),
            subtitle: Text(subtitle,
                style: textTheme.bodyMedium?.copyWith(color: palette.muted)),
            trailing: Icon(Icons.chevron_right, color: palette.muted),
            onTap: onTap);
    Widget group(List<Widget> children) => Container(
        decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: palette.line)),
        clipBehavior: Clip.antiAlias,
        child: Column(children: [
          for (final (i, child) in children.indexed) ...[
            if (i > 0) Divider(height: 1, indent: 70, color: palette.line),
            child,
          ]
        ]));
    return Scaffold(
        appBar: AppBar(title: const Text('Account')),
        body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 36),
            children: [
              _ProfileCard(
                  account: account,
                  onManage: () => open(const AccountScreen())),
              const SizedBox(height: 22),
              Text('Your property journey',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 10),
              group([
                row(
                    Icons.calendar_month_outlined,
                    'Viewings',
                    'Requests, appointments and updates',
                    () => open(const BookingsScreen())),
                row(Icons.history, 'Recently viewed',
                    'Pick up where you left off', () async {
                  final ids = account.signedIn
                      ? account.recent
                      : (await SharedPreferences.getInstance())
                              .getStringList('homes_guest_recent') ??
                          <String>[];
                  if (context.mounted) open(RecentHomesScreen(ids: ids));
                }),
                row(
                    Icons.balance_outlined,
                    'Compare homes',
                    'Review your shortlist side by side',
                    () => open(const CompareScreen())),
              ]),
              const SizedBox(height: 22),
              group([
                row(
                    Icons.tune,
                    'Settings & support',
                    'Appearance, help, safety and legal information',
                    () => open(const SettingsScreen())),
              ]),
            ]));
  }
}

/// Signed in: who you are, greeted by name. Guest: a warm invitation to sign in.
class _ProfileCard extends StatelessWidget {
  const _ProfileCard({required this.account, required this.onManage});
  final ConsumerController account;
  final VoidCallback onManage;

  static String initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    return (parts.first[0] + (parts.length > 1 ? parts.last[0] : '')).toUpperCase();
  }

  static String greeting() {
    final hour = DateTime.now().hour;
    return hour < 12 ? 'Good morning' : hour < 17 ? 'Good afternoon' : 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = HomesPalette.of(context);
    final user = account.user;
    final signedIn = account.signedIn && user != null;
    final first = signedIn ? user.name.trim().split(RegExp(r'\s+')).first : '';
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.xl),
        gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [palette.softBrand, palette.softAccent]),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 58,
            height: 58,
            alignment: Alignment.center,
            decoration: BoxDecoration(
                color: signedIn ? theme.colorScheme.primary : theme.colorScheme.surface,
                shape: BoxShape.circle),
            child: signedIn
                ? Text(initials(user.name),
                    style: theme.textTheme.titleLarge?.copyWith(
                        color: theme.colorScheme.onPrimary,
                        fontWeight: FontWeight.w700))
                : Icon(Icons.person_outline_rounded,
                    size: 30, color: palette.accentText),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(signedIn ? greeting() : 'Welcome to Homes',
                  style: theme.textTheme.labelLarge?.copyWith(color: palette.muted)),
              const SizedBox(height: 2),
              Text(signedIn ? first : 'Your next chapter',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.headlineSmall?.copyWith(
                      fontFamily: AppFonts.display, fontWeight: FontWeight.w600)),
              if (signedIn && user.email.isNotEmpty)
                Text(user.email,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(color: palette.muted)),
            ]),
          ),
        ]),
        const SizedBox(height: 16),
        Text(
            signedIn
                ? 'Your saved homes, comparisons and viewings are synced to this account.'
                : 'Explore, save and request viewings as a guest. Sign in to keep everything across your devices.',
            style: theme.textTheme.bodyMedium?.copyWith(height: 1.45)),
        const SizedBox(height: 18),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
              onPressed: onManage,
              icon: Icon(signedIn ? Icons.manage_accounts_outlined : Icons.login, size: 19),
              label: Text(signedIn ? 'Manage account' : 'Sign in or create account')),
        ),
      ]),
    );
  }
}
