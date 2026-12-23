import 'package:edu_sis_api/api.dart' as sis;
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/app_localizations.dart';
import '../state/errors.dart';
import '../state/scope.dart';

/// يفتح ملف PDF في المتصفح أو قارئ الجهاز. الرابط مؤقت (5 دقائق) وبلا رمز الدخول.
Future<void> openDocument(BuildContext context, Future<sis.DocumentLink?> Function(sis.ApiClient api) link) async {
  final l = AppLocalizations.of(context);
  final scope = AppScope.of(context);
  final messenger = ScaffoldMessenger.of(context);
  String? error;
  try {
    final document = await scope.session.authed((_, s) => link(s));
    final opened = await launchUrl(
      Uri.parse('${scope.settings.server}/api/sis/${document!.path}'),
      mode: LaunchMode.externalApplication,
    );
    if (!opened) error = l.guardianFeesPdfFailed;
  } on AppError catch (e) {
    error = errorText(l, e);
  } catch (_) {
    error = l.guardianFeesPdfFailed;
  }
  if (error != null) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(error)));
  }
}
