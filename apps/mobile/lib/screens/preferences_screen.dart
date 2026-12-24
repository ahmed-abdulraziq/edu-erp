import 'package:edu_core_api/api.dart' as core;
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../state/errors.dart';
import '../state/scope.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';

/// ما يصل ولي الأمر وكيف: لكل نوع إشعار التطبيق والرسالة النصية. الغياب والفواتير لا يُوقف إشعارها.
class PreferencesScreen extends StatelessWidget {
  const PreferencesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final session = AppScope.of(context).session;
    return Scaffold(
      appBar: AppBar(title: Text(l.guardianNavPreferences), backgroundColor: EduColors.surface),
      body: SafeArea(
        child: LoadView<core.NotificationPreferences>(
          load: () => session.authed((c, _) async => (await core.NotificationsApi(c).getMyNotificationPreferences())!),
          builder: (context, data) => _Choices(data),
        ),
      ),
    );
  }
}

class _Choices extends StatefulWidget {
  const _Choices(this.initial);
  final core.NotificationPreferences initial;

  @override
  State<_Choices> createState() => _ChoicesState();
}

class _ChoicesState extends State<_Choices> {
  late core.NotificationPreferences _data = widget.initial;
  bool _busy = false;
  String? _error;

  Future<void> _change(core.NotificationPreference p, {bool? app, bool? sms}) async {
    final l = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final saved = await AppScope.of(context).session.authed(
        (c, _) => core.NotificationsApi(c).changeMyNotificationPreference(
          core.PreferenceChange(category: p.category, app: app ?? p.app, sms: sms ?? p.sms),
        ),
      );
      if (mounted) setState(() => _data = saved!);
    } on AppError catch (e) {
      if (mounted) setState(() => _error = errorText(l, e));
    }
    if (mounted) setState(() => _busy = false);
  }

  (String, String)? _names(AppLocalizations l, String category) => switch (category) {
    'attendance' => (l.guardianPrefsAttendance, l.guardianPrefsAttendanceNote),
    'fees' => (l.guardianPrefsFees, l.guardianPrefsFeesNote),
    'results' => (l.guardianPrefsResults, l.guardianPrefsResultsNote),
    'documents' => (l.guardianPrefsDocuments, l.guardianPrefsDocumentsNote),
    'messages' => (l.guardianPrefsMessages, l.guardianPrefsMessagesNote),
    _ => null, // نوع أحدث من هذه النسخة من التطبيق
  };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ListView(
      padding: const EdgeInsets.all(EduSpace.lg),
      children: [
        Text(l.guardianPrefsIntro, style: const TextStyle(color: EduColors.textNav, height: 1.7)),
        const SizedBox(height: EduSpace.md),
        if (_error != null) ...[ErrorBanner(_error!), const SizedBox(height: EduSpace.md)],
        for (final p in _data.categories)
          if (_names(l, p.category) case (final title, final note)) ...[
            EduCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    header: true,
                    child: Text(title, style: const TextStyle(fontWeight: EduFont.bold)),
                  ),
                  Text(
                    note,
                    style: const TextStyle(fontSize: EduFont.sm, color: EduColors.textMuted),
                  ),
                  _Choice(
                    key: Key('${p.category}-app'),
                    label: l.guardianPrefsApp,
                    note: p.appAlways ? l.guardianPrefsAlways : null,
                    category: title,
                    value: p.app,
                    onChanged: p.appAlways || _busy ? null : (v) => _change(p, app: v),
                  ),
                  const Divider(height: 1, color: EduColors.divider),
                  _Choice(
                    key: Key('${p.category}-sms'),
                    label: l.guardianPrefsSms,
                    category: title,
                    value: p.sms,
                    onChanged: _busy ? null : (v) => _change(p, sms: v),
                  ),
                ],
              ),
            ),
            const SizedBox(height: EduSpace.md),
          ],
      ],
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({
    super.key,
    required this.label,
    required this.category,
    required this.value,
    this.note,
    this.onChanged,
  });
  final String label;
  final String category;
  final String? note;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) => CheckboxListTile(
    contentPadding: EdgeInsets.zero,
    controlAffinity: ListTileControlAffinity.trailing,
    checkboxSemanticLabel: '$category: $label',
    title: Text(label, style: const TextStyle(fontSize: EduFont.md)),
    subtitle: note == null
        ? null
        : Text(
            note!,
            style: const TextStyle(fontSize: EduFont.xs, color: EduColors.textMuted),
          ),
    value: value,
    onChanged: onChanged == null ? null : (v) => onChanged!(v ?? false),
  );
}
