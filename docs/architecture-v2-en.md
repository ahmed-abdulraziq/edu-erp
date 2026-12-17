# Educational ERP Ecosystem — Business Architecture v2

Dec 13, 2026 · @Ahmed abdelrazek

## 0. Document control

Version 2.0 keeps every principle of v1 and closes ten business and architecture gaps found in review. Status: proposed, pending decision on the items in section 17.

| # | Change in v2 | Section |
| --- | --- | --- |
| 1 | Student Fees and Billing added to Student Management as a core module | 4, 9 |
| 2 | Standalone-to-integrated upgrade path defined | 8 |
| 3 | Tenant boundary set at school level; the group is an overlay | 3, 11 |
| 4 | Service Relationship entity governs data sharing with transport providers | 7 |
| 5 | Global Person identity with tenant-scoped profiles | 5 |
| 6 | Analytics layer for cross-platform reporting | 12 |
| 7 | Shared capabilities consolidated into one Platform Core; no central ESB | 5, 11 |
| 8 | Non-functional requirements added | 13 |
| 9 | Compliance and localization requirements added | 13 |
| 10 | Pricing metrics, entitlement lifecycle and a four-phase roadmap added | 2, 10, 16 |

## 1. Executive summary

The ecosystem is three independently sellable SaaS products built on one shared Platform Core:

1. **Administrative ERP**: finance, HR, payroll, procurement, inventory, assets.
2. **Student Management**: student records, admissions, attendance, assessment, and student fees.
3. **Transportation Management**: fleet, routes, trips, tracking, and transport billing.

A customer can buy one product, several, or all three. Each product owns its domain and database, and delivers its core value without the others. Integrations are optional and subscription-aware.

The **Platform Core** is built once and is never sold separately. It provides identity, organizations and tenants, subscriptions and entitlements, notifications, audit, and the unified portal.

The architecture is hybrid: independent products, each a modular monolith at first. Separate services are introduced only where scaling or operations justify them; GPS tracking is the first expected case.

v2 also fixes three structural decisions that v1 left open:

- The **tenant boundary is the school**, so a school can join or leave a group without data migration.
- **Student fees belong to Student Management**, so a school without ERP can still bill parents.
- **Data shared with transport providers is governed by a Service Relationship**, with explicit fields, validity and deletion rules.

## 2. Business model

Every product is sold, subscribed to and cancelled independently; bundles are a commercial convenience, never a technical dependency.

### 2.1 Customer types

A **Customer Account** is the party that buys and manages subscriptions. It is a commercial concept, separate from the organization hierarchy.

| Customer type | Description | Can buy |
| --- | --- | --- |
| Educational Group | Owns or manages several schools | Any product, for all or some of its schools |
| Independent School | Operates outside any group | Any product |
| Transportation Company | Provides transport to one or many schools | Transportation Management |

One organization can be a customer and a service provider at the same time. A transportation company is both a SaaS customer and a provider to its school clients (section 7).

### 2.2 Contract scope

- A group can sign one contract that covers all or selected schools.
- Any school, inside or outside a group, can also hold its own subscription.
- When a group contract and a school contract overlap, the school contract applies to that school. The group contract stops counting it for billing.

### 2.3 Bundles

Predefined bundles are sold commercially, for example Academic (Student Management + Transportation) or Complete (all three). Internally, every subscription resolves to per-product, per-feature entitlements. A customer can also buy individual products.

### 2.4 Subscription independence

Each product has its own plan, status, renewal date and limits. Cancelling one product never cancels another.

### 2.5 Pricing metrics

| Product | Primary metric | Secondary limits |
| --- | --- | --- |
| Student Management | Enrolled students per academic year | Schools, storage |
| Administrative ERP | Active employees | Legal entities, users |
| Transportation Management | Active vehicles | Transported students, tracking history retention |

Usage limits in section 10 enforce these metrics. **Student Management prices are approved** in `pricing-ar.md`: two plans (Essentials and Complete), per enrolled student per academic year in graduated tiers with an annual minimum, and a group contract is priced on the total students of its schools. Transport and ERP prices are set in their phases.

## 3. Organizational structure and tenant boundary

The school is the tenant; a group is a governance overlay that links schools without owning their data store.

### 3.1 Hierarchy

- Educational Group (optional overlay)
  - School (**tenant boundary**)
    - Campus / Branch
      - Department and operational units

An independent school is a tenant with no group link. A transportation company is its own tenant in the Transportation platform.

### 3.2 Why the tenant is the school

- **A school can leave a group** by ending a group-school link. Its data, users and subscriptions stay where they are.
- **A group can acquire a school** by adding a link, with no data migration.
- **Group-level access** is granted through the link and group policies, not through shared storage.
- **Group-wide processes** that span schools are handled where they belong: consolidated finance in the ERP (section 9) and cross-school reporting in the analytics layer (section 12).

When a group runs centralized finance under one legal entity, the ERP books for that entity sit in the group's ERP tenant. School-level operational data stays in each school's tenant.

### 3.3 Management models

Centralization is configured per business function, not by one global switch.

| Business function | Example setting |
| --- | --- |
| Finance | Centralized |
| HR | Centralized |
| Procurement | Hybrid: school purchases up to a limit, group above it |
| Attendance | School level |
| Approvals | By role and financial limit |
| Reporting | Centralized and school level |

Each function setting defines who owns the master data, who approves, and who can see the records. Settings are stored in the Platform Core and read by each product.

## 4. The three products

Each product owns one business domain, runs on its own database, and works fully without the other two.

### 4.1 Administrative ERP

**Modules:** General Ledger, Accounts Payable, Accounts Receivable, Budgets, HR and Employee Management, Payroll, Procurement, Inventory, Fixed Assets, Maintenance, Contracts, Approval Workflows, Document Management, Administrative Reporting, Consolidation.

**Owns:** financial accounting, employees and employment contracts, payroll, procurement, inventory, assets.

**Does not own:** student academic records, student fee invoices, transport operations. With integration, it receives summarized postings from the other products (section 9.3).

### 4.2 Student Management

**Modules:** Student Information, Parents and Guardians, Admissions, Enrollment, Academic Years, Classes and Sections, Attendance, Exams and Assessment, Grades and Results, Student Documents, Student Lifecycle, Parent Communication, **Student Fees and Billing (new in v2)**.

**Student Fees and Billing** covers:

- Fee structures per grade, academic year and service.
- Discounts, sibling rules, scholarships and installment plans.
- Parent invoices and statements.
- Online payment collection and receipts.
- Overdue tracking and reminders.
- A parent-facing balance in the Parent Portal.

It is a sub-ledger of student receivables, not a general ledger. Without ERP, it is the school's complete fee system. With ERP, it posts summarized journals to the ERP General Ledger.

**Owns:** students, parents and guardians, enrollment, academic records, attendance, results, student fee invoices and payments.

### 4.3 Transportation Management

**Modules:** Fleet and Vehicles, Drivers, Routes, Trips, GPS Tracking, Student Boarding, Pickup and Drop-off, Vehicle Maintenance, Fuel, Transport Contracts, Transport Billing, Parent Notifications, Transport Reports, Driver Mobile App.

**Owns:** vehicles, routes, trips, driver operational records and licenses, transport contracts, student transport assignments, boarding records, transport billing.

It runs in two modes:

- **Integrated:** receives student and parent reference data from Student Management under a Service Relationship (section 7).
- **Standalone:** keeps a minimal rider record of its own (section 7.3).

GPS tracking is built as a separate service from the start. It has a very different load profile: continuous location writes from every active vehicle.

## 5. Platform Core

The Platform Core is one deployable that every product depends on, and it is always present. It replaces the six separate shared services listed in v1.

&#91;embedded content: ecosystem architecture · 3 products, 1 core\]

Each product keeps its own database and reaches the others only through APIs and the event broker. The Core's entitlement and organization events reach every product the same way.

| Capability | Responsibility | System of record for |
| --- | --- | --- |
| Identity and Access | Authentication, SSO, MFA, sessions, roles, permission evaluation | Persons, user accounts, role assignments |
| Organizations and Tenants | Groups, schools, branches, transport companies, group-school links, function settings | Organizations, tenants, hierarchy links |
| Subscriptions and Entitlements | Customer accounts, catalog, plans, bundles, SaaS billing, entitlements, usage | Customer accounts, subscriptions, entitlements |
| Service Relationships | Provider-client links and their data-sharing terms (section 7) | Service relationships |
| Notifications | Email, SMS, push, in-app, WhatsApp where authorized; templates and preferences | Delivery log |
| Audit | Security events, data-access history, cross-product activity | Audit trail |
| Portal shell | Login, organization switcher, product navigation, unified inbox | None (stateless shell) |

### 5.1 Global Person identity

One real person has **one Person** record and one login, even when they appear in several organizations or products.

- A **Person** holds identity only: name, verified contact points, credentials, MFA.
- A **Profile** links the Person to one tenant as one kind: parent at School A, employee at School B, driver at Company C.
- **Roles** are assigned to a Profile, not defined by it: the employee at School B can be both registrar and accountant on one Profile.
- Products store their own domain data against the Profile, never against the Person directly.

This lets a parent with children in two schools use one login. The two schools still never see each other's data. Person matching (section 8) uses verified contact points, never names alone.

### 5.2 Entitlement checks

Each product caches its tenant's entitlements locally and refreshes them on `EntitlementChanged` events. A product never calls the Core synchronously on every request. A Core outage therefore degrades sign-in, but does not stop users already working inside a product.

## 6. Data ownership and system of record

Every business entity has exactly one system of record; other products may hold read-only projections but never edit them.

| Business entity | System of record | Typical consumers |
| --- | --- | --- |
| Persons and user accounts | Platform Core | All products |
| Customer accounts, subscriptions, entitlements | Platform Core | All products |
| Organizations, tenants, group links | Platform Core | All products |
| Service relationships and sharing terms | Platform Core | Student Management, Transportation |
| Students, parents, guardians | Student Management | Transportation, ERP |
| Enrollment and academic records | Student Management | Analytics |
| Student fee invoices and payments | Student Management | ERP (summarized journals) |
| Employees and employment contracts | Administrative ERP | Transportation (drivers) |
| Payroll | Administrative ERP | Analytics |
| General Ledger, AP, AR | Administrative ERP | Analytics |
| Driver operational records and licenses | Transportation | Analytics |
| Driver employment records | Administrative ERP, when the driver is the customer's employee | Transportation |
| Vehicles, routes, trips, boarding records | Transportation | Student Management (parent view) |
| Student transport assignments | Transportation | Student Management |
| Transport billing | Transportation | ERP (journals or payables) |
| Standalone rider records | Transportation, until linked (section 8) | None |

### 6.1 Rules

- No product reads another product's database. Sharing happens through REST APIs, events, and controlled integration contracts.
- A projection carries the owner's identifier and version. It is updated only from the owner's events.
- When ownership of a record moves, as in an upgrade (section 8), the move is explicit and logged. Two products never own the same record at once.

## 7. Service relationships and data sharing

A transport provider sees a school's student data only through an active Service Relationship, and only the fields that relationship lists.

### 7.1 Roles

- The **school** (client) owns its student data and decides what is shared. It acts as data controller.
- The **transport company** (provider) processes that data only to deliver the contracted service.
- The same organization can be a provider to several schools and a SaaS customer at the same time.

### 7.2 The Service Relationship record

| Field | Meaning |
| --- | --- |
| Client tenant and provider tenant | Who shares with whom |
| Service type | Transport now; other services can use the same model later |
| Shared field set | Named set of fields, for example "Transport basic" |
| Valid from and valid to | Sharing starts and stops on these dates |
| Billing model | Bill school, bill parents, or both (section 9.4) |
| End-of-relationship rule | Delete or anonymize after a set number of days |
| Status | Draft, active, suspended, ended |

Rules:

- Both parties must approve the relationship before it becomes active.
- Every read of shared data by the provider is written to the audit trail.
- When a relationship is suspended or ended, the provider loses access immediately. The end-of-relationship rule then runs on the provider's copy.
- One school's riders are never visible in another school's relationship, even with the same provider.

### 7.3 Minimum transport data set

The "Transport basic" field set is the default for both integrated and standalone mode:

- Student name and student reference.
- Grade and section.
- Home address and assigned pickup and drop-off points.
- Authorized guardians and their contact numbers.
- Medical or safety notes needed during transport, limited to what the school marks as transport-relevant.

Grades, attendance, fees and all other academic data are never part of a transport field set.

## 8. Standalone-to-integrated upgrade path

When a customer adds a product that owns data another product has kept locally, ownership moves to the new owner through a guided, reversible linking process.

The main case: a school has used Transportation standalone, with its own rider records, and now subscribes to Student Management.

1. **Activate.** Activating the integration creates a Service Relationship between the school's Student Management tenant and its Transportation tenant.
2. **Match.** The platform proposes matches between rider records and student records. Matching uses student reference numbers and verified guardian contacts, with name similarity as a tiebreaker only.
3. **Review.** A school administrator confirms, rejects or manually links each proposed match. Unmatched riders stay as standalone records until resolved.
4. **Transfer ownership.** For each confirmed match, Student Management becomes the system of record. The Transportation record becomes a projection keyed to the student, and its transport-only fields stay in Transportation.
5. **Reconcile.** Where values differ, such as an address or guardian phone, the school chooses which value wins once. After that, changes flow only from Student Management.
6. **Close.** When no unresolved riders remain, the integration is marked complete. Transport history (trips, boarding records) stays linked to the same rider throughout.

The same pattern applies to other moves:

| Upgrade | Records that change owner | New owner |
| --- | --- | --- |
| Transportation, then Student Management | Rider and guardian records | Student Management |
| Transportation, then ERP | Driver employment details, where drivers are employees | ERP |
| Student Management, then ERP | Fee postings from sub-ledger summaries | ERP General Ledger |

**Downgrade:** if the owning product is cancelled, the other product keeps its projection as a standalone record. It then becomes the owner again, after the grace period in section 10.

## 9. Financial architecture

The ERP keeps the books per legal entity and consolidates them. The other products keep operational sub-ledgers and post summaries into the ERP when it is present.

### 9.1 Legal entity, cost center, business unit

| Concept | Definition | Example |
| --- | --- | --- |
| Legal entity | Keeps its own legal and accounting records | One company owning five schools, or one company per school |
| Cost center | Unit for tracking costs; not a legal entity | School A, Transport Department, Central Administration |
| Business unit | Management or operational grouping | Primary, Secondary, Transport Operations |

The link between schools and legal entities is **many-to-many with effective dates**. One entity can run several schools, and a school can change entity over time. A school operating through more than one entity at once, for example a separate entity for transport, is also supported.

### 9.2 Consolidation

The ERP supports:

- Books per legal entity.
- School-level and group-level reports.
- Intercompany transactions and reconciliation.
- Elimination of intercompany balances.
- Consolidation adjustments.
- Consolidated statements.

Consolidation is never a plain sum of entity totals.

### 9.3 Posting from other products

| Source | What is posted | When |
| --- | --- | --- |
| Student Fees | Fee revenue, discounts, collections, receivable balances, as summarized journals per period | Daily or at period close, configurable |
| Transport Billing (school-owned transport) | Transport revenue and receivables | Daily or at period close |
| Transport Billing (external provider) | Supplier invoice to the school as a payable | On invoice approval |
| Payroll | Already native to ERP | No posting needed |

Postings are idempotent: each carries a source document ID and period, so a resent batch never posts twice. Detailed invoices stay in their owning product. The ERP holds the accounting entries and a drill-back link.

### 9.4 Transport revenue ownership

| Scenario | Revenue owner | School records |
| --- | --- | --- |
| A: School-owned transport | School | Revenue and expenses in its ERP |
| B: External provider bills the school | Transport company | Expense or payable |
| C: External provider bills parents | Transport company | Nothing, unless it collects on the provider's behalf |

The Service Relationship's billing model (section 7.2) selects the scenario per school.

### 9.5 SaaS billing is separate

What customers pay us is handled by Subscriptions in the Platform Core. It never touches a customer's own ERP books. Billing is built inside the Core rather than on an external billing provider: invoices, tax, credit notes and collections follow-up, with external payment gateways used for collection only.

## 10. Subscription and entitlement lifecycle

A lapsed subscription degrades in steps, so a school never loses its data overnight and always gets a full export.

| Stage | Trigger | What the customer can do |
| --- | --- | --- |
| Trial | Sign-up | Full use within trial limits |
| Active | Payment or contract start | Full use within plan limits |
| Grace | Renewal date passed without payment | Full use; daily reminders to billing contacts |
| Read-only | Grace period ends | View and export only; no new records |
| Suspended | Read-only period ends | Account owners can sign in to export only |
| Offboarded | Retention period ends | Data deleted, deletion certificate issued, except what the law requires us to keep (e-invoice documents, 6 years) |

The length of each period is a commercial decision; the stages and their order are architectural. Approved durations for Student Management: trial 30 days, grace 30, read-only 60, suspended 60, retention 180 (`pricing-ar.md`, section 7).

### 10.1 Rules

- Each product moves through these stages independently, so ERP can be read-only while Student Management stays active.
- Usage limits from section 2.5 are soft first: a warning at 90%, then the overage is billed or blocked depending on the plan.
- **Data export** is available in every stage after Trial, in documented formats: CSV per entity plus attachments.
- **Cancelling** one product triggers the downgrade rule in section 8 for any data other products project from it.
- Parents, students and drivers never see billing states. Only the customer's billing contacts and administrators are notified.

## 11. Multi-tenancy, databases and integration

There is one database per product. Inside each product, tenants share infrastructure by default, and large customers can get a dedicated database without code changes.

### 11.1 Two separate decisions

| Decision | Choice |
| --- | --- |
| Database per product | Platform Core, ERP, Student Management, Transportation and GPS tracking each own a separate database |
| Tenant isolation inside a product | Shared database with a tenant key on every row by default; a dedicated database per tenant for customers who require it |

Every query runs through a tenant-scoped data access layer. Database row-level security is enabled as a second guard. Moving a tenant from shared to dedicated storage is an operational procedure, not a code change.

### 11.2 Synchronous calls

REST APIs are used when an immediate answer is needed: student details, entitlement checks on cache miss, school details, transport assignment lookups. Every API is versioned. Calls between products must tolerate the other product being absent or down.

### 11.3 Events

Events announce business changes, for example:

- `StudentRegistered`, `StudentTransferred`, `StudentWithdrawn`
- `EmployeeCreated`, `EmployeeTerminated`
- `FeeInvoiceIssued`, `FeePaymentReceived`
- `SubscriptionActivated`, `EntitlementChanged`
- `ServiceRelationshipActivated`, `ServiceRelationshipEnded`
- `TransportAssignmentUpdated`, `TripCompleted`

The RabbitMQ message broker distributes them. An event catalog lists each event's owner, schema, version and consumers.

### 11.4 No central integration bus

v1 proposed a central Integration Layer. v2 drops it as a component.

- The **publisher** owns its event schema and versions it.
- Each **consumer** translates incoming events into its own model in an anti-corruption layer inside the consumer.
- **Cross-product processes**, such as the upgrade path in section 8, are coordinated by the product that owns the outcome. They are not run in a shared middleware.

This prevents business logic from collecting in a place no product team owns.

### 11.5 Reliability

Required from the first release:

- Transactional outbox for every published event.
- Idempotent consumers, keyed by event ID.
- Retries with backoff, and dead-letter queues with alerting.
- Event schema versioning, with backward-compatible changes only within a major version.
- Distributed tracing across API calls and events.

### 11.6 API gateway

The gateway does routing, token validation, rate limiting and version routing. It holds no business logic.

## 12. Analytics and cross-product reporting

Reports that span products, such as a group dashboard, come from a separate read-only analytics store fed by events. They never query the products' operational databases.

- **Feed:** each product publishes its business events, and the analytics pipeline loads them into a reporting store. Change data capture can be added for products whose events do not cover a reporting need.
- **Model:** subject areas per product (finance, enrollment, attendance, fees, transport operations), joined through shared keys from the Platform Core: tenant, organization, person.
- **Access:** every query is filtered by the same tenant, group-link and role rules as the products. A group executive sees only the schools linked to the group, under the group's policies.
- **Freshness:** operational dashboards within minutes; financial reporting from period-closed figures only.
- **Commercial packaging:** group-level analytics is an add-on entitlement. Each product keeps its own built-in reports for single-product customers.

In-product reports for a single product stay inside that product and do not need the analytics store.

## 13. Architectural style, quality requirements and compliance

Each product starts as a modular monolith. Only GPS tracking starts as a separate service, because its load profile differs from everything else.

### 13.1 Style

| Unit | Form at launch | Split later only if |
| --- | --- | --- |
| Platform Core | Modular monolith | Identity load or security isolation requires it |
| Student Management | Modular monolith | Fees or admissions peaks need independent scaling |
| Administrative ERP | Modular monolith | Payroll or consolidation batches affect online users |
| Transportation | Modular monolith | Trip operations need separate deployment |
| GPS tracking | Separate service | Already separate |

Modules inside a monolith talk through in-process interfaces and their own tables. They never read each other's tables, so a later split is a deployment change, not a redesign.

### 13.2 Non-functional requirements

| Area | Requirement |
| --- | --- |
| Availability | 99.5% during the pilot, then 99.9% monthly, 24/7, for the Platform Core and each product; planned maintenance up to 2 hours a month on Thursday night, no deploys in critical windows |
| Recovery | Zone failure: RPO 0, RTO 15 minutes. Corrupted tenant data: RPO 5 minutes, RTO 4 hours. Loss of the cloud region: RPO 15 minutes, RTO 24 hours at a second provider. Tested every quarter |
| Backups | Daily full backup and point-in-time recovery for 35 days, monthly backups kept 12 months; restore per tenant; all backups in the Kingdom |
| GPS tracking | Position every 10 seconds per active vehicle; parent map lag under 30 seconds |
| Driver app | Works offline for a full trip and syncs when back online |
| Peak load | Latency targets hold at 3× the target size (100 schools, 80,000 students) on attendance mornings, due dates, invoice runs and the first week |
| Security | Encryption in transit, at rest and for medical fields; MFA for staff; no standing production access; penetration test before launch, then yearly |
| Observability | Tracing, metrics and logs per tenant, kept in the Kingdom and free of personal data; alerts on dead-letter queues and failed postings; weekly on-call, 15-minute response in school hours and critical windows, 60 outside |

The measurable detail, with peak scenarios and phase gates, is in `quality-targets-ar.md`.

### 13.3 Compliance and localization

The launch market sets the exact rules. The architecture must support all of the following from day one:

- **Personal data protection,** with stricter handling for children's data. This covers consent, access and deletion requests, and breach notification.
- **Location data of minors:** tracking is limited to active trips, history is kept for a defined period, and access is audited.
- **Data residency:** each tenant's data is hosted in a region chosen per customer where the law requires it.
- **Government e-invoicing and VAT,** for ERP invoices, student fee invoices and transport billing.
- **Local payroll rules:** social insurance, wage protection files, end-of-service calculations.
- **Arabic and English** with full right-to-left support, Hijri and Gregorian dates, and multiple currencies.

Saudi Arabia, Egypt and the UAE each have their own personal data protection law, e-invoicing authority and payroll rules. Each target market needs a compliance review before launch.

## 14. User experience, governance and privacy

Users sign in once and see only the products and workspaces their roles, memberships and their organization's subscriptions allow.

### 14.1 Workspaces

| Role | Workspace | Products used |
| --- | --- | --- |
| Group CEO | Group dashboard | Analytics, all subscribed products |
| School principal | School management | Student Management, ERP |
| Accountant | Finance | ERP, Student Fees |
| HR manager | HR | ERP |
| Procurement manager | Procurement | ERP |
| Transport manager | Transportation | Transportation |
| Teacher | Teacher workspace | Student Management |
| Parent | Parent portal: children, fees, bus location | Student Management, Transportation |
| Student | Student portal | Student Management |
| Driver | Driver mobile app | Transportation |

The portal shell gives single sign-on, an organization switcher, product navigation and a unified notification inbox. Products keep their own frontends and release cycles. A single-product customer gets a complete experience inside that product.

### 14.2 Access rules

Access requires all of the following:

- Organization membership.
- An assigned role.
- An active entitlement.
- An active business relationship, when the data belongs to another tenant.
- The organization's function settings.

The rules are evaluated in the Platform Core and cached by each product.

### 14.3 Privacy rules

- A transport provider never sees grades, attendance or fees.
- A school never sees another school's students, even within the same group, unless a group policy explicitly allows it.
- A group administrator sees school data only as group policies allow.
- A parent sees only their own children, across every school and provider they deal with.
- An employee sees only what their role permits.
- Every access to another tenant's data is logged in the audit trail.

## 15. Key business scenarios

The architecture must pass all ten scenarios below. Scenarios 8 to 10 are new in v2 and test the decisions it adds.

| # | Scenario | Products | What it proves |
| --- | --- | --- | --- |
| 1 | Group uses all three products with hybrid centralization | All | Per-function settings, group overlay |
| 2 | Independent school uses Student Management only, including fees | Student Management | Fees work without ERP |
| 3 | Independent school uses ERP only | ERP | ERP stands alone |
| 4 | Transport company serves several schools and one group | Transportation | Service Relationships isolate each client |
| 5 | School uses Student Management and Transportation | Student Management, Transportation | Integration without ERP |
| 6 | Group centralizes HR and finance; schools run daily operations | ERP, Student Management | Function-level centralization |
| 7 | Group with several legal entities needs consolidated statements | ERP | Entity books, eliminations |
| 8 | School on standalone Transportation adds Student Management | Transportation, Student Management | Upgrade path and ownership transfer |
| 9 | School leaves its group and keeps everything | Any | Tenant at school level |
| 10 | Parent has children in two schools, one using an external transport provider | Student Management, Transportation | Global Person, one login, isolated data |

## 16. Delivery roadmap

The Platform Core comes first. Student Management with fees is the first product sold, because fees and student records are what every school needs.

&#91;embedded content: delivery roadmap · 4 phases\]

Transportation follows, because it opens a second customer type: transport companies. ERP comes last, as the heaviest build and the most contested market. Phase durations depend on team size and are not set here.

## 17. Decisions, open questions and vision

v2 proposes answers to all eight v1 open questions; four new questions remain before the architecture is final.

### 17.1 Decision register

| Area | Decision | New in v2 |
| --- | --- | --- |
| Product model | Three independently sellable products plus bundles | No |
| Shared services | One Platform Core, always present, not sold separately | Yes |
| Subscriptions | Independent per product, staged lapse, full export | Yes (lifecycle) |
| Tenant boundary | The school; the group is an overlay | Yes |
| Management model | Centralized, decentralized or hybrid, per function | No |
| Student fees | Module of Student Management, posts to ERP | Yes |
| Identity | Global Person with tenant-scoped Profiles | Yes |
| Data sharing | Service Relationship with field sets, validity and deletion rules | Yes |
| Upgrade path | Match, review, transfer ownership, reconcile | Yes |
| Databases | One per product; shared tenancy by default, dedicated on demand | No |
| Integration | REST and events; consumer-side translation; no central bus | Yes |
| Analytics | Separate read-only store fed by events | Yes |
| Internal style | Modular monoliths; GPS tracking separate from launch | Yes (GPS) |
| Financial consolidation | By legal entity; school-entity link many-to-many with dates | Yes (link) |
| Group membership | A school belongs to at most one group at a time | Yes |
| Group visibility | Aggregates only by default; student-level data needs the school's consent | Yes |
| SaaS billing | Built inside the Core; payment gateways for collection only | Yes |
| First market | Saudi Arabia: in-Kingdom hosting, e-invoicing through ZATCA (Fatoora) | Yes |
| Student fees in plans | Included in every Student Management plan | Yes |
| Student Management pricing | Two plans, per student in graduated tiers with a minimum; upfront commitment and one count 45 days in; groups priced on their total students (`pricing-ar.md`) | No |
| Group analytics | Included in the group contract | No |
| Lifecycle durations | Grace 30, read-only 60, suspended 60, retention 180 days | No |
| Parent payments | Straight to the school's merchant account at the gateway, no commission for us in phase 1 | Yes |
| Quality targets | 99.9% 24/7 from launch, weekly on-call, target size 100 schools tested at 3× (`quality-targets-ar.md`) | No |
| Cloud region loss | RTO 24 hours from backups at a second in-Kingdom provider | No |
| E-invoice archive | Kept 6 years after a school's data is deleted | Yes |
| Cloud provider | Three availability zones in the Kingdom plus a second provider for backups; chosen in January 2027 | Yes |
| Backend language | .NET 10 and ASP.NET Core for the Core and Student Management services; outbox and inbox written in-house on the model's tables | No |
| Front ends | Mobile app in Flutter (parent, then driver); staff portal in React and TypeScript | No |
| Identity server | Built inside the Core on OpenIddict, not Keycloak; penetration test before launch | No |
| Operations | Managed Kubernetes, RabbitMQ, Argo CD, OpenTofu, Flyway, and OpenTelemetry with Grafana hosted in the Kingdom | No |
| Payment gateway | Moyasar as primary through its Platform API, Tap as fallback; SADAD deferred to 1b | No |
| Foundation build | Claude builds and the product owner reviews and accepts, in five stages, running locally by 25 February 2027; legal entity, accounts and advisors deferred, starting with the commercial registration in March 2027 (foundation-plan-ar.md) | No |

### 17.2 v1 open questions and proposed answers

| v1 question | Proposed answer |
| --- | --- |
| Group and school contracts | Both allowed; a school contract overrides the group contract for that school |
| School leaving a group | Allowed; it ends a link, with no data migration |
| Schools and legal entities | Many-to-many with effective dates |
| Transport billing | School, parents or both, set per Service Relationship |
| Bundles | Predefined commercially; per-feature entitlements internally |
| Data sharing between products | Named field sets in Service Relationships |
| Standalone transport data | The "Transport basic" field set (section 7.3) |
| Transport company as customer and provider | Yes; customer account and service relationship are separate |

### 17.3 Open questions

1. What are the Transport and ERP prices? (Set in their phases; the metrics are approved in section 2.5)

### 17.4 Vision

Three products that each stand alone, one Platform Core that holds them together, and integrations that add value without creating dependencies. v2 keeps the principles of v1:

- Independent products, each owning its domain and data.
- One source of truth for every entity.
- Flexible organizations and accurate financial structures.
- Independent transport providers.
- Optional integration.
- One user experience.
- An architecture that grows into services only when operations demand it.

To these it adds the four things that make the model work in practice:

- A school-level tenant.
- A global person identity.
- Governed data sharing.
- A defined path from standalone to integrated.
