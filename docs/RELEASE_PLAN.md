# ReadyKit — release plan and evidence ledger

Updated: 2026-11-30. Owner goal: a dependable Greek/English preparedness app for App Store, with inventory, transfer, scenario planning and eventually an expert sourced AI assistant.

## Release decision
**NOT READY FOR APP STORE SUBMISSION.** This branch is an engineering candidate. Do not equate syntax checks, a successful build, or the user's 28 planning checks with device migration, restore or safety validation.

User confirmed active Apple Developer subscription. User changed iPhone and no longer has the old device. Old stock is unavailable in this session; no recovered inventory is claimed. The user's statement about sync is ambiguous; no CloudKit configuration is assumed.

## Implemented in this candidate
- Portable versioned JSON backup: products, IDs, photos, expiry dates, quantities, units, notes, preparation metadata; optional explicit inclusion of household profile and preferences.
- Preview before import, ID-based skip without changing existing items, duplicate file rejection, validation before writes, isolated SwiftData transaction and rollback. Depleted (zero quantity) entries are retained.
- Bounded import (100 MB), per-photo limit (20 MB), file type/format/version/field validation. Unknown formats fail closed rather than silently dropping data.
- Export through Files (including user-selected iCloud Drive). Last successful export is labeled as an export, not cloud-sync confirmation. No password encryption; privacy warning explains that exported files may contain health/profile data.
- Explicit opt-in before Open Food Facts requests; local inventory remains usable offline. Privacy/data-source screen and UserDefaults required-reason manifest.
- Camera unavailable/denied fallback with manual entry and Photos options. Camera purpose string included in the repository instead of relying on a local Xcode edit.
- Save failures in edit/delete/consume/quantity flows report errors and roll back. Negative/nonfinite planning inputs cannot be saved from forms. OCR failure preserves an already selected expiry.
- Notifications rebuild chronologically with a 60-request budget on foreground, successful mutations, import and language change; scheduling errors are visible. This is not a background delivery guarantee.
- Minimum deployment target changed from 26.5 to iOS 17 (SwiftData baseline), subject to full build/device verification.
- GitHub Actions definition: planning checks, backup + SwiftData checks, simulator build. Observed CI results are recorded below.

## Verification evidence
- Baseline b65ca5e: user ran `Passed 28 planning checks` on Mac. This predates the release candidate.
- Candidate ed3c18f: GitHub Actions run 46500129036 on macOS 15 / Xcode 16.4 passed 28 planning checks, 22 backup/SwiftData checks and the complete iOS Simulator build. Local Swift syntax, shell syntax and privacy plist checks also passed.
- `scripts/test-backup.sh`: 22 checks passed in CI, including corrupt-photo rejection after correcting ImageIO validation.
- `scripts/test-migration.sh`: separate-process legacy disk fixture and current-schema reopen twice, with 7 assertions each time. Run 46500471839 is queued as of this ledger update.
- Existing OCR Vision Sendable warnings remain; simulator build succeeded. Review OCR concurrency before release.
- No iPhone, signing identities or App Store Connect session are available in this workspace. No archive/upload/submission has happened.

## Required acceptance before TestFlight
1. Both scripts pass; simulator and physical-device builds pass; privacy manifest is included in archive.
2. Export a real kit with photos/profile to iCloud Drive; download/import on a second iPhone; compare every quantity, date, photo and metadata field. Reimport twice; counts must remain stable.
3. Corrupt/truncated/unsupported backup and failed save must leave inventory unchanged. Test large files, cancellation, full storage and Files providers still downloading.
4. Install over existing b65ca5e with a populated database, preserve photos/profile/settings, relaunch. No app deletion or database reset as a migration workaround.
5. Deny camera/photos/notifications; use manual paths. Test scanner from Home and dock, unknown barcode, offline/timeout, gallery selection, OCR ambiguous dates.
6. Notifications: >100 items, edit/delete/deplete/import, GR/EN switch, denied permission, time-zone change. Confirm the nearest queue and visible limitations.
7. iPhone/iPad sizes, Dynamic Type, VoiceOver, keyboard, dark/light modes, last list row and dock, landscape.
8. Cold start, offline use, airplane-mode backup access, app termination during import and relaunch.

## Remaining product commitments (not silently dropped)
- Automatic iCloud/CloudKit sync including household settings; requires capability/container/provisioning and migration design, sync status, conflict policy, deletion behavior and two-device tests. File export to iCloud Drive is NOT this feature.
- Encrypted backups, automatic backups and verified recovery; assess key recovery and schema version policy before implementation.
- Per-member needs and structured allergen checks. Current 4 L/2,000 kcal arithmetic remains clearly provisional; pets/heat/medical needs are not personalized.
- Review barcode multi-pack sizes, units and food classification against fixtures; full source/image license attribution review.
- Reviewed offline emergency packs: earthquake, wildfire, flood, power/water outage, evacuation; before/during/after stages and versioned sources.
- Real AI chat: authenticated backend, server-side secrets, grounded retrieval, evidence links, uncertainty and emergency routing, explicit consent before sharing profile, retention/delete policy, rate/cost limits and adversarial evaluation. No model is connected yet; no synthetic responses may masquerade as AI.
- Premium UI polish and complete GR/EN localization, including permissions and accessibility labels.

## App Store deliverables and external blockers
- Public support email and hosted privacy/support URLs: pending owner details. In-app data explanation is not a substitute for the required public policy URL.
- Confirm seller/legal identity, bundle ID ownership `com.konstantinos.ReadyKit`, signing and App Store Connect record.
- Create production CloudKit schema only after sync code and migration tests pass.
- Review App Privacy answers including third-party product lookup, future AI and CloudKit; empty tracking arrays do not settle third-party practices.
- Verify data/image/asset licenses, content sources and promotional claims.
- Final icon, real device screenshots, accurate metadata, age rating, export compliance, reviewer notes.
- Signed archive, validation, TestFlight, device acceptance, then review and submission. No “top survival AI” claim before real validated AI exists.

Official references reviewed for this work:
- https://developer.apple.com/app-store/review/guidelines/ (completeness, privacy, explicit third-party sharing consent)
- https://developer.apple.com/help/app-store-connect/manage-app-information/manage-app-privacy/
- https://developer.apple.com/documentation/bundleresources/app-privacy-configuration/nsprivacyaccessedapitypes/nsprivacyaccessedapitype (UserDefaults CA92.1)

Product lookup privacy/license URLs are linked in the app but could not be fully retrieved by the research tool; manually verify before publication.
