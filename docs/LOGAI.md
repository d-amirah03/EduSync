# LOGAI — AI-Assisted Development & Documentation Log

| Field | Details |
| :--- | :--- |
| **Project** | EduSync (QR-Based Staff Attendance & AI Summary System) |
| **Course** | TMA3084 Software Engineering Laboratory (Semester 1, 2026/2027) |
| **Group** | Group 1_T10 — Nexus Devs |
| **Lecturer** | Mdm. Nurfauza Jali |
| **Demonstrator** | Md. Aminul Islam Rakib |
| **Repository** | https://github.com/d-amirah03/EduSync.git |
| **Last Updated** | 05/12/2026 |

---

## Team Members

| No. | Name | Matric No. | TSPi Role |
| :---: | :--- | :---: | :--- |
| 1 | Wan Adam Danish Bin Wan Abit | 103014 | Software Project Manager (PM) |
| 2 | Batrisya Qistina Binti Jumry | 103516 | Lead System Analyst & Requirement Engineer |
| 3 | Nur Damia Amirah Binti Meruni | 100316 | Backend & AI Integration |
| 4 | Qhairunnisa Shahirah Binti Zakaria | 106089 | Mobile Architect |
| 5 | Abdul Rahim Bin Idris | 102368 | Quality Assurance (QA) |

---

## AI Usage Audit Log (Milestone 1 & Milestone 2)

| Entry ID | Date | Member | Tool / Model | Linked Artefact / IDs | Prompt Summary | Human Verification & Refactoring Notes | Reviewer & Status |
| :---: | :---: | :--- | :--- | :--- | :--- | :--- | :--- |
| **AI-01** | 12/11/2026 | Qhairunnisa Shahirah | Gemini | `lib/theme.dart`, `lib/station.dart`, `FR-03`, `FR-AI-01`–`FR-AI-03` | Scaffolded responsive Flutter prototype widgets (`theme.dart`, `station.dart`) and layout structure from Figma specs. | Adjusted Material Design 3 colour tokens, Inter typography, light/dark mode rebuilding, and responsive breakpoint (`900 px`). Verified with `flutter analyze`. | Qhairunnisa & Abdul Rahim (**Approved**) |
| **AI-02** | 18/11/2026 | Wan Adam Danish | Gemini | `docs/SRS.pdf` (`FR-10`, `FR-12`, `NFR-AI-01`–`02`) | Structured Input/Action/Output specifications and Given/When/Then acceptance criteria for `FR-10` (Role-Based Access & Rules) and `FR-12` (PDF Report & Print Preview). | Cross-checked all screen IDs (`UI-01`, `UI-08`, `UI-11`), removed out-of-scope multi-session items, and aligned GitHub Issue numbers (`#10`, `#12`). | Wan Adam Danish & Batrisya (**Approved**) |
| **AI-03** | 19/11/2026 | Abdul Rahim | Gemini | `docs/SRS.pdf` (`NFR-01`–`NFR-07`, `NFR-AI-01`–`05`) | Refined measurable targets and concrete verification methods for Non-Functional Requirements and Responsible-AI constraints. | Verified targets against PDPA 2010 requirements, GitHub Secret Scanning, Flutter DevTools benchmarks, and `flutter analyze` CI checks (`0` static analysis errors). | Abdul Rahim & Nur Damia (**Approved**) |
| **AI-04** | 19/11/2026 | Batrisya Qistina | Gemini | `docs/SRS.pdf` (Sections 1.3, 2.4, 4.2, 4.3) | Audited SRS v2.0 for traceability gaps between new client feedback (`P4`–`P6`), requirements (`FR-01`–`FR-12`), and test cases (`TC-01`–`TC-35`). | Added `P4`–`P6` to Section 1.3, aligned `Table 4.2` Traceability Matrix rows, and verified all 4 client meetings in `Table 2.3` and Appendix A. | Batrisya & Wan Adam Danish (**Approved**) |
| **AI-05** | 19/11/2026 | Nur Damia Amirah | Gemini | `docs/SRS.pdf` (Section 3.3, `FR-AI-01`–`03`) | Reviewed AI interaction flow and pseudonymisation privacy rules for Gemini Flash primary and OpenRouter fallback providers. | Confirmed coded staff IDs (`TCH-01`) replace actual names in Supabase Edge Functions and verified plain totals fallback when both providers fail. | Nur Damia & Batrisya (**Approved**) |
| **AI-06** | 19/11/2026 | Wan Adam Danish | Gemini | `docs/SRS.pdf` (Appendix A — Client Meeting 05) | Drafted Client Meeting 05 minutes and matching validation rows covering AKP sign-in, role-based rule settings, and PDF print preview confirmation. | Filled in actual meeting attendees, dates, and screenshots; confirmed alignment with single daily check-in/out scope. | Wan Adam Danish & Batrisya (**Approved**) |
| **AI-07** | 19/11/2026 | Abdul Rahim | Gemini | `lib/admin.dart`, `lib/desktop.dart` (`LOGD` D-03) | Diagnosed and fixed `TextEditingController` disposal crashes when closing Add/Edit staff modal sheets and dialogs. | Refactored modal input state handling, ran `flutter test` and `flutter analyze`, and logged resolution under `D-03` in `LOGD`. | Abdul Rahim & Qhairunnisa (**Approved**) |
| **AI-08** | 20/11/2026 | Wan Adam Danish | Gemini | `lib/app_state.dart`, `lib/main.dart` (`FR-01`, `FR-10`) | Integrated Support Staff (AKP) login chip, `DELIMa ID` / `Personal email` toggle, 4-language selector bottom sheet, and live 5-rule password strength modal without adding new screens. | Tested role routing (`Teacher`, `Admin`, `Support staff`), form validation rules, and responsive mobile/desktop login behaviour. | Wan Adam Danish & Qhairunnisa (**Approved**) |
| **AI-09** | 20/11/2026 | Qhairunnisa Shahirah | Gemini | `lib/teacher.dart`, `lib/station.dart` (`FR-03`) | Updated `TeacherHome` and `TeacherProfile` to adapt dynamically for AKP staff (`En. Hafiz`, `7:30 AM`–`4:30 PM`) and wired `StationScreen` countdown to `app.qrRefreshSeconds` (`3`–`5` seconds). | Verified offline scan queuing state, account email status cards, and live 3–5 second QR rotation timer locally. | Qhairunnisa & Abdul Rahim (**Approved**) |
| **AI-10** | 20/11/2026 | Wan Adam Danish | Gemini | `lib/admin.dart` (`FR-10`, `FR-11`, `FR-12`) | Added in-place Attendance Rules modal (role-based check-in/out & QR timing), AKP staff directory with prefix search, and Print Preview → Sent to Printer & Full PDF dialogs. | Verified prefix search matching (`FR-11`), A4 PDF preview layout, and ran `dart format lib/`, `flutter analyze`, and `flutter test` before committing. | Wan Adam Danish & Abdul Rahim (**Approved**) |

---

## AI Usage Audit Log (Milestone 3)

| Entry ID | Date | Member | Tool / Model | Linked Artefact / IDs | Prompt Summary | Human Verification & Refactoring Notes | Reviewer & Status |
| :---: | :---: | :--- | :--- | :--- | :--- | :--- | :--- |
| **AI-11** | 03/12/2026 | Nur Damia Amirah | Gemini | `supabase/migrations/**`, `lib/services/supabase_config.dart` (`FR-01`, `FR-10`, `NFR-02`, `NFR-03`) | Generated the 8-table PostgreSQL schema (`schools`, `users`, `attendance_rules`, `attendance_records`, `leave_overrides`, `qr_tokens`, `ai_summaries`, `audit_logs`), strict RLS policies, auto-link auth trigger, demo seed data, and zero-secret `--dart-define` Supabase config. | Deployed migrations to Supabase (`ap-southeast-1`), audited with Supabase Security Advisor (`0` DB/RLS warnings), verified Realtime on `attendance_records`, and verified zero secrets in Git via `.gitignore` + `.env.example`. | Nur Damia & Abdul Rahim (**Approved**) |
| **AI-12** | 03/12/2026 | Nur Damia Amirah | Gemini | `supabase/functions/generate-qr-token/index.ts`, `verify-attendance/index.ts`, `lib/services/attendance_service.dart` (`FR-03`, `FR-04`, `FR-05`, `FR-07`, `FR-08`, `BR-11`) | Built Supabase Edge Functions for 3–5s rotating QR tokens (with expired-token auto-cleanup) and server-side attendance verification (Haversine 50m GPS geofence, Malaysia UTC+8 timestamp, BR-11 single daily check-in/out, leave override exemption, and role-based Teacher/AKP thresholds). | Deployed both Edge Functions, live-tested `generate-qr-token` via authenticated admin JWT, and added mocked unit tests in `test/services/attendance_service_test.dart`. | Nur Damia & Abdul Rahim (**Approved**) |
| **AI-13** | 05/12/2026 | Nur Damia Amirah | Gemini | `supabase/functions/generate-ai-summary/index.ts`, `lib/services/ai_service.dart`, `test/services/ai_service_test.dart` (`FR-AI-01`–`03`, `NFR-AI-01`–`05`) | Built server-side AI monthly attendance summariser with PDPA pseudonymisation (`TCH-01`, `AKP-01`), Gemini Flash primary (`gemini-3.8-flash`), OpenRouter (`openrouter/free`) backup, deterministic plain totals fallback, and PostgreSQL `ai_summaries` caching to minimise repeated LLM calls (Sustainability). | Live-tested against Supabase Edge Functions after migrating retired model IDs; verified `"provider": "gemini"` returned 3 concise coded insights with zero real names, confirmed `"cached": true` on repeat queries, and verified `flutter test` passes offline with mocks. | Nur Damia & Abdul Rahim (**Approved**) |
| **AI-14** | 04/12/2026 | Abdul Rahim | Gemini | `lib/main.dart`, `lib/services/auth_service.dart`, `lib/services/offline_queue_service.dart`, `lib/services/pdf_service.dart`, `lib/state/app_state.dart` (`FR-01`, `FR-06`, `FR-10`, `FR-12`, `NFR-03`, `NFR-06`) | Wired Supabase initialisation (`--dart-define=SUPABASE_PUBLISHABLE_KEY`), lazy `AuthService`, encrypted `OfflineQueueService` (`flutter_secure_storage` + `connectivity_plus`), A4 `PdfService`, and `AppState` Realtime/service integration (PR #37). | Fixed schema mismatches caught in peer review (`users`/`auth_user_id`, `school_id`, `attendance_rules`/`schools` columns, AKP `signUp`), verified live device boot, `dart format`, `flutter analyze` (`0` issues), and `flutter test`. | Nur Damia Amirah (**Approved**) |
| **AI-15** | 05/12/2026 | Abdul Rahim | Gemini | `test/unit/offline_queue_service_test.dart`, `auth_service_test.dart`, `pdf_service_test.dart`, `app_state_test.dart`, `test/widget/edusync_screens_widget_test.dart` (`NFR-01`–`NFR-07`, `SUS-T02`, `SUS-T05`) | Created 48 100% offline mocked unit and widget tests covering Track 2 services, `AppState`, and `LoginScreen` (PR #38), and verified M3 sustainability benchmarks. | Fixed `PdfService` platform message timeout in test and made `_FakeFilterBuilder` fields `final`; verified `dart format`, `flutter analyze` (`0` issues), and `80/80` tests passing on `main` after PR #38/#39 merges. | Batrisya Qistina (**Approved**) |

---

## Declaration

All AI-assisted code and documentation outputs listed above were reviewed, edited, tested, and approved by Nexus Devs team members prior to merging into the repository in accordance with **Peraturan Akademik UNIMAS (Etika Akademik)** and TMA3084 course guidelines.