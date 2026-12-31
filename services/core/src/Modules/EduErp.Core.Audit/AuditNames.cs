using EduErp.Platform;

namespace EduErp.Core.Audit;

/// <summary>
/// ما يقوله السجل للناس بدل رمز الفعل. الصيغة مصدر لا فعل ماضٍ، فلا تفترض جنس الفاعل. فعل بلا اسم هنا يفشل به اختبار
/// يمر على كود الخدمتين، ويظهر برمزه إن فات.
/// </summary>
internal static class AuditNames
{
    private static readonly Dictionary<string, (string Ar, string En)> Actions = new(StringComparer.Ordinal)
    {
        // الدخول والأمان
        ["login.succeeded"] = ("تسجيل دخول", "Signed in"),
        ["login.refreshed"] = ("تجديد جلسة", "Session renewed"),
        ["login.profile_switched"] = ("الانتقال إلى مدرسة أخرى", "Switched school"),
        ["login.mfa_enrolled"] = ("تفعيل تطبيق المصادقة", "Set up an authenticator app"),
        ["login.password_failed"] = ("محاولة دخول بكلمة مرور خاطئة", "Sign-in with a wrong password"),
        ["login.mfa_failed"] = ("محاولة دخول برمز خاطئ", "Sign-in with a wrong code"),
        ["login.otp_failed"] = ("محاولة دخول برمز رسالة خاطئ", "Sign-in with a wrong SMS code"),
        ["login.student_failed"] = ("محاولة دخول طالب فاشلة", "Failed student sign-in"),
        ["logout"] = ("تسجيل خروج", "Signed out"),
        ["session.ended"] = ("إخراج جهاز", "Signed a device out"),
        ["session.others_ended"] = ("إخراج كل الأجهزة الأخرى", "Signed out all other devices"),
        ["staff.signed_out"] = ("إخراج موظف من أجهزته", "Signed a staff member out of their devices"),
        ["invitation.accepted"] = ("قبول دعوة", "Accepted an invitation"),
        ["password.reset"] = ("تغيير كلمة المرور", "Changed the password"),
        ["person.merged"] = ("دمج حسابين لشخص واحد", "Merged two accounts of one person"),
        ["student_login.issued"] = ("إصدار رمز دخول لطالب", "Issued a student sign-in code"),
        ["student_login.stopped"] = ("إيقاف دخول طالب", "Stopped a student's sign-in"),
        ["operator.invited"] = ("دعوة موظف تشغيل", "Invited an operator"),
        ["operator.joined"] = ("انضمام موظف تشغيل", "An operator joined"),
        ["operator.revoked"] = ("إيقاف موظف تشغيل", "Removed an operator"),
        ["audit.searched"] = ("البحث في سجل التدقيق", "Searched the audit log"),
        ["audit.exported"] = ("تصدير سجل التدقيق", "Exported the audit log"),

        // الموظفون والأدوار والمدرسة
        ["user.invited"] = ("دعوة موظف", "Invited a staff member"),
        ["staff.roles_changed"] = ("تغيير أدوار موظف", "Changed a staff member's roles"),
        ["staff.ended"] = ("إنهاء عمل موظف", "Ended a staff member's work"),
        ["role.created"] = ("إنشاء دور", "Created a role"),
        ["role.updated"] = ("تعديل دور", "Changed a role"),
        ["role.deleted"] = ("حذف دور", "Deleted a role"),
        ["role.from_group"] = ("تحديث دور من قالب المجموعة", "Updated a role from the group's template"),
        ["role_template.created"] = ("إنشاء قالب دور", "Created a role template"),
        ["role_template.updated"] = ("تعديل قالب دور", "Changed a role template"),
        ["role_template.deleted"] = ("حذف قالب دور", "Deleted a role template"),
        ["campus.saved"] = ("حفظ بيانات فرع", "Saved a campus"),
        ["school.created"] = ("إنشاء المدرسة", "Created the school"),
        ["school.signed_up"] = ("تسجيل المدرسة ذاتيًا", "The school signed up"),
        ["school.deletion_requested"] = ("طلب حذف المدرسة", "Asked to delete the school"),
        ["school.deletion_approved"] = ("الموافقة على حذف المدرسة", "Approved deleting the school"),
        ["school.deletion_rejected"] = ("رفض حذف المدرسة", "Rejected deleting the school"),
        ["school.deleted"] = ("حذف المدرسة", "Deleted the school"),
        ["school.purged"] = ("حذف بيانات المدرسة", "Deleted the school's data"),
        ["school.export_requested"] = ("طلب نسخة كاملة من البيانات", "Asked for a full copy of the data"),
        ["school.export_opened"] = ("تنزيل نسخة كاملة من البيانات", "Downloaded a full copy of the data"),
        ["group.created"] = ("إنشاء مجموعة", "Created a group"),
        ["group.school_linked"] = ("ربط المدرسة بالمجموعة", "Linked the school to the group"),
        ["group.school_left"] = ("خروج المدرسة من المجموعة", "The school left the group"),
        ["group.sharing_changed"] = ("تغيير ما تراه المجموعة", "Changed what the group sees"),
        ["group.viewed"] = ("اطلاع المجموعة على تفاصيل المدرسة", "The group opened the school's details"),
        ["ops.school_viewed"] = ("فتح ملف اشتراك المدرسة", "Opened the school's subscription file"),

        // الطلاب
        ["student.health.read"] = ("الاطلاع على السجل الصحي", "Opened the health record"),
        ["student.health.write"] = ("تعديل السجل الصحي", "Changed the health record"),
        ["student.fees.read"] = ("الاطلاع على رسوم طالب", "Opened a student's fees"),
        ["student.fees.plan"] = ("تغيير خطة رسوم طالب", "Changed a student's fee plan"),
        ["student.fees.discount.grant"] = ("منح خصم لطالب", "Granted a student discount"),
        ["student.fees.discount.revoke"] = ("إلغاء خصم طالب", "Revoked a student discount"),
        ["student.invoices.read"] = ("الاطلاع على فواتير طالب", "Opened a student's invoices"),
        ["student.ids.export"] = ("تصدير أرقام هويات الطلاب", "Exported student ID numbers"),
        ["student_portal.settings_changed"] = ("تغيير إعدادات بوابة الطالب", "Changed the student portal settings"),
        ["student_portal.consented"] = ("موافقة ولي الأمر على حساب الطالب", "The guardian agreed to a student account"),
        ["student_portal.code_issued"] = ("إصدار رمز جديد لبوابة الطالب", "Issued a new student portal code"),
        ["student_portal.stopped"] = ("إيقاف حساب الطالب", "Stopped the student account"),
        ["student_portal.allowed"] = ("السماح بحساب الطالب من جديد", "Allowed the student account again"),
        ["student_move.requested"] = ("طلب نقل طالب بين مدارس المجموعة", "Asked to move a student within the group"),
        ["student_move.canceled"] = ("إلغاء طلب نقل", "Canceled a student move"),
        ["student_move.viewed"] = ("الاطلاع على طلب نقل", "Opened a student move"),
        ["student_move.accepted"] = ("قبول طالب منقول", "Accepted a moved student"),
        ["student_move.declined"] = ("رفض طلب نقل", "Declined a student move"),
        ["family_index.asked"] = ("السؤال عن إخوة في مدارس المجموعة", "Asked about siblings in the group's schools"),

        // القبول
        ["admission.view"] = ("الاطلاع على طلب قبول", "Opened an application"),
        ["admission.deleted"] = ("حذف طلب قبول", "Deleted an application"),
        ["admissions.setup"] = ("تغيير إعدادات القبول", "Changed the admissions settings"),

        // الحضور والتقويم والتواصل
        ["attendance.correct"] = ("تصحيح حضور يوم سابق", "Corrected attendance of an earlier day"),
        ["attendance.settings_changed"] = ("تغيير إعدادات الحضور", "Changed the attendance settings"),
        ["calendar.holiday_added"] = ("إضافة إجازة", "Added a holiday"),
        ["calendar.holiday_changed"] = ("تعديل إجازة", "Changed a holiday"),
        ["calendar.holiday_removed"] = ("حذف إجازة", "Removed a holiday"),
        ["messages.sent"] = ("إرسال رسالة", "Sent a message"),
        ["announcements.created"] = ("نشر إعلان", "Posted an announcement"),
        ["announcements.changed"] = ("تعديل إعلان", "Changed an announcement"),
        ["announcements.deleted"] = ("حذف إعلان", "Deleted an announcement"),

        // النتائج والوثائق
        ["results.approve"] = ("اعتماد كشف درجات", "Approved a grade sheet"),
        ["results.return"] = ("إعادة كشف درجات للمعلم", "Returned a grade sheet"),
        ["results.correct"] = ("تصحيح درجة", "Corrected a mark"),
        ["results.correct_published"] = ("تصحيح درجة بعد النشر", "Corrected a published mark"),
        ["results.retake_approve"] = ("اعتماد درجة إعادة", "Approved a retake"),
        ["results.retake_return"] = ("إعادة درجة إعادة للمعلم", "Returned a retake"),
        ["results.publish"] = ("نشر نتائج", "Published results"),
        ["results.conduct_save"] = ("حفظ السلوك والمواظبة", "Saved conduct"),
        ["results.volunteer_add"] = ("إضافة ساعات تطوع", "Added volunteer hours"),
        ["results.volunteer_remove"] = ("حذف ساعات تطوع", "Removed volunteer hours"),
        ["results.template_apply"] = ("تطبيق قالب التقويم", "Applied an assessment template"),
        ["results.template_save"] = ("حفظ قالب التقويم", "Saved an assessment template"),
        ["results.template_copy"] = ("نسخ قالب التقويم", "Copied an assessment template"),
        ["documents.issue.result_notice"] = ("إصدار إشعار نتيجة", "Issued a result notice"),
        ["documents.issue.transcript"] = ("إصدار سجل أكاديمي", "Issued an academic record"),
        ["documents.issue.enrollment"] = ("إصدار شهادة قيد", "Issued an enrollment certificate"),
        ["documents.issue.conduct"] = ("إصدار شهادة حسن سيرة وسلوك", "Issued a conduct certificate"),
        ["documents.issue.statement"] = ("إصدار إفادة", "Issued a statement"),
        ["documents.batch.result_notice"] = ("إصدار إشعارات نتائج لشعبة", "Issued result notices for a section"),
        ["documents.batch.transcript"] = ("إصدار سجلات أكاديمية لشعبة", "Issued academic records for a section"),
        ["documents.batch.conduct"] = ("إصدار شهادات سلوك لشعبة", "Issued conduct certificates for a section"),
        ["documents.batch.enrollment"] = ("إصدار شهادات قيد لشعبة", "Issued enrollment certificates for a section"),
        ["documents.revoke"] = ("إلغاء وثيقة", "Revoked a document"),
        ["documents.request_decline"] = ("رفض طلب وثيقة", "Declined a document request"),
        ["documents.signatory"] = ("تغيير بيانات الموقّع", "Changed the signatory"),
        ["documents.logo"] = ("تغيير شعار الوثائق", "Changed the document logo"),

        // الرسوم
        ["fees.setup.update"] = ("تعديل إعداد الرسوم", "Changed the fee setup"),
        ["fees.setup.approve"] = ("اعتماد إعداد الرسوم", "Approved the fee setup"),
        ["fees.setup.raise"] = ("رفع رسوم بعد الاعتماد", "Raised approved fees"),
        ["fees.invoices.issue"] = ("إصدار فواتير", "Issued invoices"),
        ["fees.opening_balances.issue"] = ("إصدار أرصدة افتتاحية", "Issued opening balances"),
        ["fees.invoice.read"] = ("الاطلاع على فاتورة", "Opened an invoice"),
        ["fees.account.read"] = ("الاطلاع على حساب ولي أمر", "Opened a guardian's account"),
        ["fees.credit_note.issue"] = ("إصدار إشعار دائن", "Issued a credit note"),
        ["fees.credit_note.read"] = ("الاطلاع على إشعار دائن", "Opened a credit note"),
        ["fees.document.resubmit"] = ("إعادة إرسال مستند إلى الهيئة", "Sent a document to ZATCA again"),
        ["fees.payment.record"] = ("تسجيل دفعة", "Recorded a payment"),
        ["fees.payment.read"] = ("الاطلاع على إيصال", "Opened a receipt"),
        ["fees.refund.create"] = ("تسجيل استرداد", "Made a refund"),
        ["fees.refund.read"] = ("الاطلاع على استرداد", "Opened a refund"),
        ["fees.credit.refund"] = ("رد رصيد دائن", "Refunded a credit balance"),
        ["fees.till.open"] = ("فتح خزينة", "Opened a till"),
        ["fees.till.close"] = ("إغلاق خزينة", "Closed a till"),
        ["fees.reconciliation.run"] = ("تشغيل المطابقة", "Ran the reconciliation"),
        ["fees.gateway.connect"] = ("ربط بوابة الدفع", "Connected the payment gateway"),
        ["fees.sadad.enable"] = ("تفعيل سداد", "Turned SADAD on"),
        ["fees.sadad.disable"] = ("إيقاف سداد", "Turned SADAD off"),
        ["einvoice.seller.update"] = ("تعديل بيانات المنشأة", "Changed the seller details"),
        ["einvoice.register"] = ("التسجيل في الفوترة الإلكترونية", "Registered for e-invoicing"),
        ["einvoice.xml.read"] = ("تنزيل ملف فاتورة إلكترونية", "Downloaded an e-invoice file"),
        ["einvoice.archive_opened"] = ("فتح أرشيف الفواتير", "Opened the invoice archive"),

        // اشتراك المدرسة عندنا
        ["billing.details_saved"] = ("حفظ بيانات الفوترة", "Saved the billing details"),
        ["billing.seller_registered"] = ("تسجيل منشأتنا في الفوترة الإلكترونية", "Registered our company for e-invoicing"),
        ["billing.credit_note_issued"] = ("إصدار إشعار دائن للاشتراك", "Issued a subscription credit note"),
        ["billing.transfer_recorded"] = ("تسجيل حوالة اشتراك", "Recorded a subscription transfer"),
        ["billing.refund_recorded"] = ("تسجيل استرداد اشتراك", "Recorded a subscription refund"),
        ["billing.invoice_resubmitted"] = ("إعادة إرسال فاتورة اشتراك إلى الهيئة", "Sent a subscription invoice to ZATCA again"),
        ["subscription.trial_started"] = ("بدء التجربة", "Started the trial"),
        ["subscription.self_service_started"] = ("بدء اشتراك من البوابة", "Subscribed from the portal"),
        ["subscription.ordered"] = ("طلب اشتراك", "Ordered a subscription"),
        ["subscription.contract_signed"] = ("توقيع عقد", "Signed a contract"),
        ["subscription.covered_by_group"] = ("تغطية المدرسة بعقد المجموعة", "Covered by the group's contract"),
        ["subscription.held"] = ("تأجيل إيقاف المدرسة", "Held the school's suspension"),
        ["subscription.hold_lifted"] = ("إنهاء تأجيل الإيقاف", "Lifted the hold"),
        ["subscription.upgraded"] = ("ترقية الباقة", "Upgraded the plan"),
        ["subscription.renewal_changed"] = ("تغيير التجديد", "Changed the renewal"),
        ["subscription.renewal_stopped"] = ("إيقاف التجديد", "Stopped the renewal"),
        ["subscription.card_removed"] = ("حذف بطاقة", "Removed a card"),
    };

    private static readonly Dictionary<string, (string Ar, string En)> Resources = new(StringComparer.Ordinal)
    {
        ["student"] = ("طالب", "Student"),
        ["student.student"] = ("طالب", "Student"),
        ["student.move"] = ("طلب نقل", "Student move"),
        ["students"] = ("الطلاب", "Students"),
        ["guardian"] = ("ولي أمر", "Guardian"),
        ["family_index"] = ("فهرس الأسر", "Family index"),
        ["profile"] = ("موظف", "Staff member"),
        ["person"] = ("شخص", "Person"),
        ["role"] = ("دور", "Role"),
        ["org_unit"] = ("فرع", "Campus"),
        ["session"] = ("جهاز", "Device"),
        ["school"] = ("المدرسة", "The school"),
        ["tenant"] = ("المدرسة", "The school"),
        ["organization"] = ("المنشأة", "The company"),
        ["group"] = ("مجموعة", "Group"),
        ["group_link"] = ("المجموعة", "The group"),
        ["audit"] = ("سجل التدقيق", "Audit log"),
        ["export"] = ("نسخة البيانات", "Data copy"),
        ["deletion_request"] = ("طلب حذف", "Deletion request"),
        ["attendance"] = ("الحضور", "Attendance"),
        ["results"] = ("النتائج", "Results"),
        ["fees"] = ("الرسوم", "Fees"),
        ["reports"] = ("التقارير", "Reports"),
        ["dashboard"] = ("لوحة المدرسة", "School dashboard"),
        ["academic"] = ("الهيكل الأكاديمي", "Academic structure"),
        ["academic_year"] = ("عام دراسي", "School year"),
        ["grade"] = ("صف", "Grade"),
        ["section"] = ("شعبة", "Section"),
        ["admission.application"] = ("طلب قبول", "Application"),
        ["admission.settings"] = ("إعدادات القبول", "Admissions settings"),
        ["attendance_session"] = ("كشف حضور", "Attendance sheet"),
        ["attendance_settings"] = ("إعدادات الحضور", "Attendance settings"),
        ["holiday"] = ("إجازة", "Holiday"),
        ["message"] = ("رسالة", "Message"),
        ["messages"] = ("الرسائل", "Messages"),
        ["announcement"] = ("إعلان", "Announcement"),
        ["student_portal"] = ("بوابة الطالب", "Student portal"),
        ["grade_sheet"] = ("كشف درجات", "Grade sheet"),
        ["results_release"] = ("نتائج شعبة", "Section results"),
        ["retake"] = ("اختبار إعادة", "Retake"),
        ["document"] = ("وثيقة", "Document"),
        ["document_batch"] = ("دفعة وثائق", "Document batch"),
        ["document_request"] = ("طلب وثيقة", "Document request"),
        ["documents.settings"] = ("إعدادات الوثائق", "Document settings"),
        ["invoice"] = ("فاتورة", "Invoice"),
        ["credit_note"] = ("إشعار دائن", "Credit note"),
        ["payment"] = ("دفعة", "Payment"),
        ["refund"] = ("استرداد", "Refund"),
        ["issue_run"] = ("دفعة فواتير", "Invoice run"),
        ["cash_session"] = ("خزينة", "Till"),
        ["reconciliation"] = ("مطابقة", "Reconciliation"),
        ["gateway_account"] = ("بوابة الدفع", "Payment gateway"),
        ["einvoice"] = ("الفوترة الإلكترونية", "E-invoicing"),
        ["subscription"] = ("اشتراك", "Subscription"),
        ["order"] = ("طلب اشتراك", "Subscription order"),
        ["saas_invoice"] = ("فاتورة اشتراك", "Subscription invoice"),
    };

    public static LocalizedText Category(string code) => code switch
    {
        "security" => new("دخول وأمان", "Sign-in and security"),
        "data_access" => new("اطلاع على بيانات", "Data access"),
        "billing" => new("مال", "Money"),
        _ => new("إدارة", "Administration"),
    };

    public static LocalizedText Outcome(string code) => code switch
    {
        "success" => new("تم", "Done"),
        "denied" => new("مُنع", "Denied"),
        _ => new("خطأ", "Error"),
    };

    public static LocalizedText? Kind(string code) => code switch
    {
        "staff" => new("موظف", "Staff"),
        "teacher" => new("معلم", "Teacher"),
        "guardian" => new("ولي أمر", "Guardian"),
        "student" => new("طالب", "Student"),
        "group_staff" => new("موظف المجموعة", "Group staff"),
        "platform" => new("فريق المنصة", "Platform team"),
        _ => null,
    };

    public static bool Knows(string action) => Actions.ContainsKey(action);

    public static bool KnowsResource(string type) => Resources.ContainsKey(type);

    public static LocalizedText Action(string code) => Actions.TryGetValue(code, out var name) ? new LocalizedText(name.Ar, name.En) : new LocalizedText(code, code);

    public static LocalizedText? Resource(string? type) =>
        type is null ? null : Resources.TryGetValue(type, out var name) ? new LocalizedText(name.Ar, name.En) : new LocalizedText(type, type);
}
