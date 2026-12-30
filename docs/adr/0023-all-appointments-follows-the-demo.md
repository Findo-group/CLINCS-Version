# 0023 — All appointments follows the demo's website page

Date: 2026-12-30 · Status: accepted (owner decision)

## Context
The demo's «كل المواعيد» is the clinic website's «المواعيد» page
(`clinics.js`), opened inside `clinicsapp.html`. It replaces the matching
rows of [ADR 0015](0015-more-patients-all-appointments.md), which made the
page read only.

## Decisions
| Topic | Built |
|---|---|
| Tapping a booking (table or range) | The appointment sheet, with attendance once it has started and cancel while it is still to come |
| Tapping a free start | «حجز بالتلفون», only on a published branch (R44) |
| Tapping a phone booking or a closed start | Its sheet, with «فتح الوقت» |
| Several bookings at one start | One box «N حجوزات», «الحجوزات: n من c», that opens the list |
| A weekly time covered by leave | «إجازة» |
| Hint over the table | The demo's text, small |
| Empty states | The demo's texts; a branch with no doctors says so |
| «إلى» before «من» | The calendar starts at «من»; a later «من» takes «إلى» with it |

## Kept from the app (owner)
«فات», the nine-item colour key, no «مواعيد انحجزت جديد» card, no «اليوم»
button, the date above the filters, and phone bookings in the range.

## Consequences
- The phone booking sheet takes `PhoneBookingActions`, and the appointment
  sheet shows attendance for an `AttendanceMarker`, so both serve this page
  and their own.
- No new request: every change goes through the existing repositories.
