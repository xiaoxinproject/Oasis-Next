import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// 本地配置备份与恢复服务（不含登录 Token 与账号隐私）
class BackupService {
  BackupService._();

  static const int schemaVersion = 1;

  /// 允许导出/导入的非敏感配置键前缀或精确键名
  static const List<String> _exactKeys = [
    'pinned_devices',
    'device_remarks',
    'device_groups',
    'default_device_id',
    'wallet_order',
    'theme_mode',
    'use_dynamic_color',
    'seed_color',
    'use_custom_seed',
    'font_scale',
    'spoof_client_version_custom',
    'reminder_low_balance_enabled',
    'reminder_low_balance_threshold',
    'reminder_daily_checkin_enabled',
    'reminder_device_stop_enabled',
    'water_usage_settings',
    'debug_log_enabled',
  ];

  static bool _isAllowedKey(String key) {
    if (_exactKeys.contains(key)) return true;
    if (key.startsWith('theme_')) return true;
    if (key.startsWith('water_')) return true;
    if (key.startsWith('reminder_')) return true;
    return false;
  }

  /// 导出当前非敏感本地配置为格式化 JSON 字符串
  static Future<String> exportJson() async {
    final prefs = await SharedPreferences.getInstance();
    final data = <String, dynamic>{};

    for (final key in prefs.getKeys()) {
      if (!_isAllowedKey(key)) continue;
      final value = prefs.get(key);
      if (value is bool || value is int || value is double || value is String) {
        data[key] = value;
      } else if (value is List<String>) {
        data[key] = value;
      }
    }

    final payload = {
      'app': 'Oasis-Next',
      'schemaVersion': schemaVersion,
      'exportedAt': DateTime.now().toIso8601String(),
      'preferences': data,
    };

    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  /// 校验并导入 JSON 配置，返回导入的键数量
  static Future<int> importJson(String rawJson) async {
    final trimmed = rawJson.trim();
    if (trimmed.isEmpty) {
      throw const FormatException('备份内容为空');
    }

    final decoded = jsonDecode(trimmed);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('备份格式无效：根节点必须是 JSON 对象');
    }

    final app = decoded['app']?.toString() ?? '';
    if (app.isNotEmpty && app != 'Oasis-Next' && app != 'Oasis') {
      throw const FormatException('备份文件不属于 Oasis-Next');
    }

    final preferences = decoded['preferences'];
    if (preferences is! Map) {
      throw const FormatException('备份格式无效：缺少 preferences 字段');
    }

    final prefs = await SharedPreferences.getInstance();
    var count = 0;

    for (final entry in preferences.entries) {
      final key = entry.key.toString();
      if (!_isAllowedKey(key)) continue;
      final value = entry.value;
      if (value is bool) {
        await prefs.setBool(key, value);
        count++;
      } else if (value is int) {
        await prefs.setInt(key, value);
        count++;
      } else if (value is double) {
        await prefs.setDouble(key, value);
        count++;
      } else if (value is String) {
        await prefs.setString(key, value);
        count++;
      } else if (value is List) {
        final strList = value.map((e) => e.toString()).toList();
        await prefs.setStringList(key, strList);
        count++;
      }
    }

    return count;
  }
}
