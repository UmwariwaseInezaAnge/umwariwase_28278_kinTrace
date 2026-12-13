# Data Quality Assessment (Phase II)

Source file: `data/raw/deceased_persons_mexico.xlsx`, sheet `BASE COMPLETA` — **1,405 rows, 30 columns**.
Every number below was produced by `scripts/profile_raw_dataset.py` (read-only). Re-run it to check any figure.
**The original file was not changed.** Cleaning belongs to Phase IV.

## 1. How this sheet is laid out

- Row 1 is a title, row 2 holds the 30 column names, data starts on row 3. There is **no blank column** (the earlier note about a blank column was wrong).
- The `GLOSARIO` sheet defines these markers: `S/D` (no data), `N/A` (field exists but does not apply), `PFSI` (deceased person not identified), `ANONIMIZADO` (data existed but was removed for privacy by the CSIC ethics committee).
- `INDETERMINABLE` and `NO DETERMINABLE` are **not** in the glossary. `N/A` is in the glossary but appears **0 times** in the data.

## 2. Missing and hidden values (per column)

"Real value" = not blank, not `S/D`, not `ANONIMIZADO`, not `PFSI`.

| Column | Blank | S/D | ANONIMIZADO | PFSI | INDETERMINABLE / NO DETERMINABLE | Real value |
|---|---|---|---|---|---|---|
| ENTIDAD DE HALLAZGO | 0 | 0 | 0 |  |  | 1405 |
| MUNICIPIO O ZONA FORENSE DE HALLAZGO | 0 | 349 | 0 |  |  | 1056 |
| DIRECCIÓN DE HALLAZGO | 0 | 925 | 480 |  |  | 0 |
| DIA Y MES DE INGRESO | 0 | 974 | 431 |  |  | 0 |
| AÑO DE INGRESO | 0 | 464 | 0 |  |  | 941 |
| NOMBRE COMPLETO | 0 | 0 | 1405 |  |  | 0 |
| NOMBRE DE INGRESO | 0 | 1075 | 190 | 140 |  | 0 |
| ENTIDAD DE NACIMIENTO | 0 | 309 | 0 |  |  | 1096 |
| MUNICIPIO DE NACIMIENTO | 0 | 937 | 468 |  |  | 0 |
| DIA Y MES DE NACIMIENTO | 0 | 347 | 1058 |  |  | 0 |
| AÑO DE NACIMIENTO | 0 | 290 | 0 |  |  | 1115 |
| EDAD | 0 | 1312 | 0 |  |  | 93 |
| GENERO | 0 | 0 | 0 |  |  | 1405 |
| CURP | 0 | 1118 | 287 |  |  | 0 |
| ENTIDAD DE DOMICILIO ELECTORAL | 0 | 827 | 0 |  |  | 578 |
| MUNICIPIO ELECTORAL | 0 | 827 | 578 |  |  | 0 |
| COMPLEXION | 0 | 1021 | 0 |  | 77 | 384 |
| ESTATURA | 0 | 1363 | 0 |  |  | 42 |
| CABELLO | 0 | 978 | 0 |  | 52 | 427 |
| PIEL | 0 | 977 | 0 |  | 70 | 428 |
| DENTADURA | 0 | 1341 | 0 |  |  | 64 |
| VELLO FACIAL | 7 | 1366 | 0 |  |  | 32 |
| OJOS | 0 | 1006 | 0 |  | 120 | 399 |
| SEÑAS PARTICULARES | 264 | 953 | 188 |  |  | 0 |
| CICATRICES | 35 | 1319 | 51 |  |  | 0 |
| TATUAJES | 198 | 1075 | 132 |  |  | 0 |
| PRENDAS Y/U OBJETOS | 173 | 1004 | 228 |  |  | 0 |
| OBJETOS | 0 | 1401 | 4 |  |  | 0 |
| EXPEDIENTE EN FISCALIA | 0 | 1349 | 56 |  |  | 0 |
| FECHA DE CAPTURA | 0 | 0 | 0 |  |  | 1405 |

Key facts:

- `NOMBRE COMPLETO` is `ANONIMIZADO` in **all 1,405** rows. `CURP`, `DIRECCIÓN DE HALLAZGO`, `EXPEDIENTE EN FISCALIA`, `DIA Y MES DE INGRESO`, `DIA Y MES DE NACIMIENTO`, `MUNICIPIO DE NACIMIENTO`, `MUNICIPIO ELECTORAL` and `OBJETOS` contain **only markers** (no real value, or only `ANONIMIZADO`).
- Most physical fields are mostly `S/D`: `EDAD` 1,312, `ESTATURA` 1,363, `DENTADURA` 1,341, `VELLO FACIAL` 1,366 rows.
- **Blank cells** (true empty cells) exist only in 5 columns: `SEÑAS PARTICULARES` 264, `TATUAJES` 198, `PRENDAS Y/U OBJETOS` 173, `CICATRICES` 35, `VELLO FACIAL` 7. The glossary does not say what a blank means. We treat blank like `S/D` ("no data") — an assumption to confirm.
- Gender values: {'MASCULINO': 1329, 'FEMENINO': 75, 'FEMENINO TRANS (MUJER TRANS)': 1}.

## 3. Duplicate records

- **216 rows are exact copies** of an earlier row (all 30 columns equal).
- 301 rows take part in duplication, in **85 groups**.
- Duplicates by state: {'MORELOS': 113, 'QUINTANA ROO': 89, 'VERACRUZ': 39, 'CHIHUAHUA': 32, 'PUEBLA': 24, 'CIUDAD DE MEXICO': 4}.
- **Important:** there is no ID, and names/CURP/dates are hidden, so these rows may be *different people who look identical after anonymisation*. We **cannot prove they are real duplicates**. Phase IV decision (updated): the lecturer asks for duplicates to be removed, so exact copies are removed from the *cleaned staging copy* (the raw table and the Excel file keep all rows) and the number removed is logged. A surrogate key is added to the real tables.

## 4. Inconsistent spellings and vocabulary

Place names (`MUNICIPIO O ZONA FORENSE DE HALLAZGO`): 9 places are written in more than one way, affecting **218 rows**. 1 value has a leading space.

| Same place | Spellings found |
|---|---|
| CUAUHTEMOC | 'ALCALDIA CUAUHTEMOC', 'CUAHUTEMOC', 'CUAUHTEMOC' |
| VENUSTIANO CARRANZA | 'ALCALDIA VENUSTIANO CARRANZA', 'VENUSTIANO CARRANZA' |
| GUSTAVO A. MADERO | 'ALCALDIA GUSTAVO A. MADERO', 'GUSTAVO A. MADERO' |
| ALVARO OBREGON | 'ALCALDIA ALVARO OBREGON', 'ALVARO OBREGON' |
| IZTAPALAPA | 'ALCALDIA IZTAPALAPA', 'IZTAPALAPA' |
| COYOACAN | 'ALCALDIA COYOACAN', 'COYOACAN' |
| TLALPAN | 'ALCALDIA TLALPAN', 'TLALPAN' |
| IZTACALCO | 'ALCALDIA IZTACALCO', 'IZTACALCO' |
| GUADALAJARA | ' GUADALAJARA', 'GUADALAJARA' |

Other columns:

| Problem | Values and number of rows |
|---|---|
| PIEL: BLANCO / BLANCA | BLANCO: 34, BLANCA: 2 |
| PIEL: MORENO CLARO / MORENO CLARA / MORENA CLARA | MORENO CLARO: 70, MORENO CLARA: 1, MORENA CLARA: 2 |
| PIEL: TRIGUEÑO / TRIGUENO | TRIGUEÑO: 4, TRIGUENO: 3 |
| PIEL: INDETERMINABLE / NO DETERMINABLE | INDETERMINABLE: 28, NO DETERMINABLE: 42 |
| OJOS: CAFE OSCURO / CAFE OBSCURO | CAFE OSCURO: 21, CAFE OBSCURO: 3 |
| OJOS: VERDE / VERDES | VERDE: 2, VERDES: 1 |
| OJOS: INDETERMINABLE / NO DETERMINABLE | INDETERMINABLE: 42, NO DETERMINABLE: 78 |
| COMPLEXION: INDETERMINABLE / NO DETERMINABLE | INDETERMINABLE: 31, NO DETERMINABLE: 46 |
| COMPLEXION: ECTOMORFO / ECTOMORFO (DELGADO) / DELGADA | ECTOMORFO: 44, ECTOMORFO (DELGADO): 39, DELGADA: 84 |
| COMPLEXION: MESOMORFO / MESOMORFO (MEDIANO Y ROBUSTO) / MEDIANA | MESOMORFO: 16, MESOMORFO (MEDIANO Y ROBUSTO): 31, MEDIANA: 53 |
| COMPLEXION: ENDOMORFO / ENDOMORFO (OBESO) / OBESA | ENDOMORFO: 5, ENDOMORFO (OBESO): 2, OBESA: 5 |

Complexion also mixes three vocabularies (for example `DELGADA` / `ECTOMORFO` / `ECTOMORFO (DELGADO)` all mean thin).
Gender uses a combined label `FEMENINO TRANS (MUJER TRANS)` (1 row), different in style from `MASCULINO` / `FEMENINO`.
`ENTIDAD DE NACIMIENTO` contains `NACIDO EN EL EXTRANJERO` (1 row), which is not a Mexican state. All text is uppercase; no lower-case or double-space problems were found.

## 5. Inconsistent date formats

- `FECHA DE CAPTURA`: all 1,405 values are **text** in `DD/MM/YYYY` form, not real Excel dates. Values: {'24/06/2026': 1307, '19/07/2026': 53, '09/07/2026': 40, '21/07/2026': 3, '09/07/2016': 2}.
- **2 rows have capture date `09/07/2016`**, but the data cut-off is 21 July 2026 and the other values are all in June–July 2026. This is very probably a typo for `2026` (Quintana Roo rows, Excel rows 1350, 1351). We do not correct it in Phase II.
- The admission date and birth date are split into `DIA Y MES` (only markers) and `AÑO` (a number or `S/D`). No complete date exists anywhere, by design (privacy).

## 6. Numbers stored as text / mixed types

| Column | Real cell types found |
|---|---|
| `EDAD` | {'text (S/D or other)': 1312, 'number stored as text': 71, 'age range stored as text': 22} |
| `ESTATURA` | {'text (S/D or other)': 1363, 'number stored as text': 42} |
| `AÑO DE INGRESO` | {'number': 941, 'text (S/D or other)': 464} (text cells are `S/D`) |
| `AÑO DE NACIMIENTO` | {'number': 1115, 'text (S/D or other)': 290} (text cells are `S/D`) |

- `EDAD`: every cell is text. 71 are numbers stored as text; 22 are ranges (example `60-65`); 1,312 are `S/D`.
- `ESTATURA`: all 42 real heights are text, e.g. `1.73`.
- `AÑO DE INGRESO` and `AÑO DE NACIMIENTO` mix real numbers with the text `S/D` in one column.

## 7. Other data-quality problems

| Problem | Count | Details |
|---|---|---|
| Impossible admission year | **3** rows | Values [3027, 2027, 2028] (all Chihuahua). The cut-off date is July 2026. Probably typing errors. |
| Height in a different unit | **1** row | `165` (centimetres) while the other 41 heights are in metres (`1.65`). |
| Text in the wrong column | **5** rows | `VELLO FACIAL` has clothing or hair text in 4 rows; `PIEL` = `CORTO` (a hair length) in 1; `OJOS` has hair text in 1. Looks like shifted values from the source. |
| Birth year after admission year | 0 rows | None found. |
| Long free text | — | `DENTADURA`, `CABELLO`, `OJOS` hold free descriptions (`CABELLO` has 121 different values). |

## 8. Summary for the presentation

- Dataset is real and useful for *deceased-person and forensic-case* data, but it is **heavily anonymised**: names, CURP, addresses, full dates and file numbers are not available.
- It has **no relatives, no contact data** and no unique ID.
- Biggest cleaning jobs for Phase IV: marker handling (`S/D`, blank, `ANONIMIZADO`, `NO DETERMINABLE`), place-name standardisation, text→number/date conversions, and the 3 impossible years, 2 odd capture dates, 1 height unit and 5 shifted rows.
