import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../state/scope.dart';
import '../state/settings.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';

/// اللغة، وعنوان الخادم على الجهاز (للتجربة)، والخروج.
class SettingsScreen extends StatefulWidget {
  /// standalone: مفتوحة من شاشة الدخول، بلا خروج.
  const SettingsScreen({super.key, this.standalone = false});
  final bool standalone;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _server;
  String? _serverError;
  bool _saved = false;

  @override
  void initState() {
    super.initState();
    _server = TextEditingController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_server.text.isEmpty) _server.text = AppScope.of(context).settings.server;
  }

  @override
  void dispose() {
    _server.dispose();
    super.dispose();
  }

  Future<void> _saveServer() async {
    final l = AppLocalizations.of(context);
    final ok = await AppScope.of(context).settings.setServer(_server.text);
    setState(() {
      _serverError = ok ? null : l.guardianSettingsServerInvalid;
      _saved = ok;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scope = AppScope.of(context);
    final body = ListView(
      padding: const EdgeInsets.fromLTRB(EduSpace.lg, EduSpace.xxl, EduSpace.lg, EduSpace.lg),
      children: [
        if (!widget.standalone) ...[
          Semantics(
            header: true,
            child: Text(
              l.guardianNavSettings,
              style: const TextStyle(fontSize: EduFont.h2, fontWeight: EduFont.bold),
            ),
          ),
          const SizedBox(height: EduSpace.xl),
        ],
        LabeledField(
          label: l.guardianSettingsLanguage,
          child: SegmentedButton<String>(
            key: const Key('language-choice'),
            showSelectedIcon: false,
            segments: const [
              // اسم كل لغة بلغتها
              ButtonSegment(value: 'ar', label: Text('العربية')),
              ButtonSegment(value: 'en', label: Text('English')),
            ],
            selected: {scope.settings.locale.languageCode},
            onSelectionChanged: (value) => scope.changeLocale(Locale(value.single)),
          ),
        ),
        if (!kIsWeb) ...[
          const SizedBox(height: EduSpace.xxl),
          LabeledField(
            label: l.guardianSettingsServer,
            child: Semantics(
              label: l.guardianSettingsServer,
              child: TextField(
                key: const Key('server-field'),
                controller: _server,
                keyboardType: TextInputType.url,
                textDirection: TextDirection.ltr,
                autocorrect: false,
                onChanged: (_) => setState(() => _saved = false),
                decoration: InputDecoration(hintText: l.guardianSettingsServerHint, errorText: _serverError),
              ),
            ),
          ),
          const SizedBox(height: EduSpace.md),
          Row(
            children: [
              OutlinedButton(onPressed: _saveServer, child: Text(l.actionSave)),
              const SizedBox(width: EduSpace.md),
              if (_saved) Text(l.guardianSettingsSaved, style: const TextStyle(color: EduColors.success)),
            ],
          ),
          Text(
            Settings.defaultServer,
            style: const TextStyle(fontSize: EduFont.xs, color: EduColors.textMuted),
          ),
        ],
        if (!widget.standalone && scope.session.signedIn) ...[
          const SizedBox(height: EduSpace.page),
          OutlinedButton.icon(
            key: const Key('sign-out'),
            onPressed: () => scope.session.signOut(),
            icon: const Icon(Icons.logout, size: 18),
            label: Text(l.actionSignOut),
          ),
        ],
      ],
    );
    if (!widget.standalone) return body;
    return Scaffold(
      appBar: AppBar(title: Text(l.guardianNavSettings), actions: const [LanguageButton()]),
      body: body,
    );
  }
}
