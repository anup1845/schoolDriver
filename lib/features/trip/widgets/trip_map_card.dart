import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/l10n_extensions.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/vehicle_route.dart';
import '../trip_map_view_model.dart';
import 'trip_header.dart';
import 'trip_map.dart';

/// Collapsible route map on the trip screen, with a full-screen mode.
class TripMapCard extends StatelessWidget {
  const TripMapCard({super.key, required this.stops, this.title});

  final List<Stoppage> stops;
  final String? title;

  @override
  Widget build(BuildContext context) {
    if (!stops.any((s) => s.hasCoordinates)) return const SizedBox.shrink();
    return ChangeNotifierProvider(
      create: (context) => TripMapViewModel(
        stops: stops,
        directions: context.read(),
        tracking: context.read(),
      ),
      child: _TripMapCardBody(title: title),
    );
  }
}

class _TripMapCardBody extends StatefulWidget {
  const _TripMapCardBody({this.title});

  final String? title;

  @override
  State<_TripMapCardBody> createState() => _TripMapCardBodyState();
}

class _TripMapCardBodyState extends State<_TripMapCardBody> {
  bool _expanded = true;

  void _openFullScreen() {
    final vm = context.read<TripMapViewModel>();
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: 400.ms,
        reverseTransitionDuration: 300.ms,
        pageBuilder: (_, _, _) => ChangeNotifierProvider.value(
          value: vm,
          child: TripMapPage(title: widget.title),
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
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final snapped =
        context.select<TripMapViewModel, bool?>(
          (vm) => vm.route?.snappedToRoads,
        ) ??
        true;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: Gaps.lg,
                vertical: Gaps.md,
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: scheme.primary.withValues(alpha: .1),
                      borderRadius: BorderRadius.circular(Radii.sm),
                    ),
                    child: Icon(
                      Icons.map_rounded,
                      color: scheme.primary,
                      size: 20,
                    ),
                  ),
                  Gaps.w12,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.routeMap,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        if (!snapped)
                          Text(
                            l10n.roadRouteUnavailable,
                            style: TextStyle(
                              fontSize: 11,
                              color: context.status.warning,
                            ),
                          ),
                      ],
                    ),
                  ),
                  AnimatedRotation(
                    turns: _expanded ? .5 : 0,
                    duration: 250.ms,
                    child: const Icon(Icons.expand_more_rounded),
                  ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: 300.ms,
            curve: Curves.easeOutCubic,
            child: _expanded
                ? SizedBox(
                    height: 280,
                    child: TripMap(onExpand: _openFullScreen),
                  )
                : const SizedBox(width: double.infinity),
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
                                fontWeight: FontWeight.w800,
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
