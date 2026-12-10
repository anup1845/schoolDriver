import 'package:flutter/widgets.dart';

import '../../data/models/route_student.dart';
import '../../data/models/trip_type.dart';
import '../../l10n/generated/app_localizations.dart';
import '../network/app_exception.dart';

extension L10nContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
  String get localeName => AppLocalizations.of(this).localeName;
}

extension AppExceptionText on AppException {
  /// Server texts are shown as sent; local failures use translated text.
  String describe(AppLocalizations l10n) => switch (this) {
    NetworkException() => l10n.errorNetwork,
    UnauthorizedException() => l10n.errorSessionExpired,
    ForbiddenException() => l10n.errorAccessDenied,
    final ValidationException e => e.firstError ?? l10n.errorUnknown,
    BusinessException(:final message) => message ?? l10n.errorUnknown,
    ServerException() => l10n.errorServer,
    ParseException() || UnknownException() => l10n.errorUnknown,
  };
}

extension TripTypeText on TripType {
  String label(AppLocalizations l10n) =>
      this == TripType.pickup ? l10n.pickup : l10n.drop;

  String tripLabel(AppLocalizations l10n) =>
      this == TripType.pickup ? l10n.pickupTrip : l10n.dropTrip;
}

extension StudentActionText on StudentAction {
  String label(AppLocalizations l10n) => switch (this) {
    StudentAction.checkIn => l10n.checkIn,
    StudentAction.checkOut => l10n.checkOut,
    StudentAction.absent => l10n.absent,
  };

  /// "Check in all (3)" / "Check out all (3)".
  String allLabel(AppLocalizations l10n, int count) => switch (this) {
    StudentAction.checkIn => l10n.checkInAll(count),
    _ => l10n.checkOutAll(count),
  };
}

extension BoardingStatusText on BoardingStatus {
  /// A checked-out student "reached school" on a pickup and was "dropped
  /// off" on a drop.
  String label(AppLocalizations l10n, TripType type) => switch (this) {
    BoardingStatus.none => l10n.statusPending,
    BoardingStatus.checkedIn => l10n.statusOnBus,
    BoardingStatus.checkedOut =>
      type == TripType.pickup ? l10n.statusAtSchool : l10n.statusDroppedOff,
    BoardingStatus.absent => l10n.absent,
  };
}

extension TripStatusText on TripStatus {
  String label(AppLocalizations l10n) => switch (this) {
    TripStatus.pending => l10n.statusPending,
    TripStatus.running => l10n.statusRunning,
    TripStatus.completed => l10n.statusCompleted,
  };
}
