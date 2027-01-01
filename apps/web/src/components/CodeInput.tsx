import { Box, PinInput, Text } from '@mantine/core';
import { useTranslation } from 'react-i18next';

/** رمز من 6 أرقام: يُكتب من اليسار في اللغتين، ويُرسل حين يكتمل. */
export function CodeInput({ value, onChange, onComplete, error }: {
  value: string;
  onChange: (value: string) => void;
  onComplete: (value: string) => void;
  error?: boolean;
}) {
  const { t } = useTranslation();
  return (
    <div>
      <Text fz="sm" c="dimmed" mb={10} id="code-label">
        {t('otp.label')}
      </Text>
      <Box dir="ltr" style={{ display: 'flex', justifyContent: 'center' }}>
        <PinInput
          length={6}
          type="number"
          oneTimeCode
          autoFocus
          value={value}
          onChange={onChange}
          onComplete={onComplete}
          error={error}
          aria-labelledby="code-label"
          getInputProps={(index) => ({ 'aria-label': t('otp.digit', { n: index + 1 }) })}
        />
      </Box>
    </div>
  );
}
