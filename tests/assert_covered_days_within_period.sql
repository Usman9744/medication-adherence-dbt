-- Every covered day must fall inside the member's treatment period for that class.
select c.member_id, c.therapeutic_class, c.covered_date
from {{ ref('int_covered_days') }} c
join {{ ref('int_treatment_periods') }} p using (member_id, therapeutic_class)
where c.covered_date < p.index_date or c.covered_date > p.period_end
