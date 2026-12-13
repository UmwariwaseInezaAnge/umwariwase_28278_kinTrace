# Dataset Card

## 1. Dataset Information

- **Dataset title:** Deceased Persons Identified Not Returned, Mexico, 2005–2026 [Anonymised dataset]
- **Authors:** Martínez Castillo and López de León
- **Source:** https://datos.cchs.csic.es/en/dataset/deceased-persons-identified-not-returned-mexico-20052026-anonymised-dataset
- **DOI:** 10.20350/DIGITALCSIC/29048
- **Licence:** CC BY 4.0
- **File format:** Excel (.xlsx)
- **File size:** Approximately 187 KB
- **Date downloaded:** 12 November 2026

## 2. Dataset Description

The dataset contains information about deceased persons who were identified but had not been returned to their families.

One record represents an admission to forensic services involving an identified deceased person who had not been returned to their family.

The dataset contains 1,405 records and 29 named data fields. The original spreadsheet also contains an additional blank column.

## 3. Data Quality Assessment

The original dataset was inspected without modifying or cleaning its contents.

### Missing Information

The dataset contains empty cells in several fields:

| Field | Empty cells |
|---|---:|
| Señas particulares | 264 |
| Tatuajes | 198 |
| Prendas y/u objetos | 173 |
| Cicatrices | 35 |
| Vello facial | 7 |

The dataset also uses text markers to represent unavailable or anonymised information.

- `S/D`: Information was not available.
- `ANONIMIZADO`: Information was anonymised.
- `INDETERMINABLE`: The characteristic could not be determined.

### Duplicate Records

The inspection identified 216 exact duplicate rows beyond their first occurrences. These records have not been removed because data cleaning is reserved for Phase IV.

### Inconsistent Values

Some values appear with different spellings, for example:

- `TRIGUEÑO` and `TRIGUENO`
- `CAFE OSCURO` and `CAFE OBSCURO`

These differences may require standardisation during the cleaning stage.

### Data Type Issues

Some fields intended to contain dates or numerical values contain text or mixed formats.

Examples include:

- `FECHA DE CAPTURA`: dates stored as text.
- `EDAD`: numerical information mixed with text markers.
- `AÑO DE INGRESO`: year values mixed with text markers.

These fields will require examination and possible type conversion during Phase IV.

## 4. Data Handling

The original Excel file is preserved in the `data/raw/` directory.

No records have been deleted, corrected, or modified during this assessment. Identified quality issues will be addressed during the data-cleaning stage in Phase IV.
