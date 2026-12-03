import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_shell.dart';
import '../../../core/config/app_config.dart';
import '../../../core/di/providers.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/quote_widgets.dart';
import '../../../shared/widgets/state_views.dart';

/// 设置页：API Key、数据源、缓存、关于（`docs/settings-page-api-token.md`）。
class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final tokenState = ref.watch(apiTokenControllerProvider);
    final masked = tokenState.valueOrNull == null
        ? '未配置'
        : TokenStoreMask.maskOrNull(tokenState.valueOrNull!);

    return Scaffold(
      appBar: const TabAppBar(title: '设置', showSearch: false),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.md,
          AppSpacing.page,
          AppSpacing.xxl,
        ),
        children: [
          SectionCard(
            title: 'API Key',
            trailing: TextButton(
              onPressed: () => context.push('/settings/token'),
              child: Text(tokenState.valueOrNull == null ? '去配置' : '更换'),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  masked,
                  style: TextStyle(
                    color: palette.text,
                    fontSize: 14,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  '仅保存在本机加密存储（flutter_secure_storage），不写入日志、'
                  '不上传第三方；请求时通过 X-api-key 头透传。',
                  style: TextStyle(
                    color: palette.muted,
                    fontSize: 12,
                    height: 1.6,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          SectionCard(
            title: '数据源',
            child: Column(
              children: [
                InfoRow(label: '接口地址', value: AppConfig.apiBaseUrl),
                const InfoRow(label: '提供方', value: '同花顺金融数据接口'),
                const InfoRow(label: '行情缓存', value: '盘中 30s / 盘后 5min'),
                const InfoRow(label: 'K 线缓存', value: '1 天'),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          SectionCard(
            title: '本地缓存',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '行情快照、K 线等缓存保留 ${AppConfig.cacheRetentionDays} 天；'
                  '清除后再次打开会重新请求接口。',
                  style: TextStyle(
                    color: palette.muted,
                    fontSize: 12,
                    height: 1.6,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                OutlinedButton.icon(
                  onPressed: () => _clearCache(context, ref),
                  icon: const Icon(Icons.delete_outline_rounded, size: 18),
                  label: const Text('清除缓存'),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          SectionCard(
            title: '关于',
            child: Column(
              children: [
                const InfoRow(
                  label: '版本',
                  value: '${AppConfig.appVersion} (MVP)',
                ),
                const InfoRow(
                  label: '技术栈',
                  value: 'Flutter · Riverpod · fl_chart',
                ),
                const InfoRow(label: '数据免责', value: '仅供参考，不构成投资建议'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _clearCache(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(quoteRepositoryProvider).clearCache();
      if (!context.mounted) {
        return;
      }
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('缓存已清除')));
    } catch (_) {
      if (!context.mounted) {
        return;
      }
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('清除失败，请重试')));
    }
  }
}

/// 设置页掩码展示（复用安全存储的掩码规则，避免重复实现）。
abstract final class TokenStoreMask {
  static String maskOrNull(String token) {
    if (token.length <= 4) {
      return '****';
    }
    return '${'*' * 8}${token.substring(token.length - 4)}';
  }
}
