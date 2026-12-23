import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

/// A city's picture, or a placeholder while it loads and if it is missing or
/// cannot be shown.
class CityImage extends StatelessWidget {
  const CityImage({super.key, required this.url});

  final Uri? url;

  @override
  Widget build(BuildContext context) {
    final url = this.url;
    if (url == null) return const _Placeholder();
    return SvgPicture.network(
      url.toString(),
      fit: BoxFit.cover,
      // The city's name is next to the picture, so reading it aloud as well
      // would only repeat it.
      excludeFromSemantics: true,
      placeholderBuilder: (_) => const _Placeholder(),
      errorBuilder: (_, _, _) => const _Placeholder(),
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ColoredBox(
      color: colors.tertiaryContainer,
      child: Center(
        child: Icon(Icons.location_city, size: 44, color: colors.primary),
      ),
    );
  }
}
