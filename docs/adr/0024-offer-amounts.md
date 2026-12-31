# 0024. An offer's discount may be an amount

Date: 2026-12-31. Status: accepted (owner).

## Context
R6 forbids amounts and currency. `clinic-v1.yaml` now allows an offer's
discount in Kuwaiti dinars (`discountType: amount`).

## Decision
An offer's discount shows as sent: a percentage or an amount in KD. R6 stands
for everything else.

## Consequences
Appointments and the «العروض» page show the amount, and the offer form
writes either type.
