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

class SplashViewModel extends BaseViewModel {
  SplashViewModel(this._session, this._trips);

  final SessionManager _session;
  final TripRepository _trips;

  static const _minimumSplash = Duration(milliseconds: 1600);

  Future<SplashDestination> bootstrap() async {
    final minimum = Future<void>.delayed(_minimumSplash);
    final destination = await _resolve();
    await minimum;
    return destination;
  }

  Future<SplashDestination> _resolve() async {
    await _session.restore();
    if (!_session.isAuthenticated) return const GoToLogin();

    // Guide §4.3: on open, resume a running trip and restart GPS.
    final result = await _trips.getActiveTrip();
    if (!_session.isAuthenticated) return const GoToLogin(); // 401
    return switch (result) {
      Success(data: final trip?) => ResumeTrip(trip),
      _ => const GoToToday(),
    };
  }
}
