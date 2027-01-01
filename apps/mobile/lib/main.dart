import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'state/notices.dart';
import 'state/push.dart';
import 'state/session.dart';
import 'state/settings.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final settings = await Settings.load();
  final session = Session(settings, SecureTokenStore());
  final push = await FirebasePush.load();
  await session.restore();
  runApp(GuardianApp(settings: settings, session: session, notices: Notices(session, push)));
}
