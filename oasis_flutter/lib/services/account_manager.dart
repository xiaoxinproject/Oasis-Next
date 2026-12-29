import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/auth_models.dart';

/// 已保存的本地账号会话
class SavedAccount {
  final String id;
  final String phone;
  final String username;
  final String? avatar;
  final String token;
  final String userJson;
  final int lastUsedMs;

  const SavedAccount({
    required this.id,
    required this.phone,
    required this.username,
    this.avatar,
    required this.token,
    required this.userJson,
    required this.lastUsedMs,
  });

  String get displayName => username.isNotEmpty ? username : phone;

  String get maskedPhone {
    if (phone.length < 7) return phone;
    return '${phone.substring(0, 3)}****${phone.substring(phone.length - 4)}';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'phone': phone,
        'username': username,
        'avatar': avatar,
        'token': token,
        'userJson': userJson,
        'lastUsedMs': lastUsedMs,
      };

  factory SavedAccount.fromJson(Map<String, dynamic> json) => SavedAccount(
        id: json['id']?.toString() ?? '',
        phone: json['phone']?.toString() ?? '',
        username: json['username']?.toString() ?? '',
        avatar: json['avatar']?.toString(),
        token: json['token']?.toString() ?? '',
        userJson: json['userJson']?.toString() ?? '{}',
        lastUsedMs: (json['lastUsedMs'] as num?)?.toInt() ?? 0,
      );
}

/// 多账号本地会话管理器
class AccountManager {
  AccountManager._();

  static const String _prefsKey = 'saved_accounts_v1';

  static Future<List<SavedAccount>> loadAccounts() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey);
      if (raw == null || raw.isEmpty) return [];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      final list = decoded
          .whereType<Map>()
          .map((e) => SavedAccount.fromJson(Map<String, dynamic>.from(e)))
          .where((a) => a.phone.isNotEmpty && a.token.isNotEmpty)
          .toList();
      list.sort((a, b) => b.lastUsedMs.compareTo(a.lastUsedMs));
      return list;
    } catch (_) {
      return [];
    }
  }

  static Future<void> _persist(List<SavedAccount> accounts) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _prefsKey,
      jsonEncode(accounts.map((a) => a.toJson()).toList()),
    );
  }

  static Future<void> upsertCurrent(User user, String token) async {
    final phone = (user.phone ?? user.phoneNumber ?? '').trim();
    if (token.isEmpty || phone.isEmpty) return;
    final list = await loadAccounts();
    final id = user.id.isNotEmpty ? user.id : phone;
    final entry = SavedAccount(
      id: id,
      phone: phone,
      username: user.username,
      avatar: user.avatar,
      token: token,
      userJson: jsonEncode(user.toJson()),
      lastUsedMs: DateTime.now().millisecondsSinceEpoch,
    );
    final idx = list.indexWhere((a) => a.id == id || a.phone == phone);
    if (idx >= 0) {
      list[idx] = entry;
    } else {
      list.insert(0, entry);
    }
    list.sort((a, b) => b.lastUsedMs.compareTo(a.lastUsedMs));
    await _persist(list);
  }

  static Future<void> removeAccount(String idOrPhone) async {
    final list = await loadAccounts();
    list.removeWhere((a) => a.id == idOrPhone || a.phone == idOrPhone);
    await _persist(list);
  }
}
