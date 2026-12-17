import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/di/providers.dart';
import '../../../core/error/app_error.dart';
import '../../../core/security/api_key_input.dart';
import '../../../l10n/l10n.dart';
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
      setState(() => _error = L10n.current.onboardingKeyEmptyError);
      return;
    }
    if (key.length < 8) {
      setState(() => _error = L10n.current.onboardingKeyIncompleteError);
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
    showAppNotice(context, L10n.current.onboardingApplyUrlCopied);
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
                L10n.current.onboardingWelcomeTitle,
                textAlign: TextAlign.center,
                style: AppTextStyles.display.copyWith(color: palette.text),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                L10n.current.onboardingWelcomeSubtitle,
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
                title: L10n.current.onboardingStep1Title,
                description: L10n.current.onboardingStep1Description(_applyUrl),
              ),
              const SizedBox(height: AppSpacing.md),
              _StepItem(
                index: 2,
                title: L10n.current.onboardingStep2Title,
                description: L10n.current.onboardingStep2Description,
              ),
              const SizedBox(height: AppSpacing.md),
              _StepItem(
                index: 3,
                title: L10n.current.onboardingStep3Title,
                description: L10n.current.onboardingStep3Description,
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: _copyApplyUrl,
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  label: Text(L10n.current.onboardingCopyApplyUrl),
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
                  hintText: L10n.current.onboardingKeyHint,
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
                L10n.current.onboardingVerifyButton,
                expanded: true,
                loading: _submitting,
                onPressed: _submitting ? null : _submit,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                L10n.current.onboardingFooterNote,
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
