import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/config/app_config.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/open_external.dart';
import '../../accounts/consumer_controller.dart';

enum ContentType { help, safety, contact, privacy, terms, about }

/// Homes support lines. 0770 919 175 is on WhatsApp; 0709 488 468 takes calls.
abstract final class HomesContact {
  static const whatsapp = '+256770919175';
  static const whatsappLabel = '0770 919 175';
  static const phone = '+256709488468';
  static const phoneLabel = '0709 488 468';
}

class _Section {
  const _Section(this.icon, this.title, this.body, [this.points = const []]);
  final IconData icon;
  final String title, body;
  final List<String> points;
}

class _Page {
  const _Page(
      {required this.icon,
      required this.title,
      required this.lead,
      this.sections = const [],
      this.note,
      this.webPath});
  final IconData icon;
  final String title, lead;
  final List<_Section> sections;
  final String? note, webPath;
}

_Page _page(ContentType type) => switch (type) {
      ContentType.about => const _Page(
          icon: Icons.home_work_outlined,
          title: 'About Homes',
          lead:
              'Homes by db is a calmer way to find a place in Uganda. Real photos and video, honest details, and a direct line to the people who can show you around.',
          sections: [
            _Section(Icons.play_circle_outline, 'See it before you go',
                'Reels let you walk through homes the way you scroll your feed. Every listing shows up there, with video wherever we have it.'),
            _Section(Icons.verified_outlined, 'Verified means checked',
                'A Verified badge means our team has confirmed the listing with the owner or agent. We never add it to a home we have not checked.'),
            _Section(Icons.place_outlined, 'Built for Uganda',
                'Prices in shillings or dollars as landlords quote them, real neighbourhoods on the map, and the honest notes that matter here: road access, water, power and title.'),
            _Section(Icons.handshake_outlined, 'Made by db',
                'Homes is built in Kampala by NileBit Labs. We would love to hear what would make it better for you.'),
          ],
          webPath: '/about'),
      ContentType.help => const _Page(
          icon: Icons.support_agent_outlined,
          title: 'Help',
          lead: 'Everything you need to go from browsing to the keys.',
          sections: [
            _Section(Icons.search, 'Find a home',
                'Search by area, or filter by rent, sale, short stay, land and commercial. Discover shows every home on the map.'),
            _Section(Icons.favorite_border, 'Save and compare',
                'Tap the heart to save a home. Add two homes to Compare to see price, size and features side by side.'),
            _Section(Icons.event_available_outlined, 'Request a viewing',
                'Pick a time on any listing. Your request stays pending until the agent confirms it, and you can follow it under Viewings.'),
            _Section(Icons.person_outline, 'Your account',
                'Sign in with Google or email to keep your saved homes and viewings on every device. Browsing as a guest works too.'),
          ],
          note:
              'Still stuck? Message us on WhatsApp and a real person will help.'),
      ContentType.safety => const _Page(
          icon: Icons.shield_outlined,
          title: 'Safety tips',
          lead:
              'Most people you meet are honest. These habits protect you from the few who are not.',
          sections: [
            _Section(Icons.payments_outlined, 'Never pay before you view',
                'Do not send booking fees, deposits or “viewing fees” before you have seen the place in person and met the landlord or agent.'),
            _Section(Icons.badge_outlined, 'Confirm who you are dealing with',
                'Ask for the agent’s ID and, for a sale, the landlord’s too. Look for the Verified badge on listings we have checked.'),
            _Section(Icons.description_outlined, 'Check the papers', 'For land and houses for sale:', [
              'Do a land search at the Ministry of Lands registry or the MLHUD online portal.',
              'Make sure the title names the person selling.',
              'For kibanja, speak to the LC1 chairperson and the mailo owner.',
              'Sign through a lawyer, never on a street corner.'
            ]),
            _Section(Icons.groups_outlined, 'Visit safely',
                'Go in daylight, take a friend, and tell someone where you are going. Trust your gut if something feels off.'),
            _Section(Icons.receipt_long_outlined, 'Get it in writing',
                'Insist on a tenancy agreement or sale agreement and receipts for every payment, including mobile money.'),
          ],
          note:
              'Spotted something suspicious? Report the listing on WhatsApp and we will look into it.'),
      ContentType.contact => const _Page(
          icon: Icons.forum_outlined,
          title: 'Contact us',
          lead:
              'Questions, feedback or a listing to report? Reach a real person on WhatsApp or by phone.'),
      ContentType.privacy => const _Page(
          icon: Icons.lock_outline,
          title: 'Privacy policy',
          lead:
              'In short: we collect only what we need to help you find a home, and we never sell your data.',
          sections: [
            _Section(Icons.inventory_2_outlined, 'What we collect', '', [
              'Your name, email and phone, if you create an account or request a viewing.',
              'The homes you save, compare and view, so they sync across your devices.',
              'Basic technical data needed to keep the service secure.'
            ]),
            _Section(Icons.share_outlined, 'Who sees it',
                'When you request a viewing, the agent for that home receives your name and contact details. Nobody else does, and we never sell your data.'),
            _Section(Icons.phone_android_outlined, 'On your device',
                'As a guest, your saved homes stay on this phone only. Signing in lets you sync them.'),
            _Section(Icons.delete_outline, 'Your control',
                'You can sign out of all devices or delete your account at any time from Account. Deleting erases your synced data.'),
          ],
          webPath: '/privacy'),
      ContentType.terms => const _Page(
          icon: Icons.gavel_outlined,
          title: 'Terms of service',
          lead: 'The essentials of using Homes, in plain language.',
          sections: [
            _Section(Icons.hub_outlined, 'What Homes does',
                'Homes connects people looking for property with the landlords and agents who list it. We are not a party to your rental or sale.'),
            _Section(Icons.fact_check_outlined, 'Listings',
                'We work to keep listings accurate, but availability, price and ownership must be confirmed with the agent before you commit.'),
            _Section(Icons.event_outlined, 'Viewings',
                'A viewing request is not a booking until the agent confirms it.'),
            _Section(Icons.rule_outlined, 'Fair use',
                'Do not post false listings, misuse other people’s contact details or try to disrupt the service.'),
          ],
          webPath: '/terms'),
    };

class SimpleContentScreen extends StatelessWidget {
  const SimpleContentScreen({super.key, required this.type});
  final ContentType type;

  @override
  Widget build(BuildContext context) {
    final page = _page(type);
    final theme = Theme.of(context);
    final palette = HomesPalette.of(context);
    final email = context.watch<ConsumerController?>()?.runtime.supportEmail ?? '';
    return Scaffold(
      // The hero carries the title; the bar stays clean.
      appBar: AppBar(),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
        children: [
          _Hero(page: page),
          const SizedBox(height: 22),
          if (type == ContentType.contact) ...[
            _ContactCard(
                icon: Icons.chat_outlined,
                color: AppColors.whatsapp,
                title: 'WhatsApp',
                value: HomesContact.whatsappLabel,
                action: 'Chat',
                onTap: () => openExternal(context,
                    Uri.https('wa.me', '/${HomesContact.whatsapp.substring(1)}'))),
            _ContactCard(
                icon: Icons.call_outlined,
                color: theme.colorScheme.primary,
                title: 'Call us',
                value: HomesContact.phoneLabel,
                action: 'Call',
                onTap: () => openExternal(
                    context, Uri(scheme: 'tel', path: HomesContact.phone))),
            if (email.isNotEmpty)
              _ContactCard(
                  icon: Icons.mail_outline,
                  color: palette.accentText,
                  title: 'Email',
                  value: email,
                  action: 'Write',
                  onTap: () =>
                      openExternal(context, Uri(scheme: 'mailto', path: email))),
            _ContactCard(
                icon: Icons.language,
                color: palette.accentText,
                title: 'Website',
                value: Uri.parse(AppConfig.websiteUrl).host,
                action: 'Open',
                onTap: () =>
                    openExternal(context, Uri.parse(AppConfig.websiteUrl))),
          ],
          for (final (i, s) in page.sections.indexed) ...[
            _SectionCard(section: s),
            if (i < page.sections.length - 1) const SizedBox(height: 12),
          ],
          if (page.note != null) ...[
            const SizedBox(height: 18),
            _Callout(text: page.note!),
          ],
          if (page.webPath != null) ...[
            const SizedBox(height: 22),
            OutlinedButton.icon(
              onPressed: () => openExternal(
                  context, Uri.parse('${AppConfig.websiteUrl}${page.webPath}')),
              icon: const Icon(Icons.open_in_new, size: 18),
              label: Text(type == ContentType.about
                  ? 'Visit ${Uri.parse(AppConfig.websiteUrl).host}'
                  : 'Read the full version online'),
            ),
          ],
          if (type == ContentType.help || type == ContentType.safety) ...[
            const SizedBox(height: 14),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                  backgroundColor: AppColors.whatsapp,
                  foregroundColor: Colors.white),
              onPressed: () => openExternal(context,
                  Uri.https('wa.me', '/${HomesContact.whatsapp.substring(1)}')),
              icon: const Icon(Icons.chat_outlined, size: 18),
              label: Text(type == ContentType.safety
                  ? 'Report on WhatsApp'
                  : 'Chat with us on WhatsApp'),
            ),
          ],
        ],
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.page});
  final _Page page;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = HomesPalette.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.xl),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [palette.softBrand, palette.softAccent],
        ),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
              color: theme.colorScheme.surface, shape: BoxShape.circle),
          child: Icon(page.icon, color: palette.accentText, size: 26),
        ),
        const SizedBox(height: 18),
        Text(page.title,
            style: theme.textTheme.headlineSmall?.copyWith(
                fontFamily: AppFonts.display, fontWeight: FontWeight.w600)),
        const SizedBox(height: 10),
        Text(page.lead,
            style: theme.textTheme.bodyLarge?.copyWith(height: 1.5)),
      ]),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.section});
  final _Section section;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = HomesPalette.of(context);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: palette.line),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
              color: palette.softAccent,
              borderRadius: BorderRadius.circular(AppRadius.md)),
          child: Icon(section.icon, size: 21, color: palette.accentText),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(section.title,
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w600)),
            if (section.body.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(section.body,
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(height: 1.55, color: palette.muted)),
            ],
            for (final point in section.points)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 7),
                    child: Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                            color: palette.accent, shape: BoxShape.circle)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                      child: Text(point,
                          style: theme.textTheme.bodyMedium?.copyWith(
                              height: 1.5, color: palette.muted))),
                ]),
              ),
          ]),
        ),
      ]),
    );
  }
}

class _Callout extends StatelessWidget {
  const _Callout({required this.text});
  final String text;
  @override
  Widget build(BuildContext context) {
    final palette = HomesPalette.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.softAccent,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border(left: BorderSide(color: palette.accent, width: 4)),
      ),
      child: Row(children: [
        Icon(Icons.lightbulb_outline, color: palette.accentText),
        const SizedBox(width: 12),
        Expanded(
            child: Text(text,
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(height: 1.5, fontWeight: FontWeight.w500))),
      ]),
    );
  }
}

class _ContactCard extends StatelessWidget {
  const _ContactCard(
      {required this.icon,
      required this.color,
      required this.title,
      required this.value,
      required this.action,
      required this.onTap});
  final IconData icon;
  final Color color;
  final String title, value, action;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = HomesPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: theme.colorScheme.surface,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            side: BorderSide(color: palette.line)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                    color: color.withValues(alpha: .12), shape: BoxShape.circle),
                child: Icon(icon, color: color),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: theme.textTheme.labelLarge
                              ?.copyWith(color: palette.muted)),
                      const SizedBox(height: 2),
                      Text(value,
                          style: theme.textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w600)),
                    ]),
              ),
              Text(action,
                  style: theme.textTheme.labelLarge
                      ?.copyWith(color: color, fontWeight: FontWeight.w600)),
              const SizedBox(width: 4),
              Icon(Icons.chevron_right, color: color),
            ]),
          ),
        ),
      ),
    );
  }
}
