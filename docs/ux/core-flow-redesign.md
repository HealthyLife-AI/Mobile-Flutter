# Patient app — core-flow UX audit and redesign (Phase 1: design only)

Scope: the logging loop of the patient app (home → today plan → + sheet → meal
details → off-plan search → quantity → confirmation → progress → measurements).
Base: `main` at `097a533`. **Nothing in `lib/` has changed.** This branch holds
only this document, the before/after pictures, and test-only preview widgets.

- Before pictures: `docs/ux/img/before/` (the real screens, rendered by the app's own test harness).
- After pictures: `docs/ux/img/after/` (design previews: `test/ux_design/ux_preview.dart`, **not wired into the app**).
- Naming: `<NN>_<screen>_<ar|en>_<360x800|412x915>.png`. Arabic RTL first, then English. 40 before + 36 after.
  Screens: 01 home · 02 today plan · 03 log sheet · 04 meal details · 05 off-plan search · 06 quantity · 07 success · 08 progress · 09 measurements.
  (Before also has `03b_log_sheet_lunch`; the before set has no "after" twin for it because the sheet no longer has a second state.)
- Regenerate: `flutter test --run-skipped --tags golden --update-goldens test/ux_design/before_goldens_test.dart` (and `ux_goldens_test.dart`).

Brand colours and the existing theme files (`app_colors.dart`, `app_text_styles.dart`, `app_radius.dart`) are kept. Previews use the real tokens.

---

## 1. B — the two data questions (verified, nothing changed)

I reproduced both with the real API (backend `main`, MySQL, full seeded catalogue), then fed the JSON through the app's own `MealPlanDto` into `MealDetailScreen`.

**B1 — "شيش طاووق" shows the same 270 g / 446 kcal as "كبسة دجاج". Not a UI bug.**
- Catalogue per 100 g: chicken kabsa **165 kcal** (P10 C18 F6); shish tawook **165 kcal** (P25 C2 F6).
- The AI-draft rule asks for alternatives "with quantities chosen so their calories are close to the item they replace". Two dishes with equal kcal/100 g therefore come out with equal grams.
- The API returns 445.5 kcal for both; the screen shows 446 for both. The mapping is faithful.
- The real UX problem: the two rows look like a duplicated bug because the only thing that differs (macros) is invisible until you select. **Design answer:** every alternative shows its difference from the planned item as chips (`+41 غ بروتين · −44 غ كربوهيدرات`). See `04_meal_details`.

**B2 — carbs 16 g for a meal containing chicken kabsa. Not reproducible.**
- Kabsa 270 g from the API: P 27, **C 48.6**, F **16.2**. The app shows P27 / carbs 49 / fat **16**. After picking the alternative: P68 / carbs 5 / fat 16.
- "16" appears only as **fat**. Likely causes if the founder saw "carbs 16": the production catalogue row for kabsa differs from the seed, or the fat box was misread (in RTL the three boxes read right-to-left).
- Production check (read-only, run by a human):
  ```sql
  SELECT mi.id, f.name_ar, mi.quantity_grams, f.carbs_g_per_100g, f.protein_g_per_100g, f.fat_g_per_100g
  FROM meal_items mi JOIN foods f ON f.id = mi.food_id
  WHERE f.name_ar LIKE 'كبسة%';
  ```
  If `carbs_g_per_100g` is ≈ 6 there, the catalogue row is wrong (data fix, not code).
- Side findings: `PlanItem.quantityGrams` is an `int`, so 60.5 g is shown as 61 (already known as MO-01). Catalogue macros are hand-compiled estimates.

---

## 2. The problem in one paragraph

A patient who ate the planned lunch has to choose between five different doors, each with its own layout and wording, and the alternative choice is a checkbox in one place and a radio in another. The screen that holds the choice opens with an explainer and a big calorie card, so the choice and the log button sit below the fold. Off-plan food then asks for one number through three controls. Success is a snackbar for plan meals and a full page for off-plan meals. Copy is long and abstract and uses a past-tense verb on a button.

## 3. Unified logging model

**One unit: the *meal card*.** Same widget on Home, Today plan and the + sheet. Three states:

| State | Look | Actions |
|---|---|---|
| next | filled **سجّل** (the one primary action on the screen) | **سجّل** = as planned · **بدّل** if the meal has alternatives |
| later | tonal **سجّل** (still one tap, de-emphasised) | same |
| logged | tinted card, check, time | **تراجع** |

**One host for choices: the meal sheet** (today's meal-details screen, restructured). Radio rows, one choice per group, original tagged **من خطتك**. Nothing else in the app lets you pick alternatives (the + sheet's checkboxes and "تبديل إلى" go away).

**One way to log off-plan food:** search → quantity → the same confirmation card.

**Targets**
- Plan meal as planned: **1 tap** from Home (`سجّل`). Was 2–3 (card → details → scroll → button).
- Plan meal with an alternative: **3 taps** (`بدّل` → tap the alternative → `سجّل الغداء`).
- Off-plan food: open search (1) → tap food (2) → pick amount via chip or stepper (3) → `سجّل` (4). Recent foods make the common case 3.

### Flow map (before → after)

```
BEFORE                                         AFTER
Home card  ──"أكلتها"──────────────┐           Home card ──سجّل (1 tap)──────────┐
Home card  ──"التفاصيل والبدائل"──► Details    Home card ──بدّل──► Meal sheet ─────┤
Today plan ──"سجّلت هذه الوجبة"────┤           Today plan ──same card────────────┤──► Confirmation card
+ sheet    ──tabs/checkboxes/"تبديل إلى"┤      + sheet ──same card / "شيء آخر"──┐   │   (undo, day progress)
Details    ──scroll──"سجّل..."─────┤               │                           │   │
Off-plan   ──search──qty(3 controls)┴─► Success   └─► Off-plan search ─► Quantity ─┘
              (full-screen page)                       (1 control + chips)
Plan meal confirm = snackbar | off-plan = full page    One confirmation for both
```

Entry points mapped: home card → card; today plan → card; + sheet (opened from the shell, home, daily log, success, push and notifications) → sheet v2 using the same card; meal details (pushed from home, daily log, weekly plan, the sheet) → meal sheet; off-plan search/quantity → unchanged route, simplified UI.

## 4. Per-screen decisions

| Screen | Change | Picture |
|---|---|---|
| Home | Greeting row: first name only (no truncation), date, bell. One compact day summary (kcal, bar, `1 من 4`) replaces the dark hero. **Next meal card is the single primary action**; later meals use the tonal state. `شيء آخر خارج الخطة` row. Weekly-plan link moves to the Plan tab. | `01_home` |
| Today plan | Week strip kept. One row of four macro stats (no cards inside cards). Same meal card; logged meals collapse to a one-line state. `بديل متاح` chips replaced by the `بدّل` button. | `02_today_plan` |
| + sheet | Title **ماذا أكلت؟**; unlogged meals as the same card; `شيء آخر خارج الخطة`. No tabs, no checkboxes. | `03_log_sheet` |
| Meal details | **Choice first**, then "served with". Radio rows; selection is instant. Differences shown as chips. **Sticky bottom bar**: live totals line + `سجّل الغداء`. Explainer card and big calorie card removed (see §7: first-run tip). | `04_meal_details` |
| Off-plan search | One short hint instead of the reassurance banner; recent foods first; category chips; request-a-food link as a quiet footer row. | `05_offplan_search` |
| Quantity | **One** control: large stepper (step 10 g, tap to type) plus quick chips 50/100/150/200. Live kcal and macros. Sticky `سجّل · 247 سعرة`. Slider and estimate-hint card removed. | `06_quantity` |
| Confirmation | Compact card over the screen you came from: check, what was logged, `776 من 1,850 سعرة` with bar, `تراجع` / `تم`. Replaces both the snackbar and the full-screen page. | `07_success` |
| Progress | One **weight hero** with a single primary `سجّل وزنك`, chart, two stat cards. The nutritionist header card goes. | `08_progress` |
| Measurements | History only (grouped by month, delta per row). No entry point of its own. | `09_measurements` |

### Weight entry: from 6 doors to 3
Today: `progress_screen`, `measurements_screen`, `first_measurement_screen`, `measurement_schedule_card` (home), deep link (`push_navigation`), and `OnboardingMeasurementsScreen`. After: the **Progress hero button**, the **home due-reminder** (same screen), and **first-run**. History screen has none. The deep link opens the same entry screen.

### Onboarding: from 6 screens to ~3 (described, not drawn)
Now: login → consent → measurements → health → notifications → home (+ first-measurement in Progress). Proposal: login → **consent (unchanged, legal)** → **one screen: weight + allergies/conditions** → home. The notification permission is requested **after the first logged meal** with a one-line reason. Needs your decision: it touches the consent flow and what is mandatory.

## 5. Visual system

| Topic | Now | Proposed |
|---|---|---|
| Hierarchy | several equal-weight buttons per card | **one filled primary action per screen**; everything else tonal or text |
| Type scale (Cairo) | 11–13 px caption/secondary widely used | display 32/800 · title 22/700 · section 18/700 · body 16/500 · secondary 14/400 · **caption ≥13** · badge 12/600 |
| Spacing | mixed | 4-pt grid; gutter 16; card padding 16; section gap 24 |
| Radii | card 16, button 14, sheet 24 | card 20, tile 14, button 16, sheet 28 |
| Surfaces | border on every card, cards inside cards | **flat cards with a soft shadow, no border**; one nesting level; a border **only** for the selected state |
| Food visual | one generic icon on a beige tile | `FoodTile`: 48 px rounded tile, tint + rounded icon per category |
| Header | truncated full name | first name only, date below |

**Food visual system — no API change.** The API already sends `shopping_section` and `FoodDto._categoryFor` already maps it; today it is only used for a coarse icon. Mapping: produce `eco` (green) · meat_poultry_fish `kebab_dining` (orange) · dairy_eggs `egg_alt` (blue) · grains_starches `rice_bowl` (amber) · legumes_nuts `grain` (purple) · oils_spices `water_drop` (pink) · other `restaurant` (teal). Tints reuse existing accent tokens. Real illustrations are a later, optional item.

## 6. Fix A — selection animation (goes in the first PR of Phase 2)

Cause (`meal_detail_screen.dart`, `_RadioMark`): the old check fades out while the new one fades in (`AnimatedSwitcher` 380 ms, elastic) and the circle fills over 250 ms (`AnimatedContainer`), so two rows in a single-choice group briefly look selected. A 650 ms ripple ring grows 28→44 px with `Clip.none`, so it escapes the card.

Fix: switch state **instantly** (no `AnimatedContainer`/`AnimatedSwitcher`), delete the ring, and give tap feedback with an `InkWell`/`Material` splash **clipped to the card**. Test: tap the alternative, `pump()` one frame, assert exactly one selected mark in the group and no `Clip.none` overflow.

## 7. Copy pass — every string changed (old → new)

Principles: short, plain Arabic; imperative on buttons (سجّل / بدّل); no jargon; no past tense on a button. ARB keys in `lib/l10n/app_ar.arb` / `app_en.arb`; both languages change together.

### Core loop
| Key | Old (AR) | New (AR) | Old (EN) | New (EN) |
|---|---|---|---|---|
| `mealAte` | أكلتها | سجّل | I ate it | Log |
| `mealCardLogNow` | سجّل هذه الوجبة الآن | سجّل | Log this meal now | Log |
| `todayPlanLogMeal` | سجّلت هذه الوجبة | سجّل | I had this meal | Log |
| `mealDetailLoggedNow` | سجّلت هذه الوجبة الآن | سجّل {meal} | I logged this meal now | Log {meal} |
| `mealDetailsAndSwaps` | التفاصيل والبدائل | بدّل | Details & swaps | Swap |
| `homeAlternativeAvailable`, `todayPlanAltAvailable` | بديل متاح | removed (the `بدّل` button says it) | Swap available | removed |
| `mealDetailOriginalItem` | الصنف المجدول الأصلي | من خطتك | Original scheduled item | Your plan |
| `mealDetailSmartSwap` | مرونة الاستبدال الذكي | removed | Smart swap flexibility | removed |
| `mealDetailSwapNote` | اختر البديل إذا لم يتوفر الصنف الأصلي، والبديل يستبدل الصنف ولا يُضاف إليه لتحقيق التوازن التغذوي الدقيق. | first-run tip only: البديل يحلّ محل الأصلي. | Choose an alternative if … for precise nutritional balance. | First-run tip only: An alternative replaces the original. |
| `mealDetailChooseOne` | اختر صنفاً واحداً | removed (radios say it) | Choose one item | removed |
| `mealDetailIngredients` | مكونات الوجبة والبدائل | اختر طبقك الرئيسي / معها | Meal ingredients & alternatives | Pick your main / Served with |
| `mealDetailItemsCount` | {count} أصناف غذائية | removed | {count} food items | removed |
| `mealDetailTotalCalories` | سعرات الوجبة | {kcal} سعرة (in the bar) | Meal calories | {kcal} kcal |
| `mealDetailApprovedBy` | وجبة ضمن خطة أخصائي التغذية {name} | removed | A meal in {name}'s plan | removed |
| `mealDetailFromPlan` | من خطة أخصائي التغذية | removed | From your nutritionist's plan | removed |
| `mealDetailCurrentMeal` | الوجبة الحالية • {time} | {time} | Current meal • {time} | {time} |
| `mealDetailTitle` | تفاصيل الوجبة | {meal} | Meal details | {meal} |
| `mealDetailUpdateNote` | سيتم تحديث سجل اليوم ونسبة التزامك فوراً | removed | Today's log and your adherence will update instantly | removed |
| `mealDetailNoAlternative` | صنف أساسي بدون بديل | removed | Core item, no alternative | removed |
| `mealCardNextCurrent` | الوجبة القادمة / الحالية | التالي | Next / current meal | Up next |
| `mealCardScheduledLater` | مجدولة لاحقاً | لاحقاً | Scheduled for later | Later |
| `mealCardLogged` | تم تسجيل الوجبة | سُجّلت {time} | Meal logged | Logged {time} |
| `homeGreeting` | مرحباً {name} 👋 | مساء الخير، {firstName} | Hello {name} 👋 | Good afternoon, {firstName} (time-of-day variants) |
| `homeAdherenceToday` | الالتزام اليوم | {n} من {m} وجبات | Today's adherence | {n} of {m} meals |
| `homeTodayMeals` | وجبات اليوم | removed (Up next / Later) | Today's meals | removed |
| `homeWeeklyPlanLink` | الخطة الأسبوعية | moves to Plan tab | Weekly plan | moves to Plan tab |
| `homeHydrationTip` | شرب كوبين من الماء قبل الوجبة قد يساعد على الشعور بالشبع، والاستمرار على الخطة خطوة بعد خطوة. | اشرب كوبين من الماء قبل الوجبة. | Drinking two glasses of water before a meal may help you feel full… | Drink two glasses of water before a meal. |
| `homeOnlineTapPreview` | متصل — اضغط لمعاينة وضع عدم الاتصال | dev/QA only, hidden in release | Online — tap to preview offline mode | hidden in release |
| `todayPlanKcalToday` | سعرة حرارية اليوم | سعرة | kcal today | kcal |
| `todayPlanLoggedAt` | تم التسجيل {time} | سُجّلت {time} | Logged {time} | Logged {time} |
| `todayPlanDeleteLog` | حذف التسجيل | تراجع | Delete this log | Undo |

### + sheet
| Key | Old (AR) | New (AR) | Old (EN) | New (EN) |
|---|---|---|---|---|
| `logMealTitle` | تسجيل وجبة | ماذا أكلت؟ | Log a meal | What did you eat? |
| `logSheetChangeMeal` | تغيير الوجبة | removed (tabs gone) | Change meal | removed |
| `logSheetSwapTo` | تبديل إلى: {food} | removed (swap lives in the meal sheet) | Swap to: {food} | removed |
| `logSheetUncheckHint` | أزل علامة ما لم تأكله، أو اختر بديلاً. | removed (no checkboxes) | Untick what you didn't eat… | removed |
| `logSheetLogMeal` | تسجيل {meal} · {kcal} سعرة | سجّل {meal} | Log {meal} · {kcal} kcal | Log {meal} |
| `foodSearchAteOffPlan` | أكلت شيئاً خارج الخطة | شيء آخر خارج الخطة | I ate off-plan | Something else, off-plan |

### Off-plan search and quantity
| Key | Old (AR) | New (AR) | Old (EN) | New (EN) |
|---|---|---|---|---|
| search title (`foodSearchAteOffPlan`) | أكلت شيئاً خارج الخطة | أكلت شيئاً آخر | I ate off-plan | Add something else |
| `foodSearchNoWorries` | لا داعي للقلق، نحن معك | removed | Don't worry, we're here | removed |
| `foodSearchSafeFollowUp` | متابعة آمنة | removed | Safe follow-up | removed |
| `foodSearchHonestLogging` | تسجيل كل ما تناولته بصدق يمكّن أخصائي التغذية… | removed | Logging everything you eat honestly helps… | removed |
| `foodSearchHint` | ابحث بالاسم العربي أو الإنجليزي | ابحث عن طعام | Search by Arabic or English name | Search foods |
| `foodSearchResultsTitle` | النتائج | أكلتها مؤخراً (empty) / النتائج | Results | Recent / Results |
| `foodSearchNotFound` | لم تجد ما تبحث عنه؟ | لم تجد الطعام؟ اطلب إضافته | Can't find what you're looking for? | Can't find it? Request it |
| `foodSearchSpecialistWaiting` | أخصائي التغذية {name} بانتظارك | removed | Your nutritionist {name} is waiting | removed |
| `foodSearchSendItemNote` | يمكنك إرسال اسم الصنف أو صورته لأخصائي التغذية ليضيفه… | أرسل اسم الطعام أو صورته. | You can send the item's name or photo… | Send the food's name or photo. |
| `foodSearchRequestViaWhatsApp` | طلب إضافة صنف جديد عبر واتساب | أرسل عبر واتساب | Request a new item via WhatsApp | Send on WhatsApp |
| `foodSearchManualEstimate` | تقدير السعرات يدوياً (سريع) | أدخل السعرات يدوياً | Estimate calories manually (quick) | Enter calories yourself |
| `foodSearchFilterFruitVeg` / `CarbsGrains` / `Proteins` | فواكه وخضار / نشويات وحبوب / بروتينات | فواكه / نشويات / بروتين | Fruits & vegetables / Starches & grains / Proteins | Fruit / Grains / Protein |
| `quantityCommonAmounts` | كميات شائعة وسريعة: | removed (chips unlabeled) | Common quick amounts: | removed |
| `quantityOneTap` | اختر بلمسة واحدة | removed | Pick with one tap | removed |
| `quantityFineSlider` | شريط الضبط الدقيق | removed (slider gone) | Fine-adjustment slider | removed |
| `quantityEstimateHint` / `quantityEstimateBody` | تلميح للمساعدة في التقدير … تفاحة متوسطة… | removed | A hint to help you estimate … | removed |
| `quantityReassuring` / `quantityFlexibility` | نهج مطمئن وصحي / المرونة في التسجيل هي أساس استمرارية العادات الصحية | removed | A reassuring, healthy approach / … | removed |
| `quantityGramsUnit` | غرام (g) | غ | grams (g) | g |
| `quantityKcalPerGrams` | {kcal} سعرة حرارية لكل {grams} غرام | {kcal} سعرة / {grams} غ | {kcal} kcal per {grams} g | {kcal} kcal / {grams} g |
| `quantityRange` | المدى المتاح: {min} غرام حتى {max} غرام | removed (stepper clamps silently) | Available range: … | removed |
| `quantityCalculatedNote` | القيمة محسوبة وتُضاف إلى سجل اليوم. | removed | The value is calculated and added… | removed |
| `quantityConfirm` | تأكيد الكمية وتسجيل الطعام | سجّل · {kcal} سعرة | Confirm amount & log food | Log · {kcal} kcal |
| quantity title (reuses `foodSearchAteOffPlan`) | أكلت شيئاً خارج الخطة | كم أكلت؟ | I ate off-plan | How much? |

### Confirmation
| Key | Old (AR) | New (AR) | Old (EN) | New (EN) |
|---|---|---|---|---|
| `mealLoggedTitle` | تم تسجيل الوجبة بنجاح | تم تسجيل {meal} | Meal logged successfully | {meal} logged |
| `mealLoggedSnack` | تم تسجيل {meal} | (same card) | {meal} logged | (same card) |
| `mealLoggedBody` | تم تحديث سجل اليوم. | removed | Today's log has been updated. | removed |
| `mealLoggedInstantUpdate` | تحديث فوري | removed | Instant update | removed |
| `mealLoggedYourMeal` / `mealLoggedFromPlan` | وجبتك المسجلة / وجبة من خطتك الغذائية | removed | Your logged meal / Meal from your meal plan | removed |
| `mealLoggedDailyAdherence` | الالتزام بالوجبات اليومية | {n} من {m} سعرة | Daily meal adherence | {n} of {m} kcal |
| `mealLoggedSummary` | سجّلت {logged} من {planned} ({percent}٪) | {logged} من {planned} وجبات | You logged {logged} of {planned} ({percent}%) | {logged} of {planned} meals |
| `mealLoggedGoToPlan` | الانتقال فوراً لخطتي اليومية | تم | Go straight to my daily plan | Done |
| `mealLoggedLogAnother` | تسجيل وجبة أخرى | removed (the + button is one tap away) | Log another meal | removed |
| `mealLoggedRedirecting` | جارٍ نقلك تلقائياً لخطتي اليومية... | removed (no redirect) | Taking you to your daily plan automatically... | removed |
| undo | — | تراجع | — | Undo |

### Progress and measurements
| Key | Old (AR) | New (AR) | Old (EN) | New (EN) |
|---|---|---|---|---|
| `progressTitle` | متابعة التقدم والتقييم | التقدم | Progress tracking & evaluation | Progress |
| `progressAndMeasurements` | التقدّم والقياسات | التقدم | Progress | Progress |
| `progressActiveFile` / `progressLiveSync` | ملف نشط / متزامن مع العيادة | removed | Active file / Synced with the clinic | removed |
| `progressCurrentWeight` | الوزن الحالي المسجل | وزنك الآن | Current recorded weight | Your weight |
| `progressLogWeightToday` | تسجيل وزن جديد اليوم | سجّل وزنك | Log a new weight today | Log your weight |
| `progressWeightTrend` | مسار الوزن | الوزن | Weight trend | Weight |
| `progressClinicVsHome` | مقارنة بين قياس العيادة والمنزل | العيادة والمنزل | Clinic vs. home measurements | Clinic vs home |
| `progressVitalCircumference` | محيط القياسات الحيوية | قياسات الجسم | Body measurements | Body measurements |
| `progressLatestReview` | آخر تقييم من أخصائي التغذية | آخر ملاحظة من أخصائيك | Latest review from your nutritionist | Latest note from your nutritionist |
| `progressNextWeekGuidance` | توجيهات الأسبوع القادم | أسبوعك القادم | Next week's guidance | Next week |
| `measurementsTitle` | الوزن ومحيط الجسم | سجل الوزن | Weight & body measurements | Weight history |
| `measurementsTrend` | مسار التغيير | التغيّر | Change over time | Change |
| `measurementsSmoothStable` / `measurementsSteady` / `measurementsOngoingStep` | انسيابي ومستقر / ثابت ومستقر / خطوة مستمرة | removed (decorative) | Smooth and stable / Steady and stable / Steady progress | removed |
| `measurementsSyncNote` | بياناتك متزامنة مع قياسات العيادة وسجلك الشخصي. | removed | Your data is synced with the clinic… | removed |
| `measurementsLoggingCommitment` | الالتزام بالتسجيل | removed | Logging consistency | removed |
| `measurementsRegularNote` | التسجيل المنتظم يساعد أخصائي التغذية على متابعة نمطك… | removed | Logging regularly helps your nutritionist… | removed |
| `measurementsLogDaily` | سجّل قياساتك اليومية | removed (entry lives on Progress) | Log your daily measurements | removed |
| `measurementEntryTitle` | تفاصيل القياس | قياس جديد | Measurement details | New measurement |
| `measurementEntrySave` | حفظ القياسات | احفظ | Save measurements | Save |
| `measurementEntryCancel` | إلغاء والعودة للتقدّم | إلغاء | Cancel and return to progress | Cancel |
| `measurementEntryDate` | تاريخ تسجيل القياس | التاريخ | Measurement date | Date |
| `measurementEntrySuggestedTime` | توقيت التسجيل المقترح: صباحاً قبل الإفطار | الأفضل: صباحاً قبل الفطور | Suggested time to log: in the morning before breakfast | Best: morning, before breakfast |

### Jargon named in the brief
| Key | Old (AR) | New (AR) | Old (EN) | New (EN) |
|---|---|---|---|---|
| `healthRecordCurrentGoal` | الهدف الصحي الاستراتيجي الحالي | هدفك الآن | Current strategic health goal | Your goal |
| `aboutSessionAccountTitle` | منطقة الجلسة والحساب | حسابك | Session & account | Your account |
| `languageEffectTitle` | تأثير التغيير على تجربة الاستخدام | ماذا يتغير؟ | How the change affects your experience | What changes? |
| `languageEffectBody` | عند تغيير اللغة، سيتم تحديث اتجاه واجهة التطبيق بالكامل تلقائياً (RTL …) لضمان تجربة تصفح طبيعية ومريحة. | تتغير لغة التطبيق واتجاهه. | When you change the language, the whole app's layout direction updates automatically… | The app's language and direction change. |

**Scope note.** This table lists every core-loop string I propose to change (≈90 keys incl. removals). A project-wide sweep of the remaining ~265 ARB strings (settings, health record, notifications) is PR 9 below; I will post that table before that PR. Removed keys are deleted from both ARB files (and `l10n` is regenerated), not left dead.

## 8. API changes and cost

**API: none.** All changes are response-field-neutral and request-neutral. The app keeps working with the installed API and the installed app keeps working with this API.
- Macro deltas for alternatives: computed client-side from the plan items already returned.
- Food tile category: already in `shopping_section`.
- Recent foods: from the local log (client-side). A server "recent foods" endpoint would be optional, size S, and is **not** required.
- Decimal grams (MO-01): app-side only (`quantityGrams` int → num), but changes the cached plan model; flagged M, optional.

| # | Change | Cost |
|---|---|---|
| 1 | Fix A: instant selection, no ring, clipped ink | **S** |
| 2 | Tokens (type scale, radii), `FoodTile` + category map | **M** |
| 3 | Unified `MealLogCard` on Home + Today plan; 1-tap log; copy | **M** |
| 4 | Meal sheet: choice first, sticky totals bar, macro deltas, explainer out | **M** |
| 5 | One confirmation card (replaces snackbar + full-screen success), undo kept | **M** |
| 6 | + sheet v2 (no tabs/checkboxes) | **M** |
| 7 | Off-plan search + quantity (one control + chips), recent foods | **M** |
| 8 | Home header + day summary | **S** |
| 9 | Progress hero + measurements history-only + weight-entry consolidation + remaining copy sweep | **M** |
| 10 | Onboarding 6 → ~3 screens (decision needed) | **M–L** |
| 11 | Real food illustrations | **L**, optional |

## 9. Phase 2 plan (after your approval) — small PRs, core loop first
Each PR: base `main`; ≤ ~200 lines; widget tests; updated goldens; offline queue, force-update and undo behaviour untouched (their tests keep running unchanged); `flutter analyze` clean; CI green.

1. **PR 1 — Fix A** (S). Failing test first.
2. PR 2 — tokens + `FoodTile`.
3. PR 3 — `MealLogCard` on Home + Today plan, 1-tap log.
4. PR 4 — Meal sheet (choice first, sticky bar, deltas).
5. PR 5 — Confirmation card.
6. PR 6 — + sheet v2.
7. PR 7 — Off-plan search + quantity.
8. PR 8 — Home header/summary.
9. PR 9 — Progress/measurements + copy sweep.
10. PR 10 — Onboarding (only if approved).

Each PR body will carry the old → new strings it touches, the before/after goldens, and "needs a new app build: yes" (UI only; no backend deploy needed).

## 10. Decisions I need from you
1. Approve the unified model (meal card + one meal sheet + one confirmation card)?
2. Onboarding 6 → ~3: yes / no / later? (touches the consent flow's neighbours.)
3. Confirmation card instead of the full-screen success page: OK? (The undo window stays 6 s.)
4. Run the B2 production query and tell me the kabsa `carbs_g_per_100g`.
5. First name only in the greeting: the app has the full name only; I would take the first word. Acceptable, or should the nutritionist's profile supply a display name?

## 11. Limits of these previews
They are drawn with the real brand tokens and Cairo but are static widgets, not the app's screens: no interaction, demo data only (no patient names), and spacing may shift by a few pixels in the real build. English is a straight translation, not yet reviewed by a native editor. Nothing here is tested on a device.
