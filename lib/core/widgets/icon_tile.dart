import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Rounded square that holds an icon, used as a leading visual in lists,
/// info rows and empty states.
class IconTile extends StatelessWidget {
  const IconTile({
    super.key,
    required this.icon,
    this.size = 44,
    this.color,
    this.background,
  });

  final IconData icon;
  final double size;
  final Color? color;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fg = color ?? scheme.primary;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background ?? fg.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(
          size >= 64 ? AppSpacing.radiusLg + 4 : AppSpacing.radiusMd - 2,
        ),
      ),
      child: Icon(icon, color: fg, size: size * 0.5),
    );
  }
}
