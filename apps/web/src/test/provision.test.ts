import { sessions } from '../auth/session';
import { initialProgress, normalizePhone, provision, type SchoolForm } from '../pages/ops/provision';
import { json, mockApi } from './api';

const form: SchoolForm = {
  nameAr: 'مدرسة تجريبية (ج)', nameEn: 'Pilot School C', shortCode: 'pilot-c',
  campuses: [{ code: 'main', nameAr: 'الفرع الرئيسي', nameEn: 'Main' }, { code: 'girls', nameAr: 'بنات', nameEn: '' }],
  adminNameAr: 'مدير المدرسة', adminNameEn: '', adminEmail: 'head@pilot.test', adminPhone: '0551234567',
  plan: 'sis-complete', students: 420,
};

describe('creating a school', () => {
  beforeEach(() => sessions.set('ops', { accessToken: 'op', expiresAt: Date.now() + 600_000 }));

  it('creates the school, starts the trial and invites the admin, in that order', async () => {
    const calls = mockApi({
      'POST /api/core/ops/schools': () => json({ organization_id: 'o1', tenant_id: 't1', campuses: [] }, 201),
      'POST /api/core/ops/schools/t1/trial': () => json({ subscription_id: 's1', plan: 'sis-complete', period_end: '2027-01-21', features: [] }, 201),
      'POST /api/core/ops/schools/t1/admins': () => json({ person_id: 'p', profile_id: 'pr', expires_at: '2027-01-01T00:00:00Z' }, 201),
    });

    const result = await provision(form, initialProgress(), () => undefined);

    expect(result.steps).toEqual({ school: 'done', trial: 'done', admin: 'done' });
    expect(calls.map((c) => c.key)).toEqual(['POST /api/core/ops/schools', 'POST /api/core/ops/schools/t1/trial', 'POST /api/core/ops/schools/t1/admins']);
    expect(JSON.parse(calls[0]!.body)).toMatchObject({
      name: { ar: 'مدرسة تجريبية (ج)', en: 'Pilot School C' },
      short_code: 'pilot-c',
      campuses: [{ code: 'main' }, { code: 'girls', name: { ar: 'بنات', en: null } }],
    });
    expect(JSON.parse(calls[1]!.body)).toEqual({ plan: 'sis-complete', committed_quantity: 420 });
    expect(JSON.parse(calls[2]!.body)).toMatchObject({ email: 'head@pilot.test', phone: '+966551234567' });
    expect(calls.every((c) => c.headers.get('Authorization') === 'Bearer op')).toBe(true);
  });

  it('stops at a failed step and resumes without creating the school twice', async () => {
    let trialFails = true;
    const calls = mockApi({
      'POST /api/core/ops/schools': () => json({ organization_id: 'o1', tenant_id: 't1', campuses: [] }, 201),
      'POST /api/core/ops/schools/t1/trial': () => (trialFails ? json({ title: 'boom' }, 500) : json({ subscription_id: 's', plan: 'p', period_end: '2027-01-01', features: [] }, 201)),
      'POST /api/core/ops/schools/t1/admins': () => json({ person_id: 'p', profile_id: 'pr', expires_at: '2027-01-01T00:00:00Z' }, 201),
    });

    const first = await provision(form, initialProgress(), () => undefined);
    expect(first.steps).toEqual({ school: 'done', trial: 'failed', admin: 'pending' });
    expect(first.tenantId).toBe('t1');

    trialFails = false;
    const second = await provision(form, first, () => undefined);
    expect(second.steps).toEqual({ school: 'done', trial: 'done', admin: 'done' });
    expect(calls.filter((c) => c.key === 'POST /api/core/ops/schools')).toHaveLength(1);
  });

  it('accepts Saudi mobile numbers in their common forms', () => {
    expect(normalizePhone('0551234567')).toBe('+966551234567');
    expect(normalizePhone('+966 55 123 4567')).toBe('+966551234567');
    expect(normalizePhone('00966551234567')).toBe('+966551234567');
    expect(normalizePhone('12345')).toBeNull();
  });
});
