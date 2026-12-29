import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../theme/theme_provider.dart';
import '../widgets/brand_logo_mark.dart';
import '../widgets/color_picker_dialog.dart';

/// 外观设置页面（对齐小新题库的外观设置交互与极简层次）
class AppearanceSettingsScreen extends StatelessWidget {
  const AppearanceSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isWide = screenWidth >= 840;
    final horizontalPadding = isWide
        ? 24.0
        : (screenWidth > 720 ? (screenWidth - 720) / 2 : 16.0);

    final preview = _LivePreviewCard(themeProvider: themeProvider);
    final controls = _ControlsColumn(themeProvider: themeProvider);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar.medium(
            title: const Text('外观设置'),
            pinned: true,
            actions: [
              TextButton.icon(
                onPressed: () => _confirmReset(context, themeProvider),
                icon: const Icon(Icons.restart_alt_rounded, size: 18),
                label: const Text('重置'),
              ),
              const SizedBox(width: 4),
            ],
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              horizontalPadding,
              12,
              horizontalPadding,
              32,
            ),
            sliver: SliverToBoxAdapter(
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: isWide ? 1040 : 720),
                  child: isWide
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 5, child: preview),
                            const SizedBox(width: 24),
                            Expanded(flex: 6, child: controls),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            preview,
                            const SizedBox(height: 20),
                            controls,
                          ],
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmReset(
    BuildContext context,
    ThemeProvider themeProvider,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('恢复默认外观'),
        content: const Text('将主题模式、配色、质感、圆角和字体大小恢复为默认设置。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('恢复默认'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await themeProvider.resetToDefaults();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('已恢复默认外观设置')),
        );
      }
    }
  }
}

/// 实时预览卡片
class _LivePreviewCard extends StatelessWidget {
  final ThemeProvider themeProvider;

  const _LivePreviewCard({required this.themeProvider});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final radius = themeProvider.cardRadius;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const BrandLogoMark(size: 44),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Oasis-Next',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        themeProvider.summaryLabel,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '在线',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: colorScheme.onPrimaryContainer,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    colorScheme.primaryContainer,
                    colorScheme.secondaryContainer,
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular((radius - 4).clamp(8, 20)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '钱包余额',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: colorScheme.onPrimaryContainer
                                .withValues(alpha: 0.78),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '¥ 128.50',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: colorScheme.onPrimaryContainer,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                  FilledButton(
                    onPressed: () {},
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(76, 40),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                    ),
                    child: const Text('启动'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _MiniChip(
                  icon: Icons.layers_outlined,
                  label: themeProvider.surfaceStyle.label,
                ),
                const SizedBox(width: 8),
                _MiniChip(
                  icon: Icons.rounded_corner_rounded,
                  label: '${themeProvider.cardRadius.toInt()}dp',
                ),
                const SizedBox(width: 8),
                _MiniChip(
                  icon: Icons.text_fields_rounded,
                  label: '${(themeProvider.fontScale * 100).round()}%',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _MiniChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: colorScheme.onSurfaceVariant),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: colorScheme.onSurfaceVariant,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _ControlsColumn extends StatelessWidget {
  final ThemeProvider themeProvider;

  const _ControlsColumn({required this.themeProvider});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final currentArgb = themeProvider.effectiveSeedColor.toARGB32();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 主题模式
        _GroupTitle('主题模式'),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _ModeCard(
                icon: Icons.light_mode_rounded,
                label: '浅色',
                selected: themeProvider.themeMode == ThemeMode.light,
                onTap: () => themeProvider.setThemeMode(ThemeMode.light),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _ModeCard(
                icon: Icons.dark_mode_rounded,
                label: '深色',
                selected: themeProvider.themeMode == ThemeMode.dark,
                onTap: () => themeProvider.setThemeMode(ThemeMode.dark),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _ModeCard(
                icon: Icons.brightness_auto_rounded,
                label: '跟随系统',
                selected: themeProvider.themeMode == ThemeMode.system,
                onTap: () => themeProvider.setThemeMode(ThemeMode.system),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Card(
          child: SwitchListTile(
            secondary: Icon(Icons.contrast_rounded, color: colorScheme.primary),
            title: const Text('纯黑深色'),
            subtitle: const Text('OLED 屏幕省电深黑背景'),
            value: themeProvider.amoledDark,
            onChanged: themeProvider.setAmoledDark,
          ),
        ),
        const SizedBox(height: 20),

        // 配色方案
        _GroupTitle('配色方案'),
        const SizedBox(height: 8),
        Card(
          child: Column(
            children: [
              SwitchListTile(
                secondary:
                    Icon(Icons.auto_awesome_rounded, color: colorScheme.primary),
                title: const Text('莫奈取色'),
                subtitle: const Text('跟随系统壁纸动态生成'),
                value: themeProvider.useDynamicColor,
                onChanged: themeProvider.setDynamicColor,
              ),
              const Divider(height: 1, indent: 16, endIndent: 16),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                child: Wrap(
                  spacing: 12,
                  runSpacing: 14,
                  children: ThemeProvider.presets.map((preset) {
                    final selected = !themeProvider.useDynamicColor &&
                        currentArgb == preset.color.toARGB32();
                    return _ColorSwatchTile(
                      preset: preset,
                      selected: selected,
                      onTap: () => themeProvider.setSeedColor(preset.color),
                    );
                  }).toList(),
                ),
              ),
              const Divider(height: 1, indent: 16, endIndent: 16),
              ListTile(
                leading:
                    Icon(Icons.colorize_rounded, color: colorScheme.primary),
                title: const Text('自定义色值'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: themeProvider.effectiveSeedColor,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: colorScheme.outlineVariant,
                          width: 1.5,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(Icons.chevron_right_rounded),
                  ],
                ),
                onTap: () async {
                  final color = await showColorPickerDialog(
                    context,
                    initialColor: themeProvider.effectiveSeedColor,
                  );
                  if (color != null) {
                    themeProvider.setSeedColor(color);
                  }
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // 界面质感与圆角
        _GroupTitle('界面质感'),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<SurfaceStyle>(
                    showSelectedIcon: false,
                    segments: SurfaceStyle.values
                        .map(
                          (style) => ButtonSegment<SurfaceStyle>(
                            value: style,
                            label: Text(style.label),
                          ),
                        )
                        .toList(),
                    selected: {themeProvider.surfaceStyle},
                    onSelectionChanged: (sel) =>
                        themeProvider.setSurfaceStyle(sel.first),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Icon(Icons.rounded_corner_rounded,
                        size: 18, color: colorScheme.primary),
                    const SizedBox(width: 8),
                    Text('卡片圆角', style: theme.textTheme.bodyMedium),
                    const Spacer(),
                    Text(
                      '${themeProvider.cardRadius.toInt()} dp',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: colorScheme.primary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<double>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(value: 12.0, label: Text('紧凑')),
                      ButtonSegment(value: 18.0, label: Text('标准')),
                      ButtonSegment(value: 24.0, label: Text('圆润')),
                    ],
                    selected: {themeProvider.cardRadius},
                    onSelectionChanged: (sel) =>
                        themeProvider.setCardRadius(sel.first),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),

        // 字体大小
        _GroupTitle('字体大小'),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Column(
              children: [
                Row(
                  children: [
                    Icon(Icons.text_fields_rounded,
                        size: 20, color: colorScheme.primary),
                    const SizedBox(width: 10),
                    const Text('全局缩放'),
                    const Spacer(),
                    Text(
                      '${(themeProvider.fontScale * 100).round()}%',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: colorScheme.primary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Text('A', style: TextStyle(fontSize: 13)),
                    Expanded(
                      child: Slider(
                        value: themeProvider.fontScale,
                        min: ThemeProvider.minFontScale,
                        max: ThemeProvider.maxFontScale,
                        divisions: 9,
                        label: '${(themeProvider.fontScale * 100).round()}%',
                        onChanged: themeProvider.setFontScale,
                      ),
                    ),
                    const Text('A',
                        style: TextStyle(
                            fontSize: 20, fontWeight: FontWeight.w600)),
                  ],
                ),
                if ((themeProvider.fontScale - 1.0).abs() > 0.01)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => themeProvider.setFontScale(1.0),
                      child: const Text('恢复 100%'),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _GroupTitle extends StatelessWidget {
  final String text;
  const _GroupTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 6),
      child: Text(
        text,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.3,
            ),
      ),
    );
  }
}

class _ModeCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ModeCard({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Semantics(
      selected: selected,
      button: true,
      label: '$label主题',
      child: Material(
        color: selected ? colorScheme.primaryContainer : theme.cardTheme.color,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: selected
                ? colorScheme.primary
                : colorScheme.outlineVariant.withValues(alpha: 0.65),
            width: selected ? 1.8 : 0.9,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
            child: Column(
              children: [
                Icon(
                  icon,
                  color: selected
                      ? colorScheme.onPrimaryContainer
                      : colorScheme.onSurfaceVariant,
                  size: 24,
                ),
                const SizedBox(height: 6),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected
                        ? colorScheme.onPrimaryContainer
                        : colorScheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ColorSwatchTile extends StatelessWidget {
  final ThemePreset preset;
  final bool selected;
  final VoidCallback onTap;

  const _ColorSwatchTile({
    required this.preset,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final checkColor =
        preset.color.computeLuminance() > 0.5 ? Colors.black87 : Colors.white;

    return Semantics(
      label: preset.name,
      selected: selected,
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          width: 60,
          child: Column(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: preset.color,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected
                        ? colorScheme.onSurface
                        : Colors.black.withValues(alpha: 0.08),
                    width: selected ? 2.5 : 1,
                  ),
                  boxShadow: selected
                      ? [
                          BoxShadow(
                            color: preset.color.withValues(alpha: 0.4),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: selected
                    ? Icon(Icons.check_rounded, color: checkColor, size: 20)
                    : null,
              ),
              const SizedBox(height: 6),
              Text(
                preset.name,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected
                      ? colorScheme.onSurface
                      : colorScheme.onSurfaceVariant,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
