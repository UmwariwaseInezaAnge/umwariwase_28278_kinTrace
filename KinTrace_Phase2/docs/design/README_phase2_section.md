## Phase II — Data Sourcing, Normalization and Logical Design

| Deliverable | File |
|---|---|
| Original dataset (unchanged) | [`data/raw/deceased_persons_mexico.xlsx`](data/raw/deceased_persons_mexico.xlsx) |
| Dataset card | [`data/dataset_card.md`](data/dataset_card.md) |
| Data quality report (real counts) | [`docs/design/data_quality_report.md`](docs/design/data_quality_report.md) |
| Normalization UNF → 1NF → 2NF → 3NF | [`docs/design/normalization.md`](docs/design/normalization.md) |
| Source-to-target mapping | [`docs/design/source_to_target_mapping.md`](docs/design/source_to_target_mapping.md) |
| Logical ERD | [`docs/design/erd.png`](docs/design/erd.png) |
| Data dictionary | [`docs/design/data_dictionary.md`](docs/design/data_dictionary.md) |
| Profiling script (read-only) | [`scripts/profile_raw_dataset.py`](scripts/profile_raw_dataset.py) |

**Dataset:** *Deceased Persons Identified Not Returned, Mexico, 2005–2026 [Anonymised]* — 1,405 records, CC BY-NC 4.0.
**Design:** 6 tables — `STATE`, `LOCATION`, `DECEASED_PERSON`, `FORENSIC_CASE`, `IDENTIFYING_MARK`, `BELONGING`.
