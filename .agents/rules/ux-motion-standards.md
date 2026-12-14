---
trigger: model_decision
description: Apply when designing, building, or reviewing Flutter UI, animations, scrolling, loading states, forms, or navigation in AgriFlow Admin & Manager Mobile.
---

# AgriFlow UX & Motion Standards

Curated UX laws and motion rules tailored for the **AgriFlow Admin & Manager Flutter App**.

---

## 1. Core UX Principles (How They Apply to AgriFlow)

| Principle | AgriFlow Application |
|---|---|
| **Doherty Threshold (< 400ms)** | Give instant tap/ripple feedback (`AppCard`, `SquircleIconButton`) and optimistic or skeleton states (`AppSkeleton`) so screens feel responsive within 400ms. |
| **Spinner Delay** | Use `DelayedLoadingView` (250ms delay) for short async actions so fast responses never flash a spinner. |
| **Fitts's Law** | Keep touch targets ≥ 48×48dp (`kMinTouchTargetSize` in `SquircleIconButton`). Place primary actions in thumb-friendly bottom sheets/areas. |
| **Hick's Law** | Limit bottom navigation to 4–5 core tabs (`CustomTabbar`); move secondary modules into `CustomDrawer`. |
| **Jakob's Law** | Follow standard Material 3 / mobile ERP patterns (pull-to-refresh, bottom sheets with `SheetDragHandle`, search + filter chips at top). |
| **Common Region & Proximity** | Group related fields/metrics inside `AppCard` with 1px `AppColors.line` borders and tight internal spacing. |
| **Recognition Over Recall** | Use dropdowns, status pills (`StatusPill`), and pre-filled defaults instead of requiring users to remember IDs or codes. |
| **Poka-Yoke & Feedforward** | Enforce `business_form_validation.dart` inline before submit, and require confirmation dialogs before irreversible financial/KYC actions (payouts, grain sale approval, bank changes). |
| **Postel's Law** | Accept flexible user input (trimmed whitespace, phone formats, decimal inputs) and normalize/format output strictly to match FastAPI OpenAPI contracts. |
| **Sticky Headers** | Pin search bars, filter chips, or section headers (`SliverPersistentHeader` / `PinnedHeaderSliver`) in long lists (Farmers, Grain Sales, Audit Logs). |
| **Tesler's Law** | Absorb calculation complexity (net weight, wastage, total payout, capacity math) in the app/backend rather than making managers compute it manually. |
| **Goal Gradient** | Show clear multi-step progress on onboarding, farm visits, and grain sale review/payout stages. |
| **Spatial Model & Object Constancy** | Maintain consistent tab order, card layouts, and `Hero`/shared-element transitions when drilling from list cards into detail views. |
| **Signifiers & Aesthetic Usability** | Use clear chevrons, ripples, and consistent `AppColors` / `AppTypography` hierarchy so interactive elements are unmistakable. |

### Principles to Scope Carefully or Avoid
- **Scroll Snap:** Use **only** for horizontal carousels, KPI strips, or date/slot pickers — **never** on long vertical ERP lists (Farmers, Transactions, Audit Logs) where free-flowing fling scrolling is faster.
- **Hover Delay:** Skip on mobile touch UIs; only relevant if targeting desktop/web pointer interactions.
- **Labor Illusion:** Only use stepped progress for genuinely multi-step work (e.g., PDF receipt generation, bulk report export). Never add artificial delays to fast API calls.

---

## 2. Animation & Motion Rules

1. **Elastic resistance & natural Fling:** `AppScrollBehavior` in `lib/core/theme/app_theme.dart` applies `BouncingScrollPhysics` globally via `MaterialApp.scrollBehavior`.
2. **Expand the existing element, don't replace it:** Prefer `AnimatedSize` / `AnimatedContainer` / expandable `AppCard` sections over swapping widgets abruptly.
3. **Grow elements naturally:** Use `Curves.easeOutCubic` (180–260ms) so the user's eye tracks state changes without losing focus.
4. **Crossfade icons/states cleanly:** Use `AnimatedSwitcher` + subtle scale/fade (e.g., `CustomTabbar` at 180ms) instead of abrupt icon pops.
5. **Stage visual focus:** Dim background content behind bottom sheets (`bottomSheetTheme.modalBarrierColor` in `AppTheme`) and dialogs.
6. **Reveal content with directional wipes/slides:** Match `AppToast` (slide + fade) and bottom sheets (vertical slide-up).
7. **Reduce unnecessary animations for frequent actions:** Keep high-frequency transitions (tab switches, filter chips, list taps) ≤ 180ms or instant so power users (Managers/Admins) are never slowed down.
