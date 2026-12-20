import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/l10n.dart';
import '../../../../shared/tokens/tokens.dart';
import '../../../../shared/widgets/app_sheet.dart';
import '../../application/kline_indicators.dart';
import '../../application/kline_indicator_prefs.dart';
import 'kline_indicator_input.dart';
import 'kline_indicator_legend.dart';

/// 主图可选叠加指标（按展示顺序，`null` 表示不叠加）。
const List<IndicatorId?> kOverlayIndicatorIds = <IndicatorId?>[
  null,
  IndicatorId.ma,
  IndicatorId.ema,
  IndicatorId.boll,
];

/// 副图可选指标（按展示顺序，含全部 P0 / P1 副图）。
const List<IndicatorId> kPaneIndicatorIds = <IndicatorId>[
  IndicatorId.vol,
  IndicatorId.macd,
  IndicatorId.kdj,
  IndicatorId.rsi,
  IndicatorId.wr,
  IndicatorId.atr,
  IndicatorId.obv,
  IndicatorId.dmi,
  IndicatorId.cci,
  IndicatorId.bias,
  IndicatorId.roc,
  IndicatorId.trix,
  IndicatorId.psy,
];

/// 打开「指标管理」面板：主图单选、副图最多两个，修改立即保存生效。
Future<void> showKlineIndicatorSheet(
  BuildContext context,
  WidgetRef ref,
) async {
  await showAppSheet<void>(
    context: context,
    builder: (_) => KlineIndicatorSheet(
      initial: ref.read(klineIndicatorSettingsProvider).valueOrNull,
      onSave: (next) =>
          ref.read(klineIndicatorSettingsProvider.notifier).save(next),
    ),
  );
}

/// 指标管理面板。
///
/// 传入 [initial]/[onSave] 便于组件测试独立驱动；不传时从 Riverpod 读取并保存。
class KlineIndicatorSheet extends ConsumerStatefulWidget {
  const KlineIndicatorSheet({super.key, this.initial, this.onSave});

  final KlineIndicatorSettings? initial;
  final Future<void> Function(KlineIndicatorSettings settings)? onSave;

  @override
  ConsumerState<KlineIndicatorSheet> createState() =>
      _KlineIndicatorSheetState();
}

class _KlineIndicatorSheetState extends ConsumerState<KlineIndicatorSheet> {
  KlineIndicatorSettings? _draft;
  IndicatorId? _editing;
  bool _invalid = false;
  bool _saveError = false;
  bool _saving = false;
  KlineIndicatorSettings? _pending;
  final Map<String, TextEditingController> _controllers = {};

  void _disposeControllers() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    _controllers.clear();
  }

  @override
  void dispose() {
    _disposeControllers();
    super.dispose();
  }

  Future<void> _persist(KlineIndicatorSettings next) async {
    final fallback =
        _draft ??
        widget.initial ??
        ref.read(klineIndicatorSettingsProvider).valueOrNull ??
        KlineIndicatorSettings.defaults;
    setState(() {
      _draft = next;
      _saveError = false;
    });
    _pending = next;
    if (_saving) return;
    _saving = true;
    final save =
        widget.onSave ?? ref.read(klineIndicatorSettingsProvider.notifier).save;
    // 连续输入只保留最新草稿，按顺序落盘，避免旧值后写覆盖新值。
    while (_pending != null) {
      final target = _pending!;
      _pending = null;
      try {
        await save(target);
      } on Object {
        _saveError = true;
        _pending = null;
        // 通知方已在 provider 内回滚；面板草稿同步回权威值。
        _draft =
            ref.read(klineIndicatorSettingsProvider).valueOrNull ??
            widget.initial ??
            fallback;
      }
    }
    _saving = false;
    if (mounted) setState(() {});
  }

  void _selectOverlay(IndicatorId? next) {
    _persist(
      _current.copyWith(clearOverlay: next == null, selectedOverlay: next),
    );
  }

  void _togglePane(IndicatorId id) {
    final current = _current;
    final panes = List<IndicatorId>.of(current.panes);
    if (panes.contains(id)) {
      panes.remove(id);
    } else {
      if (panes.length >= 2) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(content: Text(L10n.current.stockIndicatorPaneLimit)),
        );
        return;
      }
      panes.add(id);
    }
    _persist(current.copyWith(panes: panes));
  }

  void _toggleEditor(IndicatorId id) {
    if (_editing == id) {
      _disposeControllers();
      setState(() {
        _editing = null;
        _invalid = false;
      });
      return;
    }
    _disposeControllers();
    final params = _current.paramsOf(id);
    for (final entry in initialIndicatorFieldTexts(id, params).entries) {
      _controllers[entry.key] = TextEditingController(text: entry.value);
    }
    setState(() {
      _editing = id;
      _invalid = false;
    });
  }

  void _onParamChanged() {
    final id = _editing;
    if (id == null) return;
    final texts = <String, String>{
      for (final entry in _controllers.entries) entry.key: entry.value.text,
    };
    final normalizedParams = parseIndicatorFieldTexts(id, texts);
    if (normalizedParams == null) {
      setState(() => _invalid = true);
      return;
    }
    final current = _current;
    final next = current.copyWith(
      params: {...current.params, id: normalizedParams},
    );
    setState(() => _invalid = false);
    _persist(next);
  }

  Future<void> _resetDefaults() async {
    _disposeControllers();
    setState(() {
      _editing = null;
      _invalid = false;
    });
    await _persist(KlineIndicatorSettings.defaults);
  }

  KlineIndicatorSettings get _current =>
      _draft ??
      widget.initial ??
      ref.read(klineIndicatorSettingsProvider).valueOrNull ??
      KlineIndicatorSettings.defaults;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final async = ref.watch(klineIndicatorSettingsProvider);
    final settings = _draft ?? widget.initial ?? async.valueOrNull;
    final l = L10n.current;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppSheetTitle(
              title: l.stockIndicatorManageTitle,
              subtitle: l.stockIndicatorManageSubtitle,
              trailing: IconButton(
                tooltip: l.commonClose,
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.of(context).maybePop(),
              ),
            ),
            if (settings == null)
              const Padding(
                padding: EdgeInsets.all(AppSpacing.xl),
                child: Center(child: CircularProgressIndicator()),
              )
            else
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _sectionTitle(
                        context,
                        title: l.stockIndicatorMainOverlay,
                        hint: l.stockIndicatorOverlayHint,
                      ),
                      _rowsCard(
                        context,
                        children: [
                          for (final id in kOverlayIndicatorIds)
                            _overlayRow(context, settings, id),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      _sectionTitle(
                        context,
                        title: l.stockIndicatorSubPanes,
                        hint: l.stockIndicatorPanesHint,
                      ),
                      _rowsCard(
                        context,
                        children: [
                          for (final id in kPaneIndicatorIds)
                            _paneRow(context, settings, id),
                        ],
                      ),
                      if (_saveError) ...[
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          l.stockSaveFailed,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: palette.warningText),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.md),
                      Align(
                        alignment: Alignment.center,
                        child: TextButton.icon(
                          onPressed: _resetDefaults,
                          icon: const Icon(Icons.restart_alt),
                          label: Text(l.stockIndicatorRestoreDefaults),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(
    BuildContext context, {
    required String title,
    required String hint,
  }) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: textTheme.titleSmall?.copyWith(
              color: palette.text,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.xs / 2),
          Text(
            hint,
            style: textTheme.bodySmall?.copyWith(color: palette.muted),
          ),
        ],
      ),
    );
  }

  Widget _rowsCard(BuildContext context, {required List<Widget> children}) {
    final palette = AppPalette.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.panel2,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: palette.line),
      ),
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) Divider(height: 1, thickness: 1, color: palette.line),
            children[i],
          ],
        ],
      ),
    );
  }

  Widget _overlayRow(
    BuildContext context,
    KlineIndicatorSettings settings,
    IndicatorId? id,
  ) {
    final palette = AppPalette.of(context);
    final l = L10n.current;
    final selected = settings.selectedOverlay == id;
    final summary = id != null
        ? indicatorParamsSummary(id, settings.paramsOf(id))
        : '';
    final row = InkWell(
      key: ValueKey('indicator-overlay-${id?.name ?? 'none'}'),
      borderRadius: AppRadius.mdAll,
      onTap: () => _selectOverlay(id),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSpacing.tapTarget),
          child: Row(
            children: [
              Icon(
                selected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                size: 20,
                color: selected ? palette.brand : palette.muted,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: id == null
                    ? Text(
                        l.stockIndicatorNone,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: palette.text,
                          fontWeight: selected
                              ? FontWeight.w600
                              : FontWeight.w400,
                        ),
                      )
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            indicatorDisplayName(id),
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  color: palette.text,
                                  fontWeight: selected
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                ),
                          ),
                          const SizedBox(height: AppSpacing.xs / 2),
                          Text(
                            indicatorDescription(id),
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: palette.muted, height: 1.3),
                          ),
                        ],
                      ),
              ),
              if (summary.isNotEmpty)
                Text(
                  summary,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: palette.muted),
                ),
              if (id != null)
                IconButton(
                  key: ValueKey('indicator-params-${id.name}'),
                  tooltip: l.stockIndicatorParamsTitle,
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _toggleEditor(id),
                  icon: Icon(
                    _editing == id ? Icons.expand_less : Icons.tune,
                    size: 18,
                    color: _editing == id ? palette.brand : palette.muted,
                  ),
                )
              else
                const SizedBox(width: AppSpacing.tapTarget),
            ],
          ),
        ),
      ),
    );
    return Column(
      children: [
        row,
        if (id != null && _editing == id) _paramEditor(context, id),
      ],
    );
  }

  Widget _paneRow(
    BuildContext context,
    KlineIndicatorSettings settings,
    IndicatorId id,
  ) {
    final palette = AppPalette.of(context);
    final l = L10n.current;
    final selected = settings.panes.contains(id);
    final summary = indicatorParamsSummary(id, settings.paramsOf(id));
    final configurable = indicatorMeta(id).fields.isNotEmpty;
    final row = InkWell(
      key: ValueKey('indicator-pane-${id.name}'),
      borderRadius: AppRadius.mdAll,
      onTap: () => _togglePane(id),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSpacing.tapTarget),
          child: Row(
            children: [
              Icon(
                selected
                    ? Icons.check_box_rounded
                    : Icons.check_box_outline_blank_rounded,
                size: 20,
                color: selected ? palette.brand : palette.muted,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      indicatorDisplayName(id),
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: palette.text,
                        fontWeight: selected
                            ? FontWeight.w600
                            : FontWeight.w400,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs / 2),
                    Text(
                      indicatorDescription(id),
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: palette.muted, height: 1.3),
                    ),
                  ],
                ),
              ),
              if (summary.isNotEmpty)
                Text(
                  summary,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: palette.muted),
                ),
              if (configurable)
                IconButton(
                  key: ValueKey('indicator-params-${id.name}'),
                  tooltip: l.stockIndicatorParamsTitle,
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _toggleEditor(id),
                  icon: Icon(
                    _editing == id ? Icons.expand_less : Icons.tune,
                    size: 18,
                    color: _editing == id ? palette.brand : palette.muted,
                  ),
                )
              else
                const SizedBox(width: AppSpacing.tapTarget),
            ],
          ),
        ),
      ),
    );
    return Column(
      children: [row, if (_editing == id) _paramEditor(context, id)],
    );
  }

  Widget _paramEditor(BuildContext context, IndicatorId id) {
    final palette = AppPalette.of(context);
    final l = L10n.current;
    final meta = indicatorMeta(id);
    return Container(
      key: ValueKey('indicator-editor-${id.name}'),
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: palette.panel,
        borderRadius: AppRadius.smAll,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final field in meta.fields)
                SizedBox(
                  width: field.type == IndicatorParamType.intList ? 168 : 96,
                  child: TextField(
                    key: ValueKey('indicator-field-${id.name}-${field.key}'),
                    controller: _controllers[field.key],
                    onChanged: (_) => _onParamChanged(),
                    keyboardType: TextInputType.numberWithOptions(
                      decimal: field.type == IndicatorParamType.doubleValue,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(
                        RegExp(
                          field.type == IndicatorParamType.intList
                              ? r'[0-9,，\s]'
                              : field.type == IndicatorParamType.doubleValue
                              ? r'[0-9.，]'
                              : r'[0-9]',
                        ),
                      ),
                    ],
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: palette.text),
                    decoration: InputDecoration(
                      isDense: true,
                      labelText: indicatorFieldLabel(field),
                      labelStyle: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: palette.muted),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: AppSpacing.sm,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: AppRadius.smAll,
                        borderSide: BorderSide(color: palette.line),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: AppRadius.smAll,
                        borderSide: BorderSide(color: palette.brand),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            _invalid ? l.stockIndicatorInvalidRow : l.stockIndicatorParamsHint,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: _invalid ? palette.warningText : palette.muted,
            ),
          ),
        ],
      ),
    );
  }
}
