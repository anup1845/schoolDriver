import 'package:material_ui/material_ui.dart';

/// Circular network photo with an initials fallback.
class AppAvatar extends StatelessWidget {
  const AppAvatar({
    super.key,
    required this.initials,
    this.imageUrl,
    this.radius = 22,
    this.backgroundColor,
    this.foregroundColor,
  });

  final String initials;
  final String? imageUrl;
  final double radius;
  final Color? backgroundColor;
  final Color? foregroundColor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fallback = CircleAvatar(
      radius: radius,
      backgroundColor: backgroundColor ?? scheme.primaryContainer,
      child: Text(
        initials.isEmpty ? '?' : initials,
        style: TextStyle(
          color: foregroundColor ?? scheme.onPrimaryContainer,
          fontWeight: FontWeight.w700,
          fontSize: radius * .7,
        ),
      ),
    );
    final url = imageUrl;
    if (url == null) return fallback;
    return ClipOval(
      child: Image.network(
        url,
        width: radius * 2,
        height: radius * 2,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallback,
        frameBuilder: (context, child, frame, sync) => AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: frame == null && !sync ? fallback : child,
        ),
      ),
    );
  }
}
