import 'package:material_ui/material_ui.dart';

/// Fades its child in once. Give it another key to do so again.
///
/// There is no fade out on purpose: what was shown before is outdated and must
/// not stay visible next to newly chosen cities.
class FadeIn extends StatelessWidget {
  const FadeIn({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder(
      tween: Tween(begin: 0.0, end: 1.0),
      // Without a duration, the first frame already shows the end.
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 250),
      curve: Curves.easeOut,
      builder: (_, opacity, child) => Opacity(opacity: opacity, child: child),
      child: child,
    );
  }
}
