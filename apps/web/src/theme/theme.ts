import { Button, createTheme, Input, PinInput, rem, type CSSVariablesResolver, type MantineColorsTuple } from '@mantine/core';
import { tokens } from './tokens';

// درجات اللون الأساسي حول primary (الدرجة 6) وprimaryStrong (الدرجة 7) من لوحة الشاشات
const brand: MantineColorsTuple = [
  tokens.color.primarySoft, '#C6E3DF', '#9FD0C9', '#72BAB1', '#4AA59A', '#2A8F84',
  tokens.color.primary, tokens.color.primaryStrong, '#083F3B', '#052B28',
];

const family = `'${tokens.font.family}', system-ui, sans-serif`;

export const theme = createTheme({
  primaryColor: 'brand',
  primaryShade: 6,
  colors: { brand },
  black: tokens.color.text,
  fontFamily: family,
  headings: { fontFamily: family, fontWeight: String(tokens.font.weight.bold) },
  defaultRadius: 'md',
  radius: {
    xs: rem(6), sm: rem(tokens.radius.sm), md: rem(tokens.radius.md), lg: rem(tokens.radius.lg), xl: rem(tokens.radius.xl),
  },
  fontSizes: {
    xs: rem(tokens.font.size.xs), sm: rem(tokens.font.size.sm), md: rem(tokens.font.size.md),
    lg: rem(tokens.font.size.lg), xl: rem(tokens.font.size.h3),
  },
  components: {
    Button: Button.extend({
      vars: () => ({ root: { '--button-height': rem(tokens.size.control), '--button-fz': rem(tokens.font.size.md) } }),
      styles: { root: { fontWeight: tokens.font.weight.semibold } },
    }),
    Input: Input.extend({
      vars: () => ({ wrapper: { '--input-height': rem(tokens.size.control), '--input-fz': rem(tokens.font.size.md) } }),
    }),
    PinInput: PinInput.extend({ defaultProps: { size: 'lg' } }),
  },
});

/** النص الثانوي بلون لوحة الشاشات: رمادي Mantine الافتراضي أفتح من أن يُقرأ على خلفيتنا (3.1 إلى 1). */
export const resolver: CSSVariablesResolver = () => ({ variables: {}, light: { '--mantine-color-dimmed': tokens.color.textMuted }, dark: {} });

export const cssVariables = `
:root {
  --edu-bg: ${tokens.color.background};
  --edu-surface: ${tokens.color.surface};
  --edu-border: ${tokens.color.border};
  --edu-divider: ${tokens.color.divider};
  --edu-text: ${tokens.color.text};
  --edu-muted: ${tokens.color.textMuted};
}
body { background: var(--edu-bg); color: var(--edu-text); }
`;
