import { Route, Routes } from 'react-router';
import { opsApi, staffApi, studentApi } from './api/client';
import { RequireSession } from './components/common';
import { AuditPage } from './pages/account/AuditPage';
import { DevicesPage } from './pages/account/DevicesPage';
import { LoginPage } from './pages/auth/LoginPage';
import { AcceptInvitationPage, ForgotPasswordPage, ResetPasswordPage } from './pages/auth/PasswordPages';
import { ApplyPage } from './pages/public/apply/ApplyPage';
import { LegalPage } from './pages/public/legal';
import { PlansPage } from './pages/public/PlansPage';
import { PayPage } from './pages/public/PayPage';
import { SignupPage } from './pages/public/signup/SignupPage';
import { VerifyPage } from './pages/public/VerifyPage';
import { BillingPage } from './pages/ops/billing/BillingPage';
import { DeletionPage } from './pages/ops/billing/DeletionPage';
import { SchoolPage } from './pages/ops/billing/SchoolPage';
import { CreateSchoolPage } from './pages/ops/CreateSchoolPage';
import { GroupPage } from './pages/ops/groups/GroupPage';
import { GroupsPage } from './pages/ops/groups/GroupsPage';
import { OperatorsPage } from './pages/ops/OperatorsPage';
import { OpsShell } from './pages/ops/OpsShell';
import { SchoolsPage } from './pages/ops/SchoolsPage';
import { AcademicPage } from './pages/staff/AcademicPage';
import { AddStudentPage } from './pages/staff/AddStudentPage';
import { AdmissionPage } from './pages/staff/admissions/AdmissionPage';
import { AdmissionSetupPage } from './pages/staff/admissions/AdmissionSetupPage';
import { AdmissionsPage } from './pages/staff/admissions/AdmissionsPage';
import { DeletionsPage } from './pages/staff/admissions/DeletionsPage';
import { RegisterPage } from './pages/staff/admissions/RegisterPage';
import { AttendancePage } from './pages/staff/AttendancePage';
import { AttendanceSheetPage } from './pages/staff/AttendanceSheetPage';
import { ImportReviewPage, ImportStartPage } from './pages/staff/ImportPage';
import { CollectPage } from './pages/staff/CollectPage';
import { FeeSetupPage } from './pages/staff/FeeSetupPage';
import { DocumentSettingsPage } from './pages/staff/documents/DocumentSettingsPage';
import { DocumentsPage } from './pages/staff/documents/DocumentsPage';
import { HomePage } from './pages/staff/HomePage';
import { InvoicePage } from './pages/staff/InvoicePage';
import { InvoicesPage } from './pages/staff/InvoicesPage';
import { OpeningBalancesPage } from './pages/staff/OpeningBalancesPage';
import { RolloverPage } from './pages/staff/RolloverPage';
import { LeavePage } from './pages/staff/LeavePage';
import { ConductPage } from './pages/staff/results/ConductPage';
import { GradeSheetPage } from './pages/staff/results/GradeSheetPage';
import { ResultsPage } from './pages/staff/results/ResultsPage';
import { RetakesPage } from './pages/staff/results/RetakesPage';
import { SectionResultsPage } from './pages/staff/results/SectionResultsPage';
import { TemplatePage } from './pages/staff/results/TemplatePage';
import { RefundPage } from './pages/staff/RefundPage';
import { RejectedDocumentPage } from './pages/staff/RejectedDocumentPage';
import { DataRequestPage } from './pages/staff/privacy/DataRequestPage';
import { DataRequestsPage } from './pages/staff/privacy/DataRequestsPage';
import { ReportsPage } from './pages/staff/reports/ReportsPage';
import { StaffShell } from './pages/staff/StaffShell';
import { GroupReports } from './pages/staff/group/GroupReports';
import { GroupSchools } from './pages/staff/group/GroupSchools';
import { SchoolGroupPage } from './pages/staff/group/SchoolGroupPage';
import { IncomingMovePage } from './pages/staff/moves/IncomingMovePage';
import { MovesPage } from './pages/staff/moves/MovesPage';
import { RequestMovePage } from './pages/staff/moves/RequestMovePage';
import { RolesPage } from './pages/staff/roles/RolesPage';
import { TemplatesPage } from './pages/staff/roles/TemplatesPage';
import { StaffMemberPage } from './pages/staff/StaffMemberPage';
import { StaffPage } from './pages/staff/StaffPage';
import { SubscriptionPage } from './pages/staff/subscription/SubscriptionPage';
import { StudentProfilePage } from './pages/staff/StudentProfilePage';
import { StudentsPage } from './pages/staff/StudentsPage';
import { CalendarPage } from './pages/staff/CalendarPage';
import { MessageReportPage } from './pages/staff/messages/MessageReportPage';
import { MessagesPage } from './pages/staff/messages/MessagesPage';
import { NewMessagePage } from './pages/staff/messages/NewMessagePage';
import { StudentDataPage } from './pages/student/StudentDataPage';
import { StudentLoginPage } from './pages/student/StudentLoginPage';
import { StudentAttendancePage, StudentHomePage, StudentResultsPage, StudentShell } from './pages/student/StudentPortal';

/**
 * تطبيق واحد بثلاث واجهات: بوابة الموظفين على الجذر، وبوابة الطالب تحت /student، ولوحة التشغيل الداخلية تحت /ops.
 * لكل منها جلستها وعميلها؛ لا تفتح إحداها الأخرى.
 */
export function App() {
  return (
    <Routes>
      <Route path="/login" element={<LoginPage app="staff" />} />
      <Route path="/forgot-password" element={<ForgotPasswordPage />} />
      <Route path="/reset-password" element={<ResetPasswordPage />} />
      <Route path="/accept-invitation" element={<AcceptInvitationPage />} />
      <Route path="/plans" element={<PlansPage />} />
      <Route path="/signup" element={<SignupPage />} />
      <Route path="/terms" element={<LegalPage kind="terms" />} />
      <Route path="/privacy" element={<LegalPage kind="privacy" />} />
      <Route path="/pay/:token" element={<PayPage />} />
      <Route path="/apply/:slug" element={<ApplyPage />} />
      <Route path="/verify/:code?" element={<VerifyPage />} />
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
        <Route path="schools/:tenantId" element={<SchoolPage />} />
        <Route path="schools/:tenantId/deletion" element={<DeletionPage />} />
        <Route path="groups" element={<GroupsPage />} />
        <Route path="groups/:groupId" element={<GroupPage />} />
        <Route path="billing" element={<BillingPage />} />
        <Route path="operators" element={<OperatorsPage />} />
        <Route path="devices" element={<DevicesPage api={opsApi} />} />
        <Route path="audit" element={<AuditPage app="ops" />} />
      </Route>
      <Route path="/student/login" element={<StudentLoginPage />} />
      <Route
        path="/student"
        element={
          <RequireSession app="student">
            <StudentShell />
          </RequireSession>
        }
      >
        <Route index element={<StudentHomePage />} />
        <Route path="attendance" element={<StudentAttendancePage />} />
        <Route path="results" element={<StudentResultsPage />} />
        <Route path="devices" element={<DevicesPage api={studentApi} />} />
        <Route path="data" element={<StudentDataPage />} />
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
        <Route path="devices" element={<DevicesPage api={staffApi} />} />
        <Route path="audit" element={<AuditPage app="staff" />} />
        <Route path="data-requests" element={<DataRequestsPage />} />
        <Route path="data-requests/:requestId" element={<DataRequestPage />} />
        <Route path="academic" element={<AcademicPage />} />
        <Route path="students" element={<StudentsPage />} />
        <Route path="academic/rollover" element={<RolloverPage />} />
        <Route path="students/import" element={<ImportStartPage />} />
        <Route path="students/import/balances" element={<OpeningBalancesPage />} />
        <Route path="students/import/:importId" element={<ImportReviewPage />} />
        <Route path="students/new" element={<AddStudentPage />} />
        <Route path="students/:studentId" element={<StudentProfilePage />} />
        <Route path="students/:studentId/leave" element={<LeavePage />} />
        <Route path="students/:studentId/move" element={<RequestMovePage />} />
        <Route path="admissions" element={<AdmissionsPage />} />
        <Route path="admissions/setup" element={<AdmissionSetupPage />} />
        <Route path="admissions/deletions" element={<DeletionsPage />} />
        <Route path="admissions/:id" element={<AdmissionPage />} />
        <Route path="admissions/:id/register" element={<RegisterPage />} />
        <Route path="attendance" element={<AttendancePage />} />
        <Route path="attendance/:sectionId" element={<AttendanceSheetPage />} />
        <Route path="results" element={<ResultsPage />} />
        <Route path="results/template" element={<TemplatePage />} />
        <Route path="results/retakes" element={<RetakesPage />} />
        <Route path="results/sheets/:sectionId/:planId/:part" element={<GradeSheetPage />} />
        <Route path="results/sections/:sectionId/:termId/:kind" element={<SectionResultsPage />} />
        <Route path="results/conduct/:sectionId/:termId" element={<ConductPage />} />
        <Route path="messages" element={<MessagesPage />} />
        <Route path="messages/new" element={<NewMessagePage />} />
        <Route path="messages/:messageId" element={<MessageReportPage />} />
        <Route path="calendar" element={<CalendarPage />} />
        <Route path="documents" element={<DocumentsPage />} />
        <Route path="documents/settings" element={<DocumentSettingsPage />} />
        <Route path="collect" element={<CollectPage />} />
        <Route path="collect/refund/:guardianId" element={<RefundPage />} />
        <Route path="reports/:report?" element={<ReportsPage />} />
        <Route path="staff" element={<StaffPage />} />
        <Route path="staff/:profileId" element={<StaffMemberPage />} />
        <Route path="roles" element={<RolesPage />} />
        <Route path="group" element={<SchoolGroupPage />} />
        <Route path="group/reports" element={<GroupReports />} />
        <Route path="group/templates" element={<TemplatesPage />} />
        <Route path="schools" element={<GroupSchools />} />
        <Route path="student-moves" element={<MovesPage />} />
        <Route path="student-moves/:moveId" element={<IncomingMovePage />} />
        <Route path="subscription" element={<SubscriptionPage />} />
        <Route path="fees" element={<FeeSetupPage />} />
        <Route path="invoices" element={<InvoicesPage />} />
        <Route path="invoices/rejected/:documentId" element={<RejectedDocumentPage />} />
        <Route path="invoices/:invoiceId" element={<InvoicePage />} />
      </Route>
      <Route path="*" element={<LoginPage app="staff" />} />
    </Routes>
  );
}
