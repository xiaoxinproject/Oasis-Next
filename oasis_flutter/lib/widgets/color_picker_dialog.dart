import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// 颜色选择器对话框（支持 16 组精选色块 + 自定义 HEX 色值输入 + 实时预览）
class ColorPickerDialog extends StatefulWidget {
  final Color? initialColor;

  const ColorPickerDialog({super.key, this.initialColor});

  @override
  State<ColorPickerDialog> createState() => _ColorPickerDialogState();
}

class _ColorPickerDialogState extends State<ColorPickerDialog> {
  late Color _selectedColor;
  late TextEditingController _hexController;
  String? _hexError;

  static const List<Color> _presetColors = [
    Color(0xFF0284C7), // 海洋蓝
    Color(0xFF0D9488), // 翡翠青
    Color(0xFF4F46E5), // 星夜靛
    Color(0xFF10B981), // 薄荷绿
    Color(0xFFF97316), // 珊瑚橙
    Color(0xFF7C3AED), // 暮光紫
    Color(0xFFE11D48), // 玫瑰粉
    Color(0xFF475569), // 石墨灰
    Color(0xFF2196F3), // 天空蓝
    Color(0xFF00BCD4), // 湖青
    Color(0xFF22C55E), // 翠绿
    Color(0xFFEAB308), // 琥珀黄
    Color(0xFFEF4444), // 绯红
    Color(0xFFEC4899), // 樱花粉
    Color(0xFF8B5CF6), // 薰衣草
    Color(0xFF64748B), // 岩石灰
  ];

  @override
  void initState() {
    super.initState();
    _selectedColor = widget.initialColor ?? _presetColors.first;
    _hexController = TextEditingController(text: _toHex(_selectedColor));
  }

  @override
  void dispose() {
    _hexController.dispose();
    super.dispose();
  }

  String _toHex(Color c) {
    final rgb = c.toARGB32() & 0x00FFFFFF;
    return '#${rgb.toRadixString(16).padLeft(6, '0').toUpperCase()}';
  }

  void _onHexChanged(String value) {
    final cleaned = value.trim().replaceAll('#', '');
    if (cleaned.length == 6 && RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(cleaned)) {
      final parsed = int.parse('FF$cleaned', radix: 16);
      setState(() {
        _selectedColor = Color(parsed);
        _hexError = null;
      });
    } else if (cleaned.isNotEmpty) {
      setState(() => _hexError = '请输入 6 位十六进制色值');
    } else {
      setState(() => _hexError = null);
    }
  }

  void _pickColor(Color color) {
    setState(() {
      _selectedColor = color;
      _hexError = null;
      _hexController.text = _toHex(color);
    });
  }

  @override
  Widget build(BuildContext context) {
    final onPreview =
        _selectedColor.computeLuminance() > 0.5 ? Colors.black87 : Colors.white;
    final theme = Theme.of(context);

    return AlertDialog(
      title: const Text('自定义主题色'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 实时预览
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: double.infinity,
                height: 76,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      _selectedColor,
                      Color.lerp(_selectedColor, Colors.black, 0.16)!,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                alignment: Alignment.center,
                child: Text(
                  _toHex(_selectedColor),
                  style: TextStyle(
                    color: onPreview,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // HEX 输入框
              TextField(
                controller: _hexController,
                onChanged: _onHexChanged,
                inputFormatters: [
                  LengthLimitingTextInputFormatter(7),
                  FilteringTextInputFormatter.allow(RegExp(r'[#0-9a-fA-F]')),
                ],
                decoration: InputDecoration(
                  labelText: 'HEX 色值',
                  hintText: '#0284C7',
                  errorText: _hexError,
                  prefixIcon: const Icon(Icons.tag_rounded, size: 20),
                ),
              ),
              const SizedBox(height: 16),

              Text(
                '精选色板',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),

              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: _presetColors.map((color) {
                  final isSelected =
                      color.toARGB32() == _selectedColor.toARGB32();
                  final checkColor = color.computeLuminance() > 0.5
                      ? Colors.black87
                      : Colors.white;
                  return Semantics(
                    label: '选择颜色 ${_toHex(color)}',
                    selected: isSelected,
                    button: true,
                    child: InkWell(
                      onTap: () => _pickColor(color),
                      customBorder: const CircleBorder(),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isSelected
                                ? theme.colorScheme.onSurface
                                : Colors.black.withValues(alpha: 0.08),
                            width: isSelected ? 2.5 : 1,
                          ),
                          boxShadow: isSelected
                              ? [
                                  BoxShadow(
                                    color: color.withValues(alpha: 0.45),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ]
                              : null,
                        ),
                        child: isSelected
                            ? Icon(Icons.check_rounded,
                                color: checkColor, size: 20)
                            : null,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('取消'),
        ),
        FilledButton(
          onPressed: _hexError == null
              ? () => Navigator.pop(context, _selectedColor)
              : null,
          child: const Text('应用'),
        ),
      ],
    );
  }
}

Future<Color?> showColorPickerDialog(
  BuildContext context, {
  Color? initialColor,
}) {
  return showDialog<Color>(
    context: context,
    builder: (context) => ColorPickerDialog(initialColor: initialColor),
  );
}
