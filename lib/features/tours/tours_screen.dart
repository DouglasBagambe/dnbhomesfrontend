import '../../core/widgets/brand_loading.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/config/app_config.dart';
import '../../core/navigation_observer.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/open_external.dart';
import '../../core/utils/whatsapp.dart';
import '../favorites/favorites_controller.dart';
import '../listings/data/listings_repository.dart';
import '../listings/domain/property.dart';
import '../listings/presentation/property_detail_screen.dart';
import 'tour_video.dart';
import 'tour_backdrop.dart';
import 'tours_feed.dart';

class ToursScreen extends StatefulWidget {
  const ToursScreen({super.key, this.embedded = false, this.active = true});

  /// True when shown as the Reels tab rather than pushed over another screen.
  final bool embedded;

  /// False while another tab is showing, so nothing plays in the background.
  final bool active;
  @override
  State<ToursScreen> createState() => _ToursScreenState();
}

class _ToursScreenState extends State<ToursScreen> with RouteAware {
  late final ToursFeed feed;
  final pages = PageController();
  final mediaPositions = <String, int>{};
  int index = 0;
  bool muted = true, covered = false;
  @override
  void initState() {
    super.initState();
    feed = ToursFeed(context.read<ListingsRepository>())..addListener(changed);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) feed.more();
    });
  }

  void changed() {
    if (mounted) setState(() {});
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is PageRoute) homesRouteObserver.subscribe(this, route);
  }

  @override
  void didPushNext() {
    if (mounted) setState(() => covered = true);
  }

  @override
  void didPopNext() {
    if (mounted) setState(() => covered = false);
  }

  @override
  void didPop() {
    if (mounted) setState(() => covered = true);
  }

  @override
  void dispose() {
    homesRouteObserver.unsubscribe(this);
    feed.removeListener(changed);
    feed.dispose();
    pages.dispose();
    super.dispose();
  }

  Future<void> location() async {
    setState(() => covered = true);
    final appTheme = Theme.of(context);
    final selected = await showModalBottomSheet<TourLocation>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        backgroundColor: appTheme.colorScheme.surface,
        builder: (_) => Theme(
            data: appTheme,
            child: DefaultTextStyle(
                style: appTheme.textTheme.bodyMedium ??
                    TextStyle(color: appTheme.colorScheme.onSurface),
                child: _LocationPicker(
                    locations: feed.locations.values.toList(),
                    selected: feed.location))));
    if (!mounted) return;
    setState(() => covered = false);
    if (selected == null) return;
    if (pages.hasClients) pages.jumpToPage(0);
    index = 0;
    mediaPositions.clear();
    await feed.select(selected.key == '|' ? null : selected);
  }

  Future<void> share(TourClip clip) async {
    setState(() => covered = true);
    try {
      final box = context.findRenderObject() as RenderBox?;
      await SharePlus.instance.share(ShareParams(
          text:
              '${clip.property.title}\n${AppConfig.propertyUrl(clip.property.slug, clip.property.id)}',
          sharePositionOrigin:
              box == null ? null : box.localToGlobal(Offset.zero) & box.size));
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Sharing is unavailable. Please try again.')));
    } finally {
      if (mounted) setState(() => covered = false);
    }
  }

  Color accent = AppColors.brass;

  @override
  Widget build(BuildContext context) {
    // Reels always render dark; the accent follows the app's own theme:
    // brass for light mode, ember for dark mode.
    accent = HomesPalette.of(context).accent;
    return _reels(context);
  }

  Widget _reels(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
          systemNavigationBarColor: Colors.black,
          systemNavigationBarIconBrightness: Brightness.light,
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light),
      child: Theme(
          data: ThemeData.dark(useMaterial3: true).copyWith(
              scaffoldBackgroundColor: Colors.black,
              colorScheme: const ColorScheme.dark(
                  primary: Colors.white, surface: Color(0xff111713))),
          child: Scaffold(
              backgroundColor: Colors.black,
              body: Stack(children: [
                const Positioned.fill(child: TourBackdrop()),
                Positioned.fill(
                    child: feed.clips.isEmpty
                        ? _empty()
                        : PageView.builder(
                            controller: pages,
                            scrollDirection: Axis.vertical,
                            itemCount: feed.clips.length + 1,
                            onPageChanged: (value) {
                              setState(() => index = value);
                              if (value >= feed.clips.length - 2 &&
                                  feed.hasMore &&
                                  !feed.busy &&
                                  feed.error == null) feed.more();
                            },
                            itemBuilder: (_, i) => i == feed.clips.length
                                ? _end()
                                : _property(feed.clips[i], i))),
                Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: DecoratedBox(
                        decoration: const BoxDecoration(
                            gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [Colors.black87, Colors.transparent])),
                        child: SafeArea(
                            bottom: false,
                            child: Padding(
                                padding:
                                    const EdgeInsets.fromLTRB(8, 8, 12, 24),
                                child: Row(children: [
                                  if (!widget.embedded)
                                    IconButton(
                                        tooltip: 'Close Reels',
                                        onPressed: () =>
                                            Navigator.maybePop(context),
                                        icon: const Icon(Icons.arrow_back,
                                            color: Colors.white))
                                  else
                                    const SizedBox(width: 12),
                                  const Text('Reels',
                                      style: TextStyle(
                                          fontFamily: AppFonts.display,
                                          color: Colors.white,
                                          fontSize: 24,
                                          fontWeight: FontWeight.w600)),
                                  const SizedBox(width: 12),
                                  Expanded(
                                      child: TextButton.icon(
                                          onPressed: location,
                                          icon: const Icon(
                                              Icons.location_on_outlined,
                                              size: 18),
                                          label: Text(
                                              feed.location?.label ??
                                                  'All locations',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis),
                                          style: TextButton.styleFrom(
                                              foregroundColor: Colors.white,
                                              backgroundColor: Colors.white
                                                  .withValues(alpha: .10),
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 12,
                                                      vertical: 10),
                                              shape: const StadiumBorder(
                                                  side: BorderSide(color: Colors.white24))))),
                                  IconButton(
                                      tooltip:
                                          muted ? 'Unmute reels' : 'Mute reels',
                                      onPressed: () =>
                                          setState(() => muted = !muted),
                                      icon: Icon(
                                          muted
                                              ? Icons.volume_off_outlined
                                              : Icons.volume_up_outlined,
                                          color: Colors.white)),
                                ]))))),
              ]))));

  /// A WhatsApp chat with the listing's agent, pre-filled with the home.
  Widget _empty() => SafeArea(
      child: Center(
          child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(28, 110, 28, 32),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                if (feed.busy)
                  const BrandLoading(color: Colors.white)
                else
                  const Icon(Icons.video_library_outlined,
                      color: Colors.white70, size: 46),
                const SizedBox(height: 20),
                Text(
                    feed.busy
                        ? 'Finding your next place…'
                        : feed.error != null
                            ? 'Reels couldn’t load'
                            : 'More places. A closer look.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w600)),
                const SizedBox(height: 12),
                Text(
                    feed.error ??
                        (feed.busy
                            ? 'Looking for homes to show you.'
                            : feed.location != null
                                ? 'No homes to show here yet. Try another location.'
                                : 'Homes will appear here as soon as they are listed.'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white70, height: 1.5)),
                if (!feed.busy) ...[
                  const SizedBox(height: 24),
                  OutlinedButton.icon(
                      onPressed: feed.error != null || feed.hasMore
                          ? feed.more
                          : () => feed.select(feed.location),
                      icon: const Icon(Icons.refresh),
                      label: Text(feed.error != null
                          ? 'Retry reels'
                          : feed.hasMore
                              ? 'Continue searching'
                              : 'Refresh reels')),
                  if (feed.location != null)
                    TextButton(
                        onPressed: () => feed.select(null),
                        child: const Text('Explore all locations')),
                ],
              ]))));
  Widget _end() => SafeArea(
      child: Center(
          child: SingleChildScrollView(
              padding: const EdgeInsets.all(30),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                if (feed.busy)
                  const BrandLoading(color: Colors.white)
                else
                  const Icon(Icons.check_circle_outline,
                      color: Colors.white70, size: 40),
                const SizedBox(height: 18),
                Text(
                    feed.busy
                        ? 'Loading more reels…'
                        : feed.error ??
                            (feed.hasMore
                                ? 'Keep exploring'
                                : 'You’re all caught up'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 22)),
                const SizedBox(height: 14),
                if (!feed.busy && (feed.hasMore || feed.error != null))
                  OutlinedButton(
                      onPressed: feed.more,
                      child: const Text('Load more reels')),
                TextButton(
                    onPressed: location, child: const Text('Change location')),
                TextButton(
                    onPressed: () => pages.animateToPage(0,
                        duration: const Duration(milliseconds: 250),
                        curve: Curves.easeOut),
                    child: const Text('Back to first reel')),
              ]))));
  Widget _property(TourClip clip, int i) {
    final property = clip.property;
    final selected = mediaPositions[clip.id] ?? 0;
    final short = MediaQuery.sizeOf(context).height < 500;
    return Stack(fit: StackFit.expand, children: [
      _TourMedia(
          key: ValueKey(clip.id),
          clip: clip,
          initialIndex: selected,
          active: index == i && !covered && widget.active,
          muted: muted,
          onChanged: (media) =>
              setState(() => mediaPositions[clip.id] = media)),
      Positioned(
        bottom: MediaQuery.paddingOf(context).bottom + 42,
        left: 0,
        right: 0,
        child: DecoratedBox(
          decoration: const BoxDecoration(
              gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.transparent, Color(0xc708100c)],
          )),
          child: Padding(
            padding: EdgeInsets.fromLTRB(20, short ? 12 : 28, 16, 4),
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Expanded(
                  child: ConstrainedBox(
                constraints: BoxConstraints(
                    maxHeight: MediaQuery.sizeOf(context).height *
                        (short ? .26 : .36)),
                child: SingleChildScrollView(
                    child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (clip.media.length > 1) ...[
                      Row(children: [
                        Icon(
                            clip.media[selected].type == 'video'
                                ? Icons.videocam_outlined
                                : Icons.photo_outlined,
                            color: Colors.white70,
                            size: 15),
                        const SizedBox(width: 6),
                        Flexible(
                            child: Text(
                                '${selected + 1} / ${clip.media.length}  ·  ${clip.media[selected].type == 'video' ? 'Video' : 'Photo'}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    color: Colors.white70, fontSize: 12))),
                      ]),
                      const SizedBox(height: 10),
                    ],
                    Text.rich(
                        TextSpan(children: [
                          TextSpan(text: formatMoneyParts(property.price).$1),
                          TextSpan(
                              text: formatMoneyParts(property.price).$2,
                              style: const TextStyle(
                                  fontFamily: AppFonts.body,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.white70)),
                        ]),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontFamily: AppFonts.display,
                            color: Colors.white,
                            fontSize: 27,
                            height: 1.12,
                            fontWeight: FontWeight.w600)),
                    const SizedBox(height: 7),
                    Text(property.title,
                        maxLines: short ? 1 : 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            height: 1.35,
                            fontWeight: FontWeight.w500)),
                    const SizedBox(height: 5),
                    Text(property.location.shortLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 13)),
                    if (property.availabilityLabel != null)
                      Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(property.availabilityLabel!,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600))),
                    const SizedBox(height: 14),
                    Wrap(spacing: 10, runSpacing: 10, children: [
                      FilledButton(
                          onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => PropertyDetailScreen(
                                      idOrSlug: property.id,
                                      initial: property))),
                          style: FilledButton.styleFrom(
                              backgroundColor: AppColors.canvas,
                              foregroundColor: AppColors.brand,
                              minimumSize: const Size(0, 46),
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 20)),
                          child: const Text('View home')),
                      if (whatsappLink(property) != null)
                        OutlinedButton.icon(
                            onPressed: () =>
                                openExternal(context, whatsappLink(property)!),
                            style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white,
                                minimumSize: const Size(0, 46),
                                side: const BorderSide(color: Colors.white54)),
                            icon: const Icon(Icons.chat_outlined, size: 18),
                            label: const Text('WhatsApp')),
                    ]),
                  ],
                )),
              )),
              const SizedBox(width: 16),
              Flex(
                  direction: short ? Axis.horizontal : Axis.vertical,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Consumer<FavoritesController>(
                        builder: (_, saved, __) => _TourAction(
                            compact: short,
                            tooltip: saved.contains(property.id)
                                ? 'Unsave property'
                                : 'Save property',
                            label:
                                saved.contains(property.id) ? 'Saved' : 'Save',
                            icon: saved.contains(property.id)
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            selected: saved.contains(property.id),
                            selectedColor: accent,
                            onPressed: () async {
                              try {
                                await saved.toggle(property.id);
                              } catch (_) {
                                if (mounted)
                                  ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                          content: Text(
                                              'Couldn’t sync your saved home. Please try again.')));
                              }
                            })),
                    SizedBox(height: short ? 0 : 16, width: short ? 8 : 0),
                    _TourAction(
                        compact: short,
                        tooltip: 'Share property',
                        label: 'Share',
                        icon: Icons.ios_share_rounded,
                        onPressed: () => share(clip)),
                  ]),
            ]),
          ),
        ),
      ),
    ]);
  }
}

class _LocationPicker extends StatefulWidget {
  const _LocationPicker({required this.locations, this.selected});
  final List<TourLocation> locations;
  final TourLocation? selected;
  @override
  State<_LocationPicker> createState() => _LocationPickerState();
}

class _LocationPickerState extends State<_LocationPicker> {
  String search = '';
  @override
  Widget build(BuildContext context) {
    final locations = widget.locations
        .where((l) => l.label.toLowerCase().contains(search.toLowerCase()))
        .toList()
      ..sort((a, b) => a.label.compareTo(b.label));
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
          child: SizedBox(
        height: MediaQuery.sizeOf(context).height * .75,
        child: ListView(padding: const EdgeInsets.all(20), children: [
          Row(children: [
            const Expanded(
                child: Text('Where would you like to explore?',
                    style:
                        TextStyle(fontSize: 20, fontWeight: FontWeight.w600))),
            IconButton(
                tooltip: 'Close location picker',
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close)),
          ]),
          const SizedBox(height: 12),
          TextField(
              decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'Find a neighbourhood or district'),
              onChanged: (v) => setState(() => search = v)),
          const SizedBox(height: 8),
          ListTile(
              leading: const Icon(Icons.public),
              title: const Text('All locations'),
              selected: widget.selected == null,
              onTap: () => Navigator.pop(context, const TourLocation('', ''))),
          for (final location in locations)
            ListTile(
                leading: const Icon(Icons.location_on_outlined),
                title: Text(location.label),
                selected: widget.selected?.key == location.key,
                onTap: () => Navigator.pop(context, location)),
          if (locations.isEmpty)
            const Padding(
                padding: EdgeInsets.all(20),
                child: Text('No matching locations in the loaded inventory.')),
        ]),
      )),
    );
  }
}

class _TourMedia extends StatefulWidget {
  const _TourMedia(
      {super.key,
      required this.clip,
      required this.initialIndex,
      required this.active,
      required this.muted,
      required this.onChanged});
  final TourClip clip;
  final int initialIndex;
  final bool active, muted;
  final ValueChanged<int> onChanged;
  @override
  State<_TourMedia> createState() => _TourMediaState();
}

class _TourMediaState extends State<_TourMedia>
    with SingleTickerProviderStateMixin {
  /// How long each photo holds before the carousel moves on, like a
  /// TikTok photo post with no sound.
  static const photoDuration = Duration(milliseconds: 4500);
  late final controller = PageController(initialPage: widget.initialIndex);
  late final clock = AnimationController(vsync: this, duration: photoDuration)
    ..addStatusListener((status) {
      if (status == AnimationStatus.completed) _advance();
    });
  late int index = widget.initialIndex;
  bool paused = false, holding = false;

  List<PropertyMedia> get media => widget.clip.media;
  bool get onPhoto => media[index].type != 'video';
  bool get running => widget.active && onPhoto && !paused && !holding;

  @override
  void initState() {
    super.initState();
    _sync(restart: true);
  }

  @override
  void didUpdateWidget(covariant _TourMedia old) {
    super.didUpdateWidget(old);
    if (old.active != widget.active) {
      if (!widget.active) paused = false;
      _sync(restart: widget.active);
    }
  }

  void _sync({bool restart = false}) {
    if (restart) clock.value = 0;
    if (running) {
      clock.forward();
    } else {
      clock.stop();
    }
  }

  void _advance() {
    if (!mounted || media.length < 2) {
      if (mounted && running) clock.forward(from: 0);
      return;
    }
    final next = (index + 1) % media.length;
    if (next == 0) {
      controller.jumpToPage(0);
    } else {
      controller.nextPage(
          duration: const Duration(milliseconds: 420),
          curve: Curves.easeOutCubic);
    }
  }

  int get videoCount => media.where((m) => m.type == 'video').length;

  /// Homes with several clips play them back to back, then start over.
  void _nextClip() {
    if (!mounted) return;
    final next = index + 1 < videoCount ? index + 1 : 0;
    if (next == 0) {
      controller.jumpToPage(0);
    } else {
      controller.nextPage(
          duration: const Duration(milliseconds: 420),
          curve: Curves.easeOutCubic);
    }
  }

  void _toggle() {
    if (!onPhoto) return;
    setState(() => paused = !paused);
    _sync();
  }

  void _hold(bool value) {
    if (!onPhoto) return;
    setState(() => holding = value);
    _sync();
  }

  @override
  void dispose() {
    clock.dispose();
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(fit: StackFit.expand, children: [
        GestureDetector(
          onTap: _toggle,
          onLongPressStart: (_) => _hold(true),
          onLongPressEnd: (_) => _hold(false),
          child: PageView.builder(
              controller: controller,
              itemCount: media.length,
              onPageChanged: (value) {
                setState(() {
                  index = value;
                  paused = false;
                });
                _sync(restart: true);
                widget.onChanged(value);
              },
              itemBuilder: (_, m) {
                final item = media[m];
                return item.type == 'video'
                    ? TourVideo(
                        key: ValueKey('${widget.clip.id}:${item.url}'),
                        url: item.url,
                        active: widget.active && index == m,
                        muted: widget.muted,
                        onEnded: videoCount > 1 ? _nextClip : null,
                        backdropUrl: widget.clip.property.imageUrl)
                    : _KenBurnsPhoto(
                        key: ValueKey('${widget.clip.id}:${item.url}'),
                        url: item.url,
                        progress: index == m ? clock : null,
                        reverse: m.isOdd);
              }),
        ),
        if (media.length > 1)
          Positioned(
              top: MediaQuery.paddingOf(context).top + 66,
              left: 14,
              right: 14,
              child: IgnorePointer(
                  child: AnimatedBuilder(
                      animation: clock,
                      builder: (_, __) => _Segments(
                          count: media.length,
                          index: index,
                          progress: onPhoto ? clock.value : 1)))),
        if (paused && onPhoto)
          const IgnorePointer(
              child: Center(
                  child: DecoratedBox(
                      decoration: BoxDecoration(
                          color: Color(0x66000000), shape: BoxShape.circle),
                      child: Padding(
                          padding: EdgeInsets.all(16),
                          child: Icon(Icons.pause_rounded,
                              color: Colors.white, size: 40))))),
      ]);
}

/// Thin story-style progress segments: done, current (filling), upcoming.
class _Segments extends StatelessWidget {
  const _Segments(
      {required this.count, required this.index, required this.progress});
  final int count, index;
  final double progress;
  @override
  Widget build(BuildContext context) => Row(children: [
        for (var i = 0; i < count; i++) ...[
          if (i > 0) const SizedBox(width: 4),
          Expanded(
              child: ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: SizedBox(
                      height: 2.5,
                      child: LinearProgressIndicator(
                          value: i < index
                              ? 1
                              : i == index
                                  ? progress
                                  : 0,
                          backgroundColor: Colors.white24,
                          color: Colors.white)))),
        ],
      ]);
}

/// A photo that slowly pans and zooms while it is on screen. Fills the frame
/// (cover) so landscape listing photos read as full-screen reels; the pan
/// travels across the width so the whole room is seen.
class _KenBurnsPhoto extends StatelessWidget {
  const _KenBurnsPhoto(
      {super.key, required this.url, this.progress, this.reverse = false});
  final String url;
  final Animation<double>? progress;
  final bool reverse;
  Widget _image(Alignment alignment) => CachedNetworkImage(
      imageUrl: url,
      fit: BoxFit.cover,
      alignment: alignment,
      placeholder: (_, __) =>
          const Center(child: BrandLoading(color: Colors.white)),
      errorWidget: (_, __, ___) => const Center(
          child: Padding(
              padding: EdgeInsets.all(24),
              child: Text('Photo unavailable · swipe for more',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70)))));

  @override
  Widget build(BuildContext context) {
    final motion = progress;
    return Stack(fit: StackFit.expand, children: [
      TourBackdrop(imageUrl: url),
      if (motion == null)
        _image(Alignment(reverse ? .8 : -.8, 0))
      else
        AnimatedBuilder(
            animation: motion,
            builder: (_, __) {
              final t = Curves.easeInOutSine.transform(motion.value);
              final x = reverse ? .8 - 1.6 * t : -.8 + 1.6 * t;
              return Transform.scale(
                  scale: 1.02 + .06 * t, child: _image(Alignment(x, 0)));
            }),
    ]);
  }
}

class _TourAction extends StatelessWidget {
  const _TourAction(
      {required this.tooltip,
      required this.label,
      required this.icon,
      required this.onPressed,
      this.selected = false,
      this.selectedColor = AppColors.brass,
      this.compact = false});
  final String tooltip, label;
  final IconData icon;
  final VoidCallback onPressed;
  final bool selected, compact;
  final Color selectedColor;
  @override
  Widget build(BuildContext context) =>
      Column(mainAxisSize: MainAxisSize.min, children: [
        IconButton(
            tooltip: tooltip,
            onPressed: onPressed,
            style: IconButton.styleFrom(
                backgroundColor: Colors.black.withValues(alpha: .22),
                foregroundColor: selected ? selectedColor : Colors.white,
                side: const BorderSide(color: Colors.white24),
                minimumSize: const Size(48, 48)),
            icon: Icon(icon, size: 25)),
        if (!compact) const SizedBox(height: 4),
        if (!compact)
          Text(label,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w500)),
      ]);
}
