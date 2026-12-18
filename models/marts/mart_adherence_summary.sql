-- Adherence rate per therapeutic class and plan type, plus a total per class.
select
    therapeutic_class,
    coalesce(plan_type, 'All plans')                     as plan_type,
    count(*)                                             as eligible_members,
    count(*) filter (where is_adherent)                  as adherent_members,
    round(100.0 * count(*) filter (where is_adherent) / count(*), 1) as adherence_rate_pct,
    round(avg(pdc), 3)                                   as avg_pdc
from {{ ref('fct_member_class_pdc') }}
group by grouping sets ((therapeutic_class, plan_type), (therapeutic_class))
order by therapeutic_class, grouping(plan_type), plan_type
