import '../../../core/widgets/brand_loading.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:provider/provider.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/states.dart';
import '../../discover/presentation/discover_screen.dart';
import '../../listings/data/listings_repository.dart';
import '../../listings/domain/property.dart';
import '../../listings/presentation/property_carousel.dart';
import '../../listings/presentation/property_detail_screen.dart';
import '../../search/presentation/search_screen.dart';
import '../../navigation/app_shell.dart';
import '../../accounts/consumer_controller.dart';
import '../../accounts/recent_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.active = true});
  final bool active;
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool loading = true;
  ApiFailure? failure;
  List<Property> featured = [], recommended = [], latest = [], recent = [];
  int recentEpoch = 0;
  List<String> recentIds = [];
  @override
  void didUpdateWidget(covariant HomeScreen old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active) loadRecent();
  }

  Future<void> loadRecent() async {
    final epoch = ++recentEpoch;
    final account = context.read<ConsumerController>();
    final repo = context.read<ListingsRepository>();
    final prefs = await SharedPreferences.getInstance();
    final ids = account.signedIn
        ? account.recent
        : prefs.getStringList('homes_guest_recent') ?? <String>[];
    final values = await Future.wait(ids.take(6).map((id) async {
      try {
        return await repo.get(id);
      } catch (_) {
        return null;
      }
    }));
    if (mounted && epoch == recentEpoch)
      setState(() {
        recentIds = List.of(ids);
        recent = values.whereType<Property>().toList();
      });
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => load());
  }

  Future<void> load({bool refresh = false}) async {
    setState(() {
      loading = true;
      failure = null;
    });
    try {
      final repo = context.read<ListingsRepository>();
      final results = await Future.wait([
        repo.list(const ListingQuery(featured: true, limit: 8),
            refresh: refresh),
        repo.list(
            const ListingQuery(
                verified: true, limit: 8, sort: ListingSort.popular),
            refresh: refresh),
        repo.list(const ListingQuery(limit: 10), refresh: refresh)
      ]);
      if (!mounted) return;
      setState(() {
        featured = results[0].items;
        recommended = results[1].items;
        latest = results[2].items;
        loading = false;
      });
      await loadRecent();
    } on ApiFailure catch (error) {
      if (mounted)
        setState(() {
          failure = error;
          loading = false;
        });
    }
  }

  void open(Property item) async {
    await Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => PropertyDetailScreen(
                idOrSlug: item.slug.isEmpty ? item.id : item.slug,
                initial: item)));
    if (mounted) loadRecent();
  }

  @override
  Widget build(BuildContext context) => SafeArea(
      bottom: false,
      child: BrandRefreshIndicator(
          onRefresh: () => load(refresh: true),
          child: CustomScrollView(slivers: [
            SliverToBoxAdapter(child: _topBar()),
            SliverToBoxAdapter(child: _intro()),
            if (loading)
              const SliverToBoxAdapter(child: _LoadingHome())
            else if (failure != null)
              SliverToBoxAdapter(
                  child: SizedBox(
                      height: 280,
                      child: AppErrorState(
                          message: failure!.message, onRetry: load)))
            else
              ..._content()
          ])));

  String get _greeting {
    final hour = DateTime.now().hour;
    final part = hour < 12
        ? 'Good morning'
        : hour < 17
            ? 'Good afternoon'
            : 'Good evening';
    final name = context.watch<ConsumerController>().user?.name.trim() ?? '';
    final first = name.split(RegExp(r'\s+')).first;
    return first.isEmpty ? part : '$part, $first';
  }

  Widget _topBar() => Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 8, 0),
      child: Row(children: [
        Semantics(
          label: 'Homes',
          child: SvgPicture.asset(
            Theme.of(context).brightness == Brightness.dark
                ? 'assets/images/homes-by-db-horizontal-cream.svg'
                : 'assets/images/homes-by-db-horizontal-pine.svg',
            width: 124,
            height: 36,
            fit: BoxFit.contain,
            alignment: Alignment.centerLeft,
            excludeFromSemantics: true,
          ),
        ),
        const Spacer(),
        IconButton(
            tooltip: 'Recently viewed',
            onPressed: recentIds.isEmpty
                ? null
                : () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => RecentHomesScreen(ids: recentIds))),
            icon: const Icon(Icons.history_rounded)),
      ]));

  Widget _intro() {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(_greeting, style: theme.textTheme.bodySmall?.copyWith(fontSize: 13)),
        const SizedBox(height: 6),
        Text('Find a place that feels like yours.',
            style: theme.textTheme.displaySmall?.copyWith(
                color: theme.brightness == Brightness.dark
                    ? theme.colorScheme.onSurface
                    : theme.colorScheme.primary)),
        const SizedBox(height: 18),
        _SearchPill(
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const SearchScreen()))),
        const SizedBox(height: 14),
        _PurposeChips(
            onSelect: (query) => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => DiscoverScreen(initialQuery: query)))),
      ]),
    );
  }

  List<Widget> _content() {
    final locations = <String, Property>{};
    for (final item in [...latest, ...recommended, ...featured]) {
      final key = '${item.location.area}|${item.location.district}';
      if (item.location.shortLabel.isNotEmpty)
        locations.putIfAbsent(key, () => item);
    }
    final handpicked = featured.isNotEmpty ? featured : latest;
    final shown = handpicked.map((p) => p.id).toSet();
    final popular = recommended.where((p) => !shown.contains(p.id)).toList();
    shown.addAll(popular.map((p) => p.id));
    final fresh = latest.where((p) => !shown.contains(p.id)).toList();
    final videos = [...featured, ...recommended, ...latest]
        .where((p) => p.media.any((m) => m.type == 'video'))
        .map((p) => p.id)
        .toSet()
        .length;
    return [
      if (handpicked.isEmpty)
        const SliverToBoxAdapter(
            child: Padding(
                padding: EdgeInsets.only(top: 40),
                child: AppEmptyState(
                    icon: Icons.home_work_outlined,
                    title: 'No homes published yet',
                    message: 'New homes will appear here as soon as they are listed.')))
      else
        _section(featured.isNotEmpty ? 'Handpicked this week' : 'Fresh on Homes',
            handpicked,
            query: featured.isNotEmpty
                ? const ListingQuery(featured: true)
                : const ListingQuery(sort: ListingSort.newest)),
      SliverToBoxAdapter(
          child: _ReelsBanner(
              count: videos,
              onTap: () => ShellScope.maybeOf(context)?.select(ShellTab.reels))),
      if (popular.isNotEmpty)
        _section('Popular right now', popular,
            subtitle: 'Verified homes people are looking at',
            query:
                const ListingQuery(verified: true, sort: ListingSort.popular)),
      if (locations.length > 1)
        SliverToBoxAdapter(
            child: _Locations(
                items: locations.values.take(8).toList(),
                onTap: (place) => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => DiscoverScreen(
                            initialQuery: ListingQuery(
                                area: place.location.area.isEmpty
                                    ? null
                                    : place.location.area,
                                district: place.location.district.isEmpty
                                    ? null
                                    : place.location.district)))))),
      if (recent.isNotEmpty)
        _section('Recently viewed', recent,
            onSeeAll: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => RecentHomesScreen(ids: recentIds)))),
      if (fresh.isNotEmpty && featured.isNotEmpty)
        _section('Fresh on Homes', fresh,
            query: const ListingQuery(sort: ListingSort.newest)),
      const SliverPadding(padding: EdgeInsets.only(bottom: 40))
    ];
  }

  Widget _section(String title, List<Property> items,
          {String? subtitle,
          ListingQuery query = const ListingQuery(),
          VoidCallback? onSeeAll}) =>
      SliverToBoxAdapter(
          child: Padding(
              padding: const EdgeInsets.only(top: 30),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 8, 0),
                        child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Expanded(
                                  child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                    Text(title,
                                        style: Theme.of(context)
                                            .textTheme
                                            .headlineSmall),
                                    if (subtitle != null)
                                      Padding(
                                          padding:
                                              const EdgeInsets.only(top: 3),
                                          child: Text(subtitle,
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .bodySmall))
                                  ])),
                              TextButton(
                                  onPressed: onSeeAll ??
                                      () => Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                              builder: (_) => DiscoverScreen(
                                                  initialQuery: query))),
                                  child: const Text('See all'))
                            ])),
                    const SizedBox(height: 12),
                    PropertyCarousel(
                        items: items,
                        onTap: open,
                        padding: const EdgeInsets.symmetric(horizontal: 20))
                  ])));
}

class _SearchPill extends StatelessWidget {
  const _SearchPill({required this.onTap});
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = HomesPalette.of(context);
    return Semantics(
      button: true,
      label: 'Search by area, neighbourhood or property',
      child: Material(
        color: theme.colorScheme.surface,
        shape: StadiumBorder(side: BorderSide(color: palette.line)),
        elevation: theme.brightness == Brightness.dark ? 0 : 1.5,
        shadowColor: const Color(0x2217382F),
        child: InkWell(
          onTap: onTap,
          customBorder: const StadiumBorder(),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 7, 7, 7),
            child: ExcludeSemantics(
              child: Row(children: [
                Icon(Icons.search_rounded, color: theme.colorScheme.onSurface),
                const SizedBox(width: 10),
                Expanded(
                    child: Text('Kololo, Ntinda, Muyenga…',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyLarge
                            ?.copyWith(color: palette.muted))),
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                      color: theme.colorScheme.primary, shape: BoxShape.circle),
                  child: Icon(Icons.tune_rounded,
                      size: 19, color: theme.colorScheme.onPrimary),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _PurposeChips extends StatelessWidget {
  const _PurposeChips({required this.onSelect});
  final ValueChanged<ListingQuery> onSelect;
  @override
  Widget build(BuildContext context) {
    const items = [
      ('Rent', ListingQuery(purpose: 'rent')),
      ('Buy', ListingQuery(purpose: 'sale')),
      ('Short stay', ListingQuery(purpose: 'short_stay')),
      ('Land', ListingQuery(type: 'land')),
      ('Commercial', ListingQuery(type: 'commercial')),
    ];
    return SingleChildScrollView(
      key: const ValueKey('browse-type-rail'),
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          ActionChip(
            label: Text(items[i].$1),
            onPressed: () => onSelect(items[i].$2),
          ),
        ],
      ]),
    );
  }
}

class _ReelsBanner extends StatelessWidget {
  const _ReelsBanner({required this.count, required this.onTap});
  final int count;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final palette = HomesPalette.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 0),
      child: Material(
        color: dark ? AppColors.darkRaised : AppColors.brand,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              Container(
                width: 46,
                height: 46,
                decoration:
                    BoxDecoration(color: palette.accent, shape: BoxShape.circle),
                child: Icon(Icons.play_arrow_rounded,
                    color: dark ? AppColors.onEmber : AppColors.brand, size: 26),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                          count > 1
                              ? 'Walk through $count homes in Reels'
                              : 'Walk through homes in Reels',
                          style: const TextStyle(
                              fontFamily: AppFonts.body,
                              color: AppColors.canvas,
                              fontSize: 15,
                              fontWeight: FontWeight.w700)),
                      const SizedBox(height: 3),
                      Text('Video tours, one swipe at a time',
                          style: TextStyle(
                              fontFamily: AppFonts.body,
                              color: AppColors.canvas.withValues(alpha: .72),
                              fontSize: 12.5)),
                    ]),
              ),
              Icon(Icons.chevron_right_rounded,
                  color: AppColors.canvas.withValues(alpha: .8)),
            ]),
          ),
        ),
      ),
    );
  }
}

class _Locations extends StatelessWidget {
  const _Locations({required this.items, required this.onTap});
  final List<Property> items;
  final ValueChanged<Property> onTap;
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.only(top: 30),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text('Neighbourhoods',
                style: Theme.of(context).textTheme.headlineSmall)),
        const SizedBox(height: 3),
        Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text('Places you could call home',
                style: Theme.of(context).textTheme.bodySmall)),
        const SizedBox(height: 12),
        SizedBox(
            height: 150,
            child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: items.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (_, i) {
                  final place = items[i].location;
                  final image = items[i].imageUrl;
                  return Semantics(
                    button: true,
                    label: 'Homes in ${place.shortLabel}',
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                      child: SizedBox(
                        width: 132,
                        child: Material(
                          color: AppColors.deep,
                          child: InkWell(
                            onTap: () => onTap(items[i]),
                            child: Stack(fit: StackFit.expand, children: [
                              if (image != null)
                                CachedNetworkImage(
                                    imageUrl: image,
                                    fit: BoxFit.cover,
                                    memCacheWidth: 400,
                                    errorWidget: (_, __, ___) =>
                                        const SizedBox.shrink()),
                              const DecoratedBox(
                                  decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          colors: [
                                    Color(0x000B1A16),
                                    Color(0xD90B1A16)
                                  ]))),
                              Positioned(
                                left: 12,
                                right: 10,
                                bottom: 12,
                                child: ExcludeSemantics(
                                  child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                            place.area.isEmpty
                                                ? place.district
                                                : place.area,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                                fontFamily: AppFonts.display,
                                                color: Colors.white,
                                                fontSize: 17,
                                                fontWeight: FontWeight.w600)),
                                        if (place.area.isNotEmpty &&
                                            place.district.isNotEmpty)
                                          Text(place.district,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                  fontFamily: AppFonts.body,
                                                  color: Colors.white70,
                                                  fontSize: 12)),
                                      ]),
                                ),
                              ),
                            ]),
                          ),
                        ),
                      ),
                    ),
                  );
                })),
      ]));
}

class _LoadingHome extends StatelessWidget {
  const _LoadingHome();
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.all(20),
      child: Column(children: [
        Container(
            height: 340,
            decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(24))),
        const SizedBox(height: 24),
        const PropertySkeleton(),
      ]));
}
