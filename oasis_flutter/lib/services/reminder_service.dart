import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 应用内提醒设置与状态（低余额、每日签到、异常停止）
class ReminderService extends ChangeNotifier {
  static const String _keyLowBalanceEnabled = 'reminder_low_balance_enabled';
  static const String _keyLowBalanceThreshold = 'reminder_low_balance_threshold';
  static const String _keyDailyCheckInEnabled = 'reminder_daily_checkin_enabled';
  static const String _keyDeviceStopEnabled = 'reminder_device_stop_enabled';

  bool _lowBalanceEnabled = true;
  double _lowBalanceThreshold = 5.0;
  bool _dailyCheckInEnabled = true;
  bool _deviceStopEnabled = true;
  bool _loaded = false;

  bool get lowBalanceEnabled => _lowBalanceEnabled;
  double get lowBalanceThreshold => _lowBalanceThreshold;
  bool get dailyCheckInEnabled => _dailyCheckInEnabled;
  bool get deviceStopEnabled => _deviceStopEnabled;
  bool get isLoaded => _loaded;

  ReminderService() {
    load();
  }

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _lowBalanceEnabled = prefs.getBool(_keyLowBalanceEnabled) ?? true;
      _lowBalanceThreshold = prefs.getDouble(_keyLowBalanceThreshold) ?? 5.0;
      _dailyCheckInEnabled = prefs.getBool(_keyDailyCheckInEnabled) ?? true;
      _deviceStopEnabled = prefs.getBool(_keyDeviceStopEnabled) ?? true;
    } catch (_) {
      // 忽略读取异常
    } finally {
      _loaded = true;
      notifyListeners();
    }
  }

  Future<void> setLowBalanceEnabled(bool value) async {
    _lowBalanceEnabled = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyLowBalanceEnabled, value);
  }

  Future<void> setLowBalanceThreshold(double value) async {
    final clamped = value.clamp(0.5, 200.0).toDouble();
    _lowBalanceThreshold = clamped;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_keyLowBalanceThreshold, clamped);
  }

  Future<void> setDailyCheckInEnabled(bool value) async {
    _dailyCheckInEnabled = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyDailyCheckInEnabled, value);
  }

  Future<void> setDeviceStopEnabled(bool value) async {
    _deviceStopEnabled = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyDeviceStopEnabled, value);
  }

  bool isLowBalance(double balance) =>
      _lowBalanceEnabled && balance < _lowBalanceThreshold;
}
