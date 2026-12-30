import 'dart:io';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

/// APK 下载和安装管理器（已实现真实取消下载与 Android SDK 版本检测）
class ApkInstaller {
  static const MethodChannel _channel =
      MethodChannel('xiaoxin.oasis.next/apk_installer');

  static http.Client? _activeClient;
  static IOSink? _activeSink;
  static String? _activeFilePath;
  static bool _isCancelled = false;

  /// 下载 APK 文件
  static Future<String?> downloadApk(
    String url, {
    Function(int received, int total)? onProgress,
    Function(String filePath)? onComplete,
    Function(String error)? onError,
  }) async {
    _isCancelled = false;
    http.Client? client;
    IOSink? sink;
    String? filePath;

    try {
      final hasPermission = await _requestStoragePermission();
      if (!hasPermission) {
        onError?.call('需要存储权限才能下载更新');
        return null;
      }

      final downloadDir = await _getPublicDownloadDirectory();
      if (downloadDir == null) {
        onError?.call('无法访问下载目录');
        return null;
      }

      final fileName =
          'oasis_next_update_${DateTime.now().millisecondsSinceEpoch}.apk';
      filePath = '${downloadDir.path}/$fileName';
      _activeFilePath = filePath;

      client = http.Client();
      _activeClient = client;

      final request = http.Request('GET', Uri.parse(url));
      final response = await client.send(request);

      if (_isCancelled) {
        await _cleanupPartialFile(filePath);
        return null;
      }

      if (response.statusCode != 200) {
        onError?.call('下载失败: HTTP ${response.statusCode}');
        return null;
      }

      final totalBytes = response.contentLength ?? 0;
      var receivedBytes = 0;

      final file = File(filePath);
      sink = file.openWrite();
      _activeSink = sink;

      await for (final chunk in response.stream) {
        if (_isCancelled) {
          await sink?.close();
          sink = null;
          _activeSink = null;
          await _cleanupPartialFile(filePath);
          return null;
        }
        sink?.add(chunk);
        receivedBytes += chunk.length;

        if (totalBytes > 0) {
          onProgress?.call(receivedBytes, totalBytes);
        }
      }

      await sink?.close();
      sink = null;
      _activeSink = null;

      onComplete?.call(filePath);
      return filePath;
    } catch (e) {
      if (sink != null) {
        try {
          await sink?.close();
        } catch (_) {}
      }
      if (_isCancelled) {
        if (filePath != null) await _cleanupPartialFile(filePath);
        return null;
      }
      if (filePath != null) await _cleanupPartialFile(filePath);
      if (kDebugMode) {
        debugPrint('下载APK时发生错误: $e');
      }
      onError?.call(e.toString());
      return null;
    } finally {
      client?.close();
      if (identical(_activeClient, client)) _activeClient = null;
      if (identical(_activeSink, sink)) _activeSink = null;
      if (_activeFilePath == filePath) _activeFilePath = null;
    }
  }

  /// 安装 APK 文件
  static Future<bool> installApk(String filePath) async {
    try {
      final file = File(filePath);
      if (!await file.exists()) {
        return false;
      }

      if (Platform.isAndroid) {
        final hasPermission = await _requestInstallPermission();
        if (!hasPermission) {
          return false;
        }
      }

      final result =
          await _channel.invokeMethod('installApk', {'filePath': filePath});
      return result == true;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('安装APK时发生错误: $e');
      }
      return false;
    }
  }

  /// 真实获取 Android API Level
  static Future<int> _getAndroidSdkInt() async {
    try {
      if (Platform.isAndroid) {
        final info = await DeviceInfoPlugin().androidInfo;
        return info.version.sdkInt;
      }
      return 0;
    } catch (_) {
      return 33;
    }
  }

  /// 获取公共 Download/Oasis-Next 目录，失败则回退到应用私有目录
  static Future<Directory?> _getPublicDownloadDirectory() async {
    try {
      if (Platform.isAndroid) {
        final sdkInt = await _getAndroidSdkInt();
        if (sdkInt <= 29) {
          final publicDownload =
              Directory('/storage/emulated/0/Download/Oasis-Next');
          if (!await publicDownload.exists()) {
            await publicDownload.create(recursive: true);
          }
          return publicDownload;
        }
      }
      final directory = await getExternalStorageDirectory();
      if (directory != null) {
        final downloadDir = Directory('${directory.path}/Download/Oasis-Next');
        if (!await downloadDir.exists()) {
          await downloadDir.create(recursive: true);
        }
        return downloadDir;
      }
      return null;
    } catch (_) {
      try {
        final directory = await getExternalStorageDirectory();
        if (directory != null) {
          final downloadDir =
              Directory('${directory.path}/Download/Oasis-Next');
          if (!await downloadDir.exists()) {
            await downloadDir.create(recursive: true);
          }
          return downloadDir;
        }
      } catch (_) {}
      return null;
    }
  }

  static Future<bool> _requestStoragePermission() async {
    try {
      if (Platform.isAndroid) {
        final sdkInt = await _getAndroidSdkInt();
        if (sdkInt >= 29) return true;
        final status = await Permission.storage.request();
        return status.isGranted;
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> _requestInstallPermission() async {
    try {
      if (Platform.isAndroid) {
        final sdkInt = await _getAndroidSdkInt();
        if (sdkInt >= 26) {
          final status = await Permission.requestInstallPackages.request();
          if (!status.isGranted) {
            await openAppSettings();
            return false;
          }
          return true;
        }
        return true;
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<void> _cleanupPartialFile(String path) async {
    try {
      final f = File(path);
      if (await f.exists()) {
        await f.delete();
      }
    } catch (_) {}
  }

  /// 取消当前下载并清理临时文件
  static void cancelDownload() {
    _isCancelled = true;
    try {
      _activeClient?.close();
    } catch (_) {}
    final sink = _activeSink;
    _activeSink = null;
    if (sink != null) {
      sink.close().catchError((_) {});
    }
    final path = _activeFilePath;
    _activeFilePath = null;
    if (path != null) {
      _cleanupPartialFile(path);
    }
  }
}
