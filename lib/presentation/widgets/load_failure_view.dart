import 'package:material_ui/material_ui.dart';

import '../../domain/repositories/trip_data_failure.dart';
import 'status_message.dart';

/// Explains why connections could not be loaded and offers to try again.
class LoadFailureView extends StatelessWidget {
  const LoadFailureView({
    super.key,
    required this.failure,
    required this.onRetry,
  });

  final TripDataFailure failure;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final (icon, title, message) = switch (failure) {
      UnreachableFailure() => (
        Icons.cloud_off_outlined,
        'Can’t reach the flight service',
        'Check your connection and that the service is running, '
            'then try again.',
      ),
      TimeoutFailure() => (
        Icons.hourglass_bottom,
        'The flight service is taking too long',
        'Try again in a moment.',
      ),
      ServerFailure(:final statusCode) => (
        Icons.cloud_off_outlined,
        'The flight service has a problem',
        'It answered with error $statusCode. Try again in a moment.',
      ),
      InvalidDataFailure() => (
        Icons.report_gmailerrorred,
        'The flight data is invalid',
        'The flight service sent data that can’t be used, '
            'so routes can’t be searched.',
      ),
    };
    return StatusMessage(
      icon: icon,
      title: title,
      message: message,
      actionLabel: 'Try again',
      onAction: onRetry,
    );
  }
}
