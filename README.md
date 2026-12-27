# Zippto Night Owl project

## Run
1. Install dependencies: `pip install -r requirements.txt`
2. Run dashboard: `streamlit run dashboard.py`
3. SQL reference: `analysis.sql` (DuckDB-compatible starter; see notes in file for store-night allocation).
4. Main answers and evidence: `answers.csv`, `report.md`.

## Key finding
Night contribution is ₹-24.36/order vs day ₹94.88/order. Recommendation: do not scale without redesigning pricing and store/rider economics.

The `data/` directory contains the supplied source files and the cleaned launch-period delivered-order extract. Review the cleaning decisions and assumptions in `report.md` before submission.
