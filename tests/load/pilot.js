// أحمال التشغيل التجريبي على البوابة، سيناريو واحد في كل تشغيل (SCENARIO). يشغّله pilot.mjs بعد تجهيز المدارس والرموز.
// المعدلات هي معدلات الحجم المستهدف كله ×3 (docs/quality-targets-ar.md، القسم 3)، لا حصة المدارس التجريبية منها.
import http from 'k6/http';
import { check } from 'k6';
import { SharedArray } from 'k6/data';
import exec from 'k6/execution';

const NAME = __ENV.SCENARIO;
const [fixture] = new SharedArray('fixture', () => [JSON.parse(open(__ENV.FIXTURE))]);
const GATEWAY = __ENV.GATEWAY;
const CORE = `${GATEWAY}/api/core`;
const SIS = `${GATEWAY}/api/sis`;
const SECONDS = Number(__ENV.SECONDS_EACH || 60);

const rate = (perSecond, fn, options = {}) => ({
  executor: 'constant-arrival-rate', rate: perSecond, timeUnit: '1s', duration: `${SECONDS}s`, preAllocatedVUs: Math.ceil(perSecond * 2) + 5, maxVUs: 400, exec: fn, ...options,
});
const SCENARIOS = {
  login: { login: rate(17, 'login') }, // 1,000 رمز في الدقيقة
  morning: {
    sheets: { executor: 'constant-arrival-rate', rate: 15, timeUnit: '1s', duration: `${Math.min(SECONDS, Math.floor(fixture.sections / 15))}s`, preAllocatedVUs: 40, maxVUs: 200, exec: 'sheet' },
    guardians: rate(10, 'open'),
    heads: rate(3, 'head'),
  },
  issue: { guardians: rate(31, 'open'), staff: rate(5, 'staff') },
  results: { publish: rate(3, 'publish'), guardians: rate(42, 'openResults'), staff: rate(3, 'staff') },
  due: { links: rate(6, 'payByLink'), app: rate(6, 'payInApp'), tills: rate(2, 'till'), guardians: rate(31, 'open'), staff: rate(3, 'staff') },
};

export const options = {
  scenarios: SCENARIOS[NAME],
  thresholds: {
    'http_req_duration{kind:read}': ['p(95)<300', 'p(99)<1000'],
    'http_req_duration{kind:write}': ['p(95)<500', 'p(99)<1500'],
    checks: ['rate>0.999'],
    dropped_iterations: ['count<1'],
  },
  summaryTrendStats: ['med', 'p(95)', 'p(99)', 'max', 'count'],
};
if (NAME === 'login') delete options.thresholds['http_req_duration{kind:read}'];
const seen = {};
const names = {
  login: ['POST /auth/otp', 'POST /connect/token'],
  morning: ['GET /attendance/sections', 'GET /attendance/sections/{id}/days/{date}', 'PUT /attendance/sections/{id}/days/{date}', 'GET /my/attendance/today'],
  issue: ['GET /my/invoices', 'GET /students', 'GET /fees/invoices'],
  results: ['POST /assessment/sections/{id}/terms/{id}/publish', 'GET /my/children/{id}/results', 'POST /my/children/{id}/results/{id}/notice', 'GET /my/children'],
  due: ['GET /pay/{token}', 'POST /pay/{token}/checkout', 'POST /pay/{token}/refresh', 'POST /my/invoices/{id}/checkout', 'POST /fees/payments', 'GET /my/invoices'],
}[NAME];
for (const name of names) options.thresholds[`http_req_duration{name:${name}}`] = [name.startsWith('GET') ? 'p(95)<300' : 'p(95)<500'];

/** عناوين الجوال مشتركة: 40 عنوانًا لكل أولياء الأمور. */
const from = () => `10.20.0.${1 + Math.floor(Math.random() * 40)}`;
const json = (token) => ({ 'Content-Type': 'application/json', 'X-Forwarded-For': from(), ...(token ? { Authorization: `Bearer ${token}` } : {}) });
const request = (method, url, name, token, body, kind) => [method, url, body ? JSON.stringify(body) : null, { headers: json(token), tags: { name: `${method} ${name}`, kind: kind || (method === 'GET' ? 'read' : 'write') } }];
function verify(response, name) {
  const ok = check(response, { '2xx': (r) => r.status >= 200 && r.status < 300 });
  const key = `${name} ${response.status}`;
  if (!ok && (seen[key] = (seen[key] || 0) + 1) <= 1) console.warn(key, String(response.body).slice(0, 200));
  return ok;
}
function send(...args) {
  const [method, url, body, params] = request(...args);
  const response = http.request(method, url, body, params);
  verify(response, params.tags.name);
  return response;
}
const any = (list) => list[Math.floor(Math.random() * list.length)];
/** العنصر التالي بلا تكرار، عبر كل المستخدمين. */
const next = (list) => list[exec.scenario.iterationInTest % list.length];

export function login() {
  const phone = next(fixture.phones);
  send('POST', `${CORE}/auth/otp`, '/auth/otp', null, { phone });
  let code;
  for (let i = 0; i < 40 && !code; i++) {
    const found = http.get(`${fixture.core}/dev/messages?to=${encodeURIComponent(phone)}`, { tags: { kind: 'stand-in', name: 'stand-in' } }).json();
    code = found.length ? found[0].parameters.code : null;
  }
  const response = http.post(`${CORE}/connect/token`, { grant_type: 'urn:edu-erp:grant-type:otp', client_id: 'guardian-app', phone, code: code || '000000' },
    { headers: { 'X-Forwarded-For': from() }, tags: { name: 'POST /connect/token', kind: 'write' } });
  verify(response, 'POST /connect/token');
}

/** فتح تطبيق ولي الأمر: طلبات الشاشة الأولى معًا، ثم نتيجة كل ابن، كما في home_screen.dart. ويعيد أبناءه بنتائجهم. */
export function open_() {
  const { token } = any(fixture.guardians);
  const batch = [
    request('GET', `${CORE}/auth/me`, '/auth/me', token), request('GET', `${SIS}/my/children`, '/my/children', token),
    request('GET', `${SIS}/my/invoices`, '/my/invoices', token), request('GET', `${SIS}/my/attendance/today`, '/my/attendance/today', token),
    request('GET', `${CORE}/me/notifications?limit=3`, '/me/notifications', token), request('GET', `${SIS}/my/announcements`, '/my/announcements', token),
    request('GET', `${CORE}/auth/profiles`, '/auth/profiles', token),
  ];
  const [, mine] = http.batch(batch).map((r, i) => { verify(r, batch[i][3].tags.name); return r; });
  const children = mine.status === 200 ? mine.json() : [];
  const results = children.map((c) => request('GET', `${SIS}/my/children/${c.id}/results`, '/my/children/{id}/results', token));
  if (!results.length) return { token, children: [] };
  return { token, children: http.batch(results).map((r, i) => { verify(r, results[i][3].tags.name); return { id: children[i].id, results: r.status === 200 ? r.json('results') : [] }; }) };
}
export { open_ as open };

/** يوم النتائج: يفتح التطبيق، ثم صفحة نتيجة ابنه، وواحد من عشرة يفتح إشعار النتيجة بصيغة PDF. */
export function openResults() {
  const { token, children } = open_();
  const child = children.find((c) => c.results.length);
  if (!child) return;
  send('GET', `${SIS}/my/children/${child.id}/results`, '/my/children/{id}/results', token);
  if (Math.random() < 0.1) send('POST', `${SIS}/my/children/${child.id}/results/${child.results[0].release_id}/notice`, '/my/children/{id}/results/{id}/notice', token, {});
}

export function publish() {
  const { section, term, token } = next(fixture.publish);
  send('POST', `${SIS}/assessment/sections/${section}/terms/${term}/publish`, '/assessment/sections/{id}/terms/{id}/publish', token, { kind: 'end' });
}

export function sheet() {
  const { section, token } = next(fixture.sheets);
  send('GET', `${SIS}/attendance/sections`, '/attendance/sections', token);
  const url = `${SIS}/attendance/sections/${section}/days/${fixture.date}`;
  const loaded = send('GET', url, '/attendance/sections/{id}/days/{date}', token).json();
  const marks = loaded.students.map((s) => ({ student_id: s.student_id, status: Math.random() < 0.05 ? 'absent' : 'present', minutes_late: null }));
  send('PUT', url, '/attendance/sections/{id}/days/{date}', token, { version: loaded.version, marks });
}

export function head() {
  send('GET', `${SIS}/attendance/sections`, '/attendance/sections', any(fixture.heads));
}

export function staff() {
  const token = any(fixture.heads);
  const roll = Math.random();
  if (roll < 0.4) send('GET', `${SIS}/students?q=${encodeURIComponent(any(['القحطاني', 'سارة', 'محمد', 'الشمري']))}`, '/students', token);
  else if (roll < 0.8) send('GET', `${SIS}/fees/invoices?page_size=50`, '/fees/invoices', token);
  else send('GET', `${SIS}/reports/arrears`, '/reports/arrears', token);
}

/** صفحة البوابة البديلة: ليست منّا، فلا تُحسب، لكن إشعارها لنا يصل أثناء الحمل. */
const atGateway = (url) => http.post(url, { method: 'mada', outcome: 'paid' }, { redirects: 0, tags: { kind: 'stand-in', name: 'stand-in' } });

export function payByLink() {
  const token = next(fixture.links);
  send('GET', `${SIS}/pay/${token}`, '/pay/{token}');
  atGateway(send('POST', `${SIS}/pay/${token}/checkout`, '/pay/{token}/checkout').json('url'));
  const page = send('POST', `${SIS}/pay/${token}/refresh`, '/pay/{token}/refresh');
  check(page, { paid: (r) => r.json('outstanding') === 0 });
}

export function payInApp() {
  const { token, invoice } = next(fixture.payers);
  atGateway(send('POST', `${SIS}/my/invoices/${invoice}/checkout`, '/my/invoices/{id}/checkout', token).json('url'));
  const mine = send('GET', `${SIS}/my/invoices/${invoice}`, '/my/invoices/{id}', token);
  check(mine, { paid: (r) => r.json('invoice.outstanding') === 0 });
}

export function till() {
  const { school, guardian, invoice, amount } = next(fixture.cash);
  send('POST', `${SIS}/fees/payments`, '/fees/payments', fixture.cashiers[school], {
    request_id: crypto.randomUUID(), guardian_id: guardian, amount, method: 'cash', invoice_id: invoice, reference: null,
  });
}

export function handleSummary(data) {
  const metric = (key) => data.metrics[key] && data.metrics[key].values;
  const out = {
    scenario: NAME,
    requests: metric('http_reqs').count,
    per_second: metric('http_reqs').rate,
    failed_checks: metric('checks').fails,
    dropped: (metric('dropped_iterations') || { count: 0 }).count,
    read: metric('http_req_duration{kind:read}'),
    write: metric('http_req_duration{kind:write}'),
    endpoints: Object.fromEntries(names.map((n) => [n, metric(`http_req_duration{name:${n}}`)])),
    broken: Object.entries(data.metrics).flatMap(([key, m]) => Object.entries(m.thresholds || {}).filter(([, t]) => !t.ok).map(([t]) => `${key} ${t}`)),
  };
  return { [__ENV.SUMMARY]: JSON.stringify(out, null, 2) };
}
