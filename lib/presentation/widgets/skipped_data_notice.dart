import 'package:material_ui/material_ui.dart';

/// Warns that invalid connections were left out, because one of them could
/// have been part of a cheaper route.
class SkippedDataNotice extends StatelessWidget {
  const SkippedDataNotice({super.key, required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final skipped = count == 1
        ? '1 connection had invalid data and was left out.'
        : '$count connections had invalid data and were left out.';
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.tertiaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 10,
          children: [
            Icon(
              Icons.info_outline,
              size: 20,
              color: colors.onTertiaryContainer,
            ),
            Expanded(
              child: Text(
                '$skipped A cheaper route may be missing.',
                style: TextStyle(color: colors.onTertiaryContainer),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
