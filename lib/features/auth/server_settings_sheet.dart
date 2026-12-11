import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/l10n_extensions.dart';
import '../../core/network/server_probe.dart';
import '../../core/theme/app_colors.dart';
import 'server_settings_view_model.dart';

/// Lets the driver point the app at their school's server.
/// Returns `true` when a new server was saved.
Future<bool> showServerSettingsSheet(BuildContext context) async {
  final saved = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => ChangeNotifierProvider(
      create: (_) => ServerSettingsViewModel(context.read(), ServerProbe()),
      child: const _ServerSettingsSheet(),
    ),
  );
  return saved ?? false;
}

class _ServerSettingsSheet extends StatefulWidget {
  const _ServerSettingsSheet();

  @override
  State<_ServerSettingsSheet> createState() => _ServerSettingsSheetState();
}

class _ServerSettingsSheetState extends State<_ServerSettingsSheet> {
  late final TextEditingController _url = TextEditingController(
    text: context.read<ServerSettingsViewModel>().currentUrl,
  );

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final vm = context.read<ServerSettingsViewModel>();
    if (await vm.save(_url.text) && mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ServerSettingsViewModel>();
    final l10n = context.l10n;
    final theme = Theme.of(context);

    final (statusIcon, statusText, statusColor) = switch (vm.check) {
      ServerCheck.reachable => (
        Icons.check_circle_rounded,
        l10n.connectionOk,
        context.status.success,
      ),
      ServerCheck.unreachable => (
        Icons.cloud_off_rounded,
        l10n.connectionFailed,
        context.status.danger,
      ),
      ServerCheck.invalid => (
        Icons.error_outline_rounded,
        l10n.invalidServer,
        context.status.danger,
      ),
      _ => (null, null, null),
    };

    return Padding(
      padding: EdgeInsets.fromLTRB(
        Gaps.xl,
        0,
        Gaps.xl,
        MediaQuery.of(context).viewInsets.bottom + Gaps.xl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: .1),
                  borderRadius: BorderRadius.circular(Radii.md),
                ),
                child: Icon(
                  Icons.dns_rounded,
                  color: theme.colorScheme.primary,
                ),
              ),
              Gaps.w12,
              Text(
                l10n.schoolServer,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          Gaps.h12,
          Text(
            l10n.serverDescription,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          Gaps.h16,
          TextField(
            controller: _url,
            keyboardType: TextInputType.url,
            autocorrect: false,
            textInputAction: TextInputAction.done,
            onChanged: (_) => vm.inputChanged(),
            onSubmitted: (_) => vm.test(_url.text),
            decoration: InputDecoration(
              hintText: l10n.serverHint,
              prefixIcon: const Icon(Icons.link_rounded),
              suffixIcon: IconButton(
                tooltip: l10n.useDefault,
                icon: const Icon(Icons.restart_alt_rounded),
                onPressed: () {
                  _url.text = vm.defaultUrl;
                  vm.inputChanged();
                },
              ),
            ),
          ),
          AnimatedSize(
            duration: 250.ms,
            child: statusText == null
                ? const SizedBox(width: double.infinity, height: Gaps.sm)
                : Padding(
                    padding: const EdgeInsets.only(top: Gaps.md),
                    child: Row(
                      children: [
                        Icon(statusIcon, color: statusColor, size: 20),
                        Gaps.w8,
                        Text(
                          statusText,
                          style: TextStyle(
                            color: statusColor,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ).animate().fadeIn().slideX(begin: -.1),
                  ),
          ),
          Gaps.h16,
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: vm.check == ServerCheck.checking
                      ? null
                      : () => vm.test(_url.text),
                  icon: vm.check == ServerCheck.checking
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.network_check_rounded),
                  label: Text(l10n.testConnection),
                ),
              ),
              Gaps.w12,
              Expanded(
                child: FilledButton(onPressed: _save, child: Text(l10n.save)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
