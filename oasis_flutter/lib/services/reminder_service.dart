import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'widget_service.dart';

/// 应用内提醒设置与状态（低余额预警、每日签到、异常停止、设备倒计时）
class ReminderService extends ChangeNotifier {
  static const String _keyLowBalanceEnabled = 'reminder_low_balance_enabled';
  static const String _keyLowBalanceThreshold = 'reminder_low_balance_threshold';
  static const String _keyDailyCheckInEnabled = 'reminder_daily_checkin_enabled';
  static const String _keyDeviceStopEnabled = 'reminder_device_stop_enabled';
  static const String _keyLastLowBalanceAlertMs = 'reminder_last_low_balance_alert_ms';

  bool _lowBalanceEnabled = true;
  double _lowBalanceThreshold = 5.0;
  bool _dailyCheckInEnabled = true;
  bool _deviceStopEnabled = true;
  bool _loaded = false;
  int _lastLowBalanceAlertMs = 0;

  Timer? _countdownTimer;
  String? _countdownLabel;
  DateTime? _countdownEndAt;

  bool get lowBalanceEnabled => _lowBalanceEnabled;
  double get lowBalanceThreshold => _lowBalanceThreshold;
  bool get dailyCheckInEnabled => _dailyCheckInEnabled;
  bool get deviceStopEnabled => _deviceStopEnabled;
  bool get isLoaded => _loaded;

  String? get activeCountdownLabel => _countdownLabel;
  int get countdownRemainingSeconds {
    final end = _countdownEndAt;
    if (end == null) return 0;
    final diff = end.difference(DateTime.now()).inSeconds;
    return diff > 0 ? diff : 0;
  }

  ReminderService() {
    load();
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _lowBalanceEnabled = prefs.getBool(_keyLowBalanceEnabled) ?? true;
      _lowBalanceThreshold = prefs.getDouble(_keyLowBalanceThreshold) ?? 5.0;
      _dailyCheckInEnabled = prefs.getBool(_keyDailyCheckInEnabled) ?? true;
      _deviceStopEnabled = prefs.getBool(_keyDeviceStopEnabled) ?? true;
      _lastLowBalanceAlertMs = prefs.getInt(_keyLastLowBalanceAlertMs) ?? 0;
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

  /// 若余额低于阈值且距离上次提醒超过 6 小时，发送一次系统本地通知
  Future<void> notifyLowBalanceIfNeeded(double balance) async {
    if (!isLowBalance(balance)) return;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    if (nowMs - _lastLowBalanceAlertMs < 6 * 3600 * 1000) return;
    _lastLowBalanceAlertMs = nowMs;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyLastLowBalanceAlertMs, nowMs);
    await WidgetService.showLocalNotification(
      id: 5101,
      title: '余额不足提醒',
      body: '当前钱包余额 ¥${balance.toStringAsFixed(2)}，低于设定阈值 ¥${_lowBalanceThreshold.toStringAsFixed(1)}，记得及时充值。',
    );
  }

  /// 启动设备使用本地倒计时（如洗衣 35 分钟、吹风 5 分钟、淋浴 15 分钟）
  void startCountdown({required String label, required int minutes}) {
    _countdownTimer?.cancel();
    _countdownLabel = label;
    _countdownEndAt = DateTime.now().add(Duration(minutes: minutes));
    notifyListeners();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (countdownRemainingSeconds <= 0) {
        final finishedLabel = _countdownLabel ?? label;
        timer.cancel();
        _countdownTimer = null;
        _countdownLabel = null;
        _countdownEndAt = null;
        notifyListeners();
        WidgetService.showLocalNotification(
          id: 5102,
          title: '$finishedLabel倒计时结束',
          body: '预设的 $minutes 分钟已到，记得及时查看设备。',
        );
      } else {
        notifyListeners();
      }
    });
  }

  void cancelCountdown() {
    _countdownTimer?.cancel();
    _countdownTimer = null;
    _countdownLabel = null;
    _countdownEndAt = null;
    notifyListeners();
  }
}
