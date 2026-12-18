-- Proportion of Days Covered (PDC) per member and therapeutic class.
-- PDC = days with medication on hand / days in the treatment period.
-- A member counts as adherent at PDC >= the adherence_threshold variable (default 0.80).
with covered as (
    select member_id, therapeutic_class, count(*) as covered_days
    from {{ ref('int_covered_days') }}
    group by member_id, therapeutic_class
)

select
    p.member_id,
    p.therapeutic_class,
    m.plan_type,
    p.index_date,
    p.period_end,
    p.period_days,
    p.fill_days,
    coalesce(c.covered_days, 0)                                        as covered_days,
    round(coalesce(c.covered_days, 0) / p.period_days, 4)              as pdc,
    coalesce(c.covered_days, 0) / p.period_days >= {{ var('adherence_threshold') }} as is_adherent
from {{ ref('int_treatment_periods') }} p
join {{ ref('stg_members') }} m using (member_id)
left join covered c using (member_id, therapeutic_class)
where p.is_eligible
