// خط الأساس للأداء (خطة الأساس، المرحلة 5): حمل صغير مختلط عبر البوابة (nginx)، كما يصل المستخدم.
// القراءات والكتابات موسومة بنوعها، والعتبات من أهداف الجودة: قراءة p95 < 300 ms، كتابة p95 < 500 ms.
//
//   python3 tests/load/prepare.py && k6 run tests/load/baseline.js
//
// FIXTURE: ملف prepare.py. BASE_URL: البوابة (افتراضيًا http://localhost:8080).
import http from 'k6/http';
import { check } from 'k6';

const fixture = JSON.parse(open(__ENV.FIXTURE || '../../artifacts/load/fixture.json'));
const BASE = __ENV.BASE_URL || 'http://localhost:8080';
const unexpected = {}; // أول ردين غير ناجحين لكل نقطة ورمز، في السجل

export const options = {
  scenarios: {
    mixed: {
      executor: 'ramping-vus',
      stages: [
        { duration: '20s', target: 10 },
        { duration: '2m', target: 25 },
        { duration: '10s', target: 0 },
      ],
    },
  },
  thresholds: {
    'http_req_duration{kind:read}': ['p(95)<300', 'p(99)<1000'],
    'http_req_duration{kind:write}': ['p(95)<500', 'p(99)<1500'],
    checks: ['rate>0.99'],
  },
  summaryTrendStats: ['avg', 'med', 'p(90)', 'p(95)', 'p(99)', 'max', 'count'],
};

// عتبة لكل نقطة أيضًا، فيظهر رقمها في الملخص
for (const [name, budget] of [
  ['GET /students', 300], ['GET /auth/me', 300], ['GET /my/children', 300], ['GET /fees/settings', 300],
  ['GET /students/{id}/health', 300], ['PUT /students/{id}/health', 500], ['PUT /auth/me/locale', 500],
]) {
  options.thresholds[`http_req_duration{name:${name}}`] = [`p(95)<${budget}`];
}

const auth = (token) => ({ Authorization: `Bearer ${token}`, 'Content-Type': 'application/json' });
const student = () => fixture.students[Math.floor(Math.random() * fixture.students.length)];

// الوزن، ثم الطلب. الوزن من شكل الاستعمال المتوقع: قوائم وقراءات أكثر من الكتابة.
const requests = [
  [30, () => ['read', 'GET /students', http.get(`${BASE}/api/sis/students`, { headers: auth(fixture.admin), tags: { name: 'GET /students', kind: 'read' } })]],
  [15, () => ['read', 'GET /auth/me', http.get(`${BASE}/api/core/auth/me`, { headers: auth(fixture.admin), tags: { name: 'GET /auth/me', kind: 'read' } })]],
  [15, () => ['read', 'GET /my/children', http.get(`${BASE}/api/sis/my/children`, { headers: auth(fixture.guardian), tags: { name: 'GET /my/children', kind: 'read' } })]],
  [10, () => ['read', 'GET /fees/settings', http.get(`${BASE}/api/sis/fees/settings`, { headers: auth(fixture.admin), tags: { name: 'GET /fees/settings', kind: 'read' } })]],
  [10, () => ['read', 'GET /students/{id}/health', http.get(`${BASE}/api/sis/students/${student()}/health`,
    { headers: auth(fixture.nurse), tags: { name: 'GET /students/{id}/health', kind: 'read' } })]],
  [12, () => ['write', 'PUT /students/{id}/health', http.put(`${BASE}/api/sis/students/${student()}/health`,
    JSON.stringify({ allergies: 'حساسية من المكسرات', medications: 'بخاخ ربو عند الحاجة', transport_safety_notes: 'يجلس قرب السائق' }),
    { headers: auth(fixture.nurse), tags: { name: 'PUT /students/{id}/health', kind: 'write' } })]],
  [8, () => ['write', 'PUT /auth/me/locale', http.put(`${BASE}/api/core/auth/me/locale`, JSON.stringify({ locale: Math.random() < 0.5 ? 'ar' : 'en' }),
    { headers: auth(fixture.admin), tags: { name: 'PUT /auth/me/locale', kind: 'write' } })]],
];
const total = requests.reduce((sum, [w]) => sum + w, 0);

export default function () {
  let pick = Math.random() * total;
  for (const [weight, send] of requests) {
    pick -= weight;
    if (pick <= 0) {
      const [, name, response] = send();
      if (response.status < 200 || response.status >= 300) {
        const key = `${name} ${response.status}`;
        unexpected[key] = (unexpected[key] || 0) + 1;
        if (unexpected[key] <= 2) console.warn(key, String(response.body).slice(0, 200));
      }
      check(response, { [`${name} 2xx`]: (r) => r.status >= 200 && r.status < 300 });
      return;
    }
  }
}

export function handleSummary(data) {
  const rows = Object.entries(data.metrics)
    .filter(([key]) => key.startsWith('http_req_duration{') && key.includes('name:'))
    .map(([key, m]) => {
      const endpoint = key.match(/name:(.+)}$/)[1];
      return { endpoint, kind: endpoint.startsWith('GET') ? 'read' : 'write', ...m.values };
    });
  const out = {
    requests: data.metrics.http_reqs.values.count,
    rate_per_second: data.metrics.http_reqs.values.rate,
    failed_rate: data.metrics.http_req_failed.values.rate,
    read: data.metrics['http_req_duration{kind:read}'].values,
    write: data.metrics['http_req_duration{kind:write}'].values,
    endpoints: rows,
  };
  return { stdout: JSON.stringify(out, null, 2) + '\n', [__ENV.SUMMARY || '../../artifacts/load/summary.json']: JSON.stringify(out, null, 2) };
}
