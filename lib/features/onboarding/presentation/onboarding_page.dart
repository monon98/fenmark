import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/di/providers.dart';
import '../../../core/error/app_error.dart';
import '../../../core/security/api_key_input.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/top_toast.dart';
import '../../../shared/widgets/max_content_width.dart';

/// 首次启动引导页：说明如何获取 Key、录入并做一次真实请求验证
/// （`docs/settings-page-api-token.md` §2.6）。
class OnboardingPage extends ConsumerStatefulWidget {
  const OnboardingPage({super.key});

  @override
  ConsumerState<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends ConsumerState<OnboardingPage> {
  final TextEditingController _keyController = TextEditingController();
  bool _obscure = true;
  bool _submitting = false;
  String? _error;

  /// 申请地址复用全局配置，避免在页面里硬编码第二份 URL。
  static const String _applyUrl = AppConfig.apiBaseUrl;

  @override
  void dispose() {
    _keyController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    // 提交前统一清洗：trim、去空白行、去首尾引号（粘贴场景最常见）。
    final key = ApiKeyInput.normalize(_keyController.text);
    if (key != _keyController.text) {
      _keyController.value = TextEditingValue(
        text: key,
        selection: TextSelection.collapsed(offset: key.length),
      );
    }
    if (key.isEmpty) {
      setState(() => _error = '请粘贴从控制台复制的 API Key');
      return;
    }
    if (key.length < 8) {
      setState(() => _error = 'API Key 不完整（至少 8 位），请回到控制台重新复制完整内容');
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    final tokenController = ref.read(apiTokenControllerProvider.notifier);
    await tokenController.save(key);
    try {
      // 用最小请求验证 Key 是否可用（贵州茅台：600519.SH）。
      await ref.read(hithinkClientProvider).searchTickers('600519', limit: 1);
      if (!mounted) {
        return;
      }
      // 只有验证成功才进入主界面。
      context.go('/market');
    } on AppException catch (e) {
      await tokenController.clear();
      if (!mounted) {
        return;
      }
      // 只回滚存储，不清空输入框：保留内容便于用户修正后重试。
      setState(() => _error = e.error.userMessage);
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  Future<void> _copyApplyUrl() async {
    await Clipboard.setData(const ClipboardData(text: _applyUrl));
    if (!mounted) {
      return;
    }
    showAppNotice(context, '申请地址已复制');
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Scaffold(
      body: MaxContentWidth(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.xxxl,
              AppSpacing.page,
              AppSpacing.xxl,
            ),
            children: [
              Center(
                child: Container(
                  width: 64,
                  height: 64,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: palette.brand,
                    borderRadius: AppRadius.xlAll,
                    boxShadow: AppShadow.floating(palette),
                  ),
                  child: Text(
                    'FP',
                    style: AppTextStyles.display.copyWith(
                      color: palette.panel,
                      letterSpacing: 1,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                '欢迎使用 Fenmark',
                textAlign: TextAlign.center,
                style: AppTextStyles.display.copyWith(color: palette.text),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'A 股行情 · 自选股 · K 线，数据来自同花顺金融数据接口',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: palette.muted,
                  fontSize: 13,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),
              _StepItem(
                index: 1,
                title: '注册同花顺金融数据平台',
                description: '打开 $_applyUrl，使用手机号注册并登录。',
              ),
              const SizedBox(height: AppSpacing.md),
              _StepItem(
                index: 2,
                title: '创建应用并获取 API Key',
                description: '在控制台创建应用，进入「API Key」页复制 X-api-key 的完整内容。',
              ),
              const SizedBox(height: AppSpacing.md),
              _StepItem(
                index: 3,
                title: '粘贴到下方并验证',
                description: 'Key 只保存在本机加密存储，不会上传到任何第三方服务器。',
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: _copyApplyUrl,
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  label: const Text('复制申请地址'),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              TextField(
                controller: _keyController,
                enabled: !_submitting,
                obscureText: _obscure,
                enableSuggestions: false,
                autocorrect: false,
                style: TextStyle(color: palette.text, fontSize: 14),
                onChanged: (_) {
                  if (_error != null) {
                    setState(() => _error = null);
                  }
                },
                decoration: InputDecoration(
                  labelText: 'API Key',
                  hintText: '粘贴 X-api-key 内容',
                  filled: true,
                  fillColor: palette.panel2,
                  border: const OutlineInputBorder(
                    borderRadius: AppRadius.mdAll,
                    borderSide: BorderSide.none,
                  ),
                  suffixIcon: IconButton(
                    onPressed: () => setState(() => _obscure = !_obscure),
                    icon: Icon(
                      _obscure
                          ? Icons.visibility_off_rounded
                          : Icons.visibility_rounded,
                      size: 20,
                      color: palette.muted,
                    ),
                  ),
                ),
                onSubmitted: (_) => _submitting ? null : _submit(),
              ),
              if (_error != null) ...[
                const SizedBox(height: AppSpacing.md),
                Text(
                  _error!,
                  style: TextStyle(color: palette.upText, fontSize: 13),
                ),
              ],
              const SizedBox(height: AppSpacing.xl),
              AppButton(
                '验证并进入',
                expanded: true,
                loading: _submitting,
                onPressed: _submitting ? null : _submit,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                '服务端状态码非 0 时会给出中文提示；Key 校验失败将自动清除，不会残留。',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: palette.muted,
                  fontSize: 12,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepItem extends StatelessWidget {
  const _StepItem({
    required this.index,
    required this.title,
    required this.description,
  });

  final int index;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 24,
          height: 24,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: palette.brandSoft,
            shape: BoxShape.circle,
          ),
          child: Text(
            '$index',
            style: TextStyle(
              color: palette.brand,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: palette.text,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                description,
                style: TextStyle(
                  color: palette.muted,
                  fontSize: 12,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
