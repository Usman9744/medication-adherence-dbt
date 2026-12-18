"""Generate synthetic pharmacy claims for the medication adherence project.

Writes data/raw/members.csv and data/raw/pharmacy_claims.csv. Patients follow one of
several refill behaviours (on time, early refills, gaps, stopped therapy, a single fill),
and some claims are later reversed, as happens with real pharmacy claims.

Usage:
    python scripts/generate_data.py --members 1500 --seed 5
"""

from __future__ import annotations

import argparse
import csv
import random
from datetime import date, timedelta
from pathlib import Path

DRUGS = {  # therapeutic class -> drug codes from seeds/drug_reference.csv
    "Statins": ["ATOR20", "ATOR40", "ROSU10", "SIMV40"],
    "RAS Antagonists": ["RAMI5", "LISI10", "CAND16", "VALS160"],
    "Diabetes All Class": ["METF1000", "SITA100", "EMPA10"],
}
BEHAVIOURS = [("on_time", 45), ("early_refills", 15), ("gaps", 20), ("stopped", 12), ("single_fill", 8)]
YEAR_START, YEAR_END = date(2025, 1, 1), date(2025, 12, 31)


def fills_for(behaviour: str, rng: random.Random) -> list[tuple[date, int]]:
    supply = rng.choice([30, 30, 30, 90])
    day = YEAR_START + timedelta(days=rng.randint(-60, 200))  # some start in the previous year
    fills = []
    while day <= YEAR_END:
        fills.append((day, supply))
        if behaviour == "single_fill":
            break
        if behaviour == "on_time":
            gap = supply + rng.randint(-3, 4)
        elif behaviour == "early_refills":
            gap = supply - rng.randint(5, 12)
        elif behaviour == "gaps":
            gap = supply + rng.randint(10, 40)
        else:  # stopped: on time, then stops after a few fills
            gap = supply + rng.randint(-2, 5)
            if len(fills) >= rng.randint(2, 4):
                break
        day += timedelta(days=gap)
    return fills


def generate(members: int, out_dir: Path, seed: int = 5) -> dict[str, int]:
    rng = random.Random(seed)
    member_rows, claim_rows = [], []
    claim_no = 0
    for m in range(1, members + 1):
        member_id = f"M{m:06d}"
        member_rows.append({
            "member_id": member_id,
            "birth_date": (date(1940, 1, 1) + timedelta(days=rng.randint(0, 60 * 365))).isoformat(),
            "sex": rng.choice(["F", "M"]),
            "plan_type": rng.choice(["Commercial", "Medicare", "Medicaid"]),
        })
        for therapeutic_class in rng.sample(list(DRUGS), k=rng.choices([0, 1, 2, 3], weights=[10, 45, 30, 15])[0]):
            behaviour = rng.choices([b for b, _ in BEHAVIOURS], weights=[w for _, w in BEHAVIOURS])[0]
            drug = rng.choice(DRUGS[therapeutic_class])
            for fill_date, days_supply in fills_for(behaviour, rng):
                if rng.random() < 0.05:  # switch to another drug of the same class
                    drug = rng.choice(DRUGS[therapeutic_class])
                claim_no += 1
                claim = {"claim_id": f"C{claim_no:08d}", "member_id": member_id, "drug_code": drug,
                         "fill_date": fill_date.isoformat(), "days_supply": days_supply,
                         "quantity": days_supply * rng.choice([1, 1, 2]), "claim_status": "PAID"}
                claim_rows.append(claim)
                if rng.random() < 0.03:  # reversed later: the drug was never picked up
                    claim_rows.append({**claim, "claim_status": "REVERSED"})

    out_dir.mkdir(parents=True, exist_ok=True)
    for name, rows in (("members", member_rows), ("pharmacy_claims", claim_rows)):
        with open(out_dir / f"{name}.csv", "w", newline="", encoding="utf-8") as f:
            writer = csv.DictWriter(f, fieldnames=list(rows[0]))
            writer.writeheader()
            writer.writerows(rows)
    return {"members": len(member_rows), "pharmacy_claims": len(claim_rows)}


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--members", type=int, default=1500)
    parser.add_argument("--out", type=Path, default=Path("data/raw"))
    parser.add_argument("--seed", type=int, default=5)
    args = parser.parse_args()
    for name, count in generate(args.members, args.out, args.seed).items():
        print(f"{name:<16} {count:>7} rows")


if __name__ == "__main__":
    main()
