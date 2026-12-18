-- Paid pharmacy claims. Claims that were later reversed are removed entirely,
-- because the patient never picked up the medication.
with claims as (
    select
        claim_id,
        member_id,
        drug_code,
        cast(fill_date as date)      as fill_date,
        cast(days_supply as integer) as days_supply,
        cast(quantity as integer)    as quantity,
        claim_status
    from {{ source('raw', 'pharmacy_claims') }}
),

reversed as (
    select distinct claim_id
    from claims
    where claim_status = 'REVERSED'
)

select
    claim_id,
    member_id,
    drug_code,
    fill_date,
    days_supply,
    quantity
from claims
where claim_status = 'PAID'
  and claim_id not in (select claim_id from reversed)
