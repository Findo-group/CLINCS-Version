# 0022 — The pages of «المزيد» choose their own branch

Date: 2026-12-30 · Status: accepted (owner request: the demo's «الفرع» bar on
every inner page, changing only the open page)

## Context
The demo's clinic pages have a «الفرع» button on top: the current branch and a
list of all of them. The app had one branch for everything (the header's), and
every page followed it.

## Decision
- Each inner page of «المزيد» (attendance, patients, all appointments,
  specialities and doctors, appointment times, clinic profile, offers,
  settings) shows a «الفرع» bar under its header. The list of «المزيد» itself
  has none and keeps its look.
- The choice belongs to the page. The header's branch, Today, Schedule and
  the other pages do not move, and leaving the page drops the choice.
- `BranchScope` (`lib/app/shell`) gives the page its own `BranchCubit`
  (`BranchCubit.forPage`) and its own data cubits. The page starts on the
  header's branch.
- What a page changes on a branch is shared: the page's `BranchCubit` tells
  the app's one at once (a publish, a request, a rename), and a page whose
  data changed makes the app's views read again, as the app does when the
  catalogue changes. A saved edit still marks the branch «تعديلات غير منشورة».
- Pages the page opens (the doctor form, the offer form, «اطلب إعلان», the
  doctors page from the profile) take the page's branch by their route data.
- The new-branch steps (doctors and times inside it) work on the one branch
  being built: no bar and the app's own cubits.

## Consequences
- The demo's bar also offers «+ إضافة فرع جديد»; the same list sheet is used.
- The page's data is not live with the header: a booking made on Today shows
  on an open page after the app's next refresh (as before for these pages
  when they were not on screen).
- `PickerField` moved to the design system and `PageTop` was added.
