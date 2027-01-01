import { useTranslation } from 'react-i18next';
import { staffApi, unwrap, type SisModel } from '../../api/client';
import { openFile } from '../../components/download';

type Payment = SisModel<'PaymentItem'>;

/** «شبكة مدى» عند الموظف، و«مدى · البوابة» لما دُفع إلكترونيًا. */
export function useMethodText() {
  const { t } = useTranslation();
  return (p: Pick<Payment, 'method' | 'till'>) =>
    p.till === null ? `${t(`method.${p.method}`)} · ${t('method.viaGateway')}` : `${t(p.method === 'mada' ? 'method.mada.till' : `method.${p.method}`)} · ${t('method.viaTill', { n: String(p.till) })}`;
}

export const printReceipt = (p: Pick<Payment, 'id' | 'receipt_number'>) =>
  openFile(unwrap(staffApi.sis.GET('/fees/payments/{paymentId}/pdf', { params: { path: { paymentId: p.id } }, parseAs: 'blob' })), `${p.receipt_number}.pdf`);

export const printVoucher = (r: { id: string; number: string }) =>
  openFile(unwrap(staffApi.sis.GET('/fees/refunds/{refundId}/pdf', { params: { path: { refundId: r.id } }, parseAs: 'blob' })), `${r.number}.pdf`);
