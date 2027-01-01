import 'dart:math';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../services/api_service.dart';
import '../utils/constants.dart';
import '../widgets/brand_logo_mark.dart';
import 'home_screen.dart';

/// 登录页面（极简现代卡片布局，适配手机与平板横屏）
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();
  final _codeController = TextEditingController();
  final _captchaController = TextEditingController();

  bool _agreedToTerms = false;
  int _countdown = 0;
  Uint8List? _captchaImage;
  bool _loadingCaptcha = false;
  double _captchaS = 0.5;

  @override
  void initState() {
    super.initState();
    _loadCaptcha();
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _codeController.dispose();
    _captchaController.dispose();
    super.dispose();
  }

  Future<void> _loadCaptcha() async {
    setState(() => _loadingCaptcha = true);

    Object? lastError;
    for (var attempt = 0; attempt < 3; attempt++) {
      try {
        _captchaS = Random().nextDouble();
        final r = DateTime.now().millisecondsSinceEpoch;

        final tempApiService = ApiService();
        final response = await tempApiService.getCaptcha(_captchaS, r);

        if (!mounted) return;
        if (response.statusCode == 200 && response.data != null) {
          setState(() {
            _captchaImage = Uint8List.fromList(response.data as List<int>);
            _loadingCaptcha = false;
          });
          return;
        }
        lastError = 'HTTP ${response.statusCode}';
      } catch (e) {
        lastError = e;
      }

      if (attempt < 2) {
        await Future.delayed(Duration(milliseconds: 800 * (attempt + 1)));
        if (!mounted) return;
      }
    }

    if (!mounted) return;
    setState(() => _loadingCaptcha = false);
    final errText = lastError?.toString() ?? '';
    final isDnsOrNet = errText.contains('Failed host lookup') ||
        errText.contains('SocketException') ||
        errText.contains('connection error') ||
        errText.contains('errno = 7') ||
        errText.contains('Network is unreachable');
    _showMessage(
      isDnsOrNet
          ? '网络暂不可用，请检查联网权限后点击刷新'
          : '验证码加载失败，请点击刷新重试',
    );
  }

  void _startCountdown() {
    if (!mounted) return;
    setState(() => _countdown = 60);

    Future.doWhile(() async {
      await Future.delayed(const Duration(seconds: 1));
      if (!mounted) return false;
      if (_countdown > 0) {
        setState(() => _countdown--);
        return true;
      }
      return false;
    });
  }

  Future<void> _getSmsCode() async {
    final phone = _phoneController.text.trim();
    final captcha = _captchaController.text.trim();

    if (phone.isEmpty) {
      _showMessage('请输入手机号');
      return;
    }
    if (!RegExp(r'^1[3-9]\d{9}$').hasMatch(phone)) {
      _showMessage('请输入有效的手机号');
      return;
    }
    if (captcha.isEmpty) {
      _showMessage('请输入图形验证码');
      return;
    }

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final success = await authProvider.getSmsCode(
      phone,
      captcha,
      _captchaS,
    );

    if (!mounted) return;
    if (success) {
      _startCountdown();
      _showMessage('验证码已发送');
    } else {
      _showMessage(authProvider.errorMessage ?? '获取验证码失败');
      _loadCaptcha();
    }
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;

    if (!_agreedToTerms) {
      _showMessage('请先勾选同意服务条款与隐私政策');
      return;
    }

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final success = await authProvider.login(
      _phoneController.text.trim(),
      _codeController.text.trim(),
      _captchaController.text.trim(),
    );

    if (!mounted) return;
    if (success) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const HomeScreen()),
      );
    } else {
      _showMessage(authProvider.errorMessage ?? '登录失败');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Consumer<AuthProvider>(
          builder: (context, authProvider, _) {
            return Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 24,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 32, 24, 28),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Center(child: BrandLogoMark(size: 76)),
                            const SizedBox(height: 18),
                            Text(
                              'Oasis-Next',
                              style: theme.textTheme.headlineMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.5,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '生活用水管理',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 32),

                            // 手机号
                            TextFormField(
                              controller: _phoneController,
                              keyboardType: TextInputType.phone,
                              textInputAction: TextInputAction.next,
                              decoration: const InputDecoration(
                                labelText: '手机号',
                                hintText: '请输入 11 位手机号',
                                prefixIcon: Icon(Icons.phone_android_rounded),
                              ),
                              validator: (value) {
                                final v = value?.trim() ?? '';
                                if (v.isEmpty) return '请输入手机号';
                                if (!RegExp(r'^1[3-9]\d{9}$').hasMatch(v)) {
                                  return '请输入有效的手机号';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),

                            // 图形验证码
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: TextFormField(
                                    controller: _captchaController,
                                    textInputAction: TextInputAction.next,
                                    decoration: const InputDecoration(
                                      labelText: '验证码',
                                      prefixIcon:
                                          Icon(Icons.verified_user_outlined),
                                    ),
                                    validator: (value) {
                                      if ((value?.trim() ?? '').isEmpty) {
                                        return '请输入图形验证码';
                                      }
                                      return null;
                                    },
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Semantics(
                                  button: true,
                                  label: '刷新图形验证码',
                                  child: Material(
                                    color: _captchaImage != null
                                        ? Colors.white
                                        : colorScheme.surfaceContainerHighest
                                            .withValues(alpha: 0.65),
                                    borderRadius: BorderRadius.circular(14),
                                    clipBehavior: Clip.antiAlias,
                                    child: InkWell(
                                      onTap: _loadCaptcha,
                                      child: SizedBox(
                                        width: 126,
                                        height: 54,
                                        child: _loadingCaptcha
                                            ? Center(
                                                child: SizedBox(
                                                  width: 20,
                                                  height: 20,
                                                  child:
                                                      CircularProgressIndicator(
                                                    strokeWidth: 2,
                                                    color: colorScheme.primary,
                                                  ),
                                                ),
                                              )
                                            : _captchaImage != null
                                                ? Padding(
                                                    padding: const EdgeInsets.symmetric(
                                                      horizontal: 4,
                                                      vertical: 2,
                                                    ),
                                                    child: Image.memory(
                                                      _captchaImage!,
                                                      fit: BoxFit.contain,
                                                    ),
                                                  )
                                                : Column(
                                                    mainAxisAlignment:
                                                        MainAxisAlignment
                                                            .center,
                                                    children: [
                                                      Icon(
                                                        Icons.refresh_rounded,
                                                        size: 20,
                                                        color:
                                                            colorScheme.primary,
                                                      ),
                                                      Text(
                                                        '点击刷新',
                                                        style: TextStyle(
                                                          fontSize: 11,
                                                          color: colorScheme
                                                              .onSurfaceVariant,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),

                            // 短信验证码
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: TextFormField(
                                    controller: _codeController,
                                    keyboardType: TextInputType.number,
                                    textInputAction: TextInputAction.done,
                                    onFieldSubmitted: (_) => _login(),
                                    decoration: const InputDecoration(
                                      labelText: '短信码',
                                      prefixIcon: Icon(Icons.sms_outlined),
                                    ),
                                    validator: (value) {
                                      if ((value?.trim() ?? '').isEmpty) {
                                        return AppConstants
                                            .hintVerificationCode;
                                      }
                                      return null;
                                    },
                                  ),
                                ),
                                const SizedBox(width: 10),
                                SizedBox(
                                  width: 118,
                                  height: 54,
                                  child: FilledButton.tonal(
                                    onPressed:
                                        _countdown > 0 ? null : _getSmsCode,
                                    style: FilledButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8),
                                    ),
                                    child: Text(
                                      _countdown > 0
                                          ? '${_countdown}s'
                                          : '获取验证码',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        fontFeatures: [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                      maxLines: 1,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),

                            // 同意条款
                            InkWell(
                              onTap: () => setState(
                                () => _agreedToTerms = !_agreedToTerms,
                              ),
                              borderRadius: BorderRadius.circular(10),
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 4),
                                child: Row(
                                  children: [
                                    SizedBox(
                                      width: 24,
                                      height: 24,
                                      child: Checkbox(
                                        value: _agreedToTerms,
                                        onChanged: (v) => setState(
                                          () => _agreedToTerms = v ?? false,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text.rich(
                                        TextSpan(
                                          text: '已阅读并同意',
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                            color: colorScheme.onSurfaceVariant,
                                          ),
                                          children: [
                                            TextSpan(
                                              text: '《服务条款》',
                                              style: TextStyle(
                                                color: colorScheme.primary,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            const TextSpan(text: '和'),
                                            TextSpan(
                                              text: '《隐私政策》',
                                              style: TextStyle(
                                                color: colorScheme.primary,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 24),

                            // 登录按钮
                            FilledButton(
                              onPressed: authProvider.isLoading ? null : _login,
                              style: FilledButton.styleFrom(
                                minimumSize: const Size.fromHeight(52),
                              ),
                              child: authProvider.isLoading
                                  ? SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.2,
                                        color: colorScheme.onPrimary,
                                      ),
                                    )
                                  : const Text('登录'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
