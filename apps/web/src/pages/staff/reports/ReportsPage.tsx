import { Text, UnstyledButton } from '@mantine/core';
import type { ReactNode } from 'react';
import { useTranslation } from 'react-i18next';
import { Link, Navigate, useParams } from 'react-router';
import { tokens } from '../../../theme/tokens';
import { useMe } from '../StaffShell';
import { Card, PageHeader } from '../ui';
import { reportsOf } from './access';
import { AttendanceReport } from './AttendanceReport';
import { CashReport } from './CashReport';
import { CollectionReport } from './CollectionReport';
import { StatementReport } from './StatementReport';
import { StudentsReport } from './StudentsReport';
import './reports.css';

const views: Record<string, () => ReactNode> = {
  collection: () => <CollectionReport />,
  students: () => <StudentsReport />,
  attendance: () => <AttendanceReport />,
  statement: () => <StatementReport />,
  cash: () => <CashReport />,
};

export function ReportsPage() {
  const { t } = useTranslation();
  const allowed = reportsOf(useMe());
  const { report } = useParams();
  const current = allowed.find((r) => r.id === report);
  const [first] = allowed;
  if (!current && first) return <Navigate to={`/reports/${first.id}`} replace />;
  return (
    <>
      <PageHeader title={t('reports.title')} />
      {!current && <Text c="dimmed">{t('reports.none')}</Text>}
      {current && (
        <div className="reports">
          <Card p={6} style={{ borderColor: tokens.color.border, alignSelf: 'start' }}>
            <nav aria-label={t('reports.menu')} className="reports-menu">
              {allowed.map((r) => (
                <UnstyledButton key={r.id} component={Link} to={`/reports/${r.id}`} className="reports-item" aria-current={r === current ? 'page' : undefined}>
                  {t(`reports.${r.id}`)}
                  <span>{t(`reports.${r.id}.note`)}</span>
                </UnstyledButton>
              ))}
            </nav>
          </Card>
          <div className="reports-view" key={current.id}>
            {views[current.id]!()}
          </div>
        </div>
      )}
    </>
  );
}
