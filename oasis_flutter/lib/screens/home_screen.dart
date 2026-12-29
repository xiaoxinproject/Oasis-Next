import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'device_screen.dart';
import 'wallet_screen.dart';
import 'order_screen.dart';
import 'settings_screen.dart';
import '../widgets/brand_logo_mark.dart';

/// 主导航页面（自适应手机底部导航栏 / 平板横屏侧边导航栏 + 快捷键支持）
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  static const List<Widget> _pages = [
    DeviceScreen(),
    WalletScreen(),
    OrderScreen(),
    SettingsScreen(),
  ];

  static const _items = <({IconData icon, IconData selectedIcon, String label})>[
    (
      icon: Icons.devices_outlined,
      selectedIcon: Icons.devices_rounded,
      label: '设备',
    ),
    (
      icon: Icons.account_balance_wallet_outlined,
      selectedIcon: Icons.account_balance_wallet_rounded,
      label: '钱包',
    ),
    (
      icon: Icons.receipt_long_outlined,
      selectedIcon: Icons.receipt_long_rounded,
      label: '订单',
    ),
    (
      icon: Icons.settings_outlined,
      selectedIcon: Icons.settings_rounded,
      label: '设置',
    ),
  ];

  void _selectIndex(int index) {
    if (index == _selectedIndex) return;
    setState(() => _selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final width = MediaQuery.sizeOf(context).width;
    final useRail = width >= 760;

    final bodyContent = IndexedStack(
      index: _selectedIndex,
      children: _pages,
    );

    final scaffold = useRail
        ? Scaffold(
            body: Row(
              children: [
                NavigationRail(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: _selectIndex,
                  labelType: NavigationRailLabelType.all,
                  minWidth: 76,
                  leading: const Padding(
                    padding: EdgeInsets.only(top: 12, bottom: 16),
                    child: BrandLogoMark(size: 40),
                  ),
                  destinations: [
                    for (final item in _items)
                      NavigationRailDestination(
                        icon: Icon(item.icon),
                        selectedIcon: Icon(item.selectedIcon),
                        label: Text(item.label),
                      ),
                  ],
                ),
                VerticalDivider(
                  width: 1,
                  thickness: 0.8,
                  color: colorScheme.outlineVariant.withValues(alpha: 0.6),
                ),
                Expanded(child: bodyContent),
              ],
            ),
          )
        : Scaffold(
            body: bodyContent,
            bottomNavigationBar: DecoratedBox(
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(
                    color: colorScheme.outlineVariant.withValues(alpha: 0.55),
                    width: 0.8,
                  ),
                ),
              ),
              child: NavigationBar(
                selectedIndex: _selectedIndex,
                onDestinationSelected: _selectIndex,
                destinations: [
                  for (final item in _items)
                    NavigationDestination(
                      icon: Icon(item.icon),
                      selectedIcon: Icon(item.selectedIcon),
                      label: item.label,
                    ),
                ],
              ),
            ),
          );

    // 外接蓝牙键盘快捷键：Ctrl/Cmd + 1..4 切换标签页
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.digit1, control: true): () =>
            _selectIndex(0),
        const SingleActivator(LogicalKeyboardKey.digit2, control: true): () =>
            _selectIndex(1),
        const SingleActivator(LogicalKeyboardKey.digit3, control: true): () =>
            _selectIndex(2),
        const SingleActivator(LogicalKeyboardKey.digit4, control: true): () =>
            _selectIndex(3),
        const SingleActivator(LogicalKeyboardKey.digit1, meta: true): () =>
            _selectIndex(0),
        const SingleActivator(LogicalKeyboardKey.digit2, meta: true): () =>
            _selectIndex(1),
        const SingleActivator(LogicalKeyboardKey.digit3, meta: true): () =>
            _selectIndex(2),
        const SingleActivator(LogicalKeyboardKey.digit4, meta: true): () =>
            _selectIndex(3),
      },
      child: Focus(autofocus: false, child: scaffold),
    );
  }
}
