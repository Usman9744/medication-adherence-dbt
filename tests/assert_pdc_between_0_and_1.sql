-- PDC is a proportion: it can never be below 0 or above 1.
select member_id, therapeutic_class, pdc
from {{ ref('fct_member_class_pdc') }}
where pdc < 0 or pdc > 1
