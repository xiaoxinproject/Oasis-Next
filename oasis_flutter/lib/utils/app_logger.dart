import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 统一日志工具：Release 默认关闭敏感控制台输出，支持手动开启并导出脱敏日志
class AppLogger {
  AppLogger._();

  static const String prefsKeyEnabled = 'debug_log_enabled';
  static const int _maxEntries = 200;

  static bool _enabled = kDebugMode;
  static final Queue<String> _buffer = Queue<String>();

  static bool get enabled => _enabled;

  static Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getBool(prefsKeyEnabled);
      if (saved != null) {
        _enabled = saved;
      }
    } catch (_) {
      // 忽略初始化异常，保持默认值
    }
  }

  static Future<void> setEnabled(bool value) async {
    _enabled = value;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(prefsKeyEnabled, value);
    } catch (_) {}
  }

  static void d(String tag, String message) => _write('D', tag, message);
  static void i(String tag, String message) => _write('I', tag, message);
  static void w(String tag, String message) => _write('W', tag, message);
  static void e(String tag, String message) => _write('E', tag, message);

  static String maskSecret(String? value) {
    if (value == null || value.isEmpty) return '';
    if (value.length <= 6) return '***';
    return '${value.substring(0, 3)}***${value.substring(value.length - 3)}';
  }

  static String maskPhone(String? phone) {
    if (phone == null || phone.length < 7) return phone ?? '';
    return '${phone.substring(0, 3)}****${phone.substring(phone.length - 4)}';
  }

  static String _sanitize(String input) {
    var out = input;
    out = out.replaceAllMapped(
      RegExp(r'(authorization["\s:=]+)([A-Za-z0-9._\-]{8,})', caseSensitive: false),
      (m) => '${m.group(1)}${maskSecret(m.group(2))}',
    );
    out = out.replaceAllMapped(
      RegExp(r'("token"\s*:\s*")([^"]{8,})(")', caseSensitive: false),
      (m) => '${m.group(1)}${maskSecret(m.group(2))}${m.group(3)}',
    );
    return out;
  }

  static void _write(String level, String tag, String message) {
    if (!_enabled) return;
    final now = DateTime.now();
    final ts =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')}';
    final line = '[$ts][$level][$tag] ${_sanitize(message)}';
    _buffer.addLast(line);
    while (_buffer.length > _maxEntries) {
      _buffer.removeFirst();
    }
    if (kDebugMode) {
      // ignore: avoid_print
      print(line);
    }
  }

  static String exportLogs() => _buffer.join('\n');

  static int get logCount => _buffer.length;

  static void clear() => _buffer.clear();
}
