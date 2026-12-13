# Source-to-Target Mapping

Source: sheet `BASE COMPLETA` of `data/raw/deceased_persons_mexico.xlsx` — **30 fields, all accounted for**.
**22 fields are mapped** to a table and column. **8 fields are excluded**, each with its reason.

**Rule used for exclusion:** a field is excluded only when *every* value is `S/D` or `ANONIMIZADO`, so a column would contain no information.
Marker rule for Phase IV: `S/D` → NULL (also blank cells). `ANONIMIZADO` in personal columns → NULL; in the five mark/belonging columns it means "something was recorded", so it creates one row in the child table.

| # | Source field | Target table | Target column | Action | Reason / transformation |
|---|---|---|---|---|---|
| 1 | ENTIDAD DE HALLAZGO | LOCATION | state_id (FK to STATE.state_name) | Transformed | Text state name → look up id in STATE. |
| 2 | MUNICIPIO O ZONA FORENSE DE HALLAZGO | LOCATION | municipality_or_zone | Transformed | `S/D` → NULL; trim spaces; unify spellings (e.g. CUAHUTEMOC/ALCALDIA CUAUHTEMOC). |
| 3 | DIRECCIÓN DE HALLAZGO | — | — | **Excluded** | All 1,405 values are `S/D` (925) or `ANONIMIZADO` (480). No usable data. |
| 4 | DIA Y MES DE INGRESO | — | — | **Excluded** | Only `S/D` (974) or `ANONIMIZADO` (431). The year is kept in `admission_year`. |
| 5 | AÑO DE INGRESO | FORENSIC_CASE | admission_year | Transformed | Text `S/D` → NULL; whole number otherwise. 3 impossible years (2027, 2028, 3027) to review. |
| 6 | NOMBRE COMPLETO | — | — | **Excluded** | 100% `ANONIMIZADO` (1,405 of 1,405). Nothing to store. |
| 7 | NOMBRE DE INGRESO | FORENSIC_CASE | admission_identity | Transformed | `PFSI` → 'UNIDENTIFIED_AT_ADMISSION'; `ANONIMIZADO` → 'NAME_SUPPRESSED'; `S/D` → NULL. The real name text is not available. |
| 8 | ENTIDAD DE NACIMIENTO | DECEASED_PERSON | birth_state_id (FK to STATE) | Transformed | State name → id; `S/D` → NULL. One value is `NACIDO EN EL EXTRANJERO` (not a state, kept as a row in STATE). |
| 9 | MUNICIPIO DE NACIMIENTO | — | — | **Excluded** | Only `S/D` (937) or `ANONIMIZADO` (468). |
| 10 | DIA Y MES DE NACIMIENTO | — | — | **Excluded** | Only `S/D` (347) or `ANONIMIZADO` (1,058). The year is kept in `birth_year`. |
| 11 | AÑO DE NACIMIENTO | DECEASED_PERSON | birth_year | Transformed | Text `S/D` → NULL; whole number otherwise. |
| 12 | EDAD | DECEASED_PERSON | age_min, age_max | Transformed | Text → numbers. `45` → min 45, max 45. `60-65` → min 60, max 65. `S/D` → NULL both. |
| 13 | GENERO | DECEASED_PERSON | gender | Kept (trimmed) | Values: MASCULINO, FEMENINO, FEMENINO TRANS (MUJER TRANS). |
| 14 | CURP | — | — | **Excluded** | Only `S/D` (1,118) or `ANONIMIZADO` (287). No usable value. |
| 15 | ENTIDAD DE DOMICILIO ELECTORAL | DECEASED_PERSON | electoral_state_id (FK to STATE) | Transformed | State name → id; `S/D` → NULL. |
| 16 | MUNICIPIO ELECTORAL | — | — | **Excluded** | Only `S/D` (827) or `ANONIMIZADO` (578). |
| 17 | COMPLEXION | DECEASED_PERSON | complexion | Kept | `S/D` → NULL; `NO DETERMINABLE`/`INDETERMINABLE` unified in Phase IV. |
| 18 | ESTATURA | DECEASED_PERSON | height_m | Transformed | Text → decimal number in metres; `S/D` → NULL; `165` → 1.65. |
| 19 | CABELLO | DECEASED_PERSON | hair | Kept | Free description. `S/D` → NULL. |
| 20 | PIEL | DECEASED_PERSON | skin | Kept | `S/D` → NULL; unify BLANCO/BLANCA, TRIGUEÑO/TRIGUENO, etc. |
| 21 | DENTADURA | DECEASED_PERSON | teeth | Kept | Free text. `S/D` → NULL. |
| 22 | VELLO FACIAL | DECEASED_PERSON | facial_hair | Kept | `S/D` and blank → NULL. 4 rows contain clothing/hair text (shifted values) to review. |
| 23 | OJOS | DECEASED_PERSON | eyes | Kept | `S/D` → NULL. 1 row contains hair text. |
| 24 | SEÑAS PARTICULARES | IDENTIFYING_MARK | mark_type = 'SIGN', description | Transformed | One row per `ANONIMIZADO` (188). Description stays NULL because the text was removed. |
| 25 | CICATRICES | IDENTIFYING_MARK | mark_type = 'SCAR', description | Transformed | One row per `ANONIMIZADO` (51). |
| 26 | TATUAJES | IDENTIFYING_MARK | mark_type = 'TATTOO', description | Transformed | One row per `ANONIMIZADO` (132). |
| 27 | PRENDAS Y/U OBJETOS | BELONGING | belonging_type = 'CLOTHING_OR_ACCESSORY', description | Transformed | One row per `ANONIMIZADO` (228). |
| 28 | OBJETOS | BELONGING | belonging_type = 'OTHER_OBJECT', description | Transformed | One row per `ANONIMIZADO` (4). |
| 29 | EXPEDIENTE EN FISCALIA | — | — | **Excluded** | Only `S/D` (1,349) or `ANONIMIZADO` (56). |
| 30 | FECHA DE CAPTURA | FORENSIC_CASE | record_capture_date | Transformed | Text `DD/MM/YYYY` → real date. 2 rows with `09/07/2016` to review. |

## Type conversions needed in Phase IV

| Source field | Now stored as | Convert to |
|---|---|---|
| `AÑO DE INGRESO`, `AÑO DE NACIMIENTO` | number, but `S/D` text in the same column | whole number, `S/D` → NULL |
| `EDAD` | text (exact age, range, or `S/D`) | two numbers: `age_min`, `age_max` |
| `ESTATURA` | text (`1.73`; one value `165`) | decimal metres |
| `FECHA DE CAPTURA` | text `DD/MM/YYYY` | date |
| `NOMBRE DE INGRESO` | text markers | short status code |
| state / place names | text | foreign key id (via STATE / LOCATION) |
| all markers (`S/D`, blank, `ANONIMIZADO`) | text | NULL (or a child row, see rule above) |

## Expected row counts after loading (from the real file)

| Table | Rows |
|---|---|
| `DECEASED_PERSON` | 1,405 (one per source row) |
| `FORENSIC_CASE` | 1,405 |
| `STATE` | 33 (32 states + `NACIDO EN EL EXTRANJERO`) |
| `LOCATION` | up to 72 before spelling clean-up; fewer after |
| `IDENTIFYING_MARK` | 371 = 188 + 51 + 132 |
| `BELONGING` | 232 = 228 + 4 |
