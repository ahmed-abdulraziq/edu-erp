import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'attendance_screen.dart';
import 'home_screen.dart';
import 'invoices_screen.dart';
import 'settings_screen.dart';

/// ما بعد الدخول: الرئيسية والحضور والفواتير والإعدادات بشريط سفلي (الإشعارات في مرحلتها).
class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _tab = 0;
  final _opened = {0}; // التبويب يُحمَّل عند أول فتح له

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(
        child: IndexedStack(
          index: _tab,
          children: [
            const HomeScreen(),
            if (_opened.contains(1)) const AttendanceScreen() else const SizedBox(),
            if (_opened.contains(2)) const InvoicesScreen() else const SizedBox(),
            const SettingsScreen(),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _opened.add(_tab = i)),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home),
            label: l.guardianNavHome,
          ),
          NavigationDestination(
            icon: const Icon(Icons.event_available_outlined),
            selectedIcon: const Icon(Icons.event_available),
            label: l.guardianNavAttendance,
          ),
          NavigationDestination(
            icon: const Icon(Icons.receipt_long_outlined),
            selectedIcon: const Icon(Icons.receipt_long),
            label: l.guardianNavInvoices,
          ),
          NavigationDestination(
            icon: const Icon(Icons.settings_outlined),
            selectedIcon: const Icon(Icons.settings),
            label: l.guardianNavSettings,
          ),
        ],
      ),
    );
  }
}
