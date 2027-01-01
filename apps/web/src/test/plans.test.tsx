import { screen, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { applyLocale } from '../i18n';
import { PlansPage } from '../pages/public/PlansPage';
import { json, mockApi } from './api';
import { renderAt, Route } from './render';

const feature = (code: string, ar: string) => ({ code, name: { ar, en: code } });
const plans = (net: [number, number]) => [
  { plan: 'sis-essentials', name: { ar: 'الأساسية', en: 'Essentials' }, net: net[0], minimum: 6000, features: [feature('sis.fees', 'الرسوم')] },
  { plan: 'sis-complete', name: { ar: 'المتكاملة', en: 'Complete' }, net: net[1], minimum: 9000, features: [feature('sis.fees', 'الرسوم'), feature('sis.results', 'النتائج')] },
];
const routes = <Route path="/plans" element={<PlansPage />} />;

beforeEach(() => applyLocale('ar'));

describe('the product page', () => {
  it('shows our own price for the number of students asked, and what each plan has', async () => {
    const user = userEvent.setup();
    const calls = mockApi({
      'GET /api/core/signup': () => json({ trial_days: 30, trial_students: 100 }),
      'GET /api/core/plans': (request) => json(plans(new URL(request.url).searchParams.get('students') === '150' ? [6000, 9000] : [12000, 18000])),
    });
    renderAt('/plans', routes);
    expect(await screen.findByTestId('plan-sis-complete')).toHaveTextContent('18,000');
    expect(within(screen.getByRole('row', { name: /النتائج/ })).getAllByRole('cell').map((c) => c.textContent)).toEqual(['فيها', '—']);
    expect(screen.getByRole('link', { name: 'ابدأ تجربة مدرستك' })).toHaveAttribute('href', '/signup');

    const students = screen.getByLabelText('عدد طلابك');
    await user.clear(students);
    await user.type(students, '150');
    expect(await screen.findByText(/^لعدد .150. طالب$/)).toBeInTheDocument();
    expect(screen.getByTestId('plan-sis-essentials')).toHaveTextContent('الحد الأدنى للخطة');
    expect(calls.length).toBeGreaterThan(2);
  });

  it('asks to contact us while signing up is closed', async () => {
    mockApi({ 'GET /api/core/signup': () => json({ code: 'not_found' }, 404), 'GET /api/core/plans': () => json(plans([12000, 18000])) });
    renderAt('/plans', routes);
    expect(await screen.findByText('تواصل معنا لنبدأ تجربة مدرستك.')).toBeInTheDocument();
    expect(screen.queryByRole('link', { name: 'ابدأ تجربة مدرستك' })).toBeNull();
  });
});
