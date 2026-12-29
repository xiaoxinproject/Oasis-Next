import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/reminder_service.dart';

/// 应用内提醒设置页面
class ReminderSettingsScreen extends StatelessWidget {
  const ReminderSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final service = context.watch<ReminderService>();
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('提醒设置')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  secondary: Icon(
                    Icons.account_balance_wallet_outlined,
                    color: colorScheme.primary,
                  ),
                  title: const Text('低余额提醒'),
                  subtitle: Text(
                    '钱包余额低于 ¥${service.lowBalanceThreshold.toStringAsFixed(1)} 时在页面提示',
                  ),
                  value: service.lowBalanceEnabled,
                  onChanged: service.setLowBalanceEnabled,
                ),
                if (service.lowBalanceEnabled) ...[
                  const Divider(height: 1, indent: 16, endIndent: 16),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('提醒阈值', style: theme.textTheme.bodyMedium),
                            Text(
                              '¥${service.lowBalanceThreshold.toStringAsFixed(1)}',
                              style: theme.textTheme.titleSmall?.copyWith(
                                color: colorScheme.primary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        Slider(
                          value: service.lowBalanceThreshold.clamp(1.0, 50.0),
                          min: 1.0,
                          max: 50.0,
                          divisions: 49,
                          label:
                              '¥${service.lowBalanceThreshold.toStringAsFixed(0)}',
                          onChanged: service.setLowBalanceThreshold,
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  secondary: Icon(
                    Icons.event_available_rounded,
                    color: colorScheme.primary,
                  ),
                  title: const Text('每日签到提醒'),
                  subtitle: const Text('当日未签到时在首页/积分页提示'),
                  value: service.dailyCheckInEnabled,
                  onChanged: service.setDailyCheckInEnabled,
                ),
                const Divider(height: 1, indent: 56),
                SwitchListTile(
                  secondary: Icon(
                    Icons.warning_amber_rounded,
                    color: colorScheme.primary,
                  ),
                  title: const Text('设备异常停止提示'),
                  subtitle: const Text('运行中设备状态变更时弹出提醒'),
                  value: service.deviceStopEnabled,
                  onChanged: service.setDeviceStopEnabled,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
