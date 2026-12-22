import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';
import 'settings_screen.dart';

/// إطار شاشتي الدخول: أبيض، والمحتوى من أعلى، وزر الإجراء أسفلها كما في لوحة الشاشات.
class AuthLayout extends StatelessWidget {
  const AuthLayout({super.key, required this.children, required this.action, this.footer});

  final List<Widget> children;
  final Widget action;
  final Widget? footer;

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: EduColors.surface,
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(EduSpace.xxl, EduSpace.lg, EduSpace.xxl, EduSpace.page),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight - EduSpace.lg - EduSpace.page),
                child: IntrinsicHeight(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          // عنوان الخادم يُضبط على الجهاز قبل الدخول؛ في المتصفح هو الأصل نفسه
                          if (!kIsWeb)
                            IconButton(
                              tooltip: AppLocalizations.of(context).guardianSettingsServer,
                              icon: const Icon(Icons.dns_outlined, color: EduColors.textMuted),
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(builder: (_) => const SettingsScreen(standalone: true)),
                              ),
                            ),
                          const LanguageButton(),
                        ],
                      ),
                      const SizedBox(height: 40),
                      const Align(alignment: AlignmentDirectional.centerStart, child: Logo()),
                      const SizedBox(height: 28),
                      ...children,
                      const Spacer(),
                      const SizedBox(height: 28),
                      action,
                      if (footer != null) ...[const SizedBox(height: 28), footer!],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}

class AuthTitle extends StatelessWidget {
  const AuthTitle({super.key, required this.title, required this.hint});
  final String title;
  final String hint;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(title, style: const TextStyle(fontSize: EduFont.h1, fontWeight: EduFont.bold)),
          ),
          const SizedBox(height: EduSpace.sm),
          Text(hint, style: const TextStyle(fontSize: EduFont.body, color: EduColors.textMuted, height: 1.7)),
        ],
      );
}
