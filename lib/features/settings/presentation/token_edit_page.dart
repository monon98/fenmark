import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/providers.dart';
import '../../../core/error/app_error.dart';
import '../../../core/security/api_key_input.dart';
import '../../../core/security/redact.dart';
import '../../../shared/tokens/tokens.dart';

/// 更换 API Key 页（`docs/settings-page-api-token.md`）。
///
/// - 支持从剪贴板粘贴，粘贴后自动清洗换行 / 空白行 / 首尾引号；
/// - 输入与当前 Key 相同（或清洗后等价）时提示「未发生变化」，不发请求。
class TokenEditPage extends ConsumerStatefulWidget {
  const TokenEditPage({super.key});

  @override
  ConsumerState<TokenEditPage> createState() => _TokenEditPageState();
}

class _TokenEditPageState extends ConsumerState<TokenEditPage> {
  final TextEditingController _controller = TextEditingController();
  bool _obscure = true;
  bool _submitting = false;

  /// 表单提示；[ _isError ] 决定用错误色还是信息色。
  String? _message;
  bool _isError = true;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final key = ApiKeyInput.normalize(_controller.text);
    _applyTextIfChanged(key);

    if (key.isEmpty) {
      setState(() {
        _isError = true;
        _message = '请粘贴 API Key';
      });
      return;
    }
    if (key.length < 8) {
      setState(() {
        _isError = true;
        _message = 'API Key 至少 8 位，请粘贴完整内容';
      });
      return;
    }

    final previous = ref.read(apiTokenControllerProvider).valueOrNull;
    if (previous != null && previous == key) {
      setState(() {
        _isError = false;
        _message = '未发生变化';
      });
      return;
    }

    setState(() {
      _submitting = true;
      _message = null;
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
      // 校验失败回滚：原来有 Key 就恢复原 Key，没有则保持未配置；
      // 输入框内容不清空，用户可直接修正后重试。
      if (previous == null) {
        await tokenController.clear();
      } else {
        await tokenController.save(previous);
      }
      if (!mounted) {
        return;
      }
      setState(() {
        _isError = true;
        _message = e.error.userMessage;
      });
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  /// 从剪贴板读取并清洗后填入输入框（不自动提交）。
  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final key = ApiKeyInput.normalize(data?.text ?? '');
    if (!mounted) {
      return;
    }
    if (key.isEmpty) {
      setState(() {
        _isError = false;
        _message = '剪贴板中没有可用文本';
      });
      return;
    }
    setState(() {
      _message = null;
      _controller.value = TextEditingValue(
        text: key,
        selection: TextSelection.collapsed(offset: key.length),
      );
    });
  }

  /// 把清洗结果写回输入框，保持光标在末尾，避免保存值与所见内容不一致。
  void _applyTextIfChanged(String normalized) {
    if (normalized == _controller.text) {
      return;
    }
    _controller.value = TextEditingValue(
      text: normalized,
      selection: TextSelection.collapsed(offset: normalized.length),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final current = ref.watch(apiTokenControllerProvider).valueOrNull;

    return Scaffold(
      appBar: AppBar(title: const Text('更换 API Key')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.page),
        children: [
          Text(
            'Key 更新后立即生效；验证失败会回滚到原 Key（未配置时保持未配置），'
            '不会残留无效 Key。',
            style: TextStyle(color: palette.muted, fontSize: 12, height: 1.6),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            current == null ? '当前未配置 Key' : '当前 Key：${Redact.apiKey(current)}',
            style: TextStyle(color: palette.textSecondary, fontSize: 13),
          ),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            controller: _controller,
            enabled: !_submitting,
            obscureText: _obscure,
            enableSuggestions: false,
            autocorrect: false,
            style: TextStyle(color: palette.text, fontSize: 14),
            onChanged: (_) {
              if (_message != null) {
                setState(() => _message = null);
              }
            },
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
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: _submitting ? null : _paste,
              icon: const Icon(Icons.content_paste_rounded, size: 18),
              label: const Text('粘贴'),
            ),
          ),
          if (_message != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              _message!,
              style: TextStyle(
                color: _isError ? palette.up : palette.info,
                fontSize: 13,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _submitting ? null : _save,
              child: _submitting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('验证并保存'),
            ),
          ),
        ],
      ),
    );
  }
}
