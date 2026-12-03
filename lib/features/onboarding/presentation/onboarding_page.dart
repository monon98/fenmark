import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/providers.dart';
import '../../../core/error/app_error.dart';
import '../../../shared/tokens/tokens.dart';

/// 首次启动引导页：录入 API Key 并做一次真实请求验证
/// （`docs/settings-page-api-token.md`）。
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

  @override
  void dispose() {
    _keyController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final key = _keyController.text.trim();
    if (key.length < 8) {
      setState(() => _error = 'API Key 至少 8 位，请从同花顺数据接口控制台复制完整 Key');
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
      context.go('/market');
    } on AppException catch (e) {
      await tokenController.clear();
      if (!mounted) {
        return;
      }
      setState(() => _error = e.error.userMessage);
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Scaffold(
      body: SafeArea(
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
                  style: TextStyle(
                    color: palette.panel,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1,
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              '欢迎使用 FinPulse',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: palette.text,
                fontSize: 22,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'A 股行情 · 自选股 · K 线，数据来自同花顺金融数据接口',
              textAlign: TextAlign.center,
              style: TextStyle(color: palette.muted, fontSize: 13, height: 1.5),
            ),
            const SizedBox(height: AppSpacing.xxl),
            _StepItem(
              index: 1,
              title: '获取 API Key',
              description: '登录同花顺数据接口控制台（fuyao.aicubes.cn），创建应用并复制 API Key。',
            ),
            const SizedBox(height: AppSpacing.md),
            _StepItem(
              index: 2,
              title: '粘贴并验证',
              description: 'Key 只保存在本机加密存储，不会上传到任何第三方服务器。',
            ),
            const SizedBox(height: AppSpacing.xxl),
            TextField(
              controller: _keyController,
              obscureText: _obscure,
              enableSuggestions: false,
              autocorrect: false,
              style: TextStyle(color: palette.text, fontSize: 14),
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
              Text(_error!, style: TextStyle(color: palette.up, fontSize: 13)),
            ],
            const SizedBox(height: AppSpacing.xl),
            FilledButton(
              onPressed: _submitting ? null : _submit,
              child: _submitting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('验证并进入'),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              '服务端状态码非 0 时会给出中文提示；Key 校验失败将自动清除，不会残留。',
              textAlign: TextAlign.center,
              style: TextStyle(color: palette.muted, fontSize: 12, height: 1.5),
            ),
          ],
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
