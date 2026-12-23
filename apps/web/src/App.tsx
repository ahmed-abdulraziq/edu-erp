import { Route, Routes } from 'react-router';
import { RequireSession } from './components/common';
import { LoginPage } from './pages/auth/LoginPage';
import { AcceptInvitationPage, ForgotPasswordPage, ResetPasswordPage } from './pages/auth/PasswordPages';
import { CreateSchoolPage } from './pages/ops/CreateSchoolPage';
import { OpsShell } from './pages/ops/OpsShell';
import { SchoolsPage } from './pages/ops/SchoolsPage';
import { AcademicPage } from './pages/staff/AcademicPage';
import { AddStudentPage } from './pages/staff/AddStudentPage';
import { ImportReviewPage, ImportStartPage } from './pages/staff/ImportPage';
import { FeesPage } from './pages/staff/FeesPage';
import { HomePage } from './pages/staff/HomePage';
import { RolloverPage } from './pages/staff/RolloverPage';
import { StaffShell } from './pages/staff/StaffShell';
import { StaffPage } from './pages/staff/StaffPage';
import { StudentProfilePage } from './pages/staff/StudentProfilePage';
import { StudentsPage } from './pages/staff/StudentsPage';

/**
 * تطبيق واحد بواجهتين: بوابة الموظفين على الجذر، ولوحة التشغيل الداخلية تحت /ops.
 * لكل منهما جلستها وعميلها (staff-portal وops-console)؛ لا تفتح إحداهما الأخرى.
 */
export function App() {
  return (
    <Routes>
      <Route path="/login" element={<LoginPage app="staff" />} />
      <Route path="/forgot-password" element={<ForgotPasswordPage />} />
      <Route path="/reset-password" element={<ResetPasswordPage />} />
      <Route path="/accept-invitation" element={<AcceptInvitationPage />} />
      <Route path="/ops/login" element={<LoginPage app="ops" />} />
      <Route
        path="/ops"
        element={
          <RequireSession app="ops">
            <OpsShell />
          </RequireSession>
        }
      >
        <Route index element={<SchoolsPage />} />
        <Route path="schools/new" element={<CreateSchoolPage />} />
      </Route>
      <Route
        path="/"
        element={
          <RequireSession app="staff">
            <StaffShell />
          </RequireSession>
        }
      >
        <Route index element={<HomePage />} />
        <Route path="academic" element={<AcademicPage />} />
        <Route path="students" element={<StudentsPage />} />
        <Route path="academic/rollover" element={<RolloverPage />} />
        <Route path="students/import" element={<ImportStartPage />} />
        <Route path="students/import/:importId" element={<ImportReviewPage />} />
        <Route path="students/new" element={<AddStudentPage />} />
        <Route path="students/:studentId" element={<StudentProfilePage />} />
        <Route path="staff" element={<StaffPage />} />
        <Route path="fees" element={<FeesPage />} />
      </Route>
      <Route path="*" element={<LoginPage app="staff" />} />
    </Routes>
  );
}
