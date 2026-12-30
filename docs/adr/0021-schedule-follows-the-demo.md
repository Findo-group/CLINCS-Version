# 0021 — Schedule and phone booking follow the demo

Date: 2026-12-30 · Status: accepted (owner: the demo is the reference)

## Context
The owner chose the approved demo (`clinicsapp.html`) as the reference for
the clinic app (`docs/DEMO_ALIGNMENT_PLAN.md`). Some rows of
[ADR 0013](0013-schedule-conflicts.md) follow the canvas instead.

## Decisions (they replace the matching rows of ADR 0013)
| Topic | Before | Now (the demo) |
|---|---|---|
| Phone booking | A full page with a nested header | A bottom sheet «حجز بالتلفون», the doctor, date and time under its title; «حفظ» and «تسكير الوقت بدون حجز» |
| Phone booking errors | Toasts | A line inside the sheet (a toast would sit behind it); the success toast shows once the sheet has closed |
| Days | 14 chips with free counts and a «تاريخ ثاني» tile | 14 chips with the day's name and number; a framed field «أو اختار تاريخ (لين ٩٠ يوم)» |
| Doctor | A card with «تغيير» | A framed field «الطبيب» |
| Day card | «{times}، {free} متاح», «كل الأوقات محجوزة» | The date and a «N وقت» badge |
| Colour key | Five kinds, «متاح، اضغطه للحجز بالتلفون» | Four kinds: «متاح», «من البرنامج», «بالتلفون», «مسكّر» |
| Off day, leave day | A title and «اختار يوم ثاني أو طبيب ثاني.» | One line each: «ما في أوقات بهاليوم», «الطبيب في إجازة بهاليوم» |
| Status bar | Not on Schedule | On all four tabs |
| Appointment sheet | A lead line, a «when» card, a separate cancel sheet; cancel for any confirmed one | «موعد #N», a facts list, the medical file, the reason box inside the same sheet; cancel only for one still to come (D-027 closed) |
| Phone booking and closed time sheets | A note and a neutral button | «حجز بالتلفون» with the facts, «وقت مسكّر» with its note; «فتح الوقت» in red outline |
| Closing a time | Disabled (no backend path) | Sends the clinic site's `POST /phone-bookings` with a reason (Q-54) |

## Kept on purpose
- The date and doctor lists open as bottom sheets, not inline (D-098).
- «غير مؤكّد» tiles and their line (D-099); one tile per start (D-100).
- The Civil ID field and the disabled «تسكير الوقت بدون حجز»: the backend
  still requires the first and offers no way to do the second (gates ب١ and
  ب٢, `test/api_contract/schedule_contract_test.dart`).

## Consequences
- The route `phone-booking` is gone; `showPhoneBooking` opens the sheet from
  the Schedule page and takes the `ScheduleCubit` explicitly.
- `PhoneBookingPage` is now `PhoneBookingForm`, in `widgets/`.
