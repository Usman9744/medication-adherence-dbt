-- Shift early refills of the same drug forward, so overlapping supply is not lost.
-- A refill picked up before the previous supply runs out starts the day after it ends.
--
-- Set-based version of the usual row-by-row loop:
--   end_n = max over k <= n of (fill_date_k + supply_k + ... + supply_n) - 1
--         = cumsum_n + running_max(fill_day_k - cumsum_(k-1)) - 1
-- so it needs only window functions, no recursion.
with numbered as (
    select
        *,
        datediff('day', date '1970-01-01', fill_date) as fill_day,
        sum(days_supply) over w as cum_supply
    from {{ ref('int_fills_in_period') }}
    window w as (partition by member_id, drug_code order by fill_date rows unbounded preceding)
),

running as (
    select
        *,
        max(fill_day - (cum_supply - days_supply)) over (
            partition by member_id, drug_code order by fill_date rows unbounded preceding
        ) as anchor_day
    from numbered
)

select
    member_id,
    drug_code,
    therapeutic_class,
    fill_date,
    days_supply,
    cast(date '1970-01-01' + cast(anchor_day + cum_supply - days_supply as integer) as date) as adjusted_start,
    cast(date '1970-01-01' + cast(anchor_day + cum_supply - 1 as integer) as date)          as adjusted_end
from running
