import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import '../../../core/state/theme_controller.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/update/update_checker.dart';
import '../../../core/utils/open_external.dart';
import 'simple_content_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeController>();
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
        children: [
          const _Header('Preferences'),
          Text('Theme', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          Text('Choose how Homes looks on this device.',
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: HomesPalette.of(context).muted)),
          const SizedBox(height: 14),
          Row(children: [
            for (final mode in const [
              ThemeMode.light,
              ThemeMode.dark,
              ThemeMode.system
            ]) ...[
              Expanded(
                  child: _ThemeOption(
                      mode: mode,
                      selected: theme.mode == mode,
                      onTap: () => theme.setMode(mode))),
              if (mode != ThemeMode.system) const SizedBox(width: 10),
            ],
          ]),
          const _Header('Support'),
          _Group(children: [
            _link(context, Icons.support_agent_outlined, 'Help',
                'How Homes works', ContentType.help),
            _link(context, Icons.shield_outlined, 'Safety tips',
                'Stay safe when renting or buying', ContentType.safety),
            _link(context, Icons.forum_outlined, 'Contact us',
                'WhatsApp, phone and website', ContentType.contact),
          ]),
          const _Header('Legal'),
          _Group(children: [
            _link(context, Icons.lock_outline, 'Privacy policy',
                'What we collect and why', ContentType.privacy),
            _link(context, Icons.gavel_outlined, 'Terms of service',
                'The essentials, in plain language', ContentType.terms),
          ]),
          const _Header('About'),
          _Group(children: [
            _link(context, Icons.home_work_outlined, 'About Homes',
                'Who we are and what we stand for', ContentType.about),
            const _VersionTile(),
          ]),
          const _MadeBy(),
        ],
      ),
    );
  }

  Widget _link(BuildContext context, IconData icon, String label,
          String subtitle, ContentType type) =>
      ListTile(
        leading: _Badge(icon),
        title: Text(label),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => SimpleContentScreen(type: type)),
        ),
      );
}

class _ThemeOption extends StatelessWidget {
  const _ThemeOption(
      {required this.mode, required this.selected, required this.onTap});
  final ThemeMode mode;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = HomesPalette.of(context);
    final label = switch (mode) {
      ThemeMode.light => 'Light',
      ThemeMode.dark => 'Dark',
      _ => 'Auto',
    };
    final border = selected ? palette.accent : palette.line;
    return Semantics(
      button: true,
      selected: selected,
      label: '$label theme',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: AnimatedContainer(
          duration: AppMotion.fast,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: border, width: selected ? 2 : 1),
          ),
          child: Column(children: [
            AspectRatio(
              aspectRatio: .82,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.md),
                child: switch (mode) {
                  ThemeMode.light => const _Preview(dark: false),
                  ThemeMode.dark => const _Preview(dark: true),
                  _ => const Row(children: [
                      Expanded(child: _Preview(dark: false, clipRight: true)),
                      Expanded(child: _Preview(dark: true, clipLeft: true)),
                    ]),
                },
              ),
            ),
            const SizedBox(height: 10),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(
                  selected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  size: 18,
                  color: selected ? palette.accent : palette.muted),
              const SizedBox(width: 6),
              Text(label,
                  style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500)),
            ]),
          ]),
        ),
      ),
    );
  }
}

/// A miniature Homes screen in the given theme.
class _Preview extends StatelessWidget {
  const _Preview(
      {required this.dark, this.clipLeft = false, this.clipRight = false});
  final bool dark, clipLeft, clipRight;
  @override
  Widget build(BuildContext context) {
    final bg = dark ? AppColors.darkCanvas : AppColors.canvas;
    final card = dark ? AppColors.darkRaised : AppColors.surface;
    final ink = dark ? AppColors.darkInk : AppColors.ink;
    final accent = dark ? AppColors.ember : AppColors.brand;
    final line = dark ? AppColors.darkLine : AppColors.line;
    Widget bar(double w, Color c, [double h = 5]) => Container(
        width: w,
        height: h,
        decoration:
            BoxDecoration(color: c, borderRadius: BorderRadius.circular(3)));
    return Container(
      color: bg,
      padding: EdgeInsets.fromLTRB(clipLeft ? 4 : 8, 8, clipRight ? 4 : 8, 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        bar(26, ink.withValues(alpha: .85), 6),
        const SizedBox(height: 7),
        Expanded(
          child: Container(
            width: double.infinity,
            decoration: BoxDecoration(
                color: card,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: line)),
            padding: const EdgeInsets.all(5),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                  child: Container(
                      decoration: BoxDecoration(
                          color: accent.withValues(alpha: .25),
                          borderRadius: BorderRadius.circular(4)))),
              const SizedBox(height: 5),
              bar(30, ink.withValues(alpha: .7)),
              const SizedBox(height: 4),
              bar(18, accent),
            ]),
          ),
        ),
      ]),
    );
  }
}

enum _UpdateState { checking, upToDate, available, offline }

/// Shows the installed version and checks the website feed, so someone who
/// tapped "Later" on the update prompt can still update from here.
class _VersionTile extends StatefulWidget {
  const _VersionTile();
  @override
  State<_VersionTile> createState() => _VersionTileState();
}

class _VersionTileState extends State<_VersionTile> {
  String _version = '';
  _UpdateState _state = _UpdateState.checking;
  AppRelease? _release;

  @override
  void initState() {
    super.initState();
    _loadVersion();
    _check();
  }

  Future<void> _loadVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (mounted && info.version.isNotEmpty) {
        setState(() => _version = '${info.version} (${info.buildNumber})');
      }
    } catch (_) {}
  }

  Future<void> _check({bool announce = false}) async {
    if (!UpdateChecker.enabled) {
      if (mounted) setState(() => _state = _UpdateState.upToDate);
      return;
    }
    if (mounted) setState(() => _state = _UpdateState.checking);
    final release = await UpdateChecker.fetchLatest();
    var current = 0;
    try {
      current = await UpdateChecker.installedBuild();
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _release = release;
      _state = release == null
          ? _UpdateState.offline
          : release.versionCode > current
              ? _UpdateState.available
              : _UpdateState.upToDate;
    });
    if (announce && _state != _UpdateState.available) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(_state == _UpdateState.offline
              ? 'Could not check for updates. Check your connection.'
              : 'You have the latest version of Homes.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = HomesPalette.of(context);
    final muted = Theme.of(context)
        .textTheme
        .bodySmall
        ?.copyWith(color: palette.muted);
    final release = _release;
    final available = _state == _UpdateState.available && release != null;
    final subtitle = switch (_state) {
      _UpdateState.checking => 'Checking for updates…',
      _UpdateState.available => 'Version ${release?.versionName} is ready',
      _UpdateState.offline => 'Tap to check for updates',
      _UpdateState.upToDate => 'Up to date · tap to check again',
    };
    return ListTile(
      leading: _Badge(available ? Icons.system_update_outlined : Icons.tag),
      title: Text(_version.isEmpty ? 'Version' : 'Version $_version'),
      subtitle: Text(subtitle,
          style: available
              ? muted?.copyWith(
                  color: palette.accentText, fontWeight: FontWeight.w600)
              : muted),
      onTap: _state == _UpdateState.checking || available
          ? null
          : () => _check(announce: true),
      trailing: available
          ? FilledButton(
              onPressed: () => UpdateChecker.install(context, release),
              style: FilledButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 16)),
              child: const Text('Update'))
          : _state == _UpdateState.checking
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : null,
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.icon);
  final IconData icon;
  @override
  Widget build(BuildContext context) {
    final palette = HomesPalette.of(context);
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
          color: palette.softAccent,
          borderRadius: BorderRadius.circular(AppRadius.md)),
      child: Icon(icon, size: 20, color: palette.accentText),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) {
    final palette = HomesPalette.of(context);
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: palette.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: [
        for (final (i, child) in children.indexed) ...[
          if (i > 0) Divider(height: 1, indent: 70, color: palette.line),
          child,
        ],
      ]),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 28, 4, 10),
        child: Text(
          text,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                letterSpacing: .6,
                fontWeight: FontWeight.w700,
                color: HomesPalette.of(context).accentText,
              ),
        ),
      );
}

class _MadeBy extends StatelessWidget {
  const _MadeBy();

  @override
  Widget build(BuildContext context) {
    final muted = HomesPalette.of(context).muted;
    final base = Theme.of(context)
        .textTheme
        .labelSmall
        ?.copyWith(color: muted.withValues(alpha: .7), letterSpacing: .3);
    return Padding(
      padding: const EdgeInsets.only(top: 28, bottom: 8),
      child: Center(
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          onTap: () =>
              openExternal(context, Uri.parse('https://nilebitlabs.com')),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Text.rich(
              TextSpan(style: base, children: [
                const TextSpan(text: 'Crafted in Kampala by '),
                TextSpan(
                    text: 'Nilebit Labs',
                    style: base?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: muted)),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
