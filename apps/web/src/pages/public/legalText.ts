// مسودة تُراجع قانونيًا قبل فتح التسجيل. رقمها يطابق TermsVersion في الخادم: تغيير النص يغيّرهما معًا، فيوافق المسجّل على ما قرأه.
export const legalVersion = '2026-12-draft';

interface Section {
  title: { ar: string; en: string };
  text: { ar: string[]; en: string[] };
}

export const legal: Record<'terms' | 'privacy', Section[]> = {
  terms: [
    {
      title: { ar: 'الطرفان', en: 'The parties' },
      text: {
        ar: ['هذه الشروط بيننا وبين المدرسة التي تسجّل. من يسجّل يقرّ بأن له صلاحية تمثيل المدرسة، وأن بيانات السجل التجاري صحيحة.'],
        en: ['These terms are between us and the school that signs up. Whoever signs up confirms that they may act for the school and that its commercial registration is correct.'],
      },
    },
    {
      title: { ar: 'التجربة', en: 'The trial' },
      text: {
        ar: [
          'التجربة 30 يومًا بلا مقابل، وحتى 100 طالب، ومرة واحدة لكل سجل تجاري.',
          'ما يصدر فيها من فواتير وإيصالات ووثائق للتجربة فقط: لا قيمة له، ولا يُبلَّغ للهيئة، ولا يصل إلى أولياء الأمور.',
          'من لم يشترك تبقى بياناته للعرض ثم تُحذف وفق المدد المذكورة أدناه.',
        ],
        en: [
          'The trial is free for 30 days, for up to 100 students, once per commercial registration.',
          'Invoices, receipts and documents issued in it are for the trial only: they have no value, are not reported to the tax authority and do not reach guardians.',
          'If the school does not subscribe, its data stays viewable and is then deleted after the periods below.',
        ],
      },
    },
    {
      title: { ar: 'الاشتراك والسعر', en: 'Subscription and price' },
      text: {
        ar: [
          'السعر لكل طالب مسجل في السنة كما يظهر قبل الدفع، وتضاف إليه ضريبة القيمة المضافة. يبدأ الاشتراك لحظة وصول الدفعة، وعندها تُحذف مستندات التجربة وتبقى بقية البيانات.',
          'نعدّ الطلاب بعد 45 يومًا من بداية السنة، وما زاد على المتفق عليه يُحاسب بسعر شريحته. لا يُرد مقابل نقص العدد.',
          'يتجدد الاشتراك عند انتهاء مدته ما لم توقفه المدرسة من صفحة الاشتراك، ونرسل عرض التجديد قبله بستين يومًا.',
        ],
        en: [
          'The price is per enrolled student per year as shown before payment, plus VAT. The subscription starts the moment the payment arrives; trial documents are then removed and all other data stays.',
          'We count students 45 days after the year starts, and students above the agreed number are charged at their tier’s price. There is no refund for a lower number.',
          'The subscription renews at the end of its term unless the school stops it on the subscription page. We send the renewal offer sixty days before.',
        ],
      },
    },
    {
      title: { ar: 'التأخر في السداد', en: 'Late payment' },
      text: {
        ar: ['بعد موعد الفاتورة 30 يومًا يعمل فيها كل شيء، ثم 60 يومًا للعرض والتصدير فقط، ثم 60 يومًا يتوقف فيها الدخول، ثم تُحفظ البيانات 180 يومًا قبل حذفها. تستطيع المدرسة تصدير بياناتها كاملة قبل ذلك.'],
        en: ['After an invoice is due everything works for 30 days, then the system is view and export only for 60 days, then sign-in stops for 60 days, and the data is kept for 180 days before deletion. The school can export all its data before that.'],
      },
    },
    {
      title: { ar: 'أموال أولياء الأمور', en: 'Guardians’ money' },
      text: {
        ar: ['الرسوم الدراسية تصل من ولي الأمر إلى حساب المدرسة لدى بوابة الدفع مباشرة. لا تمر بحساباتنا، ولا نقتطع منها.'],
        en: ['School fees go from the guardian straight to the school’s own account at the payment gateway. They do not pass through our accounts and we take nothing from them.'],
      },
    },
    {
      title: { ar: 'مسؤولية المدرسة', en: 'The school’s responsibility' },
      text: {
        ar: ['المدرسة مسؤولة عن صحة ما تدخله، وعمن تعطيه صلاحية الدخول، وعن حقها في استعمال بيانات طلابها وأولياء أمورهم.'],
        en: ['The school is responsible for the accuracy of what it enters, for whom it gives access to, and for its right to use the data of its students and their guardians.'],
      },
    },
  ],
  privacy: [
    {
      title: { ar: 'لمن هذه البيانات', en: 'Whose data this is' },
      text: {
        ar: ['بيانات الطلاب وأولياء الأمور والموظفين للمدرسة، ونحن نعالجها نيابة عنها وبتعليماتها. لا نبيعها، ولا نستعملها للإعلان.'],
        en: ['The data of students, guardians and staff belongs to the school. We process it for the school and on its instructions. We do not sell it or use it for advertising.'],
      },
    },
    {
      title: { ar: 'ما نجمعه عند التسجيل', en: 'What we collect at signup' },
      text: {
        ar: ['اسم المدرسة وسجلها التجاري وعدد طلابها، واسم المسؤول وبريده وجواله. نستعملها لإنشاء المدرسة وللتواصل معها. من لم يكمل التسجيل تُحذف بياناته خلال أيام.'],
        en: ['The school’s name, commercial registration and number of students, and the administrator’s name, email and mobile. We use them to create the school and to contact it. If signup is not completed, the data is deleted within days.'],
      },
    },
    {
      title: { ar: 'أين تُحفظ', en: 'Where it is kept' },
      text: {
        ar: ['تُستضاف البيانات داخل المملكة العربية السعودية، وتُشفّر الحقول الحساسة والملفات، وتُعزل بيانات كل مدرسة عن غيرها.'],
        en: ['Data is hosted inside the Kingdom of Saudi Arabia. Sensitive fields and files are encrypted, and each school’s data is isolated from the others.'],
      },
    },
    {
      title: { ar: 'من يطّلع عليها', en: 'Who sees it' },
      text: {
        ar: ['موظفو المدرسة بحسب أذوناتهم، وكل ولي أمر على أبنائه وحدهم. ويصل ما يلزم فقط إلى من يؤدي الخدمة: مزود الرسائل، وبوابة الدفع، وهيئة الزكاة والضريبة والجمارك للفواتير.'],
        en: ['School staff according to their permissions, and each guardian for their own children only. Only what is needed reaches those who perform the service: the message provider, the payment gateway, and the tax authority for invoices.'],
      },
    },
    {
      title: { ar: 'كم تبقى', en: 'How long it stays' },
      text: {
        ar: ['ما دام الاشتراك قائمًا، ثم 180 يومًا بعد إنهائه، ثم تُحذف. ما يوجب النظام حفظه، كالفواتير الضريبية، يبقى ست سنوات.'],
        en: ['As long as the subscription runs, then 180 days after it ends, then it is deleted. What the law requires to be kept, such as tax invoices, stays for six years.'],
      },
    },
    {
      title: { ar: 'حقوق أصحاب البيانات', en: 'Rights of the people concerned' },
      text: {
        ar: ['لكل شخص أن يطلب الاطلاع على بياناته أو تصحيحها أو حذفها وفق نظام حماية البيانات الشخصية. يبدأ الطلب من المدرسة، ونساعدها على تنفيذه.'],
        en: ['Anyone may ask to see, correct or delete their data under the Personal Data Protection Law. The request starts with the school, and we help it to respond.'],
      },
    },
  ],
};
