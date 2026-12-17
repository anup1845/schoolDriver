import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/l10n_extensions.dart';
import '../../../core/theme/app_colors.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../trip_map_view_model.dart';
import 'map_marker_icons.dart';
import 'map_styles.dart';

/// Google Map of the trip: road-following route (driven part greyed),
/// numbered stops and a bus marker that drives along the road and turns
/// with it.
///
/// The camera stands still and the bus moves across the map, like a ride
/// app. Only when the bus comes close to the edge of the screen does the
/// camera glide to it, with more of the road ahead in view. Touching the
/// map stops that until "Centre on bus" is pressed.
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

class _TripMapState extends State<TripMap> {
  GoogleMapController? _controller;
  late final TripMapViewModel _vm = context.read<TripMapViewModel>();

  /// Moves the bus marker from [_from] to [_to]. Its duration follows the
  /// gap between GPS fixes, so the bus keeps rolling instead of hopping.
  ///
  /// Stepped by a timer, not a 60 fps ticker: on Android the map is a
  /// native view, so every Flutter frame costs main-thread time too.
  late final _Glide _glide = _Glide(
    step: _pushInterval,
    onTick: _onGlideTick,
    onDone: () {
      if (!mounted) return;
      _pushBus();
      // The driven part of the route catches up with the bus.
      setState(() => _polylineCache = null);
    },
  );

  /// False while the map cannot be seen: app in the background (GPS keeps
  /// running there) or covered by the full-screen map.
  bool get _visible =>
      _tickersEnabled &&
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
  bool _tickersEnabled = true;

  /// Fixes this far apart (GPS re-lock, app resumed) jump instead of
  /// gliding across the map.
  static const _teleportMetres = 400.0;

  /// How often the bus marker and follow camera are pushed to the native
  /// map while the bus glides. Each step rebuilds the GoogleMap widget,
  /// makes the platform map re-decode the bus bitmap on its main thread
  /// and moves the native camera. On a Galaxy M31 a 10 Hz glide kept the
  /// main thread ~75% busy (debug build) and Android reported "isn't
  /// responding" after a while; 60 Hz was far worse. Android steps at 4 Hz:
  /// at city speed that is ~3 m per step, and with the camera moving in the
  /// same step the bus stays put on screen while the map scrolls.
  static final _pushInterval = Duration(
    milliseconds: defaultTargetPlatform == TargetPlatform.android ? 250 : 100,
  );

  /// Changes smaller than this are invisible: not worth a native update.
  static const _minPushMetres = .3;
  static const _minPushDegrees = 1.0;

  /// Bumped on each bus step: rebuilds the GoogleMap widget alone.
  final ValueNotifier<int> _busStep = ValueNotifier(0);

  /// Where the bus marker is on the native map right now.
  LatLng? _shownBus;
  double _shownHeading = 0;

  static const _minGlide = Duration(milliseconds: 400);
  static const _maxGlide = Duration(seconds: 6);

  /// The bus turns to its new heading this fast, whatever the glide length.
  static const _turnTime = Duration(milliseconds: 600);

  LatLng? _from;
  LatLng? _to;

  /// Metres along the route of [_from] / [_to] when they are on the road.
  double? _fromAlong;
  double? _toAlong;

  /// The current glide follows the road (both ends on it, moving forward).
  bool _roadGlide = false;

  /// What the map shows, refreshed when the camera stops moving.
  LatLngBounds? _region;
  bool _regionStale = true;
  double _mapHeight = 0;

  /// The camera recentres when the bus is within this share of an edge.
  static const _edgeMargin = .18;
  double _fromHeading = 0;
  double _toHeading = 0;
  DateTime? _lastFixAt;
  double _zoom = 14;
  bool _follow = true;
  bool _initialFitDone = false;
  bool _mapReady = false;

  /// The camera is flying in to the bus: per-frame follow waits for it.
  bool _flying = false;

  /// The whole route stays in view this long before the camera flies in
  /// to the bus, so the driver sees where the trip goes.
  DateTime? _overviewUntil;
  static const _overviewHold = Duration(milliseconds: 2500);

  /// Street-level zoom while following the bus.
  static const _followZoom = 16.5;
  bool _reduceMotion = false;

  BitmapDescriptor? _busIcon;
  final Map<int, BitmapDescriptor> _stopIcons = {};

  // Route lines can hold thousands of points: build them only when the
  // route or progress changes, not on every animation frame.
  Set<Polyline>? _polylineCache;
  DateTime _polylinesBuiltAt = DateTime.fromMillisecondsSinceEpoch(0);
  static const _polylineRefresh = Duration(seconds: 3);
  ColorScheme? _polylineScheme;
  Set<Marker>? _stopMarkerCache;

  @override
  void initState() {
    super.initState();
    _to = _shownBus = _vm.bus;
    _toAlong = _vm.busAlong;
    _toHeading = _shownHeading = _vm.heading;
    _vm.addListener(_onViewModel);
    _vm.loadRoute();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = Motion.reduce(context);
    _tickersEnabled = TickerMode.valuesOf(context).enabled;
    _loadIcons(MediaQuery.devicePixelRatioOf(context));
  }

  Future<void> _loadIcons(double dpr) async {
    final bus = await MapMarkerIcons.bus(pixelRatio: dpr);
    final stops = _vm.stops;
    final icons = <int, BitmapDescriptor>{};
    for (var i = 0; i < stops.length; i++) {
      icons[i] = await MapMarkerIcons.stop(
        number: i + 1,
        color: _stopColor(i, stops.length),
        pixelRatio: dpr,
      );
    }
    if (!mounted) return;
    setState(() {
      _busIcon = bus;
      _stopIcons
        ..clear()
        ..addAll(icons);
      _stopMarkerCache = null;
    });
  }

  static Color _stopColor(int i, int count) => i == 0
      ? AppColors.success
      : i == count - 1
      ? AppColors.danger
      : AppColors.primary;

  void _onGlideTick() {
    if (mounted) _pushBus();
  }

  /// Sends the bus position (and the follow camera, in the same step so the
  /// bus stays put on screen) to the native map, if it visibly changed.
  void _pushBus() {
    final bus = _currentBus;
    if (bus == null || !_visible) return;
    final heading = _currentHeading;
    final shown = _shownBus;
    final turn = ((heading - _shownHeading + 540) % 360 - 180).abs();
    if (shown != null &&
        TripMapViewModel.metresBetween(shown, bus) < _minPushMetres &&
        turn < _minPushDegrees) {
      return;
    }
    _shownBus = bus;
    _shownHeading = heading;
    _busStep.value++;
    _keepBusInView(bus);
  }

  /// Glides the camera to the bus once it nears the edge of the screen.
  /// The camera does not move otherwise, so the bus visibly drives.
  void _keepBusInView(LatLng bus) {
    if (!_follow || _flying || _holdingOverview || _controller == null) return;
    final region = _region;
    if (region == null || _regionStale || _inComfortZone(region, bus)) return;
    _flying = true;
    _regionStale = true;
    final target = _aheadOf(bus, _currentHeading, region);
    _camera(
      (c) => c.animateCamera(
        CameraUpdate.newLatLng(target),
        duration: _reduceMotion ? Duration.zero : 1200.ms,
      ),
    ).whenComplete(() => _flying = false);
  }

  bool _inComfortZone(LatLngBounds r, LatLng p) {
    final latSpan = r.northeast.latitude - r.southwest.latitude;
    final lngSpan = r.northeast.longitude - r.southwest.longitude;
    if (latSpan <= 0 || lngSpan <= 0) return true;
    // The bottom of the map is covered by the sheet / padding.
    final covered = _mapHeight > 0
        ? (widget.bottomPadding / _mapHeight).clamp(0.0, .5)
        : 0.0;
    return p.latitude >
            r.southwest.latitude + latSpan * (_edgeMargin + covered) &&
        p.latitude < r.northeast.latitude - latSpan * _edgeMargin &&
        p.longitude > r.southwest.longitude + lngSpan * _edgeMargin &&
        p.longitude < r.northeast.longitude - lngSpan * _edgeMargin;
  }

  /// A camera target a little ahead of the bus, so more of the road it is
  /// driving to is on screen.
  static LatLng _aheadOf(LatLng bus, double heading, LatLngBounds r) {
    final latSpan = r.northeast.latitude - r.southwest.latitude;
    final lngSpan =
        (r.northeast.longitude - r.southwest.longitude) *
        math.cos(bus.latitude * math.pi / 180);
    final shift = .2 * math.min(latSpan, lngSpan); // degrees of latitude
    final h = heading * math.pi / 180;
    return LatLng(
      bus.latitude + math.cos(h) * shift,
      bus.longitude +
          math.sin(h) * shift / math.cos(bus.latitude * math.pi / 180),
    );
  }

  Future<void> _refreshRegion() async {
    final controller = _controller;
    if (controller == null || !mounted) return;
    try {
      _region = await controller.getVisibleRegion();
      _regionStale = false;
      final bus = _shownBus;
      if (bus != null && !_flying) _keepBusInView(bus);
    } on StateError {
      // Map disposed meanwhile.
    } on PlatformException catch (e) {
      debugPrint('Visible region failed: $e');
    }
  }

  bool get _holdingOverview {
    final until = _overviewUntil;
    return until != null && DateTime.now().isBefore(until);
  }

  /// Brings the camera to the bus: a short flight when it is far away or
  /// zoomed out, then per-frame follow takes over.
  Future<void> _followCamera(LatLng target) async {
    if (_controller == null || _holdingOverview) return;
    final zoomedOut = _zoom < _followZoom - 1;
    _flying = true;
    _regionStale = true;
    await _camera(
      (c) => c.animateCamera(
        CameraUpdate.newLatLngZoom(target, zoomedOut ? _followZoom : _zoom),
        duration: _reduceMotion ? Duration.zero : 900.ms,
      ),
    );
    _flying = false;
  }

  void _onViewModel() {
    final next = _vm.bus;
    if (next != null && next != _to) {
      _moveBusTo(next, _vm.heading, _vm.busAlong);
    }
    // Route lines hold thousands of points and are re-sent whole to the
    // native map: refresh them when the bus settles, or at most every few
    // seconds while it keeps rolling (back-to-back glides never settle).
    final now = DateTime.now();
    if (!_glide.isAnimating ||
        now.difference(_polylinesBuiltAt) > _polylineRefresh) {
      _polylineCache = null;
    }
    if (!_initialFitDone && _vm.route != null) _fitOverview();
    setState(() {});
  }

  void _moveBusTo(LatLng next, double heading, double? along) {
    final now = DateTime.now();
    final sinceLastFix = _lastFixAt == null
        ? null
        : now.difference(_lastFixAt!);
    _lastFixAt = now;

    final current = _currentBus;
    _fromAlong = _currentAlong;
    _from = current ?? next;
    _fromHeading = _currentHeading;
    _to = next;
    _toHeading = heading;
    _toAlong = along;
    final fromAlong = _fromAlong;
    // Along the road only while moving forward by about the straight
    // distance; anything else (detour, U-turn, re-match) glides straight.
    _roadGlide =
        fromAlong != null &&
        along != null &&
        along >= fromAlong &&
        along - fromAlong <=
            TripMapViewModel.metresBetween(_from!, next) * 2 + 80;

    final jump =
        current == null ||
        sinceLastFix == null ||
        _reduceMotion ||
        TripMapViewModel.metresBetween(current, next) > _teleportMetres;
    if (jump) {
      _glide.stop();
      _pushBus();
      // First fix: fly in to the bus. Later jumps recentre if needed.
      if (_follow && current == null) _followCamera(next);
      return;
    }
    final duration = Duration(
      milliseconds: sinceLastFix.inMilliseconds.clamp(
        _minGlide.inMilliseconds,
        _maxGlide.inMilliseconds,
      ),
    );
    _glide.start(duration);
  }

  /// Metres along the route of the bus as drawn right now, if on the road.
  double? get _currentAlong {
    final to = _toAlong;
    if (!_glide.isAnimating) return to;
    final from = _fromAlong;
    if (!_roadGlide || from == null || to == null) return null;
    return from + (to - from) * _glide.value;
  }

  LatLng? get _currentBus {
    final from = _from, to = _to;
    if (to == null) return null;
    if (from == null || !_glide.isAnimating) return to;
    final along = _roadGlide ? _currentAlong : null;
    if (along != null) return _vm.pointAt(along); // follows the road
    // Linear: consecutive glides join at a steady speed, no pulsing.
    final t = _glide.value;
    return LatLng(
      from.latitude + (to.latitude - from.latitude) * t,
      from.longitude + (to.longitude - from.longitude) * t,
    );
  }

  double get _currentHeading {
    if (!_glide.isAnimating) return _toHeading;
    final along = _roadGlide ? _currentAlong : null;
    if (along != null) return _vm.headingAt(along); // turns with the road
    // Rotate the short way round, and finish turning early in the glide.
    final delta = (_toHeading - _fromHeading + 540) % 360 - 180;
    final glideMs = _glide.duration.inMilliseconds;
    final turn = (_glide.value * glideMs / _turnTime.inMilliseconds).clamp(
      0.0,
      1.0,
    );
    final t = Curves.easeOutCubic.transform(turn);
    return (_fromHeading + delta * t + 360) % 360;
  }

  /// Runs a camera call, ignoring it once the map is gone: the controller
  /// throws if used after its map widget is disposed (e.g. full-screen
  /// map closed mid-animation).
  Future<void> _camera(
    Future<void> Function(GoogleMapController controller) action,
  ) async {
    final controller = _controller;
    if (controller == null || !mounted) return;
    try {
      await action(controller);
    } on StateError {
      // Map disposed while the call was in flight.
    } on PlatformException catch (e) {
      debugPrint('Map camera call failed: $e');
    }
  }

  Future<void> _fitOverview() async {
    final points = _vm.overviewPoints;
    if (_controller == null || points.isEmpty) return;
    _initialFitDone = true;
    if (_follow) {
      _overviewUntil = DateTime.now().add(_overviewHold);
      // After the hold, fly in to the bus even if no new fix arrives
      // (a bus waiting at its first stop).
      Future<void>.delayed(_overviewHold + 50.ms, () {
        final bus = _currentBus;
        if (mounted && _follow && bus != null) _followCamera(bus);
      });
    }
    if (points.length == 1) {
      await _camera(
        (c) => c.animateCamera(CameraUpdate.newLatLngZoom(points.first, 15)),
      );
      return;
    }
    await _camera(
      (c) => c.animateCamera(CameraUpdate.newLatLngBounds(_bounds(points), 48)),
    );
  }

  Future<void> _recenter() async {
    setState(() => _follow = true);
    _overviewUntil = null;
    final bus = _currentBus ?? _vm.bus;
    if (bus != null) {
      _flying = true;
      _regionStale = true;
      await _camera(
        (c) => c.animateCamera(CameraUpdate.newLatLngZoom(bus, _followZoom)),
      );
      _flying = false;
    } else {
      await _fitOverview();
    }
  }

  void _onMapCreated(GoogleMapController controller) {
    _controller = controller;
    if (_vm.route != null || _vm.stops.length < 2) {
      _fitOverview();
    } else if (_follow && _currentBus != null) {
      // GPS arrived before the map: centre on the bus now.
      _followCamera(_currentBus!);
    }
    // Give the first tiles a moment before the cover fades away, so the
    // driver never sees an empty grey map.
    Future<void>.delayed(const Duration(milliseconds: 350), () {
      if (mounted) setState(() => _mapReady = true);
    });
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
    _busStep.dispose();
    _glide.stop();
    _controller?.dispose();
    _controller = null;
    super.dispose();
  }

  Set<Polyline> _polylines(ColorScheme scheme) {
    final cached = _polylineCache;
    if (cached != null && identical(_polylineScheme, scheme)) return cached;
    _polylineScheme = scheme;
    _polylinesBuiltAt = DateTime.now();
    return _polylineCache = _buildPolylines(scheme);
  }

  Set<Polyline> _buildPolylines(ColorScheme scheme) {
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

  Set<Marker> _stopMarkers() {
    final cached = _stopMarkerCache;
    if (cached != null) return cached;
    final stops = _vm.stops;
    return _stopMarkerCache = {
      for (var i = 0; i < stops.length; i++)
        Marker(
          markerId: MarkerId('stop-${stops[i].id}-$i'),
          position: LatLng(stops[i].latitude!, stops[i].longitude!),
          icon: _stopIcons[i] ?? BitmapDescriptor.defaultMarker,
          anchor: const Offset(.5, .5),
          infoWindow: InfoWindow(title: '${i + 1}. ${stops[i].name}'),
          zIndexInt: 3,
        ),
    };
  }

  Set<Marker> _markers() {
    // The last pushed position, not the live one: rebuilds for any other
    // reason must not send the native map an extra marker update.
    final bus = _shownBus;
    return {
      ..._stopMarkers(),
      if (bus != null && _busIcon != null)
        Marker(
          markerId: const MarkerId('bus'),
          position: bus,
          icon: _busIcon!,
          anchor: const Offset(.5, .5),
          flat: true,
          rotation: _shownHeading,
          zIndexInt: 10,
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<TripMapViewModel>();
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final initial =
        vm.bus ??
        (vm.stopPoints.isNotEmpty
            ? vm.stopPoints.first
            : const LatLng(23.7808, 90.4093));

    return LayoutBuilder(
      builder: (context, constraints) {
        _mapHeight = constraints.maxHeight.isFinite ? constraints.maxHeight : 0;
        return _buildStack(context, vm, l10n, scheme, isDark, initial);
      },
    );
  }

  Widget _buildStack(
    BuildContext context,
    TripMapViewModel vm,
    AppLocalizations l10n,
    ColorScheme scheme,
    bool isDark,
    LatLng initial,
  ) {
    return Stack(
      children: [
        Listener(
          // Any touch on the map stops auto-follow.
          onPointerDown: (_) {
            if (_follow) setState(() => _follow = false);
          },
          // Only the map listens to bus steps: the buttons and overlays
          // around it do not rebuild several times a second.
          child: ValueListenableBuilder<int>(
            valueListenable: _busStep,
            builder: (context, _, _) => GoogleMap(
              initialCameraPosition: CameraPosition(target: initial, zoom: 14),
              style: isDark ? MapStyles.dark : MapStyles.light,
              padding: EdgeInsets.only(bottom: widget.bottomPadding),
              onMapCreated: _onMapCreated,
              onCameraMove: (position) => _zoom = position.zoom,
              onCameraMoveStarted: () => _regionStale = true,
              onCameraIdle: _refreshRegion,
              polylines: _polylines(scheme),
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
        ),
        // Covers the platform view's grey first frames, then fades away.
        Positioned.fill(
          child: IgnorePointer(
            ignoring: _mapReady,
            child: AnimatedOpacity(
              opacity: _mapReady ? 0 : 1,
              duration: _reduceMotion ? Duration.zero : 450.ms,
              curve: Curves.easeOut,
              child: ColoredBox(
                color: scheme.surfaceContainer,
                child: Padding(
                  padding: EdgeInsets.only(bottom: widget.bottomPadding),
                  child: Center(
                    child: Icon(
                      Icons.map_outlined,
                      size: 40,
                      color: scheme.onSurfaceVariant.withValues(alpha: .5),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: AnimatedSwitcher(
            duration: Motion.medium,
            child: vm.routeLoading
                ? const LinearProgressIndicator(minHeight: 3)
                : const SizedBox(height: 3),
          ),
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

/// A glide from 0 to 1 over [duration], stepped every [step] by a timer.
class _Glide {
  _Glide({required this.step, required this.onTick, required this.onDone});

  final Duration step;
  final VoidCallback onTick;
  final VoidCallback onDone;

  final Stopwatch _clock = Stopwatch();
  Timer? _timer;
  Duration duration = Duration.zero;

  bool get isAnimating => _timer != null;

  double get value {
    if (!isAnimating || duration == Duration.zero) return 1;
    return (_clock.elapsedMicroseconds / duration.inMicroseconds).clamp(0, 1);
  }

  void start(Duration length) {
    stop();
    duration = length;
    _clock
      ..reset()
      ..start();
    _timer = Timer.periodic(step, (_) {
      if (_clock.elapsed >= duration) {
        stop();
        onDone();
      } else {
        onTick();
      }
    });
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
    _clock.stop();
  }
}
