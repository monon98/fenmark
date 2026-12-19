import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/navigation_keys.dart';
import '../../../core/update/app_version.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_dialog.dart';
import '../../../shared/widgets/quote_widgets.dart';
import '../../../shared/widgets/state_views.dart';
import '../../../shared/widgets/top_toast.dart';
import '../application/app_update_controller.dart';

/// 设置页「软件更新」卡片：版本、自动检查开关与下载/安装状态。
class AppUpdateSection extends ConsumerWidget {
  const AppUpdateSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = L10n.current;
    final versionText = ref
        .watch(appVersionProvider)
        .maybeWhen(
          data: (value) => value.label,
          orElse: () => l10n.commonLoading,
        );
    final supported = supportsInAppUpdate;
    final autoAsync = ref.watch(autoUpdateCheckProvider);
    final autoCheck = autoAsync.valueOrNull ?? true;
    final palette = AppPalette.of(context);
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InfoRow(label: l10n.settingsUpdateCurrentVersion, value: versionText),
          if (!supported) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              l10n.settingsUpdatePlatformHint,
              style: TextStyle(color: palette.muted, fontSize: 12, height: 1.6),
            ),
          ] else ...[
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.settingsUpdateAutoCheck,
                        style: TextStyle(
                          color: palette.text,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        l10n.settingsUpdateAutoCheckHint,
                        style: TextStyle(
                          color: palette.muted,
                          fontSize: 12,
                          height: 1.6,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Switch(
                  value: autoCheck,
                  onChanged: autoAsync.hasValue
                      ? (value) => _setAutoCheck(context, ref, value)
                      : null,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            const AppUpdatePanel(),
          ],
        ],
      ),
    );
  }

  Future<void> _setAutoCheck(
    BuildContext context,
    WidgetRef ref,
    bool value,
  ) async {
    try {
      await ref.read(autoUpdateCheckProvider.notifier).setEnabled(value);
    } on Object {
      if (context.mounted) {
        showAppNotice(
          context,
          L10n.current.settingsUpdateAutoCheckFailed,
          success: false,
        );
      }
    }
  }
}

/// 设置页内联更新状态；启动弹窗复用同一组详情组件。
class AppUpdatePanel extends ConsumerWidget {
  const AppUpdatePanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = L10n.current;
    final state = ref.watch(appUpdateControllerProvider);
    final children = <Widget>[];
    switch (state.phase) {
      case AppUpdatePhase.idle:
        children.add(
          _checkButton(context, ref, state, l10n.settingsUpdateCheckNow),
        );
      case AppUpdatePhase.checking:
        children.add(
          _checkButton(
            context,
            ref,
            state,
            l10n.settingsUpdateChecking,
            loading: true,
          ),
        );
      case AppUpdatePhase.upToDate:
        children
          ..add(
            _StatusMessage(
              leading: Icon(
                Icons.check_circle_rounded,
                size: 18,
                color: AppPalette.of(context).brand,
              ),
              text: l10n.settingsUpdateUpToDate,
            ),
          )
          ..add(const SizedBox(height: AppSpacing.sm))
          ..add(_checkButton(context, ref, state, l10n.settingsUpdateCheckNow));
      case AppUpdatePhase.available:
        final manifest = state.manifest;
        final apk = state.apk;
        if (manifest == null || apk == null) break;
        children
          ..add(
            _AvailableDetails(
              state: state,
              showHeading: true,
              showHint: true,
              maxNotesHeight: 220,
            ),
          )
          ..add(const SizedBox(height: AppSpacing.md))
          ..add(
            AppButtonWrap(
              children: [
                AppButton(
                  l10n.settingsUpdateDownload,
                  icon: Icons.system_update_alt_rounded,
                  onPressed: () => _download(ref),
                ),
                AppButton(
                  l10n.settingsUpdateSkip,
                  variant: AppButtonVariant.text,
                  onPressed: () => _skip(context, ref, null),
                ),
              ],
            ),
          );
      case AppUpdatePhase.downloading:
        children
          ..add(_DownloadProgress(state: state))
          ..add(const SizedBox(height: AppSpacing.md))
          ..add(
            AppButton(
              l10n.settingsUpdateCancel,
              variant: AppButtonVariant.secondary,
              onPressed: () => ref
                  .read(appUpdateControllerProvider.notifier)
                  .cancelDownload(),
            ),
          );
      case AppUpdatePhase.verifying:
        children.add(
          _StatusMessage(
            leading: const AppSpinner(size: 16),
            text: l10n.settingsUpdateVerifying,
          ),
        );
      case AppUpdatePhase.readyToInstall:
        children
          ..add(
            _StatusMessage(
              leading: Icon(
                Icons.check_circle_rounded,
                size: 18,
                color: AppPalette.of(context).brand,
              ),
              text: l10n.settingsUpdateReady,
            ),
          )
          ..add(const SizedBox(height: AppSpacing.md))
          ..add(
            AppButton(
              l10n.settingsUpdateInstall,
              icon: Icons.install_mobile_rounded,
              onPressed: () => _install(context, ref, null),
            ),
          );
      case AppUpdatePhase.permissionRequired:
        children
          ..add(_HintText(text: l10n.settingsUpdatePermissionHint))
          ..add(const SizedBox(height: AppSpacing.md))
          ..add(
            AppButtonWrap(
              children: [
                AppButton(
                  l10n.settingsUpdateOpenSettings,
                  variant: AppButtonVariant.secondary,
                  onPressed: () => _openPermissionSettings(context, ref),
                ),
                AppButton(
                  l10n.settingsUpdateContinueInstall,
                  onPressed: () => _install(context, ref, null),
                ),
              ],
            ),
          );
      case AppUpdatePhase.failed:
        final apk = state.apk;
        children
          ..add(
            _ErrorText(text: state.error ?? l10n.settingsUpdateDownloadFailed),
          )
          ..add(const SizedBox(height: AppSpacing.sm))
          ..add(
            AppButtonWrap(
              children: [
                if (apk != null)
                  AppButton(
                    l10n.settingsUpdateDownloadRetry,
                    variant: AppButtonVariant.secondary,
                    icon: Icons.refresh_rounded,
                    onPressed: () => _download(ref),
                  )
                else
                  _checkButton(
                    context,
                    ref,
                    state,
                    l10n.settingsUpdateCheckAgain,
                  ),
              ],
            ),
          );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: children,
    );
  }

  Widget _checkButton(
    BuildContext context,
    WidgetRef ref,
    AppUpdateState state,
    String label, {
    bool loading = false,
  }) {
    return AppButton(
      label,
      variant: AppButtonVariant.secondary,
      icon: loading ? null : Icons.refresh_rounded,
      loading: loading,
      onPressed: loading || state.isBusy
          ? null
          : () => ref.read(appUpdateControllerProvider.notifier).checkNow(),
    );
  }

  Future<void> _download(WidgetRef ref) async {
    await ref.read(appUpdateControllerProvider.notifier).download();
  }

  Future<void> _skip(
    BuildContext context,
    WidgetRef ref,
    VoidCallback? onDismiss,
  ) async {
    final version =
        ref.read(appUpdateControllerProvider).manifest?.version ?? '';
    await ref.read(appUpdateControllerProvider.notifier).skipCurrentVersion();
    if (!context.mounted) return;
    showAppNotice(context, L10n.current.settingsUpdateSkipped(version));
    onDismiss?.call();
  }

  Future<void> _install(
    BuildContext context,
    WidgetRef ref,
    VoidCallback? onInstallerOpened,
  ) async {
    final launched = await ref
        .read(appUpdateControllerProvider.notifier)
        .install();
    if (!context.mounted || !launched) return;
    showAppNotice(context, L10n.current.settingsUpdateInstallerOpened);
    onInstallerOpened?.call();
  }

  Future<void> _openPermissionSettings(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final opened = await ref
        .read(appInstallerProvider)
        .openInstallPermissionSettings();
    if (!context.mounted || opened) return;
    showAppNotice(
      context,
      L10n.current.settingsUpdateOpenFailed,
      success: false,
    );
  }
}

/// 首帧后延迟检查并弹窗的挂载点（仅 Android 真正发请求）。
class AppUpdateStartup extends ConsumerStatefulWidget {
  const AppUpdateStartup({
    super.key,
    required this.child,
    this.delay = const Duration(seconds: 3),
  });

  final Widget child;
  final Duration delay;

  @override
  ConsumerState<AppUpdateStartup> createState() => _AppUpdateStartupState();
}

class _AppUpdateStartupState extends ConsumerState<AppUpdateStartup> {
  bool _started = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _started) return;
      _started = true;
      Future<void>.delayed(widget.delay, _run);
    });
  }

  Future<void> _run() async {
    if (!mounted || !supportsInAppUpdate) return;
    await ref.read(appUpdateControllerProvider.notifier).autoCheck();
    if (!mounted) return;
    final state = ref.read(appUpdateControllerProvider);
    if (state.phase != AppUpdatePhase.available) return;
    final navigatorContext = ref.read(rootNavigatorKeyProvider).currentContext;
    if (navigatorContext == null || !navigatorContext.mounted) return;
    await showAppUpdateDialog(navigatorContext);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// 启动弹窗：更新详情、下载进度与安装/重试操作统一在 AppDialog 内完成。
Future<void> showAppUpdateDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const _AppUpdateDialog(),
  );
}

class _AppUpdateDialog extends ConsumerWidget {
  const _AppUpdateDialog();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = L10n.current;
    final state = ref.watch(appUpdateControllerProvider);
    final manifest = state.manifest;
    final apk = state.apk;
    final title = switch (state.phase) {
      AppUpdatePhase.available when manifest != null =>
        l10n.settingsUpdateNewVersion(manifest.version),
      AppUpdatePhase.checking => l10n.settingsUpdateChecking,
      AppUpdatePhase.upToDate => l10n.settingsUpdateUpToDate,
      AppUpdatePhase.downloading => l10n.settingsUpdateDownloadingTitle,
      AppUpdatePhase.verifying => l10n.settingsUpdateVerifyingTitle,
      AppUpdatePhase.readyToInstall => l10n.settingsUpdateInstall,
      AppUpdatePhase.permissionRequired => l10n.settingsUpdatePermissionTitle,
      AppUpdatePhase.failed => l10n.settingsUpdateFailedTitle,
      _ => l10n.settingsUpdateSection,
    };
    final subtitle = state.phase == AppUpdatePhase.available
        ? l10n.settingsUpdatePromptHint
        : null;
    final busy =
        state.phase == AppUpdatePhase.downloading ||
        state.phase == AppUpdatePhase.verifying;
    final actions = <Widget>[];
    void close() {
      if (Navigator.of(context).canPop()) Navigator.of(context).pop();
    }

    Future<void> skip() async {
      final version = manifest?.version ?? '';
      await ref.read(appUpdateControllerProvider.notifier).skipCurrentVersion();
      if (!context.mounted) return;
      showAppNotice(context, l10n.settingsUpdateSkipped(version));
      close();
    }

    Future<void> install() async {
      final launched = await ref
          .read(appUpdateControllerProvider.notifier)
          .install();
      if (!context.mounted || !launched) return;
      showAppNotice(context, l10n.settingsUpdateInstallerOpened);
      close();
    }

    Future<void> openPermissionSettings() async {
      final opened = await ref
          .read(appInstallerProvider)
          .openInstallPermissionSettings();
      if (!context.mounted || opened) return;
      showAppNotice(context, l10n.settingsUpdateOpenFailed, success: false);
    }

    switch (state.phase) {
      case AppUpdatePhase.available:
        if (apk != null && manifest != null) {
          actions.addAll([
            AppButton(
              l10n.settingsUpdateLater,
              variant: AppButtonVariant.text,
              onPressed: close,
            ),
            AppButton(
              l10n.settingsUpdateSkip,
              variant: AppButtonVariant.text,
              onPressed: skip,
            ),
            AppButton(
              l10n.settingsUpdateDownload,
              icon: Icons.system_update_alt_rounded,
              onPressed: () =>
                  ref.read(appUpdateControllerProvider.notifier).download(),
            ),
          ]);
        }
      case AppUpdatePhase.downloading:
        actions.add(
          AppButton(
            l10n.settingsUpdateCancel,
            variant: AppButtonVariant.secondary,
            onPressed: () =>
                ref.read(appUpdateControllerProvider.notifier).cancelDownload(),
          ),
        );
      case AppUpdatePhase.readyToInstall:
        actions.addAll([
          AppButton(
            l10n.settingsUpdateLater,
            variant: AppButtonVariant.text,
            onPressed: close,
          ),
          AppButton(
            l10n.settingsUpdateInstall,
            icon: Icons.install_mobile_rounded,
            onPressed: install,
          ),
        ]);
      case AppUpdatePhase.permissionRequired:
        actions.addAll([
          AppButton(
            l10n.settingsUpdateLater,
            variant: AppButtonVariant.text,
            onPressed: close,
          ),
          AppButton(
            l10n.settingsUpdateOpenSettings,
            variant: AppButtonVariant.secondary,
            onPressed: openPermissionSettings,
          ),
          AppButton(l10n.settingsUpdateContinueInstall, onPressed: install),
        ]);
      case AppUpdatePhase.failed:
        actions.addAll([
          AppButton(
            l10n.settingsUpdateLater,
            variant: AppButtonVariant.text,
            onPressed: close,
          ),
          if (apk != null)
            AppButton(
              l10n.settingsUpdateDownloadRetry,
              variant: AppButtonVariant.secondary,
              icon: Icons.refresh_rounded,
              onPressed: () =>
                  ref.read(appUpdateControllerProvider.notifier).download(),
            )
          else
            AppButton(
              l10n.settingsUpdateCheckAgain,
              variant: AppButtonVariant.secondary,
              icon: Icons.refresh_rounded,
              onPressed: () =>
                  ref.read(appUpdateControllerProvider.notifier).checkNow(),
            ),
        ]);
      case AppUpdatePhase.idle:
      case AppUpdatePhase.upToDate:
      case AppUpdatePhase.checking:
      case AppUpdatePhase.verifying:
        if (!busy) {
          actions.add(
            AppButton(
              l10n.commonClose,
              variant: AppButtonVariant.text,
              onPressed: close,
            ),
          );
        }
    }

    return PopScope(
      canPop: !busy,
      child: AppDialog(
        title: title,
        subtitle: subtitle,
        content: _dialogContent(context, state),
        actions: actions,
      ),
    );
  }

  Widget _dialogContent(BuildContext context, AppUpdateState state) {
    final l10n = L10n.current;
    final palette = AppPalette.of(context);
    switch (state.phase) {
      case AppUpdatePhase.available:
        return _AvailableDetails(
          state: state,
          showHeading: false,
          showHint: false,
          maxNotesHeight: 180,
        );
      case AppUpdatePhase.downloading:
        return _DownloadProgress(state: state);
      case AppUpdatePhase.verifying:
        return _StatusMessage(
          leading: const AppSpinner(size: 16),
          text: l10n.settingsUpdateVerifying,
        );
      case AppUpdatePhase.readyToInstall:
        return _StatusMessage(
          leading: Icon(
            Icons.check_circle_rounded,
            size: 18,
            color: palette.brand,
          ),
          text: l10n.settingsUpdateReady,
        );
      case AppUpdatePhase.permissionRequired:
        return _HintText(text: l10n.settingsUpdatePermissionHint);
      case AppUpdatePhase.failed:
        return _ErrorText(
          text: state.error ?? l10n.settingsUpdateDownloadFailed,
        );
      case AppUpdatePhase.upToDate:
        return _HintText(text: l10n.settingsUpdateUpToDate);
      case AppUpdatePhase.idle:
      case AppUpdatePhase.checking:
        return _HintText(text: l10n.settingsUpdatePromptHint);
    }
  }
}

class _AvailableDetails extends StatelessWidget {
  const _AvailableDetails({
    required this.state,
    required this.showHeading,
    required this.showHint,
    required this.maxNotesHeight,
  });

  final AppUpdateState state;
  final bool showHeading;
  final bool showHint;
  final double maxNotesHeight;

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.current;
    final palette = AppPalette.of(context);
    final manifest = state.manifest;
    final apk = state.apk;
    if (manifest == null || apk == null) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showHeading) ...[
          Text(
            l10n.settingsUpdateNewVersion(manifest.version),
            style: TextStyle(
              color: palette.text,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
        ],
        Text(
          l10n.settingsUpdateSize(_formatBytes(apk.size)),
          style: TextStyle(color: palette.muted, fontSize: 12, height: 1.5),
        ),
        if (manifest.notes.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          Text(
            l10n.settingsUpdateNotes,
            style: TextStyle(
              color: palette.textSecondary,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Container(
            width: double.infinity,
            constraints: BoxConstraints(maxHeight: maxNotesHeight),
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: palette.panel2,
              borderRadius: AppRadius.mdAll,
              border: Border.all(color: palette.line),
            ),
            child: SingleChildScrollView(
              child: Text(
                manifest.notes,
                style: TextStyle(
                  color: palette.textSecondary,
                  fontSize: 12,
                  height: 1.55,
                ),
              ),
            ),
          ),
        ],
        if (showHint) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            l10n.settingsUpdatePromptHint,
            style: TextStyle(color: palette.muted, fontSize: 12, height: 1.5),
          ),
        ],
      ],
    );
  }
}

class _DownloadProgress extends StatelessWidget {
  const _DownloadProgress({required this.state});

  final AppUpdateState state;

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.current;
    final palette = AppPalette.of(context);
    final progress = state.progress.clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
          borderRadius: AppRadius.pillAll,
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 6,
            backgroundColor: palette.panel2,
            color: palette.brand,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          l10n.settingsUpdateProgress(
            _formatBytes(state.receivedBytes),
            _formatBytes(state.totalBytes),
            (progress * 100).round(),
          ),
          style: TextStyle(color: palette.muted, fontSize: 12, height: 1.5),
        ),
      ],
    );
  }
}

class _StatusMessage extends StatelessWidget {
  const _StatusMessage({required this.leading, required this.text});

  final Widget leading;
  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(padding: const EdgeInsets.only(top: 1), child: leading),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              color: palette.textSecondary,
              fontSize: 13,
              height: 1.5,
            ),
          ),
        ),
      ],
    );
  }
}

class _HintText extends StatelessWidget {
  const _HintText({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Text(
      text,
      style: TextStyle(color: palette.textSecondary, fontSize: 13, height: 1.6),
    );
  }
}

class _ErrorText extends StatelessWidget {
  const _ErrorText({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Text(
      text,
      style: TextStyle(color: palette.dangerText, fontSize: 13, height: 1.6),
    );
  }
}

String _formatBytes(int bytes) {
  if (bytes <= 0) return '0 B';
  if (bytes < 1024) return '$bytes B';
  final kb = bytes / 1024;
  if (kb < 1024) return '${kb.toStringAsFixed(1)} KB';
  return '${(kb / 1024).toStringAsFixed(1)} MB';
}
