-- Every calendar day on which the member had supply of any drug in the class.
-- Different drugs in the same class may overlap; each day is counted once.
with clipped as (
    select
        f.member_id,
        f.therapeutic_class,
        greatest(f.adjusted_start, p.index_date) as day_from,
        least(f.adjusted_end, p.period_end)      as day_to
    from {{ ref('int_fills_adjusted') }} f
    join {{ ref('int_treatment_periods') }} p using (member_id, therapeutic_class)
    where f.adjusted_start <= p.period_end
)

select distinct
    member_id,
    therapeutic_class,
    cast(unnest(generate_series(day_from, day_to, interval 1 day)) as date) as covered_date
from clipped
where day_from <= day_to
