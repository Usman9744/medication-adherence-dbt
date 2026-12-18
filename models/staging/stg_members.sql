select
    member_id,
    cast(birth_date as date) as birth_date,
    sex,
    plan_type
from {{ source('raw', 'members') }}
