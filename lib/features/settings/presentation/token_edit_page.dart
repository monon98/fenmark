import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/providers.dart';
import '../../../core/error/app_error.dart';
import '../../../shared/tokens/tokens.dart';

/// 更换 API Key 页（`docs/settings-page-api-token.md`）。
class TokenEditPage extends ConsumerStatefulWidget {
  const TokenEditPage({super.key});

  @override
  ConsumerState<TokenEditPage> createState() => _TokenEditPageState();
}

class _TokenEditPageState extends ConsumerState<TokenEditPage> {
  final TextEditingController _controller = TextEditingController();
  bool _obscure = true;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final key = _controller.text.trim();
    if (key.length < 8) {
      setState(() => _error = 'API Key 至少 8 位');
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    final tokenController = ref.read(apiTokenControllerProvider.notifier);
    await tokenController.save(key);
    try {
      await ref.read(hithinkClientProvider).searchTickers('600519', limit: 1);
      if (!mounted) {
        return;
      }
      context.pop();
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
      appBar: AppBar(title: const Text('更换 API Key')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.page),
        children: [
          Text(
            'Key 更新后会立即生效；验证失败会自动回滚为「未配置」，避免带着无效 Key 请求。',
            style: TextStyle(color: palette.muted, fontSize: 12, height: 1.6),
          ),
          const SizedBox(height: AppSpacing.lg),
          TextField(
            controller: _controller,
            obscureText: _obscure,
            enableSuggestions: false,
            autocorrect: false,
            style: TextStyle(color: palette.text, fontSize: 14),
            decoration: InputDecoration(
              labelText: '新的 API Key',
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
          ),
          if (_error != null) ...[
            const SizedBox(height: AppSpacing.md),
            Text(_error!, style: TextStyle(color: palette.up, fontSize: 13)),
          ],
          const SizedBox(height: AppSpacing.xl),
          FilledButton(
            onPressed: _submitting ? null : _save,
            child: _submitting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('验证并保存'),
          ),
        ],
      ),
    );
  }
}
