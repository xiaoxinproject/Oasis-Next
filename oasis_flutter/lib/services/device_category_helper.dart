import 'package:flutter/material.dart';

/// 设备品类识别辅助（饮水 / 淋浴 / 洗衣 / 吹风 / 其他）
enum DeviceCategory { drinking, shower, laundry, dryer, other }

class DeviceCategoryInfo {
  final DeviceCategory category;
  final String label;
  final IconData icon;
  final int? defaultTimerMinutes;

  const DeviceCategoryInfo({
    required this.category,
    required this.label,
    required this.icon,
    this.defaultTimerMinutes,
  });
}

class DeviceCategoryHelper {
  DeviceCategoryHelper._();

  static DeviceCategoryInfo detect({String? name, String? note, String? location}) {
    final text = '${name ?? ''} ${note ?? ''} ${location ?? ''}'.toLowerCase();
    if (_containsAny(text, ['洗衣', '洗烘', '滚筒', '波轮', '烘干', 'wash', 'laundry'])) {
      return const DeviceCategoryInfo(
        category: DeviceCategory.laundry,
        label: '洗衣',
        icon: Icons.local_laundry_service_rounded,
        defaultTimerMinutes: 35,
      );
    }
    if (_containsAny(text, ['吹风', '电吹', '干发', 'dryer', 'hair'])) {
      return const DeviceCategoryInfo(
        category: DeviceCategory.dryer,
        label: '吹风',
        icon: Icons.air_rounded,
        defaultTimerMinutes: 5,
      );
    }
    if (_containsAny(text, ['淋浴', '洗澡', '沐浴', '浴室', '热水器', '花洒', 'shower', 'bath'])) {
      return const DeviceCategoryInfo(
        category: DeviceCategory.shower,
        label: '淋浴',
        icon: Icons.shower_rounded,
        defaultTimerMinutes: 15,
      );
    }
    if (_containsAny(text, ['饮水', '直饮', '开水', '水机', '喝水', '纯水', 'water', 'drink'])) {
      return const DeviceCategoryInfo(
        category: DeviceCategory.drinking,
        label: '饮水',
        icon: Icons.water_drop_rounded,
      );
    }
    return const DeviceCategoryInfo(
      category: DeviceCategory.other,
      label: '设备',
      icon: Icons.devices_other_rounded,
    );
  }

  static bool _containsAny(String source, List<String> keywords) {
    for (final k in keywords) {
      if (source.contains(k)) return true;
    }
    return false;
  }
}
