import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/widget_service.dart';

/// 卡片与表面质感风格（参考小新题库外观设置）
enum SurfaceStyle {
  soft('soft', '柔和', '微层次柔和底色'),
  outlined('outlined', '描边', '清晰细线轮廓'),
  glass('glass', '玻璃', '轻通透高光质感');

  final String key;
  final String label;
  final String desc;
  const SurfaceStyle(this.key, this.label, this.desc);

  static SurfaceStyle fromKey(String? key) {
    return SurfaceStyle.values.firstWhere(
      (e) => e.key == key,
      orElse: () => SurfaceStyle.soft,
    );
  }
}

/// 预设主题色方案
class ThemePreset {
  final String id;
  final String name;
  final Color color;

  const ThemePreset({
    required this.id,
    required this.name,
    required this.color,
  });
}

/// Oasis-Next 外观主题管理（对齐小新题库外观设置体验）
/// 支持：主题模式、OLED 纯黑、莫奈取色、8 组预设色与自定义 HEX、
/// 界面质感、卡片圆角、全局字体缩放。
class ThemeProvider extends ChangeNotifier {
  static const Color defaultSeedColor = Color(0xFF0284C7);
  static const double defaultFontScale = 1.0;
  static const double defaultCardRadius = 18.0;
  static const double minFontScale = 0.85;
  static const double maxFontScale = 1.30;

  static const List<ThemePreset> presets = [
    ThemePreset(id: 'ocean', name: '海洋蓝', color: Color(0xFF0284C7)),
    ThemePreset(id: 'teal', name: '翡翠青', color: Color(0xFF0D9488)),
    ThemePreset(id: 'indigo', name: '星夜靛', color: Color(0xFF4F46E5)),
    ThemePreset(id: 'emerald', name: '薄荷绿', color: Color(0xFF10B981)),
    ThemePreset(id: 'coral', name: '珊瑚橙', color: Color(0xFFF97316)),
    ThemePreset(id: 'violet', name: '暮光紫', color: Color(0xFF7C3AED)),
    ThemePreset(id: 'rose', name: '玫瑰粉', color: Color(0xFFE11D48)),
    ThemePreset(id: 'slate', name: '石墨灰', color: Color(0xFF475569)),
  ];

  static const List<double> radiusOptions = [12.0, 18.0, 24.0];

  SharedPreferences? _prefs;
  ThemeMode _themeMode = ThemeMode.system;
  bool _useDynamicColor = false;
  bool _amoledDark = false;
  Color? _seedColor = defaultSeedColor;
  SurfaceStyle _surfaceStyle = SurfaceStyle.soft;
  double _cardRadius = defaultCardRadius;
  double _fontScale = defaultFontScale;
  ColorScheme? _dynamicLightColorScheme;
  ColorScheme? _dynamicDarkColorScheme;

  ThemeProvider() {
    _initPreferences();
  }

  ThemeMode get themeMode => _themeMode;
  bool get useDynamicColor => _useDynamicColor;
  bool get amoledDark => _amoledDark;
  Color? get seedColor => _seedColor;
  Color get effectiveSeedColor => _seedColor ?? defaultSeedColor;
  SurfaceStyle get surfaceStyle => _surfaceStyle;
  double get cardRadius => _cardRadius;
  double get fontScale => _fontScale;
  ColorScheme? get dynamicLightColorScheme => _dynamicLightColorScheme;
  ColorScheme? get dynamicDarkColorScheme => _dynamicDarkColorScheme;

  String get themeModeLabel {
    switch (_themeMode) {
      case ThemeMode.light:
        return '浅色';
      case ThemeMode.dark:
        return '深色';
      case ThemeMode.system:
        return '跟随系统';
    }
  }

  String get activeColorName {
    if (_useDynamicColor) return '莫奈取色';
    final current = effectiveSeedColor.toARGB32();
    for (final p in presets) {
      if (p.color.toARGB32() == current) return p.name;
    }
    return '自定义';
  }

  /// 设置页副标题摘要
  String get summaryLabel => '$themeModeLabel · $activeColorName';

  bool isDynamicColorSchemeSame(ColorScheme? light, ColorScheme? dark) {
    return _dynamicLightColorScheme == light && _dynamicDarkColorScheme == dark;
  }

  Future<void> _initPreferences() async {
    _prefs = await SharedPreferences.getInstance();
    _themeMode = _themeModeFromString(_prefs!.getString('theme_mode') ?? 'system');
    _useDynamicColor = _prefs!.getBool('use_dynamic_color') ?? false;
    _amoledDark = _prefs!.getBool('amoled_dark') ?? false;
    final colorValue = _prefs!.getInt('seed_color');
    _seedColor = colorValue != null ? Color(colorValue) : defaultSeedColor;
    _surfaceStyle = SurfaceStyle.fromKey(_prefs!.getString('surface_style'));
    final savedRadius = _prefs!.getDouble('card_radius');
    if (savedRadius != null && radiusOptions.contains(savedRadius)) {
      _cardRadius = savedRadius;
    }
    final savedScale = _prefs!.getDouble('font_scale');
    if (savedScale != null) {
      _fontScale = savedScale.clamp(minFontScale, maxFontScale);
    }
    notifyListeners();
  }

  Future<SharedPreferences> _ensurePrefs() async {
    return _prefs ??= await SharedPreferences.getInstance();
  }

  Future<void> setThemeMode(ThemeMode themeMode) async {
    if (_themeMode == themeMode) return;
    _themeMode = themeMode;
    notifyListeners();
    final prefs = await _ensurePrefs();
    await prefs.setString('theme_mode', _themeModeToString(themeMode));
    WidgetService.refreshWidgets();
  }

  Future<void> setDynamicColor(bool useDynamic) async {
    if (_useDynamicColor == useDynamic) return;
    _useDynamicColor = useDynamic;
    notifyListeners();
    final prefs = await _ensurePrefs();
    await prefs.setBool('use_dynamic_color', useDynamic);
  }

  Future<void> setAmoledDark(bool enabled) async {
    if (_amoledDark == enabled) return;
    _amoledDark = enabled;
    notifyListeners();
    final prefs = await _ensurePrefs();
    await prefs.setBool('amoled_dark', enabled);
    WidgetService.refreshWidgets();
  }

  Future<void> setSeedColor(Color? color) async {
    _seedColor = color ?? defaultSeedColor;
    _useDynamicColor = false;
    notifyListeners();
    final prefs = await _ensurePrefs();
    await prefs.setInt('seed_color', _seedColor!.toARGB32());
    await prefs.setBool('use_dynamic_color', false);
    WidgetService.refreshWidgets();
  }

  Future<void> setSurfaceStyle(SurfaceStyle style) async {
    if (_surfaceStyle == style) return;
    _surfaceStyle = style;
    notifyListeners();
    final prefs = await _ensurePrefs();
    await prefs.setString('surface_style', style.key);
    WidgetService.refreshWidgets();
  }

  Future<void> setCardRadius(double radius) async {
    final clamped = radius.clamp(8.0, 28.0);
    if (_cardRadius == clamped) return;
    _cardRadius = clamped;
    notifyListeners();
    final prefs = await _ensurePrefs();
    await prefs.setDouble('card_radius', clamped);
    WidgetService.refreshWidgets();
  }

  Future<void> setFontScale(double scale) async {
    final clamped = scale.clamp(minFontScale, maxFontScale);
    if ((_fontScale - clamped).abs() < 0.001) return;
    _fontScale = clamped;
    notifyListeners();
    final prefs = await _ensurePrefs();
    await prefs.setDouble('font_scale', clamped);
  }

  /// 一键恢复默认外观
  Future<void> resetToDefaults() async {
    _themeMode = ThemeMode.system;
    _useDynamicColor = false;
    _amoledDark = false;
    _seedColor = defaultSeedColor;
    _surfaceStyle = SurfaceStyle.soft;
    _cardRadius = defaultCardRadius;
    _fontScale = defaultFontScale;
    notifyListeners();

    final prefs = await _ensurePrefs();
    await prefs.setString('theme_mode', 'system');
    await prefs.setBool('use_dynamic_color', false);
    await prefs.setBool('amoled_dark', false);
    await prefs.setInt('seed_color', defaultSeedColor.toARGB32());
    await prefs.setString('surface_style', SurfaceStyle.soft.key);
    await prefs.setDouble('card_radius', defaultCardRadius);
    await prefs.setDouble('font_scale', defaultFontScale);
  }

  void updateDynamicColorScheme(ColorScheme? light, ColorScheme? dark) {
    if (isDynamicColorSchemeSame(light, dark)) return;
    _dynamicLightColorScheme = light;
    _dynamicDarkColorScheme = dark;
    notifyListeners();
  }

  ThemeData getLightTheme() {
    ColorScheme colorScheme;
    if (_useDynamicColor && _dynamicLightColorScheme != null) {
      colorScheme = _dynamicLightColorScheme!;
    } else {
      colorScheme = ColorScheme.fromSeed(
        seedColor: effectiveSeedColor,
        brightness: Brightness.light,
      );
    }
    return _buildTheme(colorScheme, Brightness.light);
  }

  ThemeData getDarkTheme() {
    ColorScheme colorScheme;
    if (_useDynamicColor && _dynamicDarkColorScheme != null) {
      colorScheme = _dynamicDarkColorScheme!;
    } else {
      colorScheme = ColorScheme.fromSeed(
        seedColor: effectiveSeedColor,
        brightness: Brightness.dark,
      );
    }
    if (_amoledDark) {
      colorScheme = colorScheme.copyWith(
        surface: Colors.black,
        surfaceContainerLowest: Colors.black,
        surfaceContainerLow: const Color(0xFF0A0A0D),
        surfaceContainer: const Color(0xFF121216),
        surfaceContainerHigh: const Color(0xFF18181E),
        surfaceContainerHighest: const Color(0xFF1F1F27),
      );
    }
    return _buildTheme(colorScheme, Brightness.dark);
  }

  ThemeData _buildTheme(ColorScheme colorScheme, Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final scaffoldBg = isDark
        ? (_amoledDark ? Colors.black : colorScheme.surface)
        : Color.alphaBlend(
            colorScheme.primary.withValues(alpha: 0.025),
            const Color(0xFFF6F8FC),
          );

    final cardColor = switch (_surfaceStyle) {
      SurfaceStyle.soft => isDark
          ? colorScheme.surfaceContainerLow
          : Colors.white,
      SurfaceStyle.outlined => isDark
          ? colorScheme.surface
          : Colors.white,
      SurfaceStyle.glass => isDark
          ? colorScheme.surfaceContainerHigh.withValues(alpha: 0.72)
          : Colors.white.withValues(alpha: 0.84),
    };

    final cardSide = switch (_surfaceStyle) {
      SurfaceStyle.soft => BorderSide(
          color: colorScheme.outlineVariant.withValues(alpha: isDark ? 0.45 : 0.55),
          width: 0.8,
        ),
      SurfaceStyle.outlined => BorderSide(
          color: colorScheme.outlineVariant.withValues(alpha: isDark ? 0.85 : 0.95),
          width: 1.1,
        ),
      SurfaceStyle.glass => BorderSide(
          color: isDark
              ? Colors.white.withValues(alpha: 0.14)
              : colorScheme.primary.withValues(alpha: 0.14),
          width: 1.0,
        ),
    };

    final controlRadius = (_cardRadius - 4).clamp(8.0, 18.0);

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      brightness: brightness,
      scaffoldBackgroundColor: scaffoldBg,

      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: scaffoldBg,
        surfaceTintColor: Colors.transparent,
        foregroundColor: colorScheme.onSurface,
        iconTheme: IconThemeData(color: colorScheme.onSurface),
        titleTextStyle: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: colorScheme.onSurface,
          letterSpacing: -0.3,
        ),
      ),

      cardTheme: CardThemeData(
        elevation: _surfaceStyle == SurfaceStyle.soft && !isDark ? 0.6 : 0,
        shadowColor: Colors.black.withValues(alpha: 0.08),
        color: cardColor,
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(_cardRadius),
          side: cardSide,
        ),
        clipBehavior: Clip.antiAlias,
      ),

      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(88, 48),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(controlRadius),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(88, 48),
          side: BorderSide(color: colorScheme.outlineVariant),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(controlRadius),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(64, 44),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(controlRadius),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),

      floatingActionButtonTheme: FloatingActionButtonThemeData(
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(_cardRadius),
        ),
      ),

      navigationBarTheme: NavigationBarThemeData(
        elevation: 0,
        height: 70,
        backgroundColor: isDark
            ? (_amoledDark ? Colors.black : colorScheme.surfaceContainerLow)
            : Colors.white,
        surfaceTintColor: Colors.transparent,
        indicatorColor: colorScheme.primaryContainer.withValues(
          alpha: isDark ? 0.65 : 0.9,
        ),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected
                ? colorScheme.primary
                : colorScheme.onSurfaceVariant,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return IconThemeData(color: colorScheme.primary, size: 24);
          }
          return IconThemeData(color: colorScheme.onSurfaceVariant, size: 24);
        }),
      ),

      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: isDark
            ? (_amoledDark ? Colors.black : colorScheme.surfaceContainerLow)
            : Colors.white,
        indicatorColor: colorScheme.primaryContainer.withValues(
          alpha: isDark ? 0.65 : 0.9,
        ),
        selectedIconTheme: IconThemeData(color: colorScheme.primary),
        unselectedIconTheme: IconThemeData(color: colorScheme.onSurfaceVariant),
        selectedLabelTextStyle: TextStyle(
          color: colorScheme.primary,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
        unselectedLabelTextStyle: TextStyle(
          color: colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w500,
          fontSize: 12,
        ),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark
            ? colorScheme.surfaceContainerHigh
            : colorScheme.surfaceContainerHighest.withValues(alpha: 0.55),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(controlRadius),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(controlRadius),
          borderSide: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.5),
            width: 0.8,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(controlRadius),
          borderSide: BorderSide(color: colorScheme.primary, width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(controlRadius),
          borderSide: BorderSide(color: colorScheme.error, width: 1.2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(controlRadius),
          borderSide: BorderSide(color: colorScheme.error, width: 1.8),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
      ),

      listTileTheme: ListTileThemeData(
        iconColor: colorScheme.primary,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      ),

      dialogTheme: DialogThemeData(
        backgroundColor: isDark ? colorScheme.surfaceContainer : Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
      ),

      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: isDark ? colorScheme.surfaceContainer : Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),

      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),

      dividerTheme: DividerThemeData(
        color: colorScheme.outlineVariant.withValues(alpha: isDark ? 0.5 : 0.65),
        space: 1,
        thickness: 0.8,
      ),
    );
  }

  String _themeModeToString(ThemeMode themeMode) {
    switch (themeMode) {
      case ThemeMode.light:
        return 'light';
      case ThemeMode.dark:
        return 'dark';
      case ThemeMode.system:
        return 'system';
    }
  }

  ThemeMode _themeModeFromString(String themeModeString) {
    switch (themeModeString) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      case 'system':
        return ThemeMode.system;
      default:
        return ThemeMode.system;
    }
  }
}
