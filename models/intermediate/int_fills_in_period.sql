-- Fills inside the measurement year, with their therapeutic class.
-- Two fills of the same drug on the same day count once (the longer supply is kept).
select
    c.member_id,
    c.drug_code,
    d.therapeutic_class,
    c.fill_date,
    max(c.days_supply) as days_supply
from {{ ref('stg_pharmacy_claims') }} c
join {{ ref('stg_drug_reference') }} d using (drug_code)
where extract(year from c.fill_date) = {{ var('measurement_year') }}
group by c.member_id, c.drug_code, d.therapeutic_class, c.fill_date
