import 'package:edu_core_api/api.dart' as core;
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../state/errors.dart';
import '../state/scope.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';

/// مدارس ولي الأمر في حسابه. المدعو منها يُفعَّل بأول فتح: رقمه أثبته الدخول.
Future<List<core.ProfileItem>> loadSchools(core.ApiClient api) async =>
    (await core.AuthApi(api).listMyProfiles() ?? const []).where((p) => p.kind == 'guardian').toList();

/// ينتقل إلى المدرسة الأخرى، وإن تعذّر قال السبب وبقي حيث هو.
Future<void> _open(BuildContext context, core.ProfileItem school) async {
  final l = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  try {
    await AppScope.of(context).session.switchTo(school.profileId);
  } on AppError catch (e) {
    messenger.showSnackBar(SnackBar(content: Text(errorText(l, e))));
  }
}

/// اسم المدرسة أعلى الرئيسية. ومن له أكثر من مدرسة يبدّل بينها منه.
class SchoolChip extends StatelessWidget {
  const SchoolChip({super.key, required this.name, required this.current, required this.schools});
  final String name;
  final String current;
  final List<core.ProfileItem> schools;

  Future<void> _choose(BuildContext context) async {
    final chosen = await showModalBottomSheet<core.ProfileItem>(
      context: context,
      showDragHandle: true,
      builder: (context) => _Schools(current: current, schools: schools),
    );
    if (chosen != null && context.mounted) await _open(context, chosen);
  }

  @override
  Widget build(BuildContext context) {
    final many = schools.length > 1;
    return Tooltip(
      message: many ? AppLocalizations.of(context).guardianSchoolsSwitch : name,
      child: Material(
        key: const Key('school-chip'),
        color: EduColors.surface,
        shape: const StadiumBorder(side: BorderSide(color: EduColors.borderStrong)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: many ? () => _choose(context) : null,
          child: Container(
            constraints: const BoxConstraints(minHeight: EduSize.control, maxWidth: 170),
            padding: const EdgeInsets.symmetric(horizontal: EduSpace.md),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    name,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: EduFont.sm),
                  ),
                ),
                if (many) ...[
                  const SizedBox(width: EduSpace.xs),
                  const Icon(Icons.unfold_more, size: 18, color: EduColors.textMuted),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Schools extends StatelessWidget {
  const _Schools({required this.current, required this.schools});
  final String current;
  final List<core.ProfileItem> schools;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    return SafeArea(
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(EduSpace.lg, 0, EduSpace.lg, EduSpace.lg),
        children: [
          Semantics(
            header: true,
            child: Text(
              AppLocalizations.of(context).guardianSchoolsTitle,
              style: const TextStyle(fontSize: EduFont.lg, fontWeight: EduFont.bold),
            ),
          ),
          const SizedBox(height: EduSpace.sm),
          for (final school in schools)
            Semantics(
              selected: school.profileId == current,
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                minTileHeight: EduSize.control,
                title: Text(localizedText(school.schoolName, locale)),
                trailing: school.profileId == current ? const Icon(Icons.check, color: EduColors.primary) : null,
                onTap: () => Navigator.of(context).pop(school.profileId == current ? null : school),
              ),
            ),
        ],
      ),
    );
  }
}

/// تحت أبناء هذه المدرسة: المدرسة الأخرى في حسابه، بلمسة إليها.
class OtherSchoolCard extends StatelessWidget {
  const OtherSchoolCard(this.school, {super.key});
  final core.ProfileItem school;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return EduCard(
      onTap: () => _open(context, school),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  localizedText(school.schoolName, Localizations.localeOf(context)),
                  style: const TextStyle(fontWeight: EduFont.semibold),
                ),
                Text(
                  l.guardianSchoolsOther,
                  style: const TextStyle(fontSize: EduFont.sm, color: EduColors.textMuted),
                ),
              ],
            ),
          ),
          Text(
            l.guardianSchoolsOpen,
            style: const TextStyle(color: EduColors.primary, fontWeight: EduFont.semibold),
          ),
        ],
      ),
    );
  }
}
