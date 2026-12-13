# Dataset Card

| Item | Value |
|---|---|
| **Title** | Deceased Persons Identified Not Returned, Mexico, 2005–2026 [Anonymised Dataset] (Spanish: *Personas fallecidas identificadas no restituidas, México, 2005-2026*) |
| **Source link** | https://datos.cchs.csic.es/en/dataset/deceased-persons-identified-not-returned-mexico-20052026-anonymised-dataset |
| **DOI** | https://doi.org/10.20350/DIGITALCSIC/29048 |
| **Authors** | Gabriela Martínez Castillo and Daniela López de León |
| **Publisher** | DIGITAL.CSIC (Spanish National Research Council, ILLA-CSIC), project TRACETHEM (Marie Skłodowska-Curie Action, GA 101202107) |
| **Licence** | **CC BY-NC 4.0** (Creative Commons Attribution-NonCommercial 4.0). Stated in the workbook's `GLOSARIO` sheet and on the repository's file page. Free to use with credit, **not for commercial use**. |
| **File format** | Excel workbook (`.xlsx`), 2 sheets: `BASE COMPLETA` (data) and `GLOSARIO` (glossary and methodology) |
| **File name / location** | `data/raw/deceased_persons_mexico.xlsx` (original, unchanged) |
| **File size** | 191,411 bytes (about 187 KB) |
| **File checksum (SHA-256)** | `1a4da4887091a5e67327a3272e44e4a609c32f4f1e2e88ffc068e1f04c0eed7d` |
| **Collection / download date** | 12 November 2026 |
| **Data cut-off date (from the glossary)** | 21 July 2026 |
| **Number of records** | 1,405 (30 named columns) |
| **What one record represents** | One admission to a forensic service of an **identified deceased person who has not been returned to their family**. |
| **Period covered** | Admissions from 2005 to 2026 |
| **Places covered** | 10 states: Chihuahua, Ciudad de México, Colima, Guanajuato, Jalisco, Morelos, Puebla, Quintana Roo, Sinaloa, Veracruz |
| **Original source of the data** | Public family-search sheets (*fichas de búsqueda*) published by the forensic and prosecution institutions of each state |

## What is in the data

State and place where the body was found, admission year, birth year, age, gender, state of birth, state of electoral address, physical description (complexion, height, hair, skin, teeth, facial hair, eyes), and whether marks, tattoos, scars and belongings were recorded.

## Limits you must know about

- **Heavily anonymised.** Names, CURP, addresses, case-file numbers, day and month of dates, and the text of marks and belongings were removed by the CSIC ethics committee and marked `ANONIMIZADO`.
- **No relatives and no contact data.** The dataset contains nothing about family members.
- **No unique ID** for a case or a person.
- Many fields are `S/D` (no data). See `docs/design/data_quality_report.md` for exact counts.
- Not a complete picture of Mexico: only the 10 states above.

## How we use it in KinTrace

Phase II designs the database structure only. The data is used for study and teaching (non-commercial). The people in the data were real; the data is handled respectfully and never used to try to identify anyone.

## Citation

Martínez Castillo, G. & López de León, D. (2026). *Deceased Persons Identified Not Returned, Mexico, 2005–2026 [Anonymised Dataset]*. DIGITAL.CSIC. https://doi.org/10.20350/DIGITALCSIC/29048
