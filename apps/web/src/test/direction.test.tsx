import { screen } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { applyLocale } from '../i18n';
import { ForgotPasswordPage } from '../pages/auth/PasswordPages';
import { renderAt, Route } from './render';

describe('language and direction', () => {
  beforeEach(() => applyLocale('ar'));

  it('starts in Arabic, right to left, and switches to English, left to right', async () => {
    const user = userEvent.setup();
    renderAt('/forgot-password', <Route path="/forgot-password" element={<ForgotPasswordPage />} />);

    expect(document.documentElement).toHaveAttribute('dir', 'rtl');
    expect(document.documentElement).toHaveAttribute('lang', 'ar');
    expect(screen.getByRole('heading', { name: 'استعادة كلمة المرور' })).toBeInTheDocument();

    await user.click(screen.getByTestId('language-switch'));

    expect(document.documentElement).toHaveAttribute('dir', 'ltr');
    expect(document.documentElement).toHaveAttribute('lang', 'en');
    expect(screen.getByRole('heading', { name: 'Reset your password' })).toBeInTheDocument();
    expect(localStorage.getItem('edu.locale')).toBe('en');
  });
});
