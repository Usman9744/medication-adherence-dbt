select
    drug_code,
    drug_name,
    strength,
    atc_code,
    therapeutic_class
from {{ ref('drug_reference') }}
