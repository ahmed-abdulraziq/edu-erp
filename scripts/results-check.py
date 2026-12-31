#!/usr/bin/env python3
"""حساب مستقل لنتائج مدرسة كاملة، من قواعد docs/assessment-rules-ar.md وحدها وبكسور تامة، ومقارنته بما نشرته المنصة.

    python3 -I scripts/results-check.py entered.json published.json [outcomes.json]

entered.json:   ما رُصد (الدرجات الخام والغياب والسلوك والدور الثاني)، كما يكتبه العرض لا كما تقرؤه المنصة.
                terms فصوله التي رُصدت له عندنا: من التحق في الثاني له فصل واحد، ومن خرج بعد الأول يُكتب له last آخر فصول العام.
published.json: كل نتيجة منشورة لكل طالب.
outcomes.json:  يُكتب فيه حكم كل طالب من آخر نتائجه، لمن يكمل به إلى العام الجديد.
"""
import json
import math
import sys
from collections import Counter
from fractions import Fraction as F

ATTENDANCE = CONDUCT = 5  # حصص (القرار 2)
BASIC = [(90, "A"), (80, "B"), (70, "C"), (50, "D"), (0, "F")]
SECONDARY = [(95, "A+"), (90, "A"), (85, "B+"), (80, "B"), (75, "C+"), (70, "C"), (65, "D+"), (60, "D"), (50, "E"), (0, "F")]


def letter(mark, grade):
    return next(name for low, name in (SECONDARY if grade >= 10 else BASIC) if mark >= low)


def two(value):
    """خانتان، ونصف الخانة إلى أعلى."""
    return F(math.floor(value * 100 + F(1, 2)), 100)


class Subject:
    """مادة في فصل: marks = {خانة: (من، درجة أو "absent" أو "excused")}."""

    def __init__(self, raw):
        self.model, self.extended, self.periods = raw["model"], raw["extended"], raw["periods"]
        parts = {"tasks": [], "tests": [], "final": []}
        for component, top, got in raw["marks"]:
            parts[component].append((F(str(top)), got if isinstance(got, str) else F(str(got))))
        self.top = raw["max"]
        self.whole_term_excused = all(got == "excused" for items in parts.values() for _, got in items)
        self.final_absence = next((got for _, got in parts["final"] if isinstance(got, str)), None)
        self.part = {}
        for component, items in parts.items():
            counted = [(top, F(0) if got == "absent" else got) for top, got in items if got != "excused"]
            if counted and not (component == "final" and self.final_absence):
                self.part[component] = sum(got for _, got in counted) * self.top[component] / sum(top for top, _ in counted)
        self.first = None if self.whole_term_excused or self.final_absence else math.ceil(sum(self.part.values()))
        self.low_final = "final" in self.part and self.part["final"] < F(20, 100) * self.top["final"]
        self.mark, self.resat = self.first, False

    def need(self):
        """(السبب، من كم، ما يحتفظ به)."""
        tasks, tests = self.part.get("tasks", F(0)), self.part.get("tests", F(0))
        if self.whole_term_excused:
            return "term_missed", 100, F(0)
        if self.final_absence == "excused":
            return "excused", 40, tasks + tests
        return ("absent" if self.final_absence else "failed"), 60, tasks

    def sit(self, score, carry=False):
        kept = F(0) if carry else self.need()[2]
        if score is not None:
            self.mark, self.resat = math.ceil(kept + F(str(score))), True
        elif self.mark is None and not carry:
            self.mark = math.ceil(kept)

    def passed(self, by_average=False):
        return self.mark is not None and (self.mark >= 50 or by_average) and (self.resat or (self.first is not None and not self.low_final))


def expected(student):
    """يعيد {(الفصل، النوع): نتيجة} و{(الفصل، الجولة): إعادات} لطالب واحد."""
    grade, terms = student["grade"], sorted(student["terms"])
    final_term = student.get("last", terms[-1])
    out, resits = {}, {}
    book = {t: {code: Subject(raw) for code, raw in student["terms"][t]["subjects"].items() if raw["model"] != "levels"} for t in terms}
    attendance = {t: max(0, 100 - student["terms"][t]["absent_days"]) for t in terms}
    conduct = {t: student["terms"][t]["conduct"] for t in terms}

    def average(pairs):
        return two(sum(m * p for m, p in pairs) / sum(p for _, p in pairs)) if all(m is not None for m, _ in pairs) else None

    def term_average(t):
        return None if grade < 3 else average([(s.mark, s.periods) for s in book[t].values()] + [(attendance[t], ATTENDANCE), (conduct[t], CONDUCT)])

    def year_mark(code):
        marks = [book[t][code].mark for t in terms]
        return None if None in marks else math.ceil(F(sum(marks), len(marks)))

    def year_average():
        if grade < 3:
            return None
        subjects = [(s.mark, s.periods) for t in terms for s in book[t].values()] if grade >= 10 else [(year_mark(c), s.periods) for c, s in book[terms[-1]].items()]
        mean = lambda values: F(sum(values.values()), len(values))
        return average(subjects + [(mean(attendance), ATTENDANCE), (mean(conduct), CONDUCT)])

    def by_average(code):
        return all(code in book[t] and book[t][code].extended for t in terms) and (year_mark(code) or 0) >= 50

    def year_outcome():
        """الثانوي: نصف المواد فأكثر، والممتدة واحدة."""
        results = []
        for code in {c for t in terms for c in book[t]}:
            each = [book[t][code] for t in terms if code in book[t]]
            passes = [s.passed(by_average(code)) for s in each]
            results += [all(passes)] if all(s.extended for s in each) else passes
        return "passed" if all(results) else "promoted" if 2 * sum(results) >= len(results) else "repeat"

    def snapshot(t, kind, outcome):
        last = t == final_term
        lines = {}
        for code, s in book[t].items():
            lines[code] = (s.mark, letter(s.mark, grade) if s.mark is not None else None, year_mark(code) if last and (grade < 10 or s.extended) else None)
        out[t, kind] = dict(outcome=outcome, average=term_average(t), year_average=year_average() if last else None, lines=lines)

    for t in terms:
        last = t == final_term
        owed = {}
        if grade >= 10:
            owed = {(t, c): s.need() for c, s in book[t].items() if not s.passed(last and by_average(c))}
        elif last:
            for c in book[t]:
                mine = [book[x][c] for x in terms]
                year = year_mark(c)
                if not (year is not None and year >= 50 and not mine[-1].low_final):
                    owed.update({(x, c): book[x][c].need() for x in terms if book[x][c].first is None or book[x][c].first < 50 or (x == t and mine[-1].low_final)})
        if owed:
            resits[t, "second"] = owed
        snapshot(t, "end", "retake" if owed else "in_progress" if grade < 10 and not last else "passed" if grade < 10 or not last else year_outcome())
        if owed:
            for x, c in owed:
                book[x][c].sit(student["second"][t][x][c])
            if grade >= 10:
                failed = any(not s.passed(last and by_average(c)) for c, s in book[t].items())
                outcome = year_outcome() if last else "carry" if failed else "passed"
            else:
                # إعادة نجحت تُسقط شرط الـ20%، وما بقي غائبًا أو دون 50 في العام يعيد الصف
                outcome = "passed" if all((year_mark(c) or 0) >= 50 and all(book[x][c].resat or (book[x][c].first is not None and not (x == t and book[x][c].low_final)) for x in terms) for c in book[t]) else "repeat"
            snapshot(t, "second", outcome)

    if grade >= 10 and final_term in terms:
        owed = {(t, c): ("failed", 100, F(0)) for t in terms for c, s in book[t].items() if not s.passed(by_average(c))}
        if owed:
            resits[terms[-1], "carry"] = owed
            for t, c in owed:
                book[t][c].sit(student["carry"][t][c], carry=True)
            last = terms[-1]
            snapshot(last, "carry", year_outcome())
    return out, resits


def main():
    entered, published = (json.load(open(path, encoding="utf-8")) for path in sys.argv[1:3])
    wrong, outcomes, marks, checked = [], Counter(), 0, 0
    rounds, fates = Counter(), {}
    for student_id, student in entered["students"].items():
        out, resits = expected(student)
        got = {(r["term_code"], r["kind"]): r for r in published[student_id] if r["kind"] != "mid"}
        if got.keys() != out.keys():
            wrong.append((student_id, student["grade"], "releases", sorted(out), sorted(got)))
            continue
        for key, want in out.items():
            r = got[key]
            have = dict(outcome=r["outcome"], average=None if r["average"] is None else F(str(r["average"])), year_average=None if r["year_average"] is None else F(str(r["year_average"])))
            for field, value in have.items():
                checked += 1
                if value != want[field]:
                    wrong.append((student_id, student["grade"], *key, field, str(want[field]), str(value)))
            lines = {entered["codes"][x["subject_id"]]: x for x in r["subjects"]}
            for code, value in want["lines"].items():
                x = lines[code]
                marks += 1
                if (x["mark"], x["grade"], x["year_mark"]) != value:
                    wrong.append((student_id, student["grade"], *key, code, value, (x["mark"], x["grade"], x["year_mark"])))
            if key[1] == "end":
                owed = {(n["term_code"], code): (n["reason"], n["out_of"], F(str(n["kept"]))) for code, x in lines.items() for n in x["retakes"]}
                want_owed = {k: (reason, top, two(kept)) for k, (reason, top, kept) in resits.get((key[0], "second"), {}).items()}
                if owed != want_owed:
                    wrong.append((student_id, student["grade"], *key, "retakes", str(want_owed), str(owed)))
        rounds.update({kind: len(v) for (_, kind), v in resits.items()})
        final = max(out, key=lambda k: (k[0], ["end", "second", "carry"].index(k[1])))
        outcomes[out[final]["outcome"]] += 1
        fates[student_id] = out[final]["outcome"]
    if len(sys.argv) > 3:
        with open(sys.argv[3], "w", encoding="utf-8") as file:
            json.dump(fates, file)
    print(json.dumps({
        "students": len(entered["students"]), "marks": marks, "figures": checked, "second_round": rounds["second"], "make_up": rounds["carry"],
        "outcomes": outcomes, "mismatches": len(wrong), "examples": wrong[:12],
    }, ensure_ascii=False, default=str))
    sys.exit(1 if wrong else 0)


main()
