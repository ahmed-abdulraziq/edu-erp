#!/usr/bin/env python3
"""ملف مقارنة المتأخرات بين المنتج والنظام السابق في شهر التشغيل الموازي (docs/runbooks/pilot-school-ar.md، القسم 6).

    python3 scripts/parallel-run-workbook.py                                          يكتب القالب docs/templates/parallel-run-ar.xlsx
    python3 scripts/parallel-run-workbook.py OUT.xlsx TEMPLATE.xlsx ARREARS.xlsx OLD.xlsx   يملؤه بثلاثة ملفات، للتجربة

المستخدم يلصق ثلاثة ملفات في ثلاث أوراق، والمعادلات تقارن. لا ماكرو ولا اتصال. يحتاج openpyxl.
"""
import sys
from pathlib import Path

from openpyxl import Workbook, load_workbook
from openpyxl.formatting.rule import FormulaRule
from openpyxl.styles import Alignment, Font, PatternFill
from openpyxl.utils import get_column_letter

STUDENTS = 5000  # حد ملف الاستيراد نفسه
GUARDIANS = 3500
HEAD = 5  # صف العناوين في تقرير المتأخرات

INK, SOFT, INPUT = "1F2937", "E5E7EB", "FFF7E0"


def heading(ws, row, values, fill=SOFT):
    for c, value in enumerate(values, 1):
        cell = ws.cell(row, c, value)
        cell.font = Font(bold=True, color=INK)
        cell.fill = PatternFill("solid", fgColor=fill)
        cell.alignment = Alignment(wrap_text=True, vertical="center")


def widths(ws, *sizes):
    for i, size in enumerate(sizes, 1):
        ws.column_dimensions[get_column_letter(i)].width = size


def build(template=None, arrears=None, old=None) -> Workbook:
    book = Workbook()
    compare = book.active
    compare.title = "المقارنة"
    ids, late, former = (book.create_sheet(n) for n in ("أرقام الطلاب", "المتأخرات", "النظام السابق"))
    for ws in book:
        ws.sheet_view.rightToLeft = True

    # 1) قالب الأرصدة كما نُزّل: رقم الطالب ← رقم الهوية
    heading(ids, 1, ["رقم الطالب *", "رقم الهوية", "الاسم"], INPUT)
    widths(ids, 16, 16, 40)
    for r, row in enumerate(template or [], 2):
        for c, value in enumerate(row[:3], 1):
            ids.cell(r, c, value)

    # 2) تقرير المتأخرات كما نُزّل
    for r, row in enumerate(arrears or [], 1):
        for c, value in enumerate(row, 1):
            late.cell(r, c, value)
    if not arrears:
        heading(late, HEAD, ["ولي الأمر", "أرقام الطلاب", "الأبناء", "الفواتير", "أقدم استحقاق", "أيام التأخر", "المتأخر"], INPUT)
    widths(late, 32, 26, 10, 10, 14, 12, 14)

    # 3) النظام السابق: الهوية والمتأخر، وما بعدهما معادلات
    heading(former, 1, ["رقم الهوية", "المتأخر"], INPUT)
    heading(former, 1, ["رقم الهوية", "المتأخر", "رقمه هنا", "الحالة"])
    for c in (1, 2):
        former.cell(1, c).fill = PatternFill("solid", fgColor=INPUT)
    widths(former, 16, 14, 16, 34)
    rows = old or []
    for r in range(2, STUDENTS + 2):
        if r - 2 < len(rows):
            former.cell(r, 1, str(rows[r - 2][0]))
            former.cell(r, 2, float(rows[r - 2][1]))
        former.cell(r, 3, f"=IF(A{r}=\"\",\"\",IFERROR(INDEX('أرقام الطلاب'!$A$2:$A${STUDENTS + 1},MATCH(A{r}&\"\",'أرقام الطلاب'!$B$2:$B${STUDENTS + 1},0)),\"\"))")
        former.cell(r, 4, f"=IF(A{r}=\"\",\"\",IF(C{r}=\"\",\"الهوية ليست في المنتج\",IF(AND(B{r}>0,COUNTIF('المتأخرات'!$B${HEAD + 1}:$B${HEAD + GUARDIANS},\"*\"&C{r}&\"*\")=0),\"عليه هناك، ولا شيء هنا\",\"\")))")

    # 4) المقارنة
    compare["A1"] = "مقارنة المتأخرات في التشغيل الموازي"
    compare["A1"].font = Font(bold=True, size=14, color=INK)
    compare["A2"] = "الصق في الأوراق الثلاث: قالب الأرصدة الافتتاحية، وتقرير المتأخرات (من خليته A1)، ومتأخرات النظام السابق في اليوم نفسه بأرقام الهوية."
    old_sheet, last = "'النظام السابق'", STUDENTS + 1
    summary = [
        ("المتأخر في المنتج", f"=SUM(C10:C{9 + GUARDIANS})"),
        ("المتأخر في النظام السابق", f"=SUM({old_sheet}!B2:B{last})"),
        ("أولياء أمور بفرق", f"=SUMPRODUCT(--(ABS(E10:E{9 + GUARDIANS})>0.005))"),
        ("طلاب هناك بلا مقابل هنا", f"=SUMPRODUCT(--(LEN({old_sheet}!D2:D{last})>0))"),
        ("النتيجة", '=IF(AND(B5=0,B6=0),"مطابق","فيه فروق")'),
    ]
    for r, (label, formula) in enumerate(summary, 3):
        compare.cell(r, 1, label).font = Font(bold=True)
        compare.cell(r, 2, formula)
    heading(compare, 9, ["ولي الأمر", "أرقام الطلاب", "المنتج", "النظام السابق", "الفرق"])
    for i in range(GUARDIANS):
        r, source = 10 + i, HEAD + 1 + i
        has = f"'المتأخرات'!B{source}=\"\""
        compare.cell(r, 1, f"=IF({has},\"\",'المتأخرات'!A{source})")
        compare.cell(r, 2, f"=IF({has},\"\",'المتأخرات'!B{source})")
        compare.cell(r, 3, f"=IF({has},0,'المتأخرات'!G{source})")
        # أبناء ولي الأمر حتى ستة، كل رقم من تسعة أحرف يفصلها «، »
        parts = "+".join(f"IF(LEN(B{r})>={11 * n + 9},SUMIF({old_sheet}!$C$2:$C${last},MID(B{r},{11 * n + 1},9),{old_sheet}!$B$2:$B${last}),0)" for n in range(6))
        compare.cell(r, 4, f"=IF(B{r}=\"\",0,{parts})")
        compare.cell(r, 5, f"=ROUND(C{r}-D{r},2)")
        for c in (3, 4, 5):
            compare.cell(r, c).number_format = "#,##0.00;-#,##0.00;;"
    for cell in ("B3", "B4"):
        compare[cell].number_format = "#,##0.00"
    widths(compare, 32, 30, 16, 16, 14)
    compare.freeze_panes = "A10"
    compare.conditional_formatting.add(f"A10:E{9 + GUARDIANS}", FormulaRule(formula=["ABS($E10)>0.005"], fill=PatternFill("solid", bgColor="FEE2E2")))
    compare.auto_filter.ref = f"A9:E{9 + GUARDIANS}"
    return book


def read(path):
    return [list(row) for row in load_workbook(path, data_only=True).worksheets[0].iter_rows(values_only=True)]


if __name__ == "__main__":
    if len(sys.argv) == 5:
        out, template, arrears, old = sys.argv[1:]
        build(read(template)[1:], read(arrears), read(old)[1:]).save(out)
    else:
        out = Path(__file__).resolve().parent.parent / "docs" / "templates" / "parallel-run-ar.xlsx"
        out.parent.mkdir(parents=True, exist_ok=True)
        build().save(out)
    print(out)
