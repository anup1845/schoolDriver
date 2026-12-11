import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/l10n_extensions.dart';
import '../../../core/theme/app_colors.dart';
import '../trip_map_view_model.dart';
import 'map_marker_icons.dart';
import 'map_styles.dart';

/// Google Map of the trip: road-following route (driven part greyed),
/// numbered stops and a bus marker that glides and rotates with the heading.
/// The camera follows the bus until the driver moves the map.
///
/// Expects a [TripMapViewModel] above it in the tree.
class TripMap extends StatefulWidget {
  const TripMap({
    super.key,
    this.onExpand,
    this.bottomPadding = 0,
    this.controlsTop = Gaps.md,
  });

  /// Distance of the map buttons from the top.
  final double controlsTop;

  /// Shows a full-screen button when set.
  final VoidCallback? onExpand;

  /// Map padding so Google's logo stays visible above overlays.
  final double bottomPadding;

  @override
  State<TripMap> createState() => _TripMapState();
}

class _TripMapState extends State<TripMap> with SingleTickerProviderStateMixin {
  GoogleMapController? _controller;
  late final TripMapViewModel _vm = context.read<TripMapViewModel>();

  late final AnimationController _glide = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  )..addListener(() => setState(() {}));

  LatLng? _from;
  LatLng? _to;
  double _fromHeading = 0;
  double _toHeading = 0;
  bool _follow = true;
  bool _initialFitDone = false;

  BitmapDescriptor? _busIcon;
  final Map<int, BitmapDescriptor> _stopIcons = {};

  @override
  void initState() {
    super.initState();
    _to = _vm.bus;
    _toHeading = _vm.heading;
    _vm.addListener(_onViewModel);
    _vm.loadRoute();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loadIcons(MediaQuery.devicePixelRatioOf(context));
  }

  Future<void> _loadIcons(double dpr) async {
    final bus = await MapMarkerIcons.bus(pixelRatio: dpr);
    final stops = _vm.stops;
    for (var i = 0; i < stops.length; i++) {
      _stopIcons[i] = await MapMarkerIcons.stop(
        number: i + 1,
        color: _stopColor(i, stops.length),
        pixelRatio: dpr,
      );
    }
    if (mounted) setState(() => _busIcon = bus);
  }

  static Color _stopColor(int i, int count) => i == 0
      ? AppColors.success
      : i == count - 1
      ? AppColors.danger
      : AppColors.primary;

  void _onViewModel() {
    final next = _vm.bus;
    if (next != null && next != _to) {
      _from = _currentBus ?? next;
      _fromHeading = _currentHeading;
      _to = next;
      _toHeading = _vm.heading;
      _glide.forward(from: 0).whenComplete(() {
        if (_follow) _animateTo(next);
      });
    }
    if (!_initialFitDone && _vm.route != null) _fitOverview();
    setState(() {});
  }

  LatLng? get _currentBus {
    final from = _from, to = _to;
    if (to == null) return null;
    if (from == null || !_glide.isAnimating) return to;
    final t = Curves.easeInOut.transform(_glide.value);
    return LatLng(
      from.latitude + (to.latitude - from.latitude) * t,
      from.longitude + (to.longitude - from.longitude) * t,
    );
  }

  double get _currentHeading {
    if (!_glide.isAnimating) return _toHeading;
    // Rotate the short way round.
    final delta = (_toHeading - _fromHeading + 540) % 360 - 180;
    final t = Curves.easeInOut.transform(_glide.value);
    return (_fromHeading + delta * t + 360) % 360;
  }

  Future<void> _animateTo(LatLng target) async {
    final controller = _controller;
    if (controller == null) return;
    final zoom = await controller.getZoomLevel();
    await controller.animateCamera(
      CameraUpdate.newLatLngZoom(target, zoom < 14 ? 16 : zoom),
    );
  }

  Future<void> _fitOverview() async {
    final controller = _controller;
    final points = _vm.overviewPoints;
    if (controller == null || points.isEmpty) return;
    _initialFitDone = true;
    if (points.length == 1) {
      await controller.animateCamera(
        CameraUpdate.newLatLngZoom(points.first, 15),
      );
      return;
    }
    await controller.animateCamera(
      CameraUpdate.newLatLngBounds(_bounds(points), 48),
    );
  }

  Future<void> _recenter() async {
    setState(() => _follow = true);
    final bus = _vm.bus;
    if (bus != null) {
      await _controller?.animateCamera(CameraUpdate.newLatLngZoom(bus, 16.5));
    } else {
      await _fitOverview();
    }
  }

  static LatLngBounds _bounds(List<LatLng> points) {
    var south = points.first.latitude, north = south;
    var west = points.first.longitude, east = west;
    for (final p in points) {
      if (p.latitude < south) south = p.latitude;
      if (p.latitude > north) north = p.latitude;
      if (p.longitude < west) west = p.longitude;
      if (p.longitude > east) east = p.longitude;
    }
    return LatLngBounds(
      southwest: LatLng(south, west),
      northeast: LatLng(north, east),
    );
  }

  @override
  void dispose() {
    _vm.removeListener(_onViewModel);
    _glide.dispose();
    _controller?.dispose();
    super.dispose();
  }

  Set<Polyline> _polylines(ColorScheme scheme) {
    final remaining = _vm.remaining;
    final travelled = _vm.travelled;
    final dashed = !(_vm.route?.snappedToRoads ?? false);
    return {
      if (remaining.length > 1) ...{
        Polyline(
          polylineId: const PolylineId('route-casing'),
          points: remaining,
          width: 9,
          color: AppColors.primaryDark.withValues(alpha: .55),
          jointType: JointType.round,
          startCap: Cap.roundCap,
          endCap: Cap.roundCap,
          zIndex: 1,
        ),
        Polyline(
          polylineId: const PolylineId('route'),
          points: remaining,
          width: 6,
          color: scheme.primary,
          jointType: JointType.round,
          startCap: Cap.roundCap,
          endCap: Cap.roundCap,
          patterns: dashed
              ? [PatternItem.dash(18), PatternItem.gap(10)]
              : const [],
          zIndex: 2,
        ),
      },
      if (travelled.length > 1)
        Polyline(
          polylineId: const PolylineId('travelled'),
          points: travelled,
          width: 6,
          color: scheme.outline.withValues(alpha: .6),
          jointType: JointType.round,
          startCap: Cap.roundCap,
          endCap: Cap.roundCap,
          zIndex: 2,
        ),
    };
  }

  Set<Marker> _markers() {
    final stops = _vm.stops;
    final bus = _currentBus;
    return {
      for (var i = 0; i < stops.length; i++)
        Marker(
          markerId: MarkerId('stop-${stops[i].id}-$i'),
          position: LatLng(stops[i].latitude!, stops[i].longitude!),
          icon: _stopIcons[i] ?? BitmapDescriptor.defaultMarker,
          anchor: const Offset(.5, .5),
          infoWindow: InfoWindow(title: '${i + 1}. ${stops[i].name}'),
          zIndexInt: 3,
        ),
      if (bus != null && _busIcon != null)
        Marker(
          markerId: const MarkerId('bus'),
          position: bus,
          icon: _busIcon!,
          anchor: const Offset(.5, .5),
          flat: true,
          rotation: _currentHeading,
          zIndexInt: 10,
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<TripMapViewModel>();
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final initial =
        vm.bus ??
        (vm.stopPoints.isNotEmpty
            ? vm.stopPoints.first
            : const LatLng(23.7808, 90.4093));

    return Stack(
      children: [
        Listener(
          // Any touch on the map stops auto-follow.
          onPointerDown: (_) {
            if (_follow) setState(() => _follow = false);
          },
          child: GoogleMap(
            initialCameraPosition: CameraPosition(target: initial, zoom: 14),
            style: isDark ? MapStyles.dark : MapStyles.light,
            padding: EdgeInsets.only(bottom: widget.bottomPadding),
            onMapCreated: (c) {
              _controller = c;
              if (vm.route != null || vm.stops.length < 2) _fitOverview();
            },
            polylines: _polylines(theme.colorScheme),
            markers: _markers(),
            myLocationButtonEnabled: false,
            zoomControlsEnabled: false,
            mapToolbarEnabled: false,
            compassEnabled: false,
            buildingsEnabled: true,
            // Let the map pan inside the scrolling trip screen.
            gestureRecognizers: {
              const Factory<OneSequenceGestureRecognizer>(
                EagerGestureRecognizer.new,
              ),
            },
          ),
        ),
        if (vm.routeLoading)
          const Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: LinearProgressIndicator(minHeight: 3),
          ),
        PositionedDirectional(
          end: Gaps.md,
          top: widget.controlsTop,
          child: Column(
            children: [
              if (widget.onExpand != null) ...[
                _MapButton(
                  icon: Icons.fullscreen_rounded,
                  tooltip: l10n.fullScreenMap,
                  onPressed: widget.onExpand!,
                ),
                Gaps.h8,
              ],
              _MapButton(
                icon: Icons.alt_route_rounded,
                tooltip: l10n.showWholeRoute,
                onPressed: () {
                  setState(() => _follow = false);
                  _fitOverview();
                },
              ),
              Gaps.h8,
              AnimatedScale(
                scale: _follow ? 0 : 1,
                duration: 200.ms,
                curve: Curves.easeOutBack,
                child: _MapButton(
                  icon: Icons.my_location_rounded,
                  tooltip: l10n.centerOnBus,
                  onPressed: _recenter,
                  highlighted: true,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MapButton extends StatelessWidget {
  const _MapButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.highlighted = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: highlighted
          ? scheme.primary
          : scheme.brightness == Brightness.dark
          ? scheme.surfaceContainerHigh
          : scheme.surface,
      elevation: 3,
      shadowColor: Colors.black26,
      borderRadius: BorderRadius.circular(Radii.sm),
      child: InkWell(
        borderRadius: BorderRadius.circular(Radii.sm),
        onTap: onPressed,
        child: Tooltip(
          message: tooltip,
          child: SizedBox(
            width: 42,
            height: 42,
            child: Icon(
              icon,
              color: highlighted ? scheme.onPrimary : scheme.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}
