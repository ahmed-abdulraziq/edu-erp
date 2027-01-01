import { Image, Stack, Text } from '@mantine/core';
import QRCode from 'qrcode';
import { useTranslation } from 'react-i18next';

export const totpImage = (uri: string) => QRCode.toDataURL(uri, { margin: 1, width: 200 });

/** ما يمسحه تطبيق المصادقة، ومعه السر مكتوبًا لمن لا يستطيع المسح. */
export function TotpSecret({ qr, secret }: { qr: string; secret: string }) {
  const { t } = useTranslation();
  return (
    <Stack gap="xs" align="center">
      <Image src={qr} alt="QR" w={200} h={200} />
      <Text fz="sm" c="dimmed">
        {t('auth.mfa.secret')}
      </Text>
      <Text ff="monospace" fz="sm" dir="ltr" data-testid="totp-secret" style={{ letterSpacing: 1, wordBreak: 'break-all' }}>
        {secret}
      </Text>
    </Stack>
  );
}
