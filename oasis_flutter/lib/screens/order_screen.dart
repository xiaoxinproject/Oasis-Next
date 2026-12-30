import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../providers/order_provider.dart';
import 'water_stats_screen.dart';
import '../models/api_models.dart';

/// 订单页面（快捷状态筛选条 + 完整订单详情面板 + 平板宽屏居中适配）
class OrderScreen extends StatefulWidget {
  const OrderScreen({super.key});

  @override
  State<OrderScreen> createState() => _OrderScreenState();
}

class _OrderScreenState extends State<OrderScreen> {
  static const String _flaggedPrefsKey = 'flagged_orders_v1';
  Set<String> _flaggedIds = {};
  int _timeRangeDays = 0; // 0=全部, 7=近7天, 30=近30天
  bool _onlyFlagged = false;

  static const _filters = <({String label, int? status})>[
    (label: '全部', status: null),
    (label: '未付款', status: 1),
    (label: '待确认', status: 2),
    (label: '已付款', status: 3),
    (label: '订单失败', status: 4),
    (label: '已取消', status: 9),
  ];

  @override
  void initState() {
    super.initState();
    _loadFlagged();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<OrderProvider>().fetchOrders();
    });
  }

  Future<void> _loadFlagged() async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_flaggedPrefsKey) ?? const [];
    if (!mounted) return;
    setState(() => _flaggedIds = list.toSet());
  }

  Future<void> _toggleFlag(String orderId) async {
    if (orderId.isEmpty) return;
    HapticFeedback.selectionClick();
    final next = Set<String>.from(_flaggedIds);
    if (!next.add(orderId)) next.remove(orderId);
    setState(() => _flaggedIds = next);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_flaggedPrefsKey, next.toList());
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final horizontalPadding =
        screenWidth > 760 ? (screenWidth - 760) / 2 : 16.0;

    return Scaffold(
      body: Consumer<OrderProvider>(
        builder: (context, orderProvider, _) {
          return RefreshIndicator(
            onRefresh: orderProvider.refreshOrders,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverAppBar.medium(
                  title: const Text('订单记录'),
                  floating: false,
                  pinned: true,
                  actions: [
                    IconButton(
                      tooltip: '用水统计',
                      icon: const Icon(Icons.bar_chart_rounded),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const WaterStatsScreen(),
                          ),
                        );
                      },
                    ),
                  ],
                ),

                // 横向快捷状态筛选条
                SliverToBoxAdapter(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: EdgeInsets.fromLTRB(
                      horizontalPadding,
                      6,
                      horizontalPadding,
                      14,
                    ),
                    child: Row(
                      children: [
                        for (final item in _filters) ...[
                          ChoiceChip(
                            label: Text(item.label),
                            selected: orderProvider.filterStatus == item.status && !_onlyFlagged,
                            onSelected: (_) {
                              setState(() => _onlyFlagged = false);
                              orderProvider.fetchOrders(status: item.status);
                            },
                          ),
                          const SizedBox(width: 8),
                        ],
                        FilterChip(
                          label: const Text('仅异常'),
                          selected: _onlyFlagged,
                          onSelected: (v) => setState(() => _onlyFlagged = v),
                        ),
                        const SizedBox(width: 8),
                        FilterChip(
                          label: const Text('近7天'),
                          selected: _timeRangeDays == 7,
                          onSelected: (v) => setState(() => _timeRangeDays = v ? 7 : 0),
                        ),
                        const SizedBox(width: 8),
                        FilterChip(
                          label: const Text('近30天'),
                          selected: _timeRangeDays == 30,
                          onSelected: (v) => setState(() => _timeRangeDays = v ? 30 : 0),
                        ),
                      ],
                    ),
                  ),
                ),

                // 订单列表
                _buildOrderList(context, orderProvider, horizontalPadding),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildOrderList(
    BuildContext context,
    OrderProvider provider,
    double horizontalPadding,
  ) {
    final colorScheme = Theme.of(context).colorScheme;

    if (provider.isLoading) {
      return const SliverFillRemaining(
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (provider.error != null) {
      return SliverFillRemaining(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.error_outline_rounded,
                  size: 56,
                  color: colorScheme.error,
                ),
                const SizedBox(height: 14),
                Text(
                  provider.error!,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: provider.refreshOrders,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('重试'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final now = DateTime.now();
    final filtered = provider.orders.where((o) {
      if (_onlyFlagged && !_flaggedIds.contains(o.id)) return false;
      if (_timeRangeDays > 0) {
        final dt = DateTime.tryParse(o.createTime.replaceFirst(' ', 'T'));
        if (dt != null && now.difference(dt).inDays >= _timeRangeDays) {
          return false;
        }
      }
      return true;
    }).toList();

    if (filtered.isEmpty) {
      return SliverFillRemaining(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.receipt_long_rounded,
                size: 56,
                color: colorScheme.outlineVariant,
              ),
              const SizedBox(height: 14),
              Text(
                _onlyFlagged ? '暂无已标记的异常订单' : '暂无订单',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
              ),
            ],
          ),
        ),
      );
    }

    return SliverPadding(
      padding: EdgeInsets.fromLTRB(horizontalPadding, 0, horizontalPadding, 24),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            if (index == filtered.length) {
              return Padding(
                padding: const EdgeInsets.only(top: 4, bottom: 12),
                child: OutlinedButton.icon(
                  onPressed:
                      provider.isLoadingMore ? null : provider.loadMoreOrders,
                  icon: provider.isLoadingMore
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.expand_more_rounded, size: 18),
                  label: Text(
                    provider.isLoadingMore
                        ? '加载中…'
                        : '加载更多（${provider.orders.length}/${provider.total}）',
                  ),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(46),
                  ),
                ),
              );
            }
            final order = filtered[index];
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _OrderCard(
                order: order,
                flagged: _flaggedIds.contains(order.id),
                onToggleFlag: () => _toggleFlag(order.id),
              ),
            );
          },
          childCount: filtered.length + (provider.hasMore ? 1 : 0),
        ),
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  final OrderData order;
  final bool flagged;
  final VoidCallback onToggleFlag;

  const _OrderCard({
    required this.order,
    this.flagged = false,
    required this.onToggleFlag,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final statusColor = _getStatusColor(order.status);

    return Card(
      child: InkWell(
        onTap: () => _showOrderDetails(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  _getStatusIcon(order.status),
                  color: statusColor,
                  size: 21,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            order.message.isNotEmpty
                                ? order.message
                                : '订单 #${order.id}',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          tooltip: flagged ? '取消异常标记' : '标记为异常扣费',
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          icon: Icon(
                            flagged ? Icons.flag_rounded : Icons.outlined_flag_rounded,
                            size: 18,
                            color: flagged ? colorScheme.error : colorScheme.outline,
                          ),
                          onPressed: onToggleFlag,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '¥${order.payment.toStringAsFixed(2)}',
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: flagged ? colorScheme.error : colorScheme.primary,
                            fontWeight: FontWeight.w700,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: statusColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            _getStatusText(order.status),
                            style: TextStyle(
                              fontSize: 11,
                              color: statusColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            order.createTime,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.chevron_right_rounded,
                color: colorScheme.onSurfaceVariant,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 完整订单详情底部面板（修复原 TODO 未实现功能）
  void _showOrderDetails(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final statusColor = _getStatusColor(order.status);
    final statusText = _getStatusText(order.status);

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 顶部状态与金额
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      _getStatusIcon(order.status),
                      color: statusColor,
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '订单详情',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          statusText,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: statusColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '¥${order.payment.toStringAsFixed(2)}',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: colorScheme.primary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // 详情列表
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest
                      .withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    _DetailRow(label: '订单编号', value: order.id),
                    const Divider(height: 18),
                    _DetailRow(
                      label: '订单说明',
                      value: order.message.isNotEmpty ? order.message : '—',
                    ),
                    const Divider(height: 18),
                    _DetailRow(label: '订单状态', value: statusText),
                    const Divider(height: 18),
                    _DetailRow(
                      label: '创建时间',
                      value: order.createTime.isNotEmpty
                          ? order.createTime
                          : '—',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: order.id));
                        Navigator.pop(sheetContext);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('已复制订单编号')),
                        );
                      },
                      icon: const Icon(Icons.copy_rounded, size: 18),
                      label: const Text('复制编号'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.pop(sheetContext),
                      child: const Text('关闭'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  static Color _getStatusColor(int status) {
    switch (status) {
      case 1:
        return Colors.orange;
      case 2:
        return Colors.blue;
      case 3:
        return Colors.green;
      case 4:
        return Colors.red;
      case 9:
      default:
        return Colors.grey;
    }
  }

  static IconData _getStatusIcon(int status) {
    switch (status) {
      case 1:
        return Icons.pending_rounded;
      case 2:
        return Icons.hourglass_top_rounded;
      case 3:
        return Icons.check_circle_rounded;
      case 4:
        return Icons.error_rounded;
      case 9:
        return Icons.cancel_rounded;
      default:
        return Icons.help_outline_rounded;
    }
  }

  static String _getStatusText(int status) {
    switch (status) {
      case 1:
        return '未付款';
      case 2:
        return '待确认';
      case 3:
        return '已付款';
      case 4:
        return '订单失败';
      case 9:
        return '已取消';
      default:
        return '未知状态';
    }
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 72,
          child: Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: SelectableText(
            value,
            textAlign: TextAlign.end,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}
