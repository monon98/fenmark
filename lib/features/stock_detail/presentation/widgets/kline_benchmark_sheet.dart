import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/tokens/tokens.dart';
import '../../../../l10n/l10n.dart';
import '../../application/kline_compare_prefs.dart';
import '../../../../shared/widgets/app_sheet.dart';

/// 打开「对比基准」选择面板（最多选 [KlineComparePrefs.maxSelected] 个）。
Future<void> showCompareBenchmarkSheet(
  BuildContext context,
  WidgetRef ref,
) async {
  final initial =
      ref.read(klineComparePrefsProvider).valueOrNull ?? const <String>[];
  await showAppSheet<void>(
    context: context,
    builder: (_) => CompareBenchmarkSheet(
      initial: initial,
      onSave: (codes) =>
          ref.read(klineComparePrefsProvider.notifier).save(codes),
    ),
  );
}

/// 基准多选面板（独立可测试；保存成功后由调用方关闭）。
class CompareBenchmarkSheet extends StatefulWidget {
  const CompareBenchmarkSheet({
    super.key,
    required this.initial,
    required this.onSave,
  });

  final List<String> initial;
  final Future<void> Function(List<String> codes) onSave;

  @override
  State<CompareBenchmarkSheet> createState() => _CompareBenchmarkSheetState();
}

class _CompareBenchmarkSheetState extends State<CompareBenchmarkSheet> {
  late final Set<String> _selected = {...widget.initial};
  bool _saving = false;
  String Function()? _error;

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final ordered = [
        for (final item in kCompareBenchmarkCatalog)
          if (_selected.contains(item.thscode)) item.thscode,
      ];
      await widget.onSave(ordered);
      if (mounted) {
        Navigator.of(context).pop();
      }
    } on Object {
      if (!mounted) {
        return;
      }
      setState(() {
        _saving = false;
        _error = () => L10n.current.stockBenchmarkSaveFailed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final atLimit = _selected.length >= KlineComparePrefs.maxSelected;
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              0,
              AppSpacing.lg,
              AppSpacing.xs,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppSheetTitle(
                  title: L10n.current.stockCompareBenchmarkTitle,
                  subtitle: L10n.current.stockCompareBenchmarkSubtitle(
                    KlineComparePrefs.maxSelected,
                  ),
                ),
              ],
            ),
          ),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final item in kCompareBenchmarkCatalog)
                  CheckboxListTile(
                    key: ValueKey('compare-benchmark-${item.thscode}'),
                    value: _selected.contains(item.thscode),
                    dense: true,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: Text(
                      item.label,
                      style: textTheme.bodyMedium?.copyWith(
                        color: palette.text,
                      ),
                    ),
                    subtitle: Text(
                      item.thscode,
                      style: textTheme.bodySmall?.copyWith(
                        color: palette.muted,
                      ),
                    ),
                    onChanged: _saving
                        ? null
                        : (checked) {
                            setState(() {
                              if (checked == true) {
                                if (_selected.length <
                                    KlineComparePrefs.maxSelected) {
                                  _selected.add(item.thscode);
                                }
                              } else {
                                _selected.remove(item.thscode);
                              }
                            });
                          },
                  ),
                if (atLimit)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                    ),
                    child: Text(
                      L10n.current.stockCompareBenchmarkLimit,
                      style: textTheme.bodySmall?.copyWith(
                        color: palette.muted,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Text(
                _error!.call(),
                style: textTheme.bodySmall?.copyWith(color: palette.downText),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              AppSpacing.md,
            ),
            child: Row(
              children: [
                TextButton(
                  onPressed: _saving ? null : () => setState(_selected.clear),
                  child: Text(L10n.current.stockClear),
                ),
                const Spacer(),
                TextButton(
                  onPressed: _saving
                      ? null
                      : () => Navigator.of(context).maybePop(),
                  child: Text(L10n.current.commonCancel),
                ),
                const SizedBox(width: AppSpacing.sm),
                FilledButton(
                  onPressed: _saving ? null : _save,
                  child: Text(
                    _saving
                        ? L10n.current.stockSaving
                        : L10n.current.commonSave,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
