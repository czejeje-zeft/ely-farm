# Player Needs deterministic contract (isolated simulation module)

**Scope:** `native/player_needs_state.gd` and `native/player_needs_qa.gd` only. No production player, UI, room, inventory, water utility, simulation clock, estate layout or save file is changed. This is gameplay modeling, not individual human nutritional/health advice.

## Shared time

`SimWorldClockS0` is the sole world clock. It starts in game-local WIB and advances 10 game seconds for each real second, so one game minute is six real seconds and one game day is 2 h 24 min real time. Initialize needs with `clock.game_ms / 60000.0`. For every actual world clock tick, call `needs.consume_clock_receipt(receipt, context, canonical_ledger)`. The receipt's from/to/elapsed integer milliseconds must be contiguous and consistent; replayed nonzero receipts and backward time are rejected. A zero paused receipt does nothing. No player-side timer independently advances hunger, fatigue, hygiene or stamina.

A sleep/eat/shower request returns the action ID, duration, `end_absolute_game_minute`, and `requested_shared_game_seconds`. The world action coordinator may advance the same clock normally or, especially for sleep, use `clock.advance_game_seconds(remaining_minutes * 60)` and publish its receipt to **every** relevant farm, weather, plant, animal, utility, economy and needs system. Never call needs-only time advancement in production. A sleep request does not instantly change the clock or fatigue. The QA uses the actual S0 clock plus a sentinel subscriber, not a claim all real farm systems have integrated.

## Read-only needs UI

`stats()` returns detached dictionary snapshots; no UI mutation. `hunger`: 0 satiated / 100 hungry, derived from a gameplay satiety reserve expressed in kcal-equivalent (not stored human body energy). `fatigue`: 0 rested / 100 fatigued; awake burden accumulates per game hour and sleep reduces it. `hygiene`: 100 clean / 0 dirty. `stamina`: short-term exertion/recovery, separate from fatigue; a bounded fatigue/hunger capacity affects sprint factor and only modestly affects walking. No disease, death, forced sleep or strict medical nutrition simulation in these defaults. A long-neglect test verifies the player can still recover.

Initial satiety 1100/1400 kcal-equivalent, fatigue 5, hygiene 95, stamina 100. Idle uses 78 kcal-equivalent per game hour; walking/farm/run adjust actual effort context. Idle fatigue +5.5/h; sleeping -12.5/h; hygiene declines faster during farm work, 6-minute shower restores up to 84 points. Stamina run -11 points/game minute; rest +15/min; physical activity context comes from actual movement/tools, not input desire. All are explicit tunable simulation values.

## Resource and station ownership

The pure module receives the **same canonical mutable ledger** owned by the world resource/utility adapter. It must not instantiate a second stock copy in the live world. Ledger sections:

- `food_g`: integer grams of prepared edible ingredients; field harvest/raw paddy/egg shells are processed elsewhere before entering prepared stock. No implicit raw-to-cooked conversion or free food.
- `water_ml`: integer milliliters from named utility tanks. `stations[shower_id].flow_ml_per_min` is the actual station's configured rate (default example 7000 mL/min); 6 minutes reserves and consumes 42000 mL, not a generic stat icon.
- `stations`: entries `kind` (`table`, `shower`, `bed`), `usable`, `occupied`, `reserved_by`; shower adds `water_source` and `flow_ml_per_min`. World interaction must confirm actual actor reach and usability, then pass `actor_in_reach=true`. This is not a substitute for actual spatial collision/interactable checks.
- `action_reservations`: unique `actor_id:serial` transaction receipts. A single action holds its station and atomically removes actual available grams/mL at request. Food calories/macros are credited only on completion; canceled uneaten reservations refund once. Shower uses integer mL derived from absolute elapsed action time, cancellation refunds only unused mL. Station outage cancels safely and world time still advances. Sleep takes 30–720 game minutes and no fabricated food/water; food/hygiene etc. continue evolving while sleeping.

No action duplication, separate needs resource storage, free resource creation, or direct UI state writes. The canonical farm goods module may adapt this ledger contract through its own transaction IDs; keep one owner. Save need state and canonical ledger/clock atomically in the same estate save. `restore(snapshot, ledger, expected_clock_minute)` verifies schema, bounds, exact shared clock, reservation/station ownership, expected recipe ingredients and water receipt, action progress, and no orphan receipts; it never re-deducts a restored reservation. The clock and ledger are independently serialized by their owners. Validation failure leaves the needs model unchanged.

## Ingredient nutrition source (kcal, protein g, carbohydrate g, fat g per 100 g edible portion)

USDA SR28 (2015) / SR27 poultry values, representative prepared foods rather than user-specific dietary recommendations. Recipes are sums of these nutrient values by actual edible gram quantity. Meal duration includes simple meal preparation/consumption context, not full cooking implementation; farm kitchen processing is a separate workflow. The whole milk entry is representative milk 3.25% fat, not measured from Ely Farm cattle.

| Ingredient | kcal | protein | carb | fat | Primary USDA table |
|---|---:|---:|---:|---:|---|
| Cooked white long-grain rice, edible | 130 | 2.69 | 28.17 | 0.28 | [NDB 20045/20445](https://www.ars.usda.gov/ARSUserFiles/80400535/Data/SR/SR28/reports/sr28fg20.pdf#page=334) |
| Hard-boiled whole egg, shell excluded | 155 | 12.58 | 1.12 | 10.61 | [NDB 01129](https://www.ars.usda.gov/ARSUserFiles/80400525/Data/SR/SR28/reports/sr28fg01.pdf#page=384) |
| Roasted chicken breast meat only | 165 | 31.02 | 0 | 3.57 | [NDB 05064](https://www.ars.usda.gov/ARSUserFiles/80400525/Data/SR27/reports/sr27fg05.pdf#page=118) |
| Raw edible cabbage | 25 | 1.28 | 5.80 | 0.10 | [NDB 11109](https://www.ars.usda.gov/ARSUserFiles/80400535/Data/SR/SR28/reports/sr28fg11.pdf#page=386) |
| Canola oil | 884 | 0 | 0 | 100 | [NDB 04582](https://www.ars.usda.gov/ARSUserFiles/80400535/Data/SR/SR28/reports/sr28fg04.pdf#page=184) |
| Baked sweet potato flesh | 90 | 2.01 | 20.71 | 0.15 | [NDB 11508](https://www.ars.usda.gov/ARSUserFiles/80400535/Data/SR/SR28/reports/sr28fg11.pdf#page=2013) |
| Whole milk 3.25% | 61 | 3.15 | 4.80 | 3.25 | [NDB 01077](https://www.ars.usda.gov/ARSUserFiles/80400525/Data/SR/SR28/reports/sr28fg01.pdf#page=632) |

Example egg/rice bowl 200 g rice + 100 g boiled egg + 80 g cabbage + 8 g oil = 505.72 kcal, 19.0 g protein (computed precisely at runtime); exact stock removed. Kitchen processing/edible yield, nutritional diversity, spoilage, thirst and meal animation remain optional later modules, not fabricated in this core.

## Test

`godot --headless --path native --script res://player_needs_qa.gd` (Godot 4.8). Actual S0 receipts including pause/replay, deterministic game hours and sleep across calendar midnight, separate stamina, exact portions, atomic resource cancellation, shower usage/refunds, invalid station/reach/stock, save/restore mid-action, outage, bounded neglect, action-boundary chunking. Output `qa/quality/life-sim/player-needs/deterministic-needs.json`. Requires live production integration and actual native interaction/save/UI tests before release.
