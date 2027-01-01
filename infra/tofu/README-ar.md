# البنية بالكود (OpenTofu)

بنية كل بيئة في Google Cloud بمنطقة الدمام (`me-central2`)، المرشح الأول لأنه وحده اليوم بثلاث مناطق إتاحة
داخل المملكة (خطة الأساس). مكتوبة ومُتحقق منها في كل بناء (`tofu validate` في `scripts/infra-validate.sh`)، ولم
تُطبَّق: الاختيار النهائي للمزوّد في يناير 2027 مع الكيان. إن اختير غيره تُكتب وحدة بديلة لـ `modules/platform-gcp`
بالمخرجات نفسها، وتبقى ملفات Kubernetes كما هي عدا مكوّن المزوّد.

## ما تُنشئه الوحدة `modules/platform-gcp`

| الملف | ما فيه |
| --- | --- |
| `network.tf` | شبكة خاصة، ونطاق للموازن الإقليمي، وNAT بعنوان خروج ثابت، وعنوان البوابة، ووصول خاص للقاعدة |
| `kms.tf` | مفاتيح منفصلة: القاعدة، والنسخ، والملفات، والأسرار، وKubernetes. تدوير كل 90 يومًا، ولا تُحذف |
| `gke.tf` | Kubernetes إقليمي على ثلاث مناطق إتاحة، بعقد خاصة، وDataplane V2 (سياسات الشبكة)، وهوية الحمل، وتشفير الأسرار |
| `database.tf` | PostgreSQL 16 (Enterprise Plus): إتاحة عالية، ونسخة يومية 35 يومًا، واسترجاع إلى لحظة 35 يومًا، وTLS بشهادة باسم المثيل، ونسخ منطقي إلى المزوّد الثاني |
| `backups.tf` | حاوية النسخ الشهرية: سنة، بمفتاح مستقل، وقفل احتفاظ في الإنتاج؛ وحساب التصدير بصلاحيته وحدها |
| `files.tf` | حاوية ملفات المدارس: بمفتاح مستقل، وإصدارات سابقة 45 يومًا (أطول من نافذة الاستعادة)، وحساب لا يصل إلا إليها ومفتاح HMAC له |
| `secrets.tf` | الأسرار الإقليمية بقيمها الأولى (كلمات المرور، ومفتاح الحقول الطبية، ومفاتيح الرموز)، وصلاحية قراءتها لـ External Secrets |
| `registry.tf` | سجل الصور بوسوم ثابتة |

النطاقات في `network.tf` تطابق `infra/k8s/components/gcp`، والتحقق يفشل إن اختلفتا.

## الحالة

الحالة فيها قيم سرية مولَّدة، فهي **مشفرة بمفتاح KMS** قبل أن تُكتب (تشفير الحالة في OpenTofu، `enforced = true`)،
ومحفوظة في حاوية داخل المنطقة. هذان يُنشآن مرة واحدة قبل أول تطبيق، لأن الحالة نفسها تُحفظ فيهما:

```bash
gcloud kms keyrings create tofu-state --location me-central2 --project <المشروع>
gcloud kms keys create state --keyring tofu-state --location me-central2 --purpose encryption \
  --rotation-period 90d --next-rotation-time "$(date -u -d '+90 days' +%Y-%m-%dT%H:%M:%SZ)" --project <المشروع>
gcloud storage buckets create gs://<المشروع>-tofu-state --location me-central2 \
  --uniform-bucket-level-access --public-access-prevention --project <المشروع>
gcloud storage buckets update gs://<المشروع>-tofu-state --versioning
```

## التطبيق (عند وجود الحساب)

```bash
cd infra/tofu/envs/staging
tofu init
tofu plan -out plan.tfplan     # الخطة مشفرة أيضًا
tofu apply plan.tfplan
```

ثم تجهيز العنقود بالترتيب في `infra/k8s/README-ar.md`، وملء سر `edu-erp-smtp` بحساب مزوّد البريد.

## ملاحظات

- `remove_default_node_pool` يظهر تحذيرًا بأنه سيُستبدل في إصدارات GKE الأحدث (1.36.4 فأعلى). الصيغة الحالية تعمل
  على كل الإصدارات؛ تُبدَّل حين يصبح الأحدث الإصدار الأدنى في قناة Regular.
- ملف القفل (`.terraform.lock.hcl`) في كل بيئة يثبت المزوّدين ببصمات إصدارات OpenTofu الرسمية لكل المنصات (من ملفات SHA256SUMS في إصداراتهم)، والتحقق يعمل به للقراءة فقط: مزوّد بغير هذه البصمات يُرفض.
