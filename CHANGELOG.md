# Changelog

All notable changes to the clinic app. Format: Keep a Changelog; versions
follow SemVer 0.x until the first store release.

## [Unreleased]

### Added (offers)
- An offer may be a percentage or an amount in KD. Amounts no longer drop out
  of the list or show as a percentage.

### Fixed (patients)
- A family member no longer merges with an account holder who has the same
  number in the patients list.

### Added (appointments)
- An appointment booked with an offer shows it: a badge in the lists and
  booking notifications, and the offer's services and discount in the
  details, which now name the branch and the department too.

### Changed (offers and ads)
- «العروض» follows the demo: the publish bar, a confirmation before delete,
  «موقوف من الإدارة», the demo's wording and a new patient preview card.
- «اطلب إعلان» follows the demo: a calendar of booked and free days, 1 to 4
  weeks, an optional picture, a +965 phone and the admin's contacts when the
  server names them.

### Fixed (ads)
- «طلباتي» shows the booked period and the admin's message as the server
  sends them.

### Fixed
- «الإعدادات» keeps a pending or refused freeze, unfreeze, delete or restore
  request after a reload, and shows an approved delete with the visits left.
- Saving the clinic name right after changing the email or password no longer
  fails on the old account revision.

### Changed
- «الإعدادات» follows the demo: the page description, a «اللغة» card, the
  branch name on the freeze and delete cards, a frozen branch with «طلب فك
  التجميد», and the demo's wording. Calling off an approved delete sends a
  `restore` request.
- The server address is `https://api.urclinicapp.com/v1/clinic`. A saved
  sign-in belongs to the address it was made on, so staff sign in once more.
- The speciality cards on «التخصصات والأطباء» follow the demo: all open on
  arrival, the doctor count in a badge, a dashed «+ إضافة طبيب» and «×» in the
  header, outlined buttons on each doctor, and the doctor's photo when there is
  one. Closing a card hides its doctors only; «×» on a speciality with doctors
  says why it cannot go; «شيل من التخصص» shows only when it can be used.
- «أوقات الأسبوع» on the times page follows the demo: a time and its number of
  bookings (1 to 10) are chosen inside the day, and a booked time can take
  another number. A number the server refuses shows in a snackbar and the week
  goes back.
- Changing a time or copying Sunday keeps the number of bookings; before, it
  went back to one.
- All appointments follows the demo (ADR 0023): bookings open their details with
  attendance and cancel, a free start books by phone, several bookings share one
  box, leave reads «إجازة», a hint sits over the table and «إلى» cannot go before
  «من». Booking boxes fill the column like free ones.
- Every marked appointment on Attendance has «تراجع», not only the ones marked on
  this visit; an earlier mark goes back to Confirmed.
- The Attendance row follows the demo: the time on its own line, the patient, the
  doctor and speciality, then a round status with a dot and a bordered «تراجع».
- Attendance has the demo's third tab (done) and four counts in two rows of two:
  to mark, attended, not attended and later today. The counts live in `TodayState`.
- The eight inner pages of «المزيد» have the demo's «الفرع» bar: the choice changes
  only the open page, not the header, Today or Schedule (ADR 0022).
- The sheets that open from a time follow the demo: «موعد #N» with the facts
  list and the medical file, the cancel reason inside the same sheet (only for
  an appointment still to come), «حجز بالتلفون» and «وقت مسكّر» with «فتح الوقت».
  The loading word under the open, close and save buttons is gone.
- Phone booking opens as a bottom sheet from a free start, not a full page
  (ADR 0021); its button says «حفظ».
- Schedule follows the demo: a title with a sub line, fourteen day chips
  without free counts, framed date and doctor fields, the day card with its
  number of times, and a four-colour key.
- The page body sits flat under the blue header, without the rounded edge,
  as in the demo (every page that uses `HeaderLayout`).
- Today follows the demo: a title with a sub line, five framed counters
  (three, then two), and no progress ring, «now» line or «next» line. The
  new-emergency card is the demo's red-framed card («#N», name, phone and
  time, «جديد»); its data shape awaits the backend (D-095).
- The publish bar shows on all four tabs, and the header puts the branch in a
  framed box with the date under it, as in the approved demo.
- The app font is IBM Plex Sans Arabic, as in the approved demo; Cairo is
  removed (ADR 0020). Sizes, weights and line height do not change.

### Fixed
- The logo in «ملف العيادة» opens the device photo picker, uploads to the
  selected branch and reloads the saved logo. Rejected image dimensions
  show a specific message and allow choosing another file.

### Changed
- «ملف العيادة» is connected to the server: the form comes from
  `/bootstrap` (each branch's logo, else the account's), and «حفظ» saves
  the profile, the insurers, removed pictures and the gallery order
  (`by: -1`, one place up per request), each with the branch's
  `updatedAt`. The saved name shows in the header and the branch picker
  (D-050 closed). A refusal that names no field shows as a message.
  The profile uses the existing form and gallery controls.

### Changed
- Branch actions are connected to the server: «حدّث وانشر», «إرسال
  للمراجعة», «طوارئ ٢٤/٧», the freeze, unfreeze, delete and restore
  requests and their withdrawal, and the clinic name. Every branch write
  carries the branch's `updatedAt` (`BranchWriter`) and a 409 reloads the
  branches. Renaming the clinic leaves every open branch with changes to
  publish, as the contract says (owner, D-065). A new branch is not
  connected yet (D-086). The UI is unchanged.

### Changed
- Today is connected to the server (`clinic-v1.yaml`): the day comes from
  `/bootstrap`; «تم الحضور», «لم يتم الحضور» and «تراجع» save through
  `PUT /appointments/{id}/attendance` with the appointment's `updatedAt`;
  cancelling posts `/appointments/cancel`; «فتح الوقت» deletes the phone
  booking. Each change updates the shared snapshot, a 409 reloads the day,
  and the day reloads when the app comes back. Doctor and speciality names
  follow the interface language. The UI is unchanged (goldens identical).
  Open points for the backend: `docs/api/BACKEND_QUESTIONS.md`.

### Removed
- `prototype/`, the phase 0 reference code, deleted with the owner's approval
  (STATUS D-005). It stays in git history.

### Added
- The alerts permission is the phone's own through `permission_handler`
  (approved by the owner): the first-login sheet shows the system prompt,
  and «افتح الإعدادات» opens the app's settings. Android 13+ gets
  `POST_NOTIFICATIONS`. Receiving push is not built (D-018).
- The offline bar reads the phone's network state through `connectivity_plus`
  (approved by the owner); the mock monitor is for tests.
- Offline bar above the tab bar (ADR 0019) on a mock connectivity monitor,
  and `docs/EN_COPY_REVIEW.md`, every string in both languages for the
  client's review.
- Settings, new branch and branch requests on mock data (ADR 0018).
  «الإعدادات»: the clinic name, the email (read only), changing the
  password, asking to freeze or delete a branch with the day it was sent,
  the admin's refusal or approval (visits left and the last one), the
  last-branch acknowledgement and sign out. «فرع جديد»: the details form,
  then specialities and doctors, then times, and «إرسال للمراجعة» once the
  three steps are done. Opening hours are left to «ملف العيادة» after the
  first save.
- Clinic profile, publishing, offers and ad requests on mock data (ADR
  0017). «ملف العيادة»: details, governorate and area, a Google Maps
  link the server must place, opening hours with periods, insurers and
  pictures, saved as a draft. A refused «حدّث وانشر» opens the profile
  with the list of what is missing, which follows the form. «العروض»: the
  list with its states, pause, resume, edit and delete, the form with the
  speciality's services or the clinic's own text and the patient preview.
  «اطلب إعلان»: the request form and «طلباتي» with the admin's answer.
  Picture upload and WhatsApp or email stay disabled until a package is
  approved.
- `BranchStatusBar.onIncomplete`; `showClockSheet` for any quarter-hour
  time; `AppTextField.suffixText`; `FormSection.required`.
- Specialities, doctors, times and leave on mock data (ADR 0016): the
  specialities with their services and doctors, opening and closing;
  adding a speciality, a service or a doctor, linking a doctor to another
  speciality and taking them off; the doctor form with photo, identity,
  services, bio, Instagram, certificates and weekly starts, checked on
  save; deleting a doctor after cancelling their bookings with a reason.
  «أوقات المواعيد»: a doctor at a time, the weekly starts with copy
  Sunday, booked starts locked, leave with the bookings on its days and
  «إلغاء مواعيدهم». Additions and edits mark the branch for «حدّث
  وانشر»; every change reloads Today, Schedule, Patients and All
  appointments.
- The catalogue entities and `CatalogueRepository`;
  `BranchCubit.markChanged()`.
- More, Patients and All appointments on mock data (ADR 0015): the More
  list with Attendance's count, the language switch and log out; the
  patients directory (dependants, gender, birth date, count, last
  appointment) with search by name or number in either digit set; the
  whole branch for one day as a table of doctors by times with the colour
  key, the closed-times list and «فتح الوقت», or for a range as a list by
  day; speciality and doctor filters; the calendar; the wrong-range error;
  empty, loading and error states. Patients and All appointments refresh
  after a change in Today or Schedule.
- `AppSearchField`, an optional caption on `AppSelect`,
  `StatusTone.colors`, `latinDigits`, five icons; `Gender` on the
  appointment.
- Emergency on mock data (ADR 0014): the «طوارئ ٢٤/٧» switch with its
  state in words, saved as a draft and published from the status bar;
  today's requests, newest first, with the dependant's holder, the
  contact number, «وصل / ما وصل», «تراجع» in the row and the toast; the
  service-off empty state; loading and error. Today and Emergency mark
  the same requests.
- `AppSwitch` (from WeekTimes) with an optional active colour; the
  branch carries `emergencyOn` and `emergencyLive`.
- Schedule on mock data (ADR 0013): 14 days with «مليان» and a later
  date up to 90 days from a calendar; the doctor picker with search in
  either language; the day's starts with the colour key; off, leave,
  no-doctor, no-time, error and branch-closed states; the phone booking
  page with its errors and the start-taken dialog that keeps the caller;
  closing a start without a booking and opening it again; a booked start
  opens its appointment. Today and Schedule refresh each other.
- `AppSelect`, `MonthCalendar`, public `FieldLabel` and `FieldError`,
  `AppTextField.prefixText`, `AppFormat.list`.

- Today on mock data (ADR 0012): DayProgress, the counters (booked, to
  mark, new emergencies, cancelled and closed today), the first two new
  emergencies with «وصل / ما وصل», the day's list with «الآن» and the
  «الجدول» link; marking attendance with undo in the row and the toast;
  the appointment sheet (family member, contact, medical file) and the
  phone booking sheet with «فتح الوقت»; the cancel sheet with its
  required reason; the Attendance page; loading, error and branch-closed
  states. Tab counts now come from Today.
- `AppButton` `success` variant; `BidiIsolate.auto` for names in either
  language.
- The frame on mock data (ADR 0011): the header on every tab with the
  selected branch, today's date and its unread bell; Today and Emergency
  tab counts; the branch picker (states, deleted last, add a branch) with
  the switch toast; the status bar on Today with publish, unfreeze and
  restore requests; notifications («مواعيد» / «أخرى», read on tap, an
  emergency opens its tab); the first-login alerts sheet and the
  alerts-off banner.
- `PublishBar` restore request states; `SegmentedControl` counts;
  `EmptyState` without a message; a lead above a sheet title.
- Auth on mock data: sign-in (empty fields, wrong details, session ended),
  registration, reset link (before and after sending, send again),
  pending approval, and the redirect that keeps signed-out users on these
  screens and returns them to their page after signing in (ADR 0010).
- `AppTextField` placeholder and read-only; language before sign-in
  follows the device (Arabic or English, else English).
- Lucide icons through `AppIcons` (ADR 0007); one name per canvas icon.
- Tab switch motion: the old tab fades out in 90 ms, the new one fades in
  and grows from 0.97 in 210 ms; instant with reduced motion.
- Headers from the canvas: `AppHeader` (branch, date, unread bell),
  `NestedHeader` (back, title, subtitle), `AuthTop` (back, language switch,
  text logo until D-009) and `HeaderLayout` (body rises 24 over the header).
- The 12 patterns: `AppButton` (7 variants, 3 sizes, disabled with a
  reason), `AppTextField` (required, optional, error, password eye N-06),
  `SegmentedControl`, `StatusBadge`, `GroupedCard` + `AppointmentRow`,
  `showAppSheet`, `showConfirmSheet`, `AppToast`, `EmptyState`, skeletons,
  `AcknowledgementCheck`. Canvas/plan conflicts in ADR 0008.
- `PublishBar` with the 11 branch states and the plan §8 order (an unfreeze
  request shows over plain "frozen"); an outlined button variant for it.
- `WeekTimes`: a switch per day and the day's times as chips (tap to edit,
  × to delete, "+ Add time"), with the canvas count wording.
- `DayProgress`: done/total ring, what is left, "Continue"; "+1" on each
  completion, a tick and one pulse when the day is done; still with
  reduced motion.
- Component gallery (`flutter run -t test/gallery/main_gallery.dart`) and
  alchemist goldens for every section in Arabic and English (ADR 0009).
- Phase 1 foundations: strict lints, approved packages, `env/mock.json`,
  CI workflow, lefthook config, PR template.
- Core: `Result`/`guard`, sealed `Failure` with mapper and texts from the
  canvas, `AppConfig`, Kuwait `Clock`, `AppFormat` (Eastern Arabic digits in
  Arabic, 12-hour times, LTR phones), `LoadStatus`, logger.
- Design system from the clinic plan: palette, semantic colours, eight Cairo
  type tokens, spacing, radii, sizes, motion, light theme. Cairo bundled with
  its OFL licence.
- Four-tab shell (Today, Schedule, Emergency, More) on a `StatefulShellRoute`,
  with the canvas tab bar and its icons.
- Tests: architecture, localization, DI, guard, clock, format, shell layouts
  in ar/en × 320/390/430 dp × 100%/130% text.
- Docs: CLAUDE.md, STATUS, ARCHITECTURE, PLAYBOOK, ADRs 0001–0006.

### Changed
- The appointment and cancel sheets take an `AppointmentActions` (Today
  or Schedule). Today and Schedule share one mock store; closed starts
  moved to `assets/mock/schedule.json`.
- Opening a sheet hides the current toast, which covered its buttons.
- Relative times moved to `core/text/relative_time.dart`, shared by
  notifications and Today (keys `time_*`).
- The saved-changes bar uses the SRS wording «ما انتشرت».
- App display name is "URCLINIC Clinic" on Android and iOS.
- Version reset to 0.1.0.

### Fixed
- Arabic phone numbers kept their digit groups in order (they swapped
  inside the left-to-right isolate).
- Header and tab badge counts show Arabic digits in Arabic (plan §10).

### Moved
- The phase 0 prototype to `prototype/` as reference only (not compiled).

### Removed
- The hand-drawn tab icon painter (replaced by Lucide).
- The Flutter template counter app and its test.
