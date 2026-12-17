import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../../core/config/app_config.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/open_external.dart';
import '../../listings/domain/property.dart';
import '../../listings/presentation/property_card.dart';

/// Kampala city centre, used when no listing has a map location yet.
const _kampala = LatLng(0.3476, 32.5825);

// Tiles are toned to sit quietly under the brand: muted in light mode,
// inverted and dimmed in dark mode.
const _lum = [0.2126, 0.7152, 0.0722];
List<double> _saturate(double s, {double scale = 1, double offset = 0}) {
  final m = <double>[];
  for (var row = 0; row < 3; row++) {
    for (var col = 0; col < 3; col++) {
      m.add(scale * ((1 - s) * _lum[col] + (row == col ? s : 0)));
    }
    m.addAll([0, offset]);
  }
  return m..addAll([0, 0, 0, 1, 0]);
}

final _lightTiles = ColorFilter.matrix(_saturate(.45));
final _darkTiles = ColorFilter.matrix(_saturate(0, scale: -.6, offset: 160));

/// The app's map tiles, toned for the current theme.
TileLayer homesTileLayer({required bool dark}) => TileLayer(
      urlTemplate: AppConfig.mapTilesUrl,
      userAgentPackageName: 'com.nilebitlabs.dnbhomes',
      maxZoom: 19,
      tileBuilder: (context, tile, _) => ColorFiltered(
          colorFilter: dark ? _darkTiles : _lightTiles, child: tile),
    );

/// Homes close together on screen share one pin.
class _Group {
  _Group(this.key);
  final String key;
  final List<Property> homes = [];
  LatLng get point => LatLng(
      homes.map((p) => p.location.latitude!).reduce((a, b) => a + b) /
          homes.length,
      homes.map((p) => p.location.longitude!).reduce((a, b) => a + b) /
          homes.length);
  List<LatLng> get points => [
        for (final p in homes)
          LatLng(p.location.latitude!, p.location.longitude!)
      ];
  bool get samePlace => points.toSet().length == 1;
}

/// Zoom level from which a pin with several homes opens their cards
/// instead of zooming further in.
const _streetZoom = 15.0;

/// Price pins on a map, with the tapped home previewed in a card.
class PropertyMapView extends StatefulWidget {
  const PropertyMapView({
    super.key,
    required this.items,
    required this.onOpen,
    this.hasMore = false,
    this.onMore,
  });
  final List<Property> items;
  final ValueChanged<Property> onOpen;
  final bool hasMore;
  final VoidCallback? onMore;

  @override
  State<PropertyMapView> createState() => _PropertyMapViewState();
}

class _PropertyMapViewState extends State<PropertyMapView> {
  final controller = MapController();
  final pager = PageController(viewportFraction: .9);
  String? selectedKey;
  int requestedPages = 1;
  // Whole zoom level the pins were grouped at; regrouped as it changes.
  int? zoomLevel;

  /// Groups homes into ~100px cells at the current zoom (web mercator).
  List<_Group> groups(double zoom) {
    final cell = 100 / (256 * math.pow(2, zoom.floor()));
    final byKey = <String, _Group>{};
    for (final p in widget.items) {
      final lat = p.location.latitude, lng = p.location.longitude;
      if (lat == null || lng == null) continue;
      final x = (lng + 180) / 360;
      final r = lat * math.pi / 180;
      final y = (1 - math.log(math.tan(r) + 1 / math.cos(r)) / math.pi) / 2;
      final key = '${(x / cell).floor()}:${(y / cell).floor()}';
      byKey.putIfAbsent(key, () => _Group(key)).homes.add(p);
    }
    return byKey.values.toList();
  }

  @override
  void dispose() {
    pager.dispose();
    super.dispose();
  }

  void _tapGroup(_Group g) {
    final zoom = controller.camera.zoom;
    if (g.homes.length > 1 && !g.samePlace && zoom < _streetZoom) {
      controller.fitCamera(CameraFit.bounds(
          bounds: LatLngBounds.fromPoints(g.points),
          padding: const EdgeInsets.all(72),
          maxZoom: _streetZoom + 1));
      setState(() => selectedKey = null);
      return;
    }
    setState(() => selectedKey = g.key);
    if (pager.hasClients) pager.jumpToPage(0);
    controller.move(g.point, zoom);
  }

  @override
  void didUpdateWidget(covariant PropertyMapView oldWidget) {
    super.didUpdateWidget(oldWidget);
    _maybeLoadMore();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeLoadMore());
  }

  // The map shows everything in view, so keep paging (bounded) in the
  // background instead of waiting for a scroll that never comes.
  void _maybeLoadMore() {
    if (!mounted || !widget.hasMore || requestedPages >= 6) return;
    requestedPages++;
    widget.onMore?.call();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final all = groups(zoomLevel?.toDouble() ?? 13);
    final located = all.fold<int>(0, (n, g) => n + g.homes.length);
    final selected =
        all.where((g) => g.key == selectedKey).cast<_Group?>().firstOrNull;
    const flags = InteractionOptions(
        flags: InteractiveFlag.all & ~InteractiveFlag.rotate);
    void clear(_, __) => setState(() => selectedKey = null);
    void moved(MapCamera camera, bool _) {
      final level = camera.zoom.floor();
      if (level == zoomLevel) return;
      zoomLevel = level;
      // Groups are rebuilt, so the selected one may no longer exist. The
      // first call can arrive during layout, so rebuild after the frame.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => selectedKey = null);
      });
    }
    final options = all.expand((g) => g.points).toSet().length >= 2
        ? MapOptions(
            initialCameraFit: CameraFit.bounds(
                bounds: LatLngBounds.fromPoints(
                    all.expand((g) => g.points).toList()),
                padding: const EdgeInsets.fromLTRB(48, 80, 48, 160),
                maxZoom: 15),
            interactionOptions: flags,
            onTap: clear,
            onPositionChanged: moved,
          )
        : MapOptions(
            initialCenter: all.isEmpty ? _kampala : all.first.point,
            initialZoom: all.isEmpty ? 11 : 14,
            interactionOptions: flags,
            onTap: clear,
            onPositionChanged: moved,
          );
    return Stack(children: [
      FlutterMap(
        mapController: controller,
        options: options,
        children: [
          homesTileLayer(dark: dark),
          MarkerLayer(
            markers: [
              for (final g in all)
                Marker(
                  key: ValueKey('pin-${g.key}'),
                  point: g.point,
                  width: 116,
                  height: 40,
                  child: _Pin(
                    label: g.homes.length == 1
                        ? formatMoneyShort(g.homes.first.price)
                        : '${g.homes.length} homes',
                    selected: g.key == selectedKey,
                    onTap: () => _tapGroup(g),
                  ),
                ),
            ],
          ),
        ],
      ),
      Positioned(
        left: 10,
        bottom: selected == null ? 10 : 158,
        child: GestureDetector(
          onTap: () => openExternal(
              context, Uri.parse('https://www.openstreetmap.org/copyright')),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
                color: theme.colorScheme.surface.withValues(alpha: .85),
                borderRadius: BorderRadius.circular(6)),
            child: Text(AppConfig.mapAttribution,
                style: theme.textTheme.labelSmall
                    ?.copyWith(fontSize: 10, fontWeight: FontWeight.w500)),
          ),
        ),
      ),
      if (all.isEmpty)
        Positioned(
          left: 16,
          right: 16,
          top: 16,
          child: _Notice(
              text: widget.items.isEmpty
                  ? 'No homes match these filters yet.'
                  : 'These homes have no map location yet. Switch to Grid to see them.'),
        )
      else if (located < widget.items.length)
        Positioned(
          left: 16,
          right: 16,
          top: 16,
          child: _Notice(
              text:
                  '${widget.items.length - located} more ${widget.items.length - located == 1 ? 'home is' : 'homes are'} listed without a map location.'),
        ),
      AnimatedPositioned(
        duration: AppMotion.normal,
        curve: AppMotion.curve,
        left: 0,
        right: 0,
        bottom: selected == null ? -180 : 12,
        child: selected == null
            ? const SizedBox.shrink()
            : SizedBox(
                height: 136,
                child: selected.homes.length == 1
                    ? Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: _Preview(
                            property: selected.homes.first,
                            onTap: () => widget.onOpen(selected.homes.first)),
                      )
                    : PageView(
                        key: ValueKey('preview-${selected.key}'),
                        controller: pager,
                        padEnds: false,
                        children: [
                          for (final p in selected.homes)
                            Padding(
                              padding: const EdgeInsets.only(left: 12),
                              child: _Preview(
                                  property: p,
                                  onTap: () => widget.onOpen(p)),
                            ),
                        ],
                      ),
              ),
      ),
    ]);
  }
}

class _Preview extends StatelessWidget {
  const _Preview({required this.property, required this.onTap});
  final Property property;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Material(
          color: Theme.of(context).colorScheme.surface,
          elevation: 6,
          shadowColor: Colors.black26,
          borderRadius: BorderRadius.circular(AppRadius.xl),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 4, 6),
            child: PropertyCard(
              property: property,
              layout: PropertyCardLayout.compact,
              showCompare: false,
              onTap: onTap,
            ),
          ),
        ),
      );
}

class _Pin extends StatelessWidget {
  const _Pin({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      label: label.endsWith('homes') ? label : 'Home priced $label',
      child: GestureDetector(
        onTap: onTap,
        child: Center(
          child: AnimatedContainer(
            duration: AppMotion.fast,
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            decoration: BoxDecoration(
              color: selected ? scheme.primary : scheme.surface,
              borderRadius: BorderRadius.circular(AppRadius.pill),
              border: Border.all(
                  color: selected ? scheme.primary : scheme.outlineVariant),
              boxShadow: const [
                BoxShadow(
                    color: Color(0x1F000000),
                    blurRadius: 6,
                    offset: Offset(0, 2))
              ],
            ),
            child: Text(label,
                maxLines: 1,
                style: TextStyle(
                    fontFamily: AppFonts.body,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: selected ? scheme.onPrimary : scheme.onSurface)),
          ),
        ),
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.text});
  final String text;
  @override
  Widget build(BuildContext context) => Material(
        color: Theme.of(context).colorScheme.surface,
        elevation: 3,
        shadowColor: Colors.black26,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Text(text, style: Theme.of(context).textTheme.bodySmall),
        ),
      );
}
