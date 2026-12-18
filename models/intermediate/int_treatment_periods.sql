-- One treatment period per member and therapeutic class: from the first fill (index date)
-- to the end of the measurement year. Members need at least two fills on different days
-- to be in the measure.
select
    member_id,
    therapeutic_class,
    min(fill_date)                                         as index_date,
    make_date({{ var('measurement_year') }}, 12, 31)       as period_end,
    datediff('day', min(fill_date), make_date({{ var('measurement_year') }}, 12, 31)) + 1 as period_days,
    count(distinct fill_date)                              as fill_days,
    count(distinct fill_date) >= 2                         as is_eligible
from {{ ref('int_fills_in_period') }}
group by member_id, therapeutic_class
