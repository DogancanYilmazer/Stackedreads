import 'package:flutter/material.dart';

class GlassPanel extends StatelessWidget {
  const GlassPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.margin,
    this.onTap,
  });

  final Widget child;
  final EdgeInsets padding;
  final EdgeInsets? margin;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(8);
    final borderColor = isDark
        ? Colors.white.withAlpha((.10 * 255).round())
        : scheme.outlineVariant.withAlpha((.72 * 255).round());
    final background = isDark
        ? scheme.surfaceContainerHighest.withAlpha((.72 * 255).round())
        : scheme.surface;
    final content = Padding(
      padding: margin ?? EdgeInsets.zero,
      child: Material(
        color: background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: borderColor),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );

    return content;
  }
}
