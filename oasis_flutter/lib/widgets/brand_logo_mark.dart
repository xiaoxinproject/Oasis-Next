import 'package:flutter/material.dart';

/// Oasis-Next 品牌图标组件（无内边缝隙的锐利圆角裁切）
class BrandLogoMark extends StatelessWidget {
  final double size;
  final double borderRadius;
  final bool showBorder;

  const BrandLogoMark({
    super.key,
    this.size = 64,
    double? borderRadius,
    this.showBorder = true,
  }) : borderRadius = borderRadius ?? (size * 0.24);

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        border: showBorder
            ? Border.all(
                color: colorScheme.outlineVariant.withValues(alpha: 0.45),
                width: 1,
              )
            : null,
        boxShadow: [
          BoxShadow(
            color: colorScheme.primary.withValues(alpha: 0.18),
            blurRadius: size * 0.22,
            offset: Offset(0, size * 0.08),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(
          showBorder ? (borderRadius - 1).clamp(0, borderRadius) : borderRadius,
        ),
        child: Image.asset(
          'assets/images/app_icon.png',
          width: size,
          height: size,
          fit: BoxFit.cover,
          filterQuality: FilterQuality.medium,
          errorBuilder: (_, __, ___) => Container(
            color: colorScheme.primary,
            child: Icon(
              Icons.water_drop_rounded,
              color: Colors.white,
              size: size * 0.56,
            ),
          ),
        ),
      ),
    );
  }
}
