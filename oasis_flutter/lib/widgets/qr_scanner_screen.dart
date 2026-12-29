import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:permission_handler/permission_handler.dart';

/// 二维码扫描页面
class QRScannerScreen extends StatefulWidget {
  const QRScannerScreen({super.key});

  @override
  State<QRScannerScreen> createState() => _QRScannerScreenState();
}

class _QRScannerScreenState extends State<QRScannerScreen>
    with WidgetsBindingObserver {
  MobileScannerController? _controller;
  bool _isScanned = false;
  bool _checkingPermission = true;
  bool _hasPermission = false;
  bool _permanentlyDenied = false;
  String? _startError;
  bool _starting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initScanner();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    final controller = _controller;
    _controller = null;
    if (controller != null) {
      unawaited(controller.dispose());
    }
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = _controller;
    if (controller == null || !_hasPermission || _isScanned) return;

    switch (state) {
      case AppLifecycleState.resumed:
        if (!controller.value.isRunning) {
          unawaited(_startCamera());
        }
        break;
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
        if (controller.value.isRunning) {
          unawaited(controller.stop());
        }
        break;
      case AppLifecycleState.detached:
        break;
    }
  }

  Future<void> _initScanner() async {
    if (!mounted) return;
    setState(() {
      _checkingPermission = true;
      _startError = null;
    });

    PermissionStatus status;
    try {
      status = await Permission.camera.status;
      if (!status.isGranted) {
        status = await Permission.camera.request();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _checkingPermission = false;
        _hasPermission = false;
        _permanentlyDenied = false;
        _startError = '无法请求相机权限：$e';
      });
      return;
    }

    if (!mounted) return;

    if (!status.isGranted) {
      setState(() {
        _checkingPermission = false;
        _hasPermission = false;
        _permanentlyDenied = status.isPermanentlyDenied;
      });
      return;
    }

    // 每次重新初始化时重建控制器，避免原生 CameraX 状态残留导致空指针异常
    final oldController = _controller;
    _controller = MobileScannerController(
      autoStart: false,
      detectionSpeed: DetectionSpeed.noDuplicates,
      facing: CameraFacing.back,
      torchEnabled: false,
    );
    if (oldController != null) {
      unawaited(oldController.dispose());
    }

    setState(() {
      _checkingPermission = false;
      _hasPermission = true;
      _permanentlyDenied = false;
      _startError = null;
    });

    // 等 MobileScanner 组件挂载完成再启动相机，避免原生视图尚未绑定导致的 getClass() NPE
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(_startCamera());
      }
    });
  }

  Future<void> _startCamera() async {
    final controller = _controller;
    if (controller == null || _starting || _isScanned) return;
    _starting = true;
    try {
      await controller.start();
      if (mounted && _startError != null) {
        setState(() {
          _startError = null;
        });
      }
    } on MobileScannerException catch (e) {
      if (!mounted) return;
      setState(() {
        _startError = e.errorDetails?.message ?? _friendlyError(e.errorCode);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _startError = '相机启动失败：$e';
      });
    } finally {
      _starting = false;
    }
  }

  String _friendlyError(MobileScannerErrorCode code) {
    switch (code) {
      case MobileScannerErrorCode.permissionDenied:
        return '未获得相机权限，请在系统设置中开启';
      case MobileScannerErrorCode.unsupported:
        return '当前设备不支持扫码';
      case MobileScannerErrorCode.controllerUninitialized:
        return '相机尚未初始化，请重试';
      case MobileScannerErrorCode.controllerAlreadyInitialized:
        return '相机已启动';
      case MobileScannerErrorCode.controllerDisposed:
        return '相机已关闭';
      case MobileScannerErrorCode.genericError:
        return '无法打开相机，请重试';
    }
  }

  void _onDetect(BarcodeCapture capture) {
    if (_isScanned) return;

    final List<Barcode> barcodes = capture.barcodes;
    for (final barcode in barcodes) {
      final String? code = barcode.rawValue;
      if (code != null && code.isNotEmpty) {
        HapticFeedback.mediumImpact();
        setState(() {
          _isScanned = true;
        });
        final controller = _controller;
        if (controller != null) {
          unawaited(controller.stop());
        }
        Navigator.pop(context, code);
        break;
      }
    }
  }

  Widget _buildErrorView({
    required ColorScheme colorScheme,
    required String title,
    required String message,
    required String actionLabel,
    required VoidCallback onAction,
    IconData icon = Icons.error_outline_rounded,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 56,
              color: colorScheme.error,
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: Colors.white,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.white70,
                  ),
            ),
            const SizedBox(height: 20),
            FilledButton.tonal(
              onPressed: onAction,
              child: Text(actionLabel),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final controller = _controller;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          '扫描二维码',
          style: TextStyle(color: Colors.white),
        ),
        actions: [
          if (controller != null && _hasPermission)
            IconButton(
              icon: ValueListenableBuilder<MobileScannerState>(
                valueListenable: controller,
                builder: (context, state, child) {
                  final isOn = state.torchState == TorchState.on;
                  return Icon(
                    isOn ? Icons.flash_on_rounded : Icons.flash_off_rounded,
                    color: Colors.white,
                  );
                },
              ),
              onPressed: () async {
                try {
                  await controller.toggleTorch();
                } catch (_) {
                  // 忽略设备不支持或相机未就绪时的异常
                }
              },
              tooltip: '闪光灯',
            ),
        ],
      ),
      body: Stack(
        children: [
          if (_checkingPermission)
            const Center(
              child: CircularProgressIndicator(color: Colors.white),
            )
          else if (!_hasPermission)
            _buildErrorView(
              colorScheme: colorScheme,
              icon: Icons.no_photography_outlined,
              title: '需要相机权限',
              message: _startError ??
                  (_permanentlyDenied ? '请在系统设置中允许使用相机' : '请授权相机权限以扫描二维码'),
              actionLabel: _permanentlyDenied ? '打开设置' : '授予权限',
              onAction: () async {
                if (_permanentlyDenied) {
                  await openAppSettings();
                  if (mounted) {
                    unawaited(_initScanner());
                  }
                } else {
                  unawaited(_initScanner());
                }
              },
            )
          else if (_startError != null)
            _buildErrorView(
              colorScheme: colorScheme,
              title: '相机错误',
              message: _startError!,
              actionLabel: '重试',
              onAction: _initScanner,
            )
          else if (controller != null)
            MobileScanner(
              controller: controller,
              onDetect: _onDetect,
              errorBuilder: (context, error, child) {
                return _buildErrorView(
                  colorScheme: colorScheme,
                  title: '相机错误',
                  message: error.errorDetails?.message ??
                      _friendlyError(error.errorCode),
                  actionLabel: '重试',
                  onAction: _initScanner,
                );
              },
            ),

          // 扫描框遮罩
          if (_hasPermission && _startError == null)
            IgnorePointer(
              child: CustomPaint(
                painter: _ScannerOverlayPainter(colorScheme: colorScheme),
                child: Container(),
              ),
            ),

          // 底部提示
          if (_hasPermission && _startError == null)
            Positioned(
              left: 0,
              right: 0,
              bottom: 100,
              child: Center(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: const Text(
                    '将二维码放入框内即可自动扫描',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// 扫描框遮罩绘制
class _ScannerOverlayPainter extends CustomPainter {
  final ColorScheme colorScheme;

  _ScannerOverlayPainter({required this.colorScheme});

  @override
  void paint(Canvas canvas, Size size) {
    final double scanAreaSize = size.width * 0.7;
    final Rect scanRect = Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2),
      width: scanAreaSize,
      height: scanAreaSize,
    );

    // 绘制半透明遮罩
    final Paint backgroundPaint = Paint()
      ..color = Colors.black54
      ..style = PaintingStyle.fill;

    final Path backgroundPath = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height));

    final Path transparentPath = Path()
      ..addRRect(RRect.fromRectAndRadius(scanRect, const Radius.circular(16)));

    final Path overlayPath = Path.combine(
      PathOperation.difference,
      backgroundPath,
      transparentPath,
    );

    canvas.drawPath(overlayPath, backgroundPaint);

    // 绘制扫描框边角
    final Paint cornerPaint = Paint()
      ..color = colorScheme.primary
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    const double cornerLength = 30;

    // 左上角
    canvas.drawLine(
      Offset(scanRect.left, scanRect.top + cornerLength),
      Offset(scanRect.left, scanRect.top),
      cornerPaint,
    );
    canvas.drawLine(
      Offset(scanRect.left, scanRect.top),
      Offset(scanRect.left + cornerLength, scanRect.top),
      cornerPaint,
    );

    // 右上角
    canvas.drawLine(
      Offset(scanRect.right - cornerLength, scanRect.top),
      Offset(scanRect.right, scanRect.top),
      cornerPaint,
    );
    canvas.drawLine(
      Offset(scanRect.right, scanRect.top),
      Offset(scanRect.right, scanRect.top + cornerLength),
      cornerPaint,
    );

    // 左下角
    canvas.drawLine(
      Offset(scanRect.left, scanRect.bottom - cornerLength),
      Offset(scanRect.left, scanRect.bottom),
      cornerPaint,
    );
    canvas.drawLine(
      Offset(scanRect.left, scanRect.bottom),
      Offset(scanRect.left + cornerLength, scanRect.bottom),
      cornerPaint,
    );

    // 右下角
    canvas.drawLine(
      Offset(scanRect.right - cornerLength, scanRect.bottom),
      Offset(scanRect.right, scanRect.bottom),
      cornerPaint,
    );
    canvas.drawLine(
      Offset(scanRect.right, scanRect.bottom - cornerLength),
      Offset(scanRect.right, scanRect.bottom),
      cornerPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
