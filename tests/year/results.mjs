// نتائج المدرسة في عامها: قالب الوزارة، ومعلم يرصد، ووكيل يعتمد، ومديرة تنشر، ودور ثانٍ وتعثر.
// كل ما يُرصد يُكتب هنا كما أُرسل، ويحسب منه scripts/results-check.py النتائج وحده بلا قراءة أي نتيجة من المنتج.
import { spawnSync } from 'node:child_process';
import { readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { random as seeded } from '../stack/school.mjs';
import { CORE, each, hire, http, until } from '../stack/world.mjs';
import { check, same, say } from '../stack/checks.mjs';

const OUT = process.env.SEM_OUT;
/** حصص المادة في الأسبوع كما تدخلها المدرسة: القالب لا يعرفها، وبها يُوزن المعدل. */
const PERIODS = { QUR: 4, ISL: 3, ARA: 6, MAT: 6, SCI: 4, ENG: 4, SOC: 3, DIG: 2, ART: 1, PE: 2, LIF: 1, CRT: 2, PHY: 4, CHE: 4, BIO: 4, ENV: 2, TEC: 3 };
const LEVELS = ['not_met', 'proficient', 'advanced', 'distinguished'];

/** رقم ثابت من نص: كل طالب ومادة برصدهما نفسه كل مرة، مهما كان ترتيب العمل. */
const chanceOf = (...parts) => {
  let h = 2166136261;
  for (const ch of parts.join('/')) h = Math.imul(h ^ ch.codePointAt(0), 16777619);
  return seeded(h >>> 0);
};
const normal = (r) => r() + r() + r() - 1.5;

export class Results {
  constructor(school) {
    this.school = school;
    this.entered = { codes: {}, students: {} };
    this.absences = { T1: {}, T2: {} };
    this.names = new Map();
    this.sheets = 0;
  }

  /** معلم ووكيل، وقالب الوزارة بحصص المدرسة، وكل المواد مسندة. */
  async setUp() {
    const { school, entered } = this;
    const { admin } = school;
    const invite = (who, name, role, kind) => hire(`${who}@${school.key}.test`, `year-${who}-password`, async () => http('POST', `${CORE}/staff/invitations`, { body: { email: `${who}@${school.key}.test`, display_name: { ar: name, en: who }, role, kind }, token: await admin.token() }));
    this.teacher = await invite('teacher', 'أمل الغامدي', 'teacher', 'teacher');
    this.deputy = await invite('deputy', 'هدى العمري', 'deputy', 'staff');
    const [profile] = await until('وصول المعلمة', async () => { const list = await admin.call('GET', '/academic/teachers'); return list.length === 1 && list; });
    await admin.call('POST', '/assessment/template/apply', {});
    this.terms = Object.fromEntries((await admin.call('GET', '/assessment/template')).terms.map((t) => [t.code, t.id]));
    for (const s of await admin.call('GET', '/academic/subjects')) entered.codes[s.id] = s.code;
    this.plans = {};
    await each(school.grades.filter((g) => g.order > 0).flatMap((g) => Object.keys(this.terms).map((t) => [g, t])), async ([g, t]) => {
      const path = `/assessment/template/${this.terms[t]}/${g.id}`;
      const { rules, subjects } = await admin.call('GET', path);
      const saved = await admin.call('PUT', path, { ...rules, subjects: subjects.map((s) => ({ ...s, weekly_periods: PERIODS[entered.codes[s.subject_id]] })) });
      for (const s of saved.subjects) this.plans[`${g.id}/${s.subject_id}/${t}`] = s;
    });
    await each(await this.sections('T1'), (s) => admin.call('PUT', `/academic/sections/${s.section_id}/assignments`, { assignments: s.subjects.map((x) => ({ subject_id: x.subject_id, teacher_profile_id: profile.profile_id ?? profile.id, is_homeroom: false })) }));
  }

  /** الشعب التي تُرصد لها درجات. */
  async sections(term) {
    return (await this.school.admin.call('GET', `/assessment/overview?term_id=${this.terms[term]}`)).sections.filter((s) => s.students > 0 && s.subjects.length > 0);
  }

  absent(student, day, off = 1) {
    const term = this.termOf(day);
    if (term) this.absences[term][student] = (this.absences[term][student] ?? 0) + off;
  }
  termOf(day) { return this.school.termsOfYear.find((t) => t.starts_on <= day && day <= t.ends_on)?.code; }

  student(id, grade, term) {
    const mine = (this.entered.students[id] ??= { grade, last: 'T2', terms: {}, second: { T1: { T1: {}, T2: {} }, T2: { T1: {}, T2: {} } }, carry: { T1: {}, T2: {} } });
    mine.terms[term] ??= { absent_days: 0, conduct: 80, subjects: {} };
    return mine;
  }

  /** درجات طالب في كشف: قدرته، ويومه في المادة، وغياب قليل. ومن انقطع عن الفصل بعذر فكل خاناته عذر. */
  marks(student, sheet, term) {
    const who = chanceOf(this.school.key, student.name.ar);
    const ability = Math.min(0.97, 0.74 + normal(who) * 0.3);
    const away = who() < 0.004 ? 'T1' : who() < 0.004 ? 'T2' : null;
    const r = chanceOf(this.school.key, student.name.ar, sheet.subject_id, term, sheet.part);
    let level = Math.min(0.99, Math.max(0.08, ability + normal(r) * 0.22));
    return sheet.items.filter((i) => i.part === sheet.part).map((i, n) => {
      const mark = { student_id: student.student_id, item_id: i.item_id, score: null, absence: null, level: null, note: null };
      if (sheet.model === 'levels') return { ...mark, level: away === term ? 'proficient' : LEVELS[Math.min(3, Math.floor(level * 4))], note: level < 0.25 ? 'يحتاج مراجعة ما لم يتقنه' : null };
      const chance = r();
      if (away === term) return { ...mark, absence: 'excused' };
      if (i.component === 'final' && chance < 0.02) return { ...mark, absence: chance < 0.012 ? 'excused' : 'absent' };
      if (i.component === 'tests' && n === 1 && sheet.part === 'mid' && chance < 0.03) return { ...mark, absence: chance < 0.02 ? 'excused' : 'absent' };
      if (i.component === 'final' && chance > 0.975) level = 0.05 + r() * 0.2; // درس الفصل وأخفق في النهائي
      return { ...mark, score: Math.min(i.max, Math.max(0, Math.round((level + normal(r) * 0.08) * i.max * 4) / 4)) };
    });
  }

  /** كل كشوف جزء من الفصل: المعلم يرصد ويرفع، والوكيل يعتمد. */
  async enter(term, part) {
    const { school, entered, teacher, deputy } = this;
    const work = (await this.sections(term)).flatMap((s) => s.subjects.filter((x) => part === 'end' || x.mid).map((x) => [s, x]));
    await each(work, async ([section, subject]) => {
      const path = `/assessment/sheets/${section.section_id}/${subject.plan_id}/${part}`;
      const sheet = await teacher.call('GET', path);
      const marks = sheet.students.flatMap((s) => this.marks(s, sheet, term));
      const { version } = await teacher.call('PUT', path, { version: sheet.version, marks });
      await teacher.call('POST', `${path}/submit`, { version });
      await deputy.call('POST', `${path}/approve`, { version });
      this.sheets++;
      const plan = this.plans[`${section.grade_id}/${sheet.subject_id}/${term}`];
      const items = new Map(sheet.items.map((i) => [i.item_id, i]));
      const grade = school.grades.find((g) => g.id === section.grade_id).order;
      for (const s of sheet.students) this.names.set(s.student_id, s.name.ar);
      for (const m of marks) {
        const mine = (this.student(m.student_id, grade, term).terms[term].subjects[entered.codes[sheet.subject_id]] ??= { model: plan.model, extended: plan.is_extended, periods: plan.weekly_periods, max: { tasks: plan.tasks_max, tests: plan.tests_max, final: plan.final_max }, marks: [] });
        if (plan.model !== 'levels') mine.marks.push([items.get(m.item_id).component, items.get(m.item_id).max, m.absence ?? m.score]);
      }
    }, 6);
    say(`${school.name.ar}: رُصد ${work.length} كشفًا واعتُمد (${term}، ${part === 'mid' ? 'أعمال الفصل' : 'النهائي'})`);
  }

  async publish(term, kind, sections) {
    sections ??= await this.sections(term);
    await each(sections, (s) => this.school.admin.call('POST', `/assessment/sections/${s.section_id}/terms/${this.terms[term]}/publish`, { kind }), 4);
    return sections.length;
  }

  /** آخر الفصل: السلوك من الوكيل، والمواظبة من الحضور المسجل، ثم النشر. */
  async finish(term) {
    const sections = await this.sections(term);
    await each(sections, async (s) => {
      const list = (await this.deputy.call('GET', `/assessment/sections/${s.section_id}/terms/${this.terms[term]}/conduct`)).students.map((x) => {
        const id = x.student_id ?? x.id;
        const r = chanceOf(this.school.key, this.names.get(id), term, 'conduct');
        const [positive, distinguished] = [r() < 0.85 ? 80 : 60 + Math.floor(r() * 20), Math.floor(r() * 21)];
        Object.assign(this.entered.students[id].terms[term], { conduct: positive + distinguished, whole: true });
        return { student_id: id, positive, distinguished, note: null };
      });
      await this.deputy.call('PUT', `/assessment/sections/${s.section_id}/terms/${this.terms[term]}/conduct`, { students: list });
    }, 4);
    for (const [id, s] of Object.entries(this.entered.students)) if (s.terms[term]) s.terms[term].absent_days = this.absences[term][id] ?? 0;
    await this.publish(term, 'end', sections);
    say(`${this.school.name.ar}: نُشرت نتيجة ${term} لـ ${sections.length} شعبة`);
  }

  /** الدور الثاني أو التعثر: من له اختبار يدخله أو يغيب، والوكيل يعتمد، والمديرة تنشر. */
  async again(term, round) {
    const { teacher, deputy, entered } = this;
    const list = await teacher.call('GET', `/assessment/retakes?term_id=${this.terms[term]}&round=${round}`);
    const byName = new Map((await this.school.admin.call('GET', '/academic/subjects')).map((s) => [s.name.ar, s.code]));
    const parts = (all) => Array.from({ length: Math.ceil(all.length / 200) }, (_, i) => all.slice(i * 200, i * 200 + 200));
    const marks = list.map((r) => {
      const chance = chanceOf(this.school.key, this.names.get(r.student_id), r.subject.ar, r.term_code, round);
      const absent = chance() < 0.05;
      const score = absent ? null : Math.round(r.out_of * Math.min(1, 0.35 + chance() * 0.6) * 4) / 4;
      const student = entered.students[r.student_id];
      (round === 'second' ? student.second[term][r.term_code] : student.carry[r.term_code])[byName.get(r.subject.ar)] = score;
      return { retake_id: r.retake_id, score, is_absent: absent };
    });
    for (const part of parts(marks)) await teacher.call('PUT', '/assessment/retakes', { marks: part });
    for (const part of parts(list)) await deputy.call('POST', '/assessment/retakes/review', { retake_ids: part.map((r) => r.retake_id), approve: true, note: null });
    await this.publish(term, round, [...new Set(list.map((r) => r.section_id))].map((section_id) => ({ section_id })));
    say(`${this.school.name.ar}: ${list.length} اختبار ${round === 'second' ? 'دور ثانٍ' : 'تعثر'} في ${term}`);
  }

  /** كل نتيجة نُشرت في العام، درجة درجة، أمام الحساب المستقل. ويعيد حكم كل طالب. */
  async verify() {
    const { school, entered } = this;
    // من خرج قبل آخر الفصل رُصدت أعماله ولم يُحكم عليه فيه
    for (const [id, s] of Object.entries(entered.students)) {
      for (const [term, t] of Object.entries(s.terms)) if (!t.whole) delete s.terms[term];
      if (!Object.keys(s.terms).length) delete entered.students[id];
    }
    const published = {};
    await each(Object.keys(entered.students), async (id) => { published[id] = (await school.admin.call('GET', `/students/${id}/results`)).results.map((r) => r.result); }, 6);
    const file = (name) => join(OUT, `results-${school.key}-${name}.json`);
    writeFileSync(file('entered'), JSON.stringify(entered));
    writeFileSync(file('published'), JSON.stringify(published));
    const run = spawnSync('python3', ['-I', join(import.meta.dirname, '..', '..', 'scripts', 'results-check.py'), file('entered'), file('published'), file('fates')], { encoding: 'utf8', maxBuffer: 1 << 26 });
    if (!run.stdout) throw new Error(run.stderr);
    const report = JSON.parse(run.stdout);
    same(`نتائج ${school.name.ar} كما في الحساب المستقل`, [report.mismatches, report.students], [0, Object.keys(entered.students).length]);
    if (report.mismatches) console.log(JSON.stringify(report.examples, null, 1).slice(0, 3000));
    check('في العام دور ثانٍ وتعثر', report.second_round > 0, String(report.second_round));
    say(`${school.name.ar}: نتائج ${report.students} طالبًا مطابقة، ${report.marks} درجة مادة و${report.figures} معدلًا وحكمًا؛ ${report.second_round} دورًا ثانيًا و${report.make_up} تعثرًا`);
    this.report = { students: report.students, marks: report.marks, figures: report.figures, second_round: report.second_round, make_up: report.make_up, outcomes: report.outcomes, mismatches: report.mismatches, sheets: this.sheets };
    this.fates = JSON.parse(readFileSync(file('fates'), 'utf8'));
    return this.fates;
  }
}
