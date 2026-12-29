import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/api_models.dart';
import '../providers/order_provider.dart';
import '../providers/wallet_provider.dart';

/// 用水统计与账单分析页面
class WaterStatsScreen extends StatefulWidget {
  const WaterStatsScreen({super.key});

  @override
  State<WaterStatsScreen> createState() => _WaterStatsScreenState();
}

class _WaterStatsScreenState extends State<WaterStatsScreen> {
  bool _byMonth = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final orderProvider = context.read<OrderProvider>();
      if (orderProvider.orders.isEmpty) {
        orderProvider.fetchOrders();
      }
      final walletProvider = context.read<WalletProvider>();
      if (walletProvider.walletData == null) {
        walletProvider.fetchWalletBalance();
      }
    });
  }

  DateTime? _parseOrderDate(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    final normalized = trimmed.replaceAll(' ', 'T');
    return DateTime.tryParse(normalized);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final orderProvider = context.watch<OrderProvider>();
    final walletProvider = context.watch<WalletProvider>();
    final orders = orderProvider.orders;

    // 有效订单（status == 3 表示已付款/已完成）
    final paidOrders = orders.where((o) => o.status == 3 && o.payment > 0).toList();
    final totalSpend = paidOrders.fold<double>(0, (sum, o) => sum + o.payment);
    final avgSpend = paidOrders.isNotEmpty ? totalSpend / paidOrders.length : 0.0;

    // 计算当前总余额
    final totalBalance = walletProvider.allWallets.fold<double>(
      0,
      (sum, w) => sum + w.displayBalance,
    );

    // 估算日均消费与预计可用天数
    final dates = paidOrders
        .map((o) => _parseOrderDate(o.createTime))
        .whereType<DateTime>()
        .toList()
      ..sort();
    double dailyAvg = 0;
    if (dates.length >= 2) {
      final days = dates.last.difference(dates.first).inDays + 1;
      dailyAvg = totalSpend / (days < 1 ? 1 : days);
    } else if (paidOrders.isNotEmpty) {
      dailyAvg = totalSpend;
    }
    final estDays =
        dailyAvg > 0 ? (totalBalance / dailyAvg).floor().clamp(0, 9999) : null;

    // 按日/月汇总
    final bucketMap = <String, double>{};
    for (final order in paidOrders) {
      final dt = _parseOrderDate(order.createTime);
      if (dt == null) continue;
      final key = _byMonth
          ? '${dt.year}-${dt.month.toString().padLeft(2, '0')}'
          : '${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
      bucketMap[key] = (bucketMap[key] ?? 0) + order.payment;
    }
    final sortedKeys = bucketMap.keys.toList()..sort();
    final displayKeys = sortedKeys.length > 7
        ? sortedKeys.sublist(sortedKeys.length - 7)
        : sortedKeys;
    final maxBucket = displayKeys.isEmpty
        ? 1.0
        : displayKeys
            .map((k) => bucketMap[k] ?? 0)
            .reduce((a, b) => a > b ? a : b);

    // 按分类/说明汇总排行
    final cataMap = <String, ({int count, double amount})>{};
    for (final order in paidOrders) {
      final label = order.message.trim().isNotEmpty
          ? order.message.trim()
          : (order.cata.trim().isNotEmpty ? '分类 ${order.cata}' : '其他订单');
      final prev = cataMap[label] ?? (count: 0, amount: 0.0);
      cataMap[label] = (count: prev.count + 1, amount: prev.amount + order.payment);
    }
    final topItems = cataMap.entries.toList()
      ..sort((a, b) => b.value.amount.compareTo(a.value.amount));

    final width = MediaQuery.sizeOf(context).width;
    final hPad = width > 720 ? (width - 720) / 2 : 16.0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('用水统计'),
        actions: [
          IconButton(
            tooltip: '刷新',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () {
              orderProvider.refreshOrders();
              walletProvider.fetchWalletBalance();
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await orderProvider.refreshOrders();
          await walletProvider.fetchWalletBalance();
        },
        child: ListView(
          padding: EdgeInsets.fromLTRB(hPad, 16, hPad, 32),
          children: [
            // 核心 KPI 卡片
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.55,
              children: [
                _StatCard(
                  label: '累计已付金额',
                  value: '¥${totalSpend.toStringAsFixed(2)}',
                  icon: Icons.payments_outlined,
                  color: colorScheme.primary,
                ),
                _StatCard(
                  label: '已付订单数',
                  value: '${paidOrders.length} 笔',
                  icon: Icons.receipt_long_outlined,
                  color: colorScheme.secondary,
                ),
                _StatCard(
                  label: '单笔平均消费',
                  value: '¥${avgSpend.toStringAsFixed(2)}',
                  icon: Icons.analytics_outlined,
                  color: colorScheme.tertiary,
                ),
                _StatCard(
                  label: '余额预计可用',
                  value: estDays != null ? '约 $estDays 天' : '暂无数据',
                  icon: Icons.schedule_rounded,
                  color: estDays != null && estDays <= 7
                      ? colorScheme.error
                      : colorScheme.primary,
                ),
              ],
            ),
            const SizedBox(height: 20),

            // 趋势柱状卡片
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          _byMonth ? '月度消费趋势' : '近期消费趋势',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Spacer(),
                        SegmentedButton<bool>(
                          segments: const [
                            ButtonSegment(value: false, label: Text('按日')),
                            ButtonSegment(value: true, label: Text('按月')),
                          ],
                          selected: {_byMonth},
                          onSelectionChanged: (sel) =>
                              setState(() => _byMonth = sel.first),
                          style: const ButtonStyle(
                            visualDensity: VisualDensity.compact,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (displayKeys.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 24),
                        child: Center(
                          child: Text(
                            orderProvider.isLoading ? '正在加载订单数据…' : '暂无已付款订单',
                            style: TextStyle(color: colorScheme.onSurfaceVariant),
                          ),
                        ),
                      )
                    else
                      SizedBox(
                        height: 150,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            for (final key in displayKeys)
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 4),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          '¥${(bucketMap[key] ?? 0).toStringAsFixed(1)}',
                                          style: theme.textTheme.labelSmall?.copyWith(
                                            color: colorScheme.onSurfaceVariant,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Container(
                                        height: (92 *
                                                ((bucketMap[key] ?? 0) /
                                                    (maxBucket <= 0 ? 1 : maxBucket)))
                                            .clamp(6.0, 92.0),
                                        decoration: BoxDecoration(
                                          color: colorScheme.primary,
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        key,
                                        style: theme.textTheme.labelSmall?.copyWith(
                                          color: colorScheme.onSurfaceVariant,
                                        ),
                                        maxLines: 1,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // 消费排行
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 8),
              child: Text(
                '消费项目排行',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            Card(
              child: topItems.isEmpty
                  ? const ListTile(
                      leading: Icon(Icons.leaderboard_outlined),
                      title: Text('暂无排行数据'),
                    )
                  : Column(
                      children: [
                        for (var i = 0; i < topItems.length && i < 8; i++) ...[
                          if (i > 0) const Divider(height: 1, indent: 56),
                          ListTile(
                            leading: CircleAvatar(
                              radius: 16,
                              backgroundColor: colorScheme.primaryContainer,
                              child: Text(
                                '${i + 1}',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  color: colorScheme.onPrimaryContainer,
                                ),
                              ),
                            ),
                            title: Text(
                              topItems[i].key,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text('${topItems[i].value.count} 笔'),
                            trailing: Text(
                              '¥${topItems[i].value.amount.toStringAsFixed(2)}',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: colorScheme.primary,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
            ),
            if (orders.length < orderProvider.total) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: orderProvider.isLoadingMore
                    ? null
                    : () => orderProvider.loadMoreOrders(),
                icon: const Icon(Icons.expand_more_rounded),
                label: Text(
                  orderProvider.isLoadingMore
                      ? '加载中…'
                      : '加载更多订单以完善统计（${orders.length}/${orderProvider.total}）',
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: color),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    label,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
