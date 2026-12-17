import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/formatters.dart';
import '../../compare/compare_controller.dart';
import '../../favorites/favorites_controller.dart';
import '../domain/property.dart';

enum PropertyCardLayout { vertical, horizontal, compact, grid }

/// The listing card used across Home, Map, Saved and search results.
///
/// Editorial rather than boxed: a rounded photograph carrying the verified
/// mark and save button, then price, title and facts set as type.
class PropertyCard extends StatelessWidget {
  const PropertyCard({
    super.key,
    required this.property,
    required this.onTap,
    this.layout = PropertyCardLayout.vertical,
    this.showCompare = true,
  });
  final Property property;
  final VoidCallback onTap;
  final PropertyCardLayout layout;
  final bool showCompare;

  @override
  Widget build(BuildContext context) {
    final compact = layout == PropertyCardLayout.compact;
    final grid = layout == PropertyCardLayout.grid;
    final width = layout == PropertyCardLayout.horizontal ? 272.0 : null;
    final body = compact
        ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _Photo(property: property, width: 112, height: 112, small: true),
            const SizedBox(width: 14),
            Expanded(
                child: _Details(
                    property: property, dense: true, showCompare: showCompare)),
          ])
        : Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LayoutBuilder(
                  builder: (context, c) => _Photo(
                      property: property,
                      width: c.maxWidth,
                      height: c.maxWidth * (grid ? .92 : .68),
                      small: grid)),
              const SizedBox(height: 10),
              _Details(
                  property: property,
                  dense: grid,
                  showCompare: showCompare && !grid),
            ],
          );
    return Semantics(
      button: true,
      label:
          '${property.title}, ${formatMoney(property.price)}, ${property.location.shortLabel}',
      child: SizedBox(
        width: width,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            child: Padding(
                padding: compact
                    ? const EdgeInsets.symmetric(vertical: 6)
                    : EdgeInsets.zero,
                child: body),
          ),
        ),
      ),
    );
  }
}

class _Photo extends StatelessWidget {
  const _Photo(
      {required this.property,
      required this.width,
      required this.height,
      this.small = false});
  final Property property;
  final double width, height;
  final bool small;

  @override
  Widget build(BuildContext context) {
    final palette = HomesPalette.of(context);
    final hasVideo = property.media.any((m) => m.type == 'video');
    return ClipRRect(
      borderRadius: BorderRadius.circular(small ? AppRadius.md : AppRadius.lg),
      child: SizedBox(
        width: width,
        height: height,
        child: Stack(fit: StackFit.expand, children: [
          Semantics(
            image: true,
            excludeSemantics: true,
            label: property.cover?.alt ??
                (property.media.isNotEmpty ? property.media.first.alt : null) ??
                property.title,
            child: property.imageUrl == null
                ? _placeholder(context)
                : CachedNetworkImage(
                    imageUrl: property.imageUrl!,
                    fit: BoxFit.cover,
                    memCacheWidth: 800,
                    fadeInDuration: AppMotion.normal,
                    placeholder: (_, __) => _placeholder(context),
                    errorWidget: (_, __, ___) => _placeholder(context),
                  ),
          ),
          if (property.verified || (hasVideo && !small))
            Positioned(
              top: 10,
              left: 10,
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                if (property.verified)
                  _Tag(
                      icon: Icons.check_rounded,
                      iconColor: palette.accent,
                      label: small ? null : 'Verified'),
                if (hasVideo && !small) ...[
                  if (property.verified) const SizedBox(width: 6),
                  const _Tag(icon: Icons.play_arrow_rounded, label: 'Video'),
                ],
              ]),
            ),
          Positioned(top: 4, right: 4, child: _SaveButton(id: property.id)),
          if (!small || property.availabilityLabel != null)
            Positioned(
              left: 10,
              bottom: 10,
              right: 10,
              child: Align(
                  alignment: Alignment.centerLeft,
                  child: _Tag(
                      label: property.availabilityLabel ??
                          purposeLabel(property.purpose),
                      solid: true)),
            ),
        ]),
      ),
    );
  }

  Widget _placeholder(BuildContext context) => ColoredBox(
        color: HomesPalette.of(context).sunken,
        child: Center(
          child: Icon(Icons.home_work_outlined,
              size: 34, color: HomesPalette.of(context).muted),
        ),
      );
}

class _Tag extends StatelessWidget {
  const _Tag({this.icon, this.iconColor, this.label, this.solid = false});
  final IconData? icon;
  final Color? iconColor;
  final String? label;
  final bool solid;

  @override
  Widget build(BuildContext context) {
    final bg =
        solid ? AppColors.deep.withValues(alpha: .82) : const Color(0xF0F6F2EA);
    final fg = solid ? Colors.white : AppColors.brand;
    return Container(
      padding:
          EdgeInsets.symmetric(horizontal: label == null ? 6 : 9, vertical: 5),
      decoration: BoxDecoration(
          color: bg, borderRadius: BorderRadius.circular(AppRadius.pill)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) Icon(icon, size: 13, color: iconColor ?? fg),
        if (icon != null && label != null) const SizedBox(width: 4),
        if (label != null)
          Flexible(
            child: Text(label!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontFamily: AppFonts.body,
                    color: fg,
                    fontSize: 11,
                    height: 1.1,
                    fontWeight: FontWeight.w700)),
          ),
      ]),
    );
  }
}

class _SaveButton extends StatelessWidget {
  const _SaveButton({required this.id});
  final String id;
  @override
  Widget build(BuildContext context) => Consumer<FavoritesController>(
        builder: (_, favorites, __) {
          final saved = favorites.contains(id);
          return Semantics(
            button: true,
            toggled: saved,
            label: 'Favorite',
            child: SizedBox(
              width: 44,
              height: 44,
              child: Center(
                child: Material(
                  color: const Color(0xF0F6F2EA),
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => favorites.toggle(id),
                    child: SizedBox(
                      width: 36,
                      height: 36,
                      child: AnimatedSwitcher(
                        duration: AppMotion.fast,
                        transitionBuilder: (child, a) =>
                            ScaleTransition(scale: a, child: child),
                        child: Icon(
                            saved ? Icons.favorite : Icons.favorite_border,
                            key: ValueKey(saved),
                            size: 19,
                            color: saved
                                ? HomesPalette.of(context).save
                                : AppColors.brand),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      );
}

class _Details extends StatelessWidget {
  const _Details(
      {required this.property, required this.dense, required this.showCompare});
  final Property property;
  final bool dense;
  final bool showCompare;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = HomesPalette.of(context);
    final (amount, period) = formatMoneyParts(property.price);
    final facts = [
      if ((property.bedrooms ?? 0) > 0)
        '${property.bedrooms} ${dense ? 'bd' : 'beds'}',
      if ((property.bathrooms ?? 0) > 0)
        '${property.bathrooms} ${dense ? 'ba' : 'baths'}',
      if (property.size != null)
        '${property.size!.round()} ${property.sizeUnit}',
    ].join(' · ');
    final location = property.location.shortLabel.isEmpty
        ? property.location.address
        : property.location.shortLabel;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text.rich(
            TextSpan(children: [
              TextSpan(text: amount),
              TextSpan(
                  text: period,
                  style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w500, color: palette.muted)),
            ]),
            maxLines: 1,
            style: theme.textTheme.titleLarge?.copyWith(
                fontSize: dense ? 17 : 19,
                color: theme.brightness == Brightness.dark
                    ? theme.colorScheme.onSurface
                    : theme.colorScheme.primary),
          ),
        ),
        const SizedBox(height: 3),
        Text(property.title,
            maxLines: dense ? 2 : 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleSmall),
        const SizedBox(height: 3),
        Text(location,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall),
        Row(children: [
          Expanded(
            child: Text(facts,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSurface)),
          ),
          if (showCompare) _CompareButton(id: property.id),
        ]),
      ],
    );
  }
}

class _CompareButton extends StatelessWidget {
  const _CompareButton({required this.id});
  final String id;
  @override
  Widget build(BuildContext context) => Consumer<CompareController>(
        builder: (_, compare, __) {
          final on = compare.contains(id);
          return IconButton(
            tooltip: on ? 'Remove from compare' : 'Add to compare',
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
            onPressed: () async {
              final added = await compare.toggle(id);
              if (!added && context.mounted)
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                    content: Text('Compare is limited to two properties.')));
            },
            icon: Icon(on ? Icons.balance : Icons.balance_outlined,
                size: 18,
                color: on
                    ? Theme.of(context).colorScheme.primary
                    : HomesPalette.of(context).muted),
          );
        },
      );
}
