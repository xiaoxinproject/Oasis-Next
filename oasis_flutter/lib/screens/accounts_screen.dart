import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../providers/device_provider.dart';
import '../providers/order_provider.dart';
import '../providers/score_provider.dart';
import '../providers/wallet_provider.dart';
import '../services/account_manager.dart';
import 'login_screen.dart';

/// 多账号管理与快速切换页面
class AccountsScreen extends StatefulWidget {
  const AccountsScreen({super.key});

  @override
  State<AccountsScreen> createState() => _AccountsScreenState();
}

class _AccountsScreenState extends State<AccountsScreen> {
  List<SavedAccount> _accounts = [];
  bool _loading = true;
  bool _switching = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final auth = context.read<AuthProvider>();
    if (auth.user != null && auth.token != null && auth.token!.isNotEmpty) {
      await AccountManager.upsertCurrent(auth.user!, auth.token!);
    }
    final list = await AccountManager.loadAccounts();
    if (!mounted) return;
    setState(() {
      _accounts = list;
      _loading = false;
    });
  }

  Future<void> _switchTo(SavedAccount account) async {
    if (_switching) return;
    setState(() => _switching = true);
    HapticFeedback.lightImpact();

    final auth = context.read<AuthProvider>();
    final deviceProvider = context.read<DeviceProvider>();
    final walletProvider = context.read<WalletProvider>();
    final orderProvider = context.read<OrderProvider>();
    final scoreProvider = context.read<ScoreProvider>();

    try {
      await auth.switchToAccount(account);
      // 并发刷新新账号数据
      await Future.wait([
        deviceProvider.fetchDevices(),
        walletProvider.fetchWalletBalance(),
        orderProvider.fetchOrders(),
        scoreProvider.refresh(),
      ]);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('已切换到 ${account.displayName}')),
      );
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('切换失败：$e')),
      );
    } finally {
      if (mounted) setState(() => _switching = false);
    }
  }

  Future<void> _remove(SavedAccount account) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('移除账号记录'),
        content: Text('确定从快速切换列表中移除 ${account.displayName}？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('移除'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await AccountManager.removeAccount(account.id);
    await _load();
  }

  Future<void> _addAccount() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final currentPhone = context.watch<AuthProvider>().user?.phone ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text('多账号切换'),
        actions: [
          IconButton(
            tooltip: '添加账号',
            icon: const Icon(Icons.person_add_alt_1_rounded),
            onPressed: _addAccount,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_switching)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: LinearProgressIndicator(),
                  ),
                Card(
                  child: _accounts.isEmpty
                      ? const ListTile(
                          leading: Icon(Icons.manage_accounts_outlined),
                          title: Text('暂无已保存账号'),
                        )
                      : Column(
                          children: [
                            for (var i = 0; i < _accounts.length; i++) ...[
                              if (i > 0) const Divider(height: 1, indent: 72),
                              _buildAccountTile(
                                _accounts[i],
                                _accounts[i].phone == currentPhone,
                                colorScheme,
                              ),
                            ],
                          ],
                        ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.tonalIcon(
                        onPressed: _switching
                            ? null
                            : () async {
                                setState(() => _switching = true);
                                try {
                                  final dp = context.read<DeviceProvider>();
                                  final wp = context.read<WalletProvider>();
                                  final sp = context.read<ScoreProvider>();
                                  await Future.wait([
                                    dp.fetchDevices(),
                                    wp.fetchWalletBalance(),
                                    sp.refresh(),
                                  ]);
                                  if (!mounted) return;
                                  final scoreOk = sp.scoreAuthValid == true ? '正常' : '需重验';
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        '巡检完成：用水端正常 · 积分端$scoreOk · 余额 ¥${wp.totalBalance.toStringAsFixed(2)}',
                                      ),
                                    ),
                                  );
                                } finally {
                                  if (mounted) setState(() => _switching = false);
                                }
                              },
                        icon: const Icon(Icons.verified_user_outlined),
                        label: const Text('巡检当前账号'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _addAccount,
                        icon: const Icon(Icons.add_rounded),
                        label: const Text('添加新账号'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
    );
  }

  Widget _buildAccountTile(
    SavedAccount account,
    bool isCurrent,
    ColorScheme colorScheme,
  ) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: isCurrent
            ? colorScheme.primary
            : colorScheme.surfaceContainerHighest,
        child: Icon(
          Icons.person_rounded,
          color: isCurrent ? colorScheme.onPrimary : colorScheme.onSurfaceVariant,
        ),
      ),
      title: Text(
        account.displayName,
        style: TextStyle(
          fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      subtitle: Text(account.maskedPhone),
      trailing: isCurrent
          ? Chip(
              label: const Text('当前'),
              visualDensity: VisualDensity.compact,
              side: BorderSide.none,
              backgroundColor: colorScheme.primaryContainer,
              labelStyle: TextStyle(
                color: colorScheme.onPrimaryContainer,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextButton(
                  onPressed: _switching ? null : () => _switchTo(account),
                  child: const Text('切换'),
                ),
                IconButton(
                  tooltip: '移除',
                  icon: const Icon(Icons.delete_outline_rounded, size: 20),
                  onPressed: () => _remove(account),
                ),
              ],
            ),
      onTap: isCurrent || _switching ? null : () => _switchTo(account),
    );
  }
}
