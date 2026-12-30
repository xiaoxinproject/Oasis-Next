import 'package:flutter/foundation.dart';

import '../models/score_models.dart';
import '../services/api_service.dart';
import '../services/score_service.dart';

/// 一次任务执行的本地记录
class ScoreLogEntry {
  final DateTime time;
  final String title;
  final bool success;
  final int gained;
  final int? verifiedDelta;
  final String message;

  const ScoreLogEntry({
    required this.time,
    required this.title,
    required this.success,
    this.gained = 0,
    this.verifiedDelta,
    this.message = '',
  });

  String get verificationBadge {
    final d = verifiedDelta;
    if (!success) return '失败';
    if (d == null) return '待核验';
    if (d > 0) return '已核验 +$d';
    return '异常未到账';
  }
}

/// 积分任务状态管理
class ScoreProvider extends ChangeNotifier {
  final ScoreService _service;

  ScoreProvider(ApiService apiService) : _service = ScoreService(apiService);

  /// 服务端限制：同一账号 30 秒内只能提交一次
  static const Duration submitInterval = Duration(seconds: 30);

  /// 积分明细每页条数
  static const int recordPageSize = 20;

  ScoreOverview _overview = ScoreOverview.empty;
  List<ScoreRecord> _records = const [];
  final List<ScoreLogEntry> _logs = [];
  String _uid = '';
  bool _loading = false;
  bool _submitting = false;
  String? _error;
  DateTime? _lastSubmitAt;
  bool _loadedOnce = false;
  bool _isLoadingMoreRecords = false;
  int _recordPage = 0;
  int _recordTotal = 0;
  bool _autoRunning = false;
  bool _stopAutoRequested = false;
  String _autoStatus = '';
  int _autoCompleted = 0;
  bool? _scoreAuthValid;
  static const int maxConsecutiveFailures = 3;

  ScoreOverview get overview => _overview;
  List<ScoreRecord> get records => _records;
  List<ScoreLogEntry> get logs => List.unmodifiable(_logs);
  bool get isLoading => _loading;
  bool get isSubmitting => _submitting;
  String? get error => _error;
  String get uid => _uid;

  /// 今天星期几（1=周一 … 7=周日，与接口约定一致）
  int get weekDay => DateTime.now().weekday;

  bool get signedInToday => _overview.daily?.signedOn(weekDay) ?? false;

  /// 积分明细总数（服务端）
  int get recordTotal => _recordTotal;

  /// 是否还有更多积分明细
  bool get hasMoreRecords => _records.length < _recordTotal;

  bool get isLoadingMoreRecords => _isLoadingMoreRecords;
  bool get isAutoRunning => _autoRunning;
  String get autoStatus => _autoStatus;
  int get autoCompleted => _autoCompleted;
  bool? get scoreAuthValid => _scoreAuthValid;

  int get totalRemainingTasks => executableMissions.fold<int>(
        0,
        (sum, m) => sum + remainingCount(m),
      );

  /// 冷却剩余时间，null 表示可以提交
  Duration? get cooldownRemaining {
    final last = _lastSubmitAt;
    if (last == null) return null;
    final elapsed = DateTime.now().difference(last);
    if (elapsed >= submitInterval) return null;
    return submitInterval - elapsed;
  }

  /// 可执行的任务（有分数、有次数、非理财类）
  List<ScoreMission> get executableMissions =>
      _overview.missions.where((m) => m.executables).toList();

  /// 今日某任务已完成次数（按服务端明细里的 adId 统计）
  int doneTodayCount(String refId) {
    if (refId.isEmpty) return 0;
    final now = DateTime.now();
    return _records
        .where((r) => r.adId == refId && r.isToday(now) && r.isIncome)
        .length;
  }

  /// 今日剩余可执行次数
  int remainingCount(ScoreMission mission) {
    final remaining = mission.limit - doneTodayCount(mission.refId);
    return remaining < 0 ? 0 : remaining;
  }

  /// 首次进入钱包页时顺带取一次积分（已加载过则直接返回）
  Future<void> ensureLoaded() async {
    if (_loadedOnce || _loading) return;
    _loadedOnce = true;
    await refresh();
  }

  /// 拉取积分、任务列表、签到状态与明细
  Future<void> refresh() async {
    _loadedOnce = true;
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      if (_uid.isEmpty) {
        _uid = await _service.fetchUid();
      }
      _overview = await _service.fetchOverview();
      _scoreAuthValid = true;
      try {
        final page = await _service.fetchRecords(page: 0, size: recordPageSize);
        _records = page.items;
        _recordTotal = page.total;
        _recordPage = 0;
      } catch (e) {
        // 明细失败不影响主信息
        _records = const [];
        _recordTotal = 0;
        _recordPage = 0;
        _recordError('积分明细获取失败: $e');
      }
    } catch (e) {
      _error = _describeError(e);
      final msg = _error ?? '';
      if (msg.contains('401') || msg.contains('登录') || msg.contains('token') || msg.contains('失效')) {
        _scoreAuthValid = false;
      }
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  /// 每日签到
  Future<ScoreSubmitResult> signIn() async {
    final daily = _overview.daily;
    if (daily == null) {
      return const ScoreSubmitResult(success: false, message: '暂未获取到签到信息');
    }
    if (daily.signedOn(weekDay)) {
      return const ScoreSubmitResult(success: false, message: '今日已签到');
    }
    return _submit(
      title: '每日签到',
      action: () => _service.submitSignIn(
        daily: daily,
        weekDay: weekDay,
        uid: _uid,
      ),
    );
  }

  /// 执行单个任务
  Future<ScoreSubmitResult> runMission(ScoreMission mission) => _submit(
        title: mission.name,
        action: () => _service.submitTask(mission: mission, uid: _uid),
      );

  /// 积分兑换：把积分兑换到指定钱包（结算端点）
  ///
  /// 成功后自动刷新积分与任务状态；「待确认」结果不会自动重试，
  /// 由界面提示用户去官方记录核对。
  Future<ScoreExchangeResult> exchange({
    required String endpointId,
    required int score,
    String walletName = '',
  }) async {
    if (_submitting) {
      return const ScoreExchangeResult(
        success: false,
        message: '正在处理上一个操作，请稍候',
      );
    }
    _submitting = true;
    notifyListeners();

    ScoreExchangeResult result;
    try {
      result = await _service.exchange(endpointId: endpointId, score: score);
    } catch (e) {
      result = ScoreExchangeResult(success: false, message: _describeError(e));
    }

    _submitting = false;
    _logs.insert(
      0,
      ScoreLogEntry(
        time: DateTime.now(),
        title: '积分兑换${walletName.isEmpty ? '' : ' → $walletName'}',
        success: result.success,
        message: result.message,
      ),
    );
    if (_logs.length > 100) _logs.removeLast();
    notifyListeners();

    if (result.success) await refresh();
    return result;
  }

  Future<ScoreSubmitResult> _submit({
    required String title,
    required Future<ScoreSubmitResult> Function() action,
  }) async {
    final remaining = cooldownRemaining;
    if (remaining != null) {
      return ScoreSubmitResult(
        success: false,
        message: '操作过于频繁，请 ${remaining.inSeconds + 1} 秒后再试',
      );
    }
    if (_uid.isEmpty) {
      return const ScoreSubmitResult(success: false, message: '账号信息未就绪，请先刷新');
    }

    final beforeScore = _overview.validScore;
    _submitting = true;
    notifyListeners();
    ScoreSubmitResult result;
    try {
      result = await action();
    } catch (e) {
      result = ScoreSubmitResult(success: false, message: _describeError(e));
    }
    _lastSubmitAt = DateTime.now();
    _submitting = false;

    int? verifiedDelta;
    if (result.success) {
      await refresh();
      verifiedDelta = _overview.validScore - beforeScore;
    }

    final finalMessage = (result.success && verifiedDelta != null && verifiedDelta <= 0)
        ? '${result.message.isEmpty ? "请求成功" : result.message}（积分未见增长，请稍后核对）'
        : result.message;

    _logs.insert(
      0,
      ScoreLogEntry(
        time: DateTime.now(),
        title: title,
        success: result.success,
        gained: result.gained,
        verifiedDelta: verifiedDelta,
        message: finalMessage,
      ),
    );
    if (_logs.length > 100) _logs.removeLast();
    notifyListeners();
    return result;
  }

  /// 加载下一页积分明细（追加）
  Future<void> loadMoreRecords() async {
    if (_isLoadingMoreRecords || _loading || !hasMoreRecords) return;
    _isLoadingMoreRecords = true;
    notifyListeners();
    try {
      final nextPage = _recordPage + 1;
      final page = await _service.fetchRecords(
        page: nextPage,
        size: recordPageSize,
      );
      // 明细没有唯一 id，用「时间+标题+分值+adId」做去重键
      String keyOf(ScoreRecord r) =>
          '${r.time?.millisecondsSinceEpoch}|${r.title}|${r.score}|${r.adId}';
      final existing = _records.map(keyOf).toSet();
      _records = [
        ..._records,
        ...page.items.where((r) => !existing.contains(keyOf(r))),
      ];
      _recordTotal = page.total;
      _recordPage = nextPage;
    } catch (e) {
      _recordError('加载更多积分明细失败: $e');
    } finally {
      _isLoadingMoreRecords = false;
      notifyListeners();
    }
  }

  /// 停止自动队列执行
  void stopAutoQueue() {
    if (!_autoRunning) return;
    _stopAutoRequested = true;
    _autoStatus = '正在停止…';
    notifyListeners();
  }

  /// 一键按 30 秒间隔自动执行所有剩余积分任务
  Future<void> startAutoQueue() async {
    if (_autoRunning) return;
    _autoRunning = true;
    _stopAutoRequested = false;
    _autoCompleted = 0;
    _autoStatus = '准备执行任务…';
    notifyListeners();

    var consecutiveFailures = 0;
    try {
      while (!_stopAutoRequested) {
        final nextMission = executableMissions.cast<ScoreMission?>().firstWhere(
              (m) => m != null && remainingCount(m) > 0,
              orElse: () => null,
            );
        if (nextMission == null) {
          _autoStatus = '所有任务已执行完成';
          break;
        }

        final wait = cooldownRemaining;
        if (wait != null) {
          var leftSec = wait.inSeconds + 1;
          while (leftSec > 0 && !_stopAutoRequested) {
            _autoStatus = '冷却中，${leftSec}s 后执行「${nextMission.name}」';
            notifyListeners();
            await Future<void>.delayed(const Duration(seconds: 1));
            leftSec--;
          }
          if (_stopAutoRequested) break;
        }

        _autoStatus = '正在执行「${nextMission.name}」…';
        notifyListeners();
        final result = await runMission(nextMission);
        if (result.success) {
          consecutiveFailures = 0;
          _autoCompleted++;
          _autoStatus = '已完成 $_autoCompleted 次';
        } else {
          consecutiveFailures++;
          if (consecutiveFailures >= maxConsecutiveFailures) {
            _autoStatus = '连续失败 $consecutiveFailures 次已自动熔断：${result.message}';
            break;
          }
          _autoStatus = '失败($consecutiveFailures/$maxConsecutiveFailures)：${result.message}';
        }
      }
    } finally {
      _autoRunning = false;
      notifyListeners();
    }
  }

  void _recordError(String message) {
    _error = message;
  }

  String _describeError(Object error) {
    final text = error.toString();
    if (text.contains('SocketException') || text.contains('Connection')) {
      return '网络连接失败，请检查网络';
    }
    if (text.contains('timeout') || text.contains('Timeout')) {
      return '请求超时，请稍后重试';
    }
    return text.replaceFirst('Exception: ', '');
  }
}
