import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'brand_logo_mark.dart';

/// 应用关于弹窗（从 settings_screen.dart 拆分）
Future<void> showSettingsAboutDialog({
  required BuildContext context,
  required String appVersion,
  required String buildNumber,
  required String buildDate,
}) {
  final colorScheme = Theme.of(context).colorScheme;
  return showDialog(
    context: context,
    builder: (dialogContext) => Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 顶部拖动条
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 24),
              const BrandLogoMark(size: 72),
              const SizedBox(height: 16),
              Text(
                'Oasis-Next',
                style: Theme.of(dialogContext).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                '生活用水管理应用',
                style: TextStyle(
                  color: colorScheme.onSurfaceVariant,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 24),
              // 信息列表
              Container(
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(16),
                ),
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _AboutInfoRow(
                      icon: Icons.info_outline_rounded,
                      label: '版本号',
                      value: appVersion,
                    ),
                    const Divider(height: 16),
                    _AboutInfoRow(
                      icon: Icons.tag_rounded,
                      label: '构建号',
                      value: buildNumber.isNotEmpty ? buildNumber : 'Unknown',
                    ),
                    const Divider(height: 16),
                    _AboutInfoRow(
                      icon: Icons.calendar_today_rounded,
                      label: '构建时间',
                      value: buildDate,
                    ),
                    const Divider(height: 16),
                    const _AboutInfoRow(
                      icon: Icons.code_rounded,
                      label: '框架',
                      value: 'Flutter',
                    ),
                    const Divider(height: 16),
                    const _AboutInfoRow(
                      icon: Icons.person_outline_rounded,
                      label: '作者',
                      value: 'xiaoxinproject',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              // 按钮
              Row(
                children: [
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: () async {
                        Navigator.pop(dialogContext);
                        final uri = Uri.parse(
                          'https://github.com/xiaoxinproject/Oasis-Next',
                        );
                        if (await canLaunchUrl(uri)) {
                          await launchUrl(
                            uri,
                            mode: LaunchMode.externalApplication,
                          );
                        }
                      },
                      icon: const Icon(Icons.code_rounded, size: 20),
                      label: const Text('GitHub'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => Navigator.pop(dialogContext),
                      icon: const Icon(Icons.check_rounded, size: 20),
                      label: const Text('确定'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _AboutInfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _AboutInfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(icon, size: 20, color: colorScheme.onSurfaceVariant),
          const SizedBox(width: 12),
          Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  value,
                  maxLines: 1,
                  textAlign: TextAlign.end,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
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
