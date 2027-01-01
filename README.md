# منظومة ERP التعليمية: ملفات المشروع

## الروابط (Claude)
- العرض التوضيحي (26 شريحة، عربي): https://claude.ai/artifact/QmEvBJmQ7Tt9ac6Br8JwVg
- الوثيقة v2 بالإنجليزي: https://claude.ai/artifact/D3RKg9VoDgCbM3xjoafawZ
- الوثيقة v2 بالعربي: https://claude.ai/artifact/P7ouLpqzpV5NEHchRzcDSL

## الكود (مراحل الأساس الخمس)

| المسار | المحتوى |
|---|---|
| `edu-erp.slnx` | حل ‎.NET 10: المنصة، وخدمتا النواة وإدارة الطلاب، والاختبارات |
| `src/Platform` | المشترك بين الخدمتين: `TenantDataSource` الذي يضبط المستأجر لكل معاملة، ومكتبة فحص الصلاحيات من الرمز (`Auth`)، والأحداث (`Messaging`: الـ Outbox والناقل والمستهلك)، والمراقبة (`Telemetry`) |
| `services/core`, `services/sis` | لكل خدمة: الواجهة البرمجية، والعقود، ووحدة لكل schema، وترحيلات Flyway في `db/migrations` |
| `services/status` | صفحة الحالة العامة: خدمة مستقلة تعمل لدى المزوّد الثاني، وتفحص الرحلات الأساسية كل دقيقة |
| `tests/` | الاختبارات المعمارية، والسيناريوهات الموروثة (76)، واختبارات العزل بين المستأجرين، واختبارات الواجهتين عبر HTTP (الدخول والجلسات والصلاحيات والأحداث والإشعارات)، وفحص الأحداث على `docs/contracts/asyncapi.yaml` |
| `apps/web` | بوابة الموظفين ولوحة التشغيل (React وMantine)، والعرض في المتصفح `e2e/demo-stage4.mjs` |
| `apps/mobile` | تطبيق ولي الأمر (Flutter: أندرويد والمتصفح) |
| `packages/i18n`, `packages/design-tokens` | مصدر الترجمة والألوان الواحد للتطبيقين |
| `packages/api-dart`, `apps/web/src/api` | عملاء الواجهتين المولّدون من `docs/contracts/*-app.openapi.json` بـ `scripts/codegen.sh` |
| `infra/nginx` | خدمة الواجهتين وتمرير `/api` إلى الخدمتين من الأصل نفسه |
| `scripts/demo-stage2.py`, `scripts/demo-stage3.py` | عرضا المرحلتين 2 و3 على المنظومة المحلية |
| `infra/otel`, `infra/grafana` | مجمّع المراقبة (يحجب البيانات الشخصية)، ولوحة Grafana وتنبيه Dead-Letter |
| `infra/k8s`, `infra/tofu` | ملفات Kubernetes (Kustomize وArgo CD) والبنية بالكود (OpenTofu، Google Cloud في الدمام)، مُتحقق منها ولم تُطبَّق؛ انظر `README-ar.md` في كل منهما |
| `tools/tenant-restore` | أداة استعادة مدرسة واحدة إلى لحظة سابقة (`docs/runbooks/tenant-restore-ar.md`) |
| `tests/load` | اختبار الأحمال (k6): خط الأساس (`docs/load-baseline-ar.md`)، وأيام التشغيل التجريبي `pilot.sh` (`docs/load-pilot-ar.md`) |
| `tests/year`, `tests/subscription`, `tests/stack` | محاكاة عام دراسي كامل لمجموعة ومدرسة مستقلة، وعام اشتراك لثلاث مدارس، كلٌّ بدفتر مستقل، والمنظومة بساعة متحركة التي تعمل عليها هي والأحمال |
| `scripts/restore-drill.sh`, `scripts/security-scan.sh`, `scripts/einvoice-check.sh`, `scripts/infra-validate.sh` | تمرين الاستعادة، وفحص التبعيات والصور، وتجربة الفاتورة مع أداة الهيئة الرسمية، والتحقق من ملفات النشر؛ كلها في التكامل المستمر |
| `scripts/region-copy.sh`, `scripts/region-keys.sh`, `scripts/region-loss-drill.sh` | النسخة الحية لدى المزوّد الثاني، ومفاتيحها المغلّفة، وتمرين فقدان المنطقة (`docs/runbooks/region-loss-ar.md`) |
| `docs/runbooks` | أدلة التشغيل: استعادة مدرسة، وفقدان المنطقة، وتدوير المفاتيح، وتجهيز المدرسة التجريبية |
| `compose.yaml` | المنظومة كاملة محليًا |
| `.github/workflows/ci.yml` | التكامل المستمر |

**التشغيل محليًا** (يحتاج Docker و‎.NET 10 SDK):

```bash
docker compose up --build
```

بوابة الموظفين على `http://localhost:8080` (ولوحة التشغيل على `/ops/login`)، وتطبيق ولي الأمر في المتصفح على `http://localhost:8083`. النواة على `http://localhost:8081/health/ready`، وإدارة الطلاب على `http://localhost:8082/health/ready`، وRabbitMQ على `http://localhost:15672` (guest/guest)، والبريد التجريبي على `http://localhost:8025`، وGrafana على `http://localhost:3000` (admin/admin) وفيها التتبع والمقاييس والسجلات ولوحة «edu-erp: overview».

**عرض المرحلة 2** (المنظومة تعمل، ويحتاج Python 3 وحده):

```bash
python3 scripts/demo-stage2.py
```

**عرض المرحلة 3** (الأحداث بين الخدمتين، والتكرار، وDead-Letter وتنبيهه، والتتبع):

```bash
python3 scripts/demo-stage3.py
```

**عرض المرحلة 4** (الواجهات الثلاث في متصفح حقيقي، مع لقطات بالعربية والإنجليزية في `artifacts/stage4/`):

```bash
cd apps/web && npm ci && npx playwright install chromium && npm run demo
```

**المرحلة 5** (كل أمر يعمل وحده، ويحتاج المنظومة المحلية أو Docker):

```bash
./scripts/restore-drill.sh
```

```bash
./scripts/einvoice-check.sh
```

```bash
./scripts/security-scan.sh deps
```

```bash
./scripts/infra-validate.sh
```

```bash
python3 tests/load/prepare.py && k6 run tests/load/baseline.js
```

**بعد تعديل الترجمة أو الألوان أو عقد OpenAPI** (يحتاج Node وJava 17 وFlutter):

```bash
./scripts/codegen.sh
```

موظف التشغيل الأول يُنشأ عند أول تشغيل، وبياناته للتطوير وحده في `services/core/src/EduErp.Core.Api/appsettings.Development.json` (`Auth:BootstrapOperator`). والبريد يصل إلى خادم البريد التجريبي، والرسائل القصيرة وهمية. وكلاهما يُقرأ برموزه من `http://localhost:8081/dev/messages` (للتطوير وحده).

**الاختبارات** (القاعدة والوسيط وخادم البريد من compose تعمل: `docker compose up -d postgres rabbitmq mailpit`):

```bash
PGPASSWORD=postgres ./scripts/test-db.sh
```

```bash
dotnet test --solution edu-erp.slnx
```

**مصدر الحقيقة للمخطط:** ملفات الترحيل في `services/*/db/migrations`. ملفا `docs/*.sql` هما التصميم الأساسي الذي بُنيت منه الترحيلات، ولا يُعدَّلان بعد الآن.

## المحتوى
| الملف | الوصف |
|---|---|
| `docs/architecture-v1-original-en.md` | الوثيقة الأصلية (الإصدار 1) |
| `docs/architecture-v2-en.md` | الإصدار 2 بالإنجليزي (18 قسم) |
| `docs/architecture-v2-ar.md` | الإصدار 2 بالعربي |
| `docs/review-and-suggestions-ar.md` | الرأي في الوثيقة والاقتراحات |
| `docs/next-steps-ar.md` | الخطوات المتبقية |
| `docs/features-ar.md` | الوظائف التفصيلية لكل مشروع |
| `docs/core-data-model-ar.md` | نموذج بيانات نواة المنصة (شرح) |
| `docs/core-data-model.sql` | المخطط القابل للتنفيذ على PostgreSQL 16 |
| `docs/phase1-ar.md` | تفصيل المرحلة الأولى: النواة وإدارة الطلاب مع الرسوم |
| `docs/sis-data-model-ar.md` | نموذج بيانات إدارة الطلاب مع الرسوم وفاتورة (شرح) |
| `docs/sis-data-model.sql` | مخطط إدارة الطلاب القابل للتنفيذ على PostgreSQL 16 |
| `docs/pricing-ar.md` | نموذج التسعير وحدود الاستخدام (معتمد) |
| `docs/pricing-seed.sql` | كتالوج إدارة الطلاب وأسعارها كبيانات أولية للنواة |
| `docs/quality-targets-ar.md` | أهداف الجودة القابلة للقياس (معتمد) |
| `docs/foundation-plan-ar.md` | خطة بناء الأساس: خمس مراحل يبنيها Claude، والتقنية وبوابة الدفع (معتمد) |
| `docs/phase1a-build-plan-ar.md` | خطة بناء الشريحة 1أ: سبع مراحل، وما ينتظر الكيان، وقراراتها (مكتملة في 24 ديسمبر 2026) |
| `docs/stage1-report-ar.md` | تقرير المرحلة 1 من الأساس: ما أُنجز، والاختبارات، وما تغيّر في النموذج |
| `docs/stage2-report-ar.md` | تقرير المرحلة 2 من الأساس: الهوية والمستأجر، والاختيارات المأخوذة، والتحقق المتعدد للموظفين |
| `docs/stage3-report-ar.md` | تقرير المرحلة 3 من الأساس: الأحداث بين الخدمتين، والإشعارات، والمراقبة |
| `docs/phase1a-stage1-report-ar.md` | تقرير المرحلة 1 من الشريحة 1أ: الهيكل والموظفون والطلاب وأولياء الأمور، والعرض، وقياس 3,000 طالب |
| `docs/phase1a-stage2-report-ar.md` | تقرير المرحلة 2 من الشريحة 1أ: الاستيراد من Excel، وإعادة التسجيل السنوي، والانسحاب والنقل، وعرض 3,000 طالب |
| `docs/phase1a-stage3-report-ar.md` | تقرير المرحلة 3 من الشريحة 1أ: الرسوم والفواتير وفاتورة، وتجربة بيئة المطورين لدى الهيئة، وعرض 3,000 طالب |
| `docs/phase1a-stage4-report-ar.md` | تقرير المرحلة 4 من الشريحة 1أ: التحصيل والخزينة والدفع الإلكتروني والتذكير والانسحاب والمطابقة، وعرض 3,000 طالب |
| `docs/phase1a-stage5-report-ar.md` | تقرير المرحلة 5 من الشريحة 1أ: مساحة المعلم والحضور وإشعار الغياب، والفاتورة الختامية، وعرض 3,000 طالب |
| `docs/phase1a-stage6-report-ar.md` | تقرير المرحلة 6 من الشريحة 1أ: تطبيق ولي الأمر وإشعاراته، ولوحة المدرسة، والتقارير الخمسة، ومطابقتها بحساب مستقل |
| `docs/phase1a-stage7-report-ar.md` | تقرير المرحلة 7 من الشريحة 1أ: معيار الخروج كاملًا في عرض واحد، ومحاكاة الفصل، والأحمال، ودليل المدرسة التجريبية |
| `docs/phase1b-build-plan-ar.md` | خطة بناء الشريحة 1ب (الإطلاق التجاري): تسع مراحل، وما ينتظر الكيان، وقراراتها (مكتملة في 31 ديسمبر 2026) |
| `docs/assessment-rules-ar.md` | قواعد الدرجات والنجاح والدور الثاني من لائحة تقويم الطالب 2025، بمصادرها وحالات اختبارها (معتمدة) |
| `docs/phase1b-stage1-report-ar.md` | تقرير المرحلة 1 من الشريحة 1ب: التقييم والنتائج من القالب إلى تطبيق ولي الأمر، ومطابقة نتائج 3,000 طالب بحساب مستقل |
| `docs/phase1b-stage2-report-ar.md` | تقرير المرحلة 2 من الشريحة 1ب: الشهادات والوثائق ورمز التحقق، والانتقال من النتائج، والتصدير لنور، ومراجعة أمن الصفحة العامة |
| `docs/phase1b-stage3-report-ar.md` | تقرير المرحلة 3 من الشريحة 1ب: القبول الإلكتروني من جوال ولي الأمر إلى الفاتورة الأولى، وأمن الصفحة العامة |
| `docs/phase1b-stage4-report-ar.md` | تقرير المرحلة 4 من الشريحة 1ب: رسائل المدرسة وإعلاناتها، وتقويم الإجازات، وحد الغياب، وبوابة الطالب |
| `docs/phase1b-stage5-report-ar.md` | تقرير المرحلة 5 من الشريحة 1ب: سداد، والاسترداد، وتصحيح ما رفضته الهيئة، والمطابقة اليومية مع كشف البوابة |
| `docs/phase1b-stage6-report-ar.md` | تقرير المرحلة 6 من الشريحة 1ب: فوترة اشتراك المدارس ومراحله من التجربة إلى الحذف، وعام كامل لثلاث مدارس بدفتر مستقل |
| `docs/phase1b-stage7-report-ar.md` | تقرير المرحلة 7 من الشريحة 1ب: التسجيل الذاتي للمدارس، والتجربة ومحاكاتها، ودليل البدء، والاشتراك من داخل المنتج |
| `docs/phase1b-stage8-report-ar.md` | تقرير المرحلة 8 من الشريحة 1ب: مجموعة المدارس وعقدها ولوحتها، والأدوار المخصصة وقصر الموظف على فرع، وخصم الإخوة بين المدارس، ونقل الطالب |
| `docs/phase1b-stage9-report-ar.md` | تقرير المرحلة 9 من الشريحة 1ب، وهي الأخيرة: معيار الخروج كاملًا، وعام دراسي كامل بلا فرق، والأحمال بـ 300 مدرسة، والمراجعة الأمنية، وطلبات البيانات، وصفحة الحالة، وفقدان المنطقة |
| `docs/security-review-ar.md` | المراجعة الأمنية الداخلية: ما شملته، وما وُجد وأُغلق، وما يحرس كل نقطة جديدة، وما يُطلب من جهة الاختراق |
| `docs/launch-readiness-ar.md` | قواعد الجاهزية للإطلاق: الجلسات، وسجل التدقيق، وطلبات أصحاب البيانات، وصفحة الحالة، ومزوّد الرسائل الاحتياطي، وفقدان المنطقة |
| `docs/runbooks/status-page-ar.md` | دليل صفحة الحالة: مدرسة الفحص، والتركيب، وما يُفعل في العطل والصيانة |
| `docs/runbooks/school-offboarding-ar.md` | دليل خروج مدرسة: الحذف بشخصين، والشهادة، وأرشيف الفواتير |
| `docs/load-pilot-ar.md` | أحمال ما قبل الإطلاق: 300 مدرسة بـ 240,000 طالب في أثقل أيام الفصل، وما كشفته |
| `docs/runbooks/pilot-school-ar.md` | دليل تجهيز المدرسة التجريبية: الاستيراد، والأرصدة، والتشغيل الموازي وملف مقارنته، والتدريب |
| `docs/runbooks/firebase-android-ar.md` | خطوات إنشاء مشروع Firebase لإشعارات أندرويد |
| `docs/prerequisites-ar.md` | متطلبات الإطلاق خارج الكود: الخطوات عند وجود الكيان، ورسائل جاهزة للبوابات والسحابة والمستشارين |
| `docs/events-catalog-ar.md` | كتالوج الأحداث والواجهات (شرح) |
| `docs/contracts/asyncapi.yaml` | عقود الأحداث (AsyncAPI 3.0) |
| `docs/contracts/core-api.openapi.yaml` | واجهات النواة الداخلية (OpenAPI 3.1) |
| `deck-components/` | عرض مكونات المشروع للمسؤول (12 شريحة): https://claude.ai/artifact/C34iu4QkC4H7z6GYRzgFuR |
| `deck/` | ملفات مصدر العرض (deck.json و deck.css و slides/*.html) |

ملاحظة: الرسمتان (المعمارية وخارطة الطريق) موجودتان في روابط الوثائق فقط؛ ملفات Markdown فيها مكانهما نص بديل.
