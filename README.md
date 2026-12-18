# Medication Adherence (PDC) with dbt + DuckDB

**Proportion of Days Covered (PDC)** is the standard measure of whether patients keep taking chronic medication. It counts how many days in a period a patient had the drug on hand. Health plans report it for statins, blood pressure drugs (RAS antagonists) and diabetes drugs, and a patient counts as **adherent at PDC ≥ 80 %**.

This project computes PDC from synthetic pharmacy claims with a layered **dbt** project on **DuckDB**, including the parts that make PDC tricky: early refills, reversed claims, and overlapping drugs in the same class.

All data is synthetic. No real patient information is used.

## What it shows

| Area | Implementation |
|------|----------------|
| dbt project structure | `staging` (views) → `intermediate` → `marts` (tables), sources, a seed, project variables |
| Testing | 25 data tests (`unique`, `not_null`, `accepted_values`, `relationships`, a custom generic test, 3 singular tests) and 3 **dbt unit tests** with hand-checked expected results |
| Health metric logic | Reversed claims removed; same-day duplicates collapsed; **early refills of the same drug shifted** so overlapping supply is not lost; overlapping drugs in one class counted once per day; members need 2+ fills to be eligible |
| SQL | Window functions, `GROUPING SETS`, `FILTER`, date series with `generate_series` |
| CI | GitHub Actions generates the data and runs `dbt build` (models plus all tests) on every push |

### The refill shift, without a loop

PDC rules say an early refill starts the day after the previous supply runs out. That is usually written as a row-by-row loop. Here it is a closed formula using only window functions (`models/intermediate/int_fills_adjusted.sql`):

```
end_n = max over k ≤ n of (fill_date_k + supply_k + … + supply_n) − 1
      = cumulative_supply_n + running_max(fill_day_k − cumulative_supply_(k−1)) − 1
```

A unit test checks it against a worked example: fills on 1 Jan, 21 Jan (10 days early) and 15 Apr give supply periods 1–30 Jan, 31 Jan–1 Mar and 15 Apr–14 May.

## Lineage

```
raw.members ─────────────► stg_members ─────────────────────────────────────┐
raw.pharmacy_claims ─────► stg_pharmacy_claims ─┐                          │
seed drug_reference ─────► stg_drug_reference ──┴► int_fills_in_period      │
                                                    ├► int_fills_adjusted ──┐ │
                                                    └► int_treatment_periods┼─┴► fct_member_class_pdc ─► mart_adherence_summary
                                                                            └► int_covered_days ┘
```

## Quick start

Needs Python 3.10+.

```sh
python -m venv .venv
.venv\Scripts\activate             # macOS/Linux: source .venv/bin/activate
pip install -r requirements.txt

python scripts/generate_data.py    # writes data/raw/*.csv
set DBT_PROFILES_DIR=.             # macOS/Linux: export DBT_PROFILES_DIR=.
dbt build                          # builds all models and runs all tests
dbt show --select mart_adherence_summary --limit 20
dbt docs generate && dbt docs serve   # browse the lineage graph
```

The measurement year and threshold are variables: `dbt build --vars "{measurement_year: 2025, adherence_threshold: 0.8}"`.

## Sample output (1,500 members, seed 5)

```
| therapeutic_class  | plan_type  | eligible_members | adherent_members | adherence_rate_pct | avg_pdc |
| Diabetes All Class | All plans  |              671 |              487 |               72.6 |   0.842 |
| RAS Antagonists    | All plans  |              657 |              449 |               68.3 |   0.824 |
| Statins            | All plans  |              648 |              472 |               72.8 |   0.836 |
```

The class lists follow the PQA (Pharmacy Quality Alliance) measure groups but are simplified, with a handful of drugs per class identified by ATC code.
