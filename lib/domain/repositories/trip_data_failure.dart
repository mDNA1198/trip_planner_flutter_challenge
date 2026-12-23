/// Why trip data could not be loaded.
///
/// It belongs to the domain because it is part of what a repository promises:
/// the UI can explain each case without knowing about HTTP or JSON. The class
/// is sealed so that handling every case is checked by the compiler.
sealed class TripDataFailure implements Exception {
  const TripDataFailure(this.details);

  /// Technical explanation for logs, not text for the user.
  final String details;

  @override
  String toString() => '$runtimeType: $details';
}

/// No response arrived: no network, a wrong address or a stopped server.
class UnreachableFailure extends TripDataFailure {
  const UnreachableFailure(super.details);
}

/// The server took too long to answer.
class TimeoutFailure extends TripDataFailure {
  const TimeoutFailure(super.details);
}

/// The server answered, but reported a problem instead of sending the data.
class ServerFailure extends TripDataFailure {
  const ServerFailure(super.details);
}

/// The response as a whole could not be understood, or held no valid record.
/// Single invalid records are skipped and counted instead.
class InvalidDataFailure extends TripDataFailure {
  const InvalidDataFailure(super.details);
}
