-- After shifting early refills, supplies of the same drug for the same member never overlap.
select member_id, drug_code, fill_date
from (
    select
        member_id, drug_code, fill_date, adjusted_start,
        lag(adjusted_end) over (partition by member_id, drug_code order by fill_date) as previous_end
    from {{ ref('int_fills_adjusted') }}
)
where adjusted_start <= previous_end
