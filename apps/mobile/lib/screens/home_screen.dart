import 'package:edu_core_api/api.dart' as core;
import 'package:edu_sis_api/api.dart' as sis;
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../state/errors.dart';
import '../state/scope.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';

class _HomeData {
  const _HomeData(this.me, this.children);
  final core.MeResponse me;
  final List<sis.StudentItem> children;
}

/// الرئيسية: التحية باسم ولي الأمر، ومدرسته، وأبناؤه من إدارة الطلاب.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Future<_HomeData>? _data;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _data ??= _load();
  }

  Future<_HomeData> _load() {
    final session = AppScope.of(context).session;
    return session.authed((c, s) async {
      final results = await Future.wait<Object?>([core.AuthApi(c).getMe(), sis.GuardianApi(s).listMyChildren()]);
      return _HomeData(results[0]! as core.MeResponse, (results[1] as List<sis.StudentItem>?) ?? const []);
    });
  }

  Future<void> _reload() async {
    final next = _load();
    setState(() => _data = next);
    await next.then((_) {}, onError: (_) {}); // الخطأ يعرضه FutureBuilder
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return FutureBuilder<_HomeData>(
      future: _data,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(EduSpace.xxl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ErrorBanner(errorText(l, snapshot.error!)),
                  const SizedBox(height: EduSpace.lg),
                  OutlinedButton(onPressed: _reload, child: Text(l.actionRetry)),
                ],
              ),
            ),
          );
        }
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        return RefreshIndicator(
          onRefresh: _reload,
          child: _Home(data: snapshot.data!),
        );
      },
    );
  }
}

class _Home extends StatelessWidget {
  const _Home({required this.data});
  final _HomeData data;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    final me = data.me;
    final school = me.profile == null ? '' : localizedText(me.profile!.schoolName, locale);
    return ListView(
      padding: const EdgeInsets.fromLTRB(EduSpace.lg, EduSpace.xxl, EduSpace.lg, EduSpace.lg),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    DateTime.now().hour < 12 ? l.guardianHomeMorning : l.guardianHomeEvening,
                    style: const TextStyle(fontSize: EduFont.sm, color: EduColors.textMuted),
                  ),
                  Semantics(
                    header: true,
                    child: Text(
                      localizedText(me.displayName, locale),
                      key: const Key('guardian-name'),
                      style: const TextStyle(fontSize: EduFont.h2, fontWeight: EduFont.bold),
                    ),
                  ),
                ],
              ),
            ),
            if (school.isNotEmpty)
              Container(
                key: const Key('school-chip'),
                constraints: const BoxConstraints(minHeight: EduSize.control, maxWidth: 180),
                padding: const EdgeInsets.symmetric(horizontal: EduSpace.md),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: EduColors.surface,
                  border: Border.all(color: EduColors.borderStrong),
                  borderRadius: BorderRadius.circular(EduRadius.pill),
                ),
                child: Text(
                  school,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: EduFont.sm),
                ),
              ),
          ],
        ),
        const SizedBox(height: EduSpace.xl),
        Semantics(
          header: true,
          child: Text(
            l.guardianHomeChildren,
            style: const TextStyle(fontSize: EduFont.lg, fontWeight: EduFont.bold),
          ),
        ),
        const SizedBox(height: 10),
        if (data.children.isEmpty)
          _Card(
            child: Text(l.guardianHomeNoChildren, style: const TextStyle(color: EduColors.textMuted)),
          )
        else
          for (final (i, child) in data.children.indexed) ...[
            if (i > 0) const SizedBox(height: EduSpace.sm),
            _ChildCard(index: i, student: child),
          ],
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: EduSpace.md),
    decoration: BoxDecoration(
      color: EduColors.surface,
      border: Border.all(color: EduColors.border),
      borderRadius: BorderRadius.circular(EduRadius.lg),
    ),
    child: child,
  );
}

class _ChildCard extends StatelessWidget {
  const _ChildCard({required this.index, required this.student});
  final int index;
  final sis.StudentItem student;

  // ألوان الصور الرمزية بالتناوب كما في لوحة الشاشات
  static const _avatars = [
    (EduColors.infoSoft, EduColors.info),
    (EduColors.primarySoft, EduColors.primaryStrong),
    (EduColors.warningSoft, EduColors.warningStrong),
  ];

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final name = localizedSisText(student.legalName, Localizations.localeOf(context));
    final (background, foreground) = _avatars[index % _avatars.length];
    final active = student.status == 'enrolled';
    final grade = student.gradeName == null
        ? null
        : localizedSisText(student.gradeName!, Localizations.localeOf(context));
    return _Card(
      child: Row(
        children: [
          ExcludeSemantics(
            child: CircleAvatar(
              radius: EduSize.avatar / 2,
              backgroundColor: background,
              child: Text(
                name.isEmpty ? '' : name.characters.first,
                style: TextStyle(color: foreground, fontWeight: EduFont.bold),
              ),
            ),
          ),
          const SizedBox(width: EduSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: const TextStyle(fontWeight: EduFont.semibold)),
                if (grade != null)
                  Text(
                    student.sectionCode == null
                        ? l.guardianHomeNoSection(grade)
                        : l.guardianHomeGradeSection(grade, ltr(student.sectionCode!)),
                    style: const TextStyle(fontSize: EduFont.sm, color: EduColors.textNav),
                  ),
                Text(
                  l.guardianHomeStudentNumber(ltr(student.studentNumber)),
                  style: const TextStyle(fontSize: EduFont.xs, color: EduColors.textMuted),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: EduSpace.xs),
            decoration: BoxDecoration(
              color: active ? EduColors.successSoft : EduColors.warningSoft,
              borderRadius: BorderRadius.circular(EduRadius.pill),
            ),
            child: Text(
              active ? l.guardianStatusActive : l.guardianStatusOther(student.status),
              style: TextStyle(fontSize: EduFont.xs, color: active ? EduColors.success : EduColors.warningStrong),
            ),
          ),
        ],
      ),
    );
  }
}
