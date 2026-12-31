// مدرسة صغيرة بكل ما في الكبيرة: أسر بابن إلى أربعة، ومواطنون ومقيمون، وثلاث خطط تقسيط. البذرة ثابتة فالفصل نفسه كل مرة.
export function random(seed) {
  let a = seed;
  const next = () => {
    a = (a + 0x6d2b79f5) | 0;
    let t = Math.imul(a ^ (a >>> 15), 1 | a);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
  next.int = (from, to) => from + Math.floor(next() * (to - from + 1));
  next.pick = (list) => list[Math.floor(next() * list.length)];
  next.chance = (p) => next() < p;
  return next;
}

/** رقم هوية صحيح: 1 للمواطن و2 للمقيم، ورقم تحقق Luhn. */
export function idNumber(first, serial) {
  const base = `${first}${String(serial).padStart(8, '0')}`;
  for (let d = 0; ; d++) {
    const sum = [...`${base}${d}`].reverse().reduce((acc, ch, i) => acc + (i % 2 ? (ch * 2 > 9 ? ch * 2 - 9 : ch * 2) : +ch), 0);
    if (sum % 10 === 0) return `${base}${d}`;
  }
}

const GIRLS = ['ريم', 'لمى', 'سارة', 'نورة', 'جود', 'لين', 'هيا', 'رهف', 'دانة', 'شهد'];
const BOYS = ['سعد', 'فهد', 'عبدالله', 'محمد', 'خالد', 'تركي', 'يوسف', 'عمر', 'سلمان', 'نواف'];
const FATHERS = ['عبدالله', 'محمد', 'سعد', 'إبراهيم', 'ناصر', 'سلطان', 'عبدالعزيز', 'حمد', 'ماجد', 'بندر'];
const FAMILIES = ['القحطاني', 'العتيبي', 'الشمري', 'الدوسري', 'الزهراني', 'الغامدي', 'الحربي', 'المطيري', 'السبيعي', 'العنزي', 'الشهري', 'البقمي'];

export class Families {
  /** @param range أول صف وآخر صف. @param first رقم الأسرة قبل أولها: مدارس المجموعة لا تتكرر فيها الأسماء. */
  constructor(seed, prefix, { range = [0, 12], first = 0 } = {}) {
    this.random = random(seed);
    this.prefix = prefix; // خانتان أو ثلاث تفصل جوالات المدرسة وهوياتها عن غيرها
    this.range = range;
    this.count = first;
  }

  /** أسرة بأبنائها، كل ابن في صف غير أخيه. الاسم الكامل فريد في المدرسة: به يطابق الدفتر المنتج. */
  family(children = this.random.pick([1, 1, 1, 2, 2, 3, 4])) {
    const n = ++this.count;
    const r = this.random;
    // اسم الأب وأبيه وعائلته من رقم الأسرة: 1,200 اسم بلا تكرار
    const father = `${FATHERS[n % 10]} ${FATHERS[Math.floor(n / 10) % 10]} ${FAMILIES[Math.floor(n / 100) * 5 % 12]}`;
    const guardian = { name: father, phone: `05${this.prefix}${String(n).padStart(8 - this.prefix.length, '0')}`, saudi: !r.chance(0.2), children: [] };
    for (let i = 0; i < children; i++) guardian.children.push(this.child(guardian));
    return guardian;
  }

  child(guardian) {
    const r = this.random;
    let grade = r.int(...this.range);
    while (guardian.children.some((c) => c.grade === grade)) grade = r.int(...this.range);
    const male = r.chance(0.5);
    const first = r.pick((male ? BOYS : GIRLS).filter((name) => !guardian.children.some((c) => c.name.startsWith(`${name} `))));
    const serial = Number(`${this.prefix}${String(guardian.children.length * 10_000 + this.count).padStart(5, '0')}`);
    return {
      name: `${first} ${guardian.name}`, phone: guardian.phone, guardian: guardian.name, grade, male, saudi: guardian.saudi,
      id: idNumber(guardian.saudi ? 1 : 2, serial), birth: `${2020 - grade}-${String(r.int(1, 12)).padStart(2, '0')}-${String(r.int(1, 28)).padStart(2, '0')}`,
      plan: r.pick(['termly', 'termly', 'termly', 'termly', 'termly', 'single', 'monthly']),
    };
  }
}
