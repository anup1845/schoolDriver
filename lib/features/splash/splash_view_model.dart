import '../../core/base/base_view_model.dart';
import '../../core/network/result.dart';
import '../../core/services/session_manager.dart';
import '../../data/models/trip_session.dart';
import '../../data/repositories/trip_repository.dart';

sealed class SplashDestination {
  const SplashDestination();
}

final class GoToLogin extends SplashDestination {
  const GoToLogin();
}

final class GoToToday extends SplashDestination {
  const GoToToday();
}

/// A trip was running when the app was closed or killed: resume it.
final class ResumeTrip extends SplashDestination {
  const ResumeTrip(this.session);
  final TripSession session;
}

/// What startup is doing right now, for the splash progress.
enum SplashStep { session, trips, ready }

class SplashViewModel extends BaseViewModel {
  SplashViewModel(this._session, this._trips);

  final SessionManager _session;
  final TripRepository _trips;

  static const _minimumSplash = Duration(milliseconds: 1600);

  /// Works out where to go. [onStep] hears each stage as it starts, and
  /// [SplashStep.ready] once the destination is known.
  Future<SplashDestination> bootstrap({
    void Function(SplashStep step)? onStep,
  }) async {
    final minimum = Future<void>.delayed(_minimumSplash);
    final destination = await _resolve(onStep);
    await minimum;
    onStep?.call(SplashStep.ready);
    return destination;
  }

  Future<SplashDestination> _resolve(
    void Function(SplashStep step)? onStep,
  ) async {
    onStep?.call(SplashStep.session);
    await _session.restore();
    if (!_session.isAuthenticated) return const GoToLogin();

    onStep?.call(SplashStep.trips);

    // Guide §4.3: on open, resume a running trip and restart GPS.
    final result = await _trips.getActiveTrip();
    if (!_session.isAuthenticated) return const GoToLogin(); // 401
    return switch (result) {
      Success(data: final trip?) => ResumeTrip(trip),
      _ => const GoToToday(),
    };
  }
}
