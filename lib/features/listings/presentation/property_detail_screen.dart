import '../../../core/config/app_config.dart';
import 'dart:async';

import 'media_gallery.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../../core/utils/whatsapp.dart';
import '../../discover/presentation/property_map_view.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/utils/open_external.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/states.dart';
import '../../agents/presentation/agent_card.dart';
import '../../accounts/consumer_controller.dart';
import '../../bookings/presentation/viewing_request_screen.dart';
import '../../compare/compare_controller.dart';
import '../../favorites/favorites_controller.dart';
import '../data/listings_repository.dart';
import '../domain/property.dart';
import 'property_carousel.dart';

class PropertyDetailScreen extends StatefulWidget {
  const PropertyDetailScreen({
    super.key,
    required this.idOrSlug,
    this.initial,
  });

  final String idOrSlug;
  final Property? initial;

  @override
  State<PropertyDetailScreen> createState() => _PropertyDetailScreenState();
}

class _PropertyDetailScreenState extends State<PropertyDetailScreen> {
  Property? property;
  ApiFailure? failure;
  bool loading = true;
  List<Property> similar = [];

  @override
  void initState() {
    super.initState();
    property = widget.initial;
    WidgetsBinding.instance.addPostFrameCallback((_) => load());
  }

  Future<void> load() async {
    setState(() {
      loading = true;
      failure = null;
    });
    try {
      final repo = context.read<ListingsRepository>();
      final detail = await repo.get(widget.idOrSlug);
      if (!mounted) return;
      context.read<ConsumerController?>()?.recordRecent(detail.id);
      setState(() {
        property = detail;
        loading = false;
      });
      // Related recommendations must never hide a fresh availability response.
      try {
        final related = await repo.list(ListingQuery(
          type: detail.type,
          area: detail.location.area.isEmpty ? null : detail.location.area,
          limit: 6,
        ));
        if (mounted)
          setState(() {
            similar =
                related.items.where((item) => item.id != detail.id).toList();
          });
      } on ApiFailure catch (_) {
        // The property itself remains usable when recommendations fail.
      }
    } on ApiFailure catch (error) {
      if (mounted) {
        setState(() {
          failure = error;
          loading = false;
        });
      }
    }
  }

  Future<void> open(String value) => openExternal(context, Uri.parse(value));

  Future<void> share(Property item) async {
    final box = context.findRenderObject() as RenderBox?;
    try {
      await SharePlus.instance.share(ShareParams(
        text:
            'View ${item.title} on Homes\n${AppConfig.propertyUrl(item.slug, item.id)}',
        sharePositionOrigin:
            box == null ? null : box.localToGlobal(Offset.zero) & box.size,
      ));
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text(
                  'Sharing is temporarily unavailable. Please try again.')),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = property;
    if (item == null && loading) {
      return const Scaffold(body: PropertyDetailSkeleton());
    }
    if (item == null) {
      return Scaffold(
        appBar: AppBar(),
        body: AppErrorState(
          message: failure?.message ?? 'Property unavailable',
          onRetry: load,
        ),
      );
    }
    final media = List<PropertyMedia>.of(item.media);
    if (item.cover != null && !media.any((m) => m.url == item.cover!.url))
      media.insert(0, item.cover!);
    final theme = Theme.of(context);
    final palette = HomesPalette.of(context);
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final whatsapp = whatsappLink(item);
    final (amount, period) = formatMoneyParts(item.price);
    final canView = item.canRequestViewing && failure?.statusCode != 404;
    final viewingLabel = failure?.statusCode == 404
        ? 'Property unavailable'
        : item.canRequestViewing
            ? 'Request a viewing'
            : '${item.availabilityLabel ?? 'Unavailable'} · viewings closed';
    void requestViewing() => Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => ViewingRequestScreen(property: item)));
    Widget label(String text) =>
        Text(text, maxLines: 1, overflow: TextOverflow.ellipsis);
    return Scaffold(
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
            color: scheme.surface,
            border: Border(top: BorderSide(color: palette.line))),
        child: SafeArea(
            child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: Row(children: [
                  if (whatsapp != null) ...[
                    Expanded(
                      flex: 4,
                      child: FilledButton.icon(
                        key: const ValueKey('detail-whatsapp'),
                        onPressed: () => openExternal(context, whatsapp),
                        icon: const Icon(Icons.chat_outlined, size: 19),
                        label: label('WhatsApp'),
                      ),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    flex: 5,
                    child: whatsapp == null
                        ? FilledButton.icon(
                            onPressed: canView ? requestViewing : null,
                            icon: const Icon(Icons.calendar_month_outlined,
                                size: 19),
                            label: label(viewingLabel),
                          )
                        // Secondary to WhatsApp: a quiet, brand-tinted fill.
                        : FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: palette.softBrand,
                              foregroundColor:
                                  dark ? scheme.onSurface : scheme.primary,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 14),
                            ),
                            onPressed: canView ? requestViewing : null,
                            child: label(viewingLabel),
                          ),
                  ),
                ]))),
      ),
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: MediaQuery.sizeOf(context).height < 500 ? 240 : 380,
            leading:
                _circle(Icons.arrow_back, 'Back', () => Navigator.pop(context)),
            actions: [
              _circle(
                  Icons.refresh, 'Refresh property', loading ? () {} : load),
              _favorite(item),
              _compare(item),
              _circle(
                  Icons.share_outlined, 'Share property', () => share(item)),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: MediaGallery(
                  key: ValueKey(media.map((m) => m.url).join('|')),
                  media: media,
                  title: item.title),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                  AppSpace.gutter, 22, AppSpace.gutter, 40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (loading)
                    const Padding(
                        padding: EdgeInsets.only(bottom: 12),
                        child: LinearProgressIndicator()),
                  if (failure != null)
                    TextButton.icon(
                        onPressed: load,
                        icon: const Icon(Icons.refresh),
                        label: Text(
                            'Refresh failed. Saved details kept. ${failure!.message}')),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    if (item.verified)
                      _Tag(
                          icon: Icons.verified_outlined,
                          text: 'Verified listing',
                          background: palette.softBrand,
                          foreground:
                              dark ? palette.accentText : scheme.primary),
                    _Tag(
                        text: purposeLabel(item.purpose),
                        background: palette.sunken,
                        foreground: scheme.onSurface),
                    if (item.availabilityLabel != null)
                      _Tag(
                          text: item.availabilityLabel!,
                          background: palette.softAccent,
                          foreground: palette.accentText),
                  ]),
                  const SizedBox(height: 14),
                  Text(item.title, style: theme.textTheme.headlineMedium),
                  const SizedBox(height: 6),
                  Row(children: [
                    Icon(Icons.location_on_outlined,
                        size: 18, color: palette.muted),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                          item.location.shortLabel.isEmpty
                              ? item.location.address
                              : item.location.shortLabel,
                          style: theme.textTheme.bodyMedium
                              ?.copyWith(color: palette.muted)),
                    ),
                  ]),
                  const SizedBox(height: 16),
                  Text.rich(
                    TextSpan(children: [
                      TextSpan(text: amount),
                      TextSpan(
                          text: period,
                          style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w500,
                              color: palette.muted)),
                    ]),
                    style: theme.textTheme.headlineSmall?.copyWith(
                        color: dark ? scheme.onSurface : scheme.primary),
                  ),
                  if (item.publishedAt != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        'Listed ${_relative(item.publishedAt!)}',
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: palette.muted),
                      ),
                    ),
                  const SizedBox(height: 20),
                  _Facts(item: item),
                  const SizedBox(height: 30),
                  _heading('About this home'),
                  const SizedBox(height: 10),
                  Text(item.description,
                      style: theme.textTheme.bodyLarge?.copyWith(height: 1.55)),
                  if (item.amenities.isNotEmpty) ...[
                    const SizedBox(height: 30),
                    _heading('What it offers'),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: item.amenities
                          .map((value) => Chip(
                                avatar: Icon(Icons.check,
                                    size: 16, color: palette.accent),
                                label: Text(value),
                              ))
                          .toList(),
                    ),
                  ],
                  if (item.location.latitude != null &&
                      item.location.longitude != null) ...[
                    const SizedBox(height: 30),
                    _heading('Where it is'),
                    const SizedBox(height: 12),
                    _LocationMap(item: item, dark: dark),
                  ],
                  if (item.agent != null) ...[
                    const SizedBox(height: 30),
                    _heading('Listed by'),
                    const SizedBox(height: 12),
                    AgentCard(agent: item.agent!, fallbackAgency: item.agency),
                  ],
                  const SizedBox(height: 26),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: palette.sunken,
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.shield_outlined, color: palette.accent),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Never send money before independently verifying '
                            'the property and representative. Homes does not '
                            'guarantee availability or ownership.',
                            style: theme.textTheme.bodyMedium,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (similar.isNotEmpty) ...[
                    const SizedBox(height: 32),
                    _heading('You might also like'),
                    const SizedBox(height: 14),
                    PropertyCarousel(
                      items: similar,
                      onTap: (property) => Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(
                              builder: (_) => PropertyDetailScreen(
                                  idOrSlug: property.slug, initial: property))),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _heading(String value) =>
      Text(value, style: Theme.of(context).textTheme.headlineSmall);

  Widget _circle(
          IconData icon, String tooltip, FutureOr<void> Function() onTap) =>
      Padding(
        padding: const EdgeInsets.all(6),
        child: Material(
          color: Theme.of(context).colorScheme.surface.withValues(alpha: .9),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: IconButton(
            tooltip: tooltip,
            onPressed: onTap,
            icon: Icon(icon),
            constraints: const BoxConstraints.tightFor(width: 44, height: 44),
          ),
        ),
      );

  Widget _favorite(Property item) => Consumer<FavoritesController>(
        builder: (_, value, __) => _circle(
          value.contains(item.id) ? Icons.favorite : Icons.favorite_border,
          'Favorite',
          () => value.toggle(item.id),
        ),
      );

  Widget _compare(Property item) => Consumer<CompareController>(
        builder: (_, value, __) => _circle(
          value.contains(item.id) ? Icons.balance : Icons.balance_outlined,
          'Compare',
          () async {
            final ok = await value.toggle(item.id);
            if (!ok && mounted) {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                  content: Text('Compare is limited to two properties.')));
            }
          },
        ),
      );

  String _relative(DateTime date) {
    final days = DateTime.now().difference(date).inDays;
    return days <= 0
        ? 'today'
        : days == 1
            ? 'yesterday'
            : '$days days ago';
  }
}

class _Facts extends StatelessWidget {
  const _Facts({required this.item});

  final Property item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = HomesPalette.of(context);
    final facts = <(String, String?)>[
      ('Beds', (item.bedrooms ?? 0) <= 0 ? null : '${item.bedrooms}'),
      ('Baths', (item.bathrooms ?? 0) <= 0 ? null : '${item.bathrooms}'),
      (item.sizeUnit, item.size == null ? null : '${item.size!.round()}'),
      ('Type', titleCase(item.type)),
    ].where((fact) => fact.$2 != null).toList();
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        border: Border.symmetric(horizontal: BorderSide(color: palette.line)),
      ),
      child: Wrap(
        runSpacing: 12,
        children: [
          for (final fact in facts)
            ConstrainedBox(
              constraints: BoxConstraints(
                  minWidth:
                      (MediaQuery.sizeOf(context).width - AppSpace.gutter * 2) /
                          facts.length.clamp(1, 4)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(fact.$2!,
                      style:
                          theme.textTheme.titleLarge?.copyWith(fontSize: 19)),
                  const SizedBox(height: 2),
                  Text(fact.$1,
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: palette.muted)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag(
      {required this.text,
      required this.background,
      required this.foreground,
      this.icon});
  final String text;
  final Color background;
  final Color foreground;
  final IconData? icon;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(AppRadius.pill)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[
            Icon(icon, size: 15, color: foreground),
            const SizedBox(width: 4),
          ],
          Flexible(
              child: Text(text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: foreground, fontWeight: FontWeight.w600))),
        ]),
      );
}

class _LocationMap extends StatelessWidget {
  const _LocationMap({required this.item, required this.dark});
  final Property item;
  final bool dark;
  @override
  Widget build(BuildContext context) {
    final point = LatLng(item.location.latitude!, item.location.longitude!);
    final scheme = Theme.of(context).colorScheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: SizedBox(
          height: 180,
          child: FlutterMap(
            options: MapOptions(
                initialCenter: point,
                initialZoom: 15,
                interactionOptions:
                    const InteractionOptions(flags: InteractiveFlag.none)),
            children: [
              homesTileLayer(dark: dark),
              MarkerLayer(markers: [
                Marker(
                    point: point,
                    width: 40,
                    height: 40,
                    child: Icon(Icons.location_on,
                        size: 40, color: scheme.primary)),
              ]),
              const Align(
                alignment: Alignment.bottomLeft,
                child: Padding(
                  padding: EdgeInsets.all(6),
                  child: Text(AppConfig.mapAttribution,
                      style: TextStyle(fontSize: 10)),
                ),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 8),
      Text(
          item.location.address.isEmpty
              ? item.location.shortLabel
              : item.location.address,
          style: Theme.of(context).textTheme.bodyMedium),
    ]);
  }
}
