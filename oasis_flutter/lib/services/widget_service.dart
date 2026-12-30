import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 桌面小部件 / 快捷设置磁贴的桥。
///
/// 原生侧的小部件和磁贴不依赖 Flutter 引擎，它们直接从
/// `FlutterSharedPreferences` 里读 token 与默认设备，所以这里的职责只有两个：
///   1. 把 App 内选中的默认设备写进同一个 SharedPreferences；
///   2. 写完通知原生刷新小部件。
///
/// 原生读取用的键名必须与 `WidgetPrefs.kt` 保持一致。
class WidgetService {
  static const MethodChannel _channel = MethodChannel('xiaoxin.oasis.next/widget');

  static const String keyDeviceId = 'widget_device_id';
  static const String keyDeviceName = 'widget_device_name';
  static const String keyDevicesJson = 'widget_devices_json';
  static const String keyAntiMisclick = 'widget_anti_misclick';
  static const String keyLastBalance = 'widget_last_balance';

  /// 启动结果码，与原生 WaterMonitorService 的常量对应。
  static const int resultStarted = 0;
  static const int resultAlreadyRunning = 1;
  static const int resultNotReady = 2;
  static const int resultFailed = 3;

  /// 当前小部件绑定的设备 id，未设置返回空串。
  static Future<String> readDeviceId() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getString(keyDeviceId) ?? '').trim();
  }

  /// 当前小部件绑定的设备名称，未设置返回空串。
  static Future<String> readDeviceName() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getString(keyDeviceName) ?? '').trim();
  }

  /// 把设备设为小部件/磁贴的默认设备。
  static Future<void> setDefaultDevice({
    required String deviceId,
    required String deviceName,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(keyDeviceId, deviceId);
    await prefs.setString(keyDeviceName, deviceName);
    await _invoke('syncDevice', {
      'deviceId': deviceId,
      'deviceName': deviceName,
    });
  }

  /// 清除默认设备（小部件回到「未配置」状态）。
  static Future<void> clearDefaultDevice() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(keyDeviceId);
    await prefs.remove(keyDeviceName);
    await _invoke('clearDevice');
  }

  /// 同步全部设备列表给桌面小部件，用于卡片内上下切换。
  static Future<void> syncDevices(List<Map<String, dynamic>> devices) async {
    final jsonText = jsonEncode(devices);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(keyDevicesJson, jsonText);
    await _invoke('syncDevices', {'devicesJson': jsonText});
  }

  /// 请求系统把饮水小部件固定到桌面（适配主流国产安卓系统）。
  static Future<bool> pinWidget() async {
    final res = await _invoke('pinWidget');
    return res == true;
  }

  /// 读取桌面小部件「防误触」双击确认开关。
  static Future<bool> readAntiMisclick() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(keyAntiMisclick) ?? false;
  }

  /// 设置桌面小部件「防误触」双击确认开关。
  static Future<void> setAntiMisclick(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(keyAntiMisclick, enabled);
    await _invoke('setAntiMisclick', {'enabled': enabled});
  }

  /// 同步最新钱包余额给原生侧（用于接水结束通知展示）。
  static Future<void> syncWalletBalance(String balance) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(keyLastBalance, balance);
    await _invoke('syncWalletBalance', {'balance': balance});
  }

  /// 触发原生本地通知（低余额预警、洗衣/吹风倒计时等）。
  static Future<void> showLocalNotification({
    required int id,
    required String title,
    required String body,
  }) async {
    await _invoke('showLocalNotification', {
      'id': id,
      'title': title,
      'body': body,
    });
  }

  /// 通知原生刷新小部件（例如换了主题或改了估算设置）。
  static Future<void> refreshWidgets() async {
    await _invoke('refreshWidgets');
  }

  /// 直接从 App 触发一次默认设备的接水监测。
  static Future<int> startDefaultDevice() async {
    final code = await _invoke('startDefaultDevice');
    return code is int ? code : resultFailed;
  }

  /// 当前是否有监测会话在跑。
  static Future<bool> isMonitoring() async {
    final running = await _invoke('isMonitoring');
    return running == true;
  }

  /// 停止监测。
  static Future<void> stopMonitoring() async {
    await _invoke('stopMonitoring');
  }

  /// 统一的桥调用；平台通道不可用时静默降级（例如桌面端调试）。
  static Future<Object?> _invoke(String method, [Map<String, Object?>? args]) async {
    try {
      return await _channel.invokeMethod<Object?>(method, args);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }
}
