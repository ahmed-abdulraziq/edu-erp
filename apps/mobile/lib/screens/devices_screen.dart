import 'package:edu_core_api/api.dart' as core;
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../state/errors.dart';
import '../state/scope.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';
import '../widgets/money.dart';

/// الأجهزة التي دخلت بالحساب، وإخراج جوال ضاع أو جهاز لا يعرفه.
class DevicesScreen extends StatefulWidget {
  const DevicesScreen({super.key});

  @override
  State<DevicesScreen> createState() => _DevicesScreenState();
}

class _DevicesScreenState extends State<DevicesScreen> {
  int _version = 0;
  String? _error;

  Future<void> _end(core.SessionItem? one) async {
    final l = AppLocalizations.of(context);
    final session = AppScope.of(context).session;
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(one == null ? l.guardianDevicesEndOthersAsk : l.guardianDevicesEndAsk(_name(l, one))),
        content: Text(l.guardianDevicesNote),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l.actionCancel)),
          FilledButton(
            key: const Key('confirm-end'),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(one == null ? l.guardianDevicesEndOthers : l.guardianDevicesEnd),
          ),
        ],
      ),
    );
    if (sure != true || !mounted) return;
    String? error;
    try {
      await session.authed((c, _) async {
        final api = core.AuthApi(c);
        one == null ? await api.endMyOtherSessions() : await api.endMySession(one.id);
      });
    } on AppError catch (e) {
      error = errorText(l, e);
    }
    if (!mounted) return;
    setState(() {
      _error = error;
      _version++;
    });
  }

  String _name(AppLocalizations l, core.SessionItem s) {
    final system = s.system ?? l.guardianDevicesUnknown;
    return s.browser == null ? system : l.guardianDevicesBrowserOn(s.browser!, system);
  }

  String _app(AppLocalizations l, core.SessionItem s) => switch (s.app) {
    'staff-portal' => l.guardianDevicesAppStaff,
    'student-portal' => l.guardianDevicesAppStudent,
    _ => l.guardianDevicesAppGuardian,
  };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    final session = AppScope.of(context).session;
    String when(DateTime at) =>
        '${longDate(at.toLocal(), locale, weekday: false)} ${ltr(DateFormat('HH:mm', 'en').format(at.toLocal()))}';
    return Scaffold(
      appBar: AppBar(title: Text(l.guardianDevicesTitle), backgroundColor: EduColors.surface),
      body: SafeArea(
        child: LoadView<List<core.SessionItem>>(
          key: ValueKey(_version),
          load: () => session.authed((c, _) async => (await core.AuthApi(c).listMySessions())!),
          builder: (context, data) => ListView(
            padding: const EdgeInsets.all(EduSpace.lg),
            children: [
              Text(l.guardianDevicesNote, style: const TextStyle(color: EduColors.textNav, height: 1.7)),
              const SizedBox(height: EduSpace.md),
              if (_error != null) ...[ErrorBanner(_error!), const SizedBox(height: EduSpace.md)],
              for (final s in data) ...[
                EduCard(
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_name(l, s), style: const TextStyle(fontWeight: EduFont.bold)),
                            Text(
                              [_app(l, s), if (s.school != null) localizedText(s.school!, locale)].join(' · '),
                              style: const TextStyle(fontSize: EduFont.sm, color: EduColors.textMuted),
                            ),
                            Text(
                              s.current
                                  ? l.guardianDevicesSignedIn(when(s.signedInAt))
                                  : l.guardianDevicesLastSeen(when(s.lastSeenAt)),
                              style: const TextStyle(fontSize: EduFont.sm, color: EduColors.textMuted),
                            ),
                          ],
                        ),
                      ),
                      if (s.current)
                        Text(
                          l.guardianDevicesThis,
                          style: const TextStyle(fontSize: EduFont.sm, color: EduColors.success),
                        )
                      else
                        TextButton(
                          key: Key('end-${s.id}'),
                          onPressed: () => _end(s),
                          child: Text(l.guardianDevicesEnd),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: EduSpace.md),
              ],
              if (data.any((s) => !s.current))
                OutlinedButton(
                  key: const Key('end-others'),
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                  onPressed: () => _end(null),
                  child: Text(l.guardianDevicesEndOthers),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
