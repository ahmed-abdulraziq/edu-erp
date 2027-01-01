// إنشاء مدرسة من اللوحة: ثلاث خطوات على الواجهات بالترتيب. إن فشلت خطوة بقي ما قبلها،
// ويُكمل الإعادة من حيث توقفت (المدرسة لا تُنشأ مرتين).
import { ApiError, opsApi, unwrap } from '../../api/client';

export interface SchoolForm {
  nameAr: string;
  nameEn: string;
  shortCode: string;
  campuses: { code: string; nameAr: string; nameEn: string }[];
  adminNameAr: string;
  adminNameEn: string;
  adminEmail: string;
  adminPhone: string;
  plan: string;
  students: number | string;
}

export type StepName = 'school' | 'trial' | 'admin';
export type StepState = 'pending' | 'running' | 'done' | 'failed';
export interface Progress {
  tenantId?: string;
  steps: Record<StepName, StepState>;
  error?: unknown;
}

export const initialProgress = (): Progress => ({ steps: { school: 'pending', trial: 'pending', admin: 'pending' } });

const text = (ar: string, en: string) => ({ ar: ar.trim() || null, en: en.trim() || null });

export function normalizePhone(value: string): string | null {
  const digits = value.replace(/\D/g, '');
  if (/^05\d{8}$/.test(digits)) return `+966${digits.slice(1)}`;
  if (/^9665\d{8}$/.test(digits)) return `+${digits}`;
  if (/^009665\d{8}$/.test(digits)) return `+${digits.slice(2)}`;
  return null;
}

export async function provision(form: SchoolForm, from: Progress, report: (p: Progress) => void): Promise<Progress> {
  let progress: Progress = { ...from, steps: { ...from.steps }, error: undefined };
  const set = (step: StepName, state: StepState, patch: Partial<Progress> = {}) => {
    progress = { ...progress, ...patch, steps: { ...progress.steps, [step]: state } };
    report(progress);
  };

  const steps: [StepName, () => Promise<Partial<Progress> | void>][] = [
    [
      'school',
      async () => {
        const created = await unwrap(
          opsApi.core.POST('/ops/schools', {
            body: {
              name: text(form.nameAr, form.nameEn),
              short_code: form.shortCode.trim(),
              timezone: null,
              campuses: form.campuses.map((c) => ({ code: c.code.trim(), name: text(c.nameAr, c.nameEn) })),
            },
          }),
        );
        return { tenantId: created.tenant_id };
      },
    ],
    [
      'trial',
      async () => {
        await unwrap(
          opsApi.core.POST('/ops/schools/{tenantId}/trial', {
            params: { path: { tenantId: progress.tenantId! } },
            body: { plan: form.plan, committed_quantity: Number(form.students) },
          }),
        );
      },
    ],
    [
      'admin',
      async () => {
        await unwrap(
          opsApi.core.POST('/ops/schools/{tenantId}/admins', {
            params: { path: { tenantId: progress.tenantId! } },
            body: {
              email: form.adminEmail.trim(),
              display_name: text(form.adminNameAr, form.adminNameEn),
              role: null,
              campus_id: null,
              kind: null,
              locale: 'ar',
              phone: form.adminPhone.trim() ? normalizePhone(form.adminPhone) : null,
            },
          }),
        );
      },
    ],
  ];

  for (const [name, run] of steps) {
    if (progress.steps[name] === 'done') continue;
    set(name, 'running');
    try {
      const patch = await run();
      set(name, 'done', patch ?? {});
    } catch (error) {
      set(name, 'failed', { error: error instanceof ApiError ? error : new ApiError(0, 'generic') });
      return progress;
    }
  }
  return progress;
}
