import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/l10n_extensions.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/vehicle_route.dart';
import '../trip_map_view_model.dart';
import 'trip_header.dart';
import 'trip_map.dart';

/// The live route map that fills the middle of the trip screen. The
/// student sheet covers its lower [bottomInset] pixels, so the map keeps
/// the route and the bus above it. [overlay] floats over the map's top-start
/// corner (the student list button); the map controls sit top-end.
class TripLiveMap extends StatelessWidget {
  const TripLiveMap({
    super.key,
    required this.stops,
    this.title,
    this.bottomInset = 0,
    this.overlay,
  });

  final List<Stoppage> stops;
  final String? title;
  final double bottomInset;
  final Widget? overlay;

  @override
  Widget build(BuildContext context) {
    if (!stops.any((s) => s.hasCoordinates)) {
      return _NoMap(bottomInset: bottomInset, overlay: overlay);
    }
    return ChangeNotifierProvider(
      create: (context) => TripMapViewModel(
        stops: stops,
        directions: context.read(),
        tracking: context.read(),
      ),
      child: _TripLiveMapBody(
        title: title,
        bottomInset: bottomInset,
        overlay: overlay,
      ),
    );
  }
}

class _TripLiveMapBody extends StatelessWidget {
  const _TripLiveMapBody({this.title, required this.bottomInset, this.overlay});

  final String? title;
  final double bottomInset;
  final Widget? overlay;

  void _openFullScreen(BuildContext context) {
    final vm = context.read<TripMapViewModel>();
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: 400.ms,
        reverseTransitionDuration: 300.ms,
        pageBuilder: (_, _, _) => ChangeNotifierProvider.value(
          value: vm,
          child: TripMapPage(title: title),
        ),
        transitionsBuilder: (_, animation, _, child) => FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween(begin: .96, end: 1.0).animate(
              CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
            ),
            child: child,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final snapped =
        context.select<TripMapViewModel, bool?>(
          (vm) => vm.route?.snappedToRoads,
        ) ??
        true;
    return Stack(
      fit: StackFit.expand,
      children: [
        TripMap(
          onExpand: () => _openFullScreen(context),
          bottomPadding: bottomInset,
        ),
        PositionedDirectional(
          start: Gaps.md,
          top: Gaps.md,
          end: 64,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ?overlay,
              if (!snapped) ...[
                Gaps.h8,
                _MapNote(text: context.l10n.roadRouteUnavailable),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _MapNote extends StatelessWidget {
  const _MapNote({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Material(
    color: Theme.of(context).colorScheme.surface,
    elevation: 2,
    shape: const StadiumBorder(),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: Gaps.md, vertical: 6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.info_outline_rounded,
            size: 14,
            color: context.status.warning,
          ),
          Gaps.w4,
          Flexible(
            child: Text(
              text,
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(color: context.status.warning),
            ),
          ),
        ],
      ),
    ),
  );
}

/// A route without coordinates: a calm placeholder where the map would be.
class _NoMap extends StatelessWidget {
  const _NoMap({required this.bottomInset, this.overlay});

  final double bottomInset;
  final Widget? overlay;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return ColoredBox(
      color: scheme.surfaceContainer,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Padding(
            padding: EdgeInsets.only(bottom: bottomInset),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.map_outlined,
                    size: 40,
                    color: scheme.onSurfaceVariant,
                  ),
                  Gaps.h8,
                  Text(
                    context.l10n.mapUnavailable,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (overlay != null)
            PositionedDirectional(
              start: Gaps.md,
              top: Gaps.md,
              child: overlay!,
            ),
        ],
      ),
    );
  }
}

/// Full-screen trip map.
class TripMapPage extends StatelessWidget {
  const TripMapPage({super.key, this.title});

  final String? title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: Stack(
        // Fill the screen: the map is positioned, so without this the
        // stack would shrink to the top bar.
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: TripMap(
              bottomPadding: 80,
              controlsTop: MediaQuery.paddingOf(context).top + 76,
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(Gaps.md),
                child: Row(
                  children: [
                    Material(
                      color: theme.colorScheme.surface,
                      shape: const CircleBorder(),
                      elevation: 3,
                      child: IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const BackButtonIcon(),
                      ),
                    ),
                    Gaps.w8,
                    if (title != null)
                      Flexible(
                        child: Material(
                          color: theme.colorScheme.surface,
                          elevation: 3,
                          borderRadius: BorderRadius.circular(Radii.xl),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: Gaps.lg,
                              vertical: Gaps.md,
                            ),
                            child: Text(
                              title!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ).animate().fadeIn(delay: 150.ms).slideY(begin: -.4),
              ),
            ),
          ),
          const Positioned(
            left: 0,
            right: 0,
            bottom: Gaps.xl,
            child: SafeArea(
              child: Center(
                child: Material(
                  elevation: 4,
                  shape: StadiumBorder(),
                  child: Padding(
                    padding: EdgeInsets.all(6),
                    child: GpsStatusPill(),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
