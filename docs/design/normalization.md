# Normalization: UNF → 1NF → 2NF → 3NF

All example rows below are **real rows** from `data/raw/deceased_persons_mexico.xlsx` (sheet `BASE COMPLETA`).
The Excel row numbers used are: **1048, 1092, 856, 63, 60**. Values are copied exactly (including `S/D` and `ANONIMIZADO`).
The raw file is **not** cleaned in Phase II, so markers stay as they are here. Cleaning is Phase IV.

> The real table has 30 columns. Each step shows only the columns that matter for that step, so it fits on a page.
> A blank cell is shown as `(blank)`.

---

## Step 0 — UNF (Unnormalized Form)

This is the raw sheet: one row = one admission of an identified deceased person to a forensic service (1,405 rows).

| Excel row | ENTIDAD DE HALLAZGO | MUNICIPIO O ZONA FORENSE DE HALLAZGO | AÑO DE INGRESO | ENTIDAD DE NACIMIENTO | AÑO DE NACIMIENTO | EDAD | GENERO | SEÑAS PARTICULARES | CICATRICES | TATUAJES | PRENDAS Y/U OBJETOS | OBJETOS |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 60 | COLIMA | COLIMA | 2025 | JALISCO | S/D | 103 | MASCULINO | ANONIMIZADO | S/D | S/D | ANONIMIZADO | S/D |
| 63 | COLIMA | COLIMA | 2020 | S/D | S/D | 60-65 | MASCULINO | ANONIMIZADO | S/D | S/D | (blank) | S/D |
| 856 | JALISCO | ZAPOPAN | 2022 | JALISCO | 1962 | S/D | MASCULINO | (blank) | ANONIMIZADO | (blank) | (blank) | S/D |
| 1048 | JALISCO | EL SALTO | 2023 | JALISCO | 1982 | S/D | MASCULINO | ANONIMIZADO | S/D | ANONIMIZADO | ANONIMIZADO | S/D |
| 1092 | JALISCO | SAN PEDRO TLAQUEPAQUE | 2025 | CIUDAD DE MEXICO | 1969 | S/D | MASCULINO | ANONIMIZADO | S/D | (blank) | ANONIMIZADO | S/D |

### Problems in the UNF data (all verified in the real file)

1. **No primary key.** No column identifies a row. Names and CURP are hidden or missing (`ANONIMIZADO` / `S/D`), and so are file numbers, and **216 rows are exact copies of another row** (301 rows in 85 groups). Without a key we cannot point to "one specific case".
2. **Repeating group.** Five columns hold the same kind of fact side by side: `SEÑAS PARTICULARES`, `CICATRICES`, `TATUAJES` (marks on the body) and `PRENDAS Y/U OBJETOS`, `OBJETOS` (things found with the body).
3. **Value not atomic.** `EDAD` mixes an exact age (`71` rows) and a range such as `60-65` (`22` rows) in one cell.
4. *Noted but kept as it is:* `CABELLO` and `OJOS` sometimes pack several facts in one text (example: `LACIO, COLOR CANO, TAMAÑO CORTO`). There are 121 different hair descriptions, so splitting would create a very large lookup for little benefit. We keep them as one descriptive text column. This is a deliberate decision, easy to defend: the data is descriptive, not used for calculations.

---

## Step 1 — UNF → 1NF

**What was wrong:** a missing key, a repeating group and a non-atomic `EDAD`.
**Type of problem:** *repeating group* (and one non-atomic value).

**What we did**

- Added a key `case_id` = the data row number (the first data row is `case_id` 1; Excel row = `case_id` + 2).
- Turned the five repeating columns into **rows**: one row for each mark or belonging, with an `item_type` column.
- Split `EDAD` into `age_min` and `age_max` (an exact age has the same value in both).

**Why:** in 1NF every cell holds one value, and there are no repeating columns.

Result: one row per (case, item). The key is **(`case_id`, `item_type`)**.

| case_id | item_type | item_status | found_state | found_municipality | admission_year | birth_state | birth_year | age_min | age_max | gender |
|---|---|---|---|---|---|---|---|---|---|---|
| 58 | SIGN | recorded, text suppressed | COLIMA | COLIMA | 2025 | JALISCO | S/D | 103 | 103 | MASCULINO |
| 58 | CLOTHING_OR_ACCESSORY | recorded, text suppressed | COLIMA | COLIMA | 2025 | JALISCO | S/D | 103 | 103 | MASCULINO |
| 61 | SIGN | recorded, text suppressed | COLIMA | COLIMA | 2020 | S/D | S/D | 60 | 65 | MASCULINO |
| 854 | SCAR | recorded, text suppressed | JALISCO | ZAPOPAN | 2022 | JALISCO | 1962 | S/D | S/D | MASCULINO |
| 1046 | SIGN | recorded, text suppressed | JALISCO | EL SALTO | 2023 | JALISCO | 1982 | S/D | S/D | MASCULINO |
| 1046 | TATTOO | recorded, text suppressed | JALISCO | EL SALTO | 2023 | JALISCO | 1982 | S/D | S/D | MASCULINO |
| 1046 | CLOTHING_OR_ACCESSORY | recorded, text suppressed | JALISCO | EL SALTO | 2023 | JALISCO | 1982 | S/D | S/D | MASCULINO |
| 1090 | SIGN | recorded, text suppressed | JALISCO | SAN PEDRO TLAQUEPAQUE | 2025 | CIUDAD DE MEXICO | 1969 | S/D | S/D | MASCULINO |
| 1090 | CLOTHING_OR_ACCESSORY | recorded, text suppressed | JALISCO | SAN PEDRO TLAQUEPAQUE | 2025 | CIUDAD DE MEXICO | 1969 | S/D | S/D | MASCULINO |

Look at the repeated case information (state, municipality, years, gender). It is copied on every row of the same case. That is the problem 2NF fixes.

*Edge case:* **1,009 of 1,405 cases have no recorded mark or belonging** (they have no `ANONIMIZADO` or real value in the five columns). In this flat table they have no row at all, so they would disappear. Splitting in 2NF fixes this too.

---

## Step 2 — 1NF → 2NF

**What was wrong:** the key is two columns (`case_id`, `item_type`), but the case information (state, municipality, years, age, gender) depends **only on `case_id`**, not on `item_type`.
**Type of problem:** *partial dependency*.

**What we did:** separated the data into two tables.

- `CASE_DATA` — everything that depends only on `case_id`.
- `CASE_ITEM` — what depends on the whole key (`case_id`, `item_type`).

**Why:** each fact is stored once. Cases without items are now kept in `CASE_DATA`.

**CASE_DATA** (key: `case_id`)

| case_id | found_state | found_municipality | admission_year | birth_state | birth_year | age_min | age_max | gender |
|---|---|---|---|---|---|---|---|---|
| 58 | COLIMA | COLIMA | 2025 | JALISCO | S/D | 103 | 103 | MASCULINO |
| 61 | COLIMA | COLIMA | 2020 | S/D | S/D | 60 | 65 | MASCULINO |
| 854 | JALISCO | ZAPOPAN | 2022 | JALISCO | 1962 | S/D | S/D | MASCULINO |
| 1046 | JALISCO | EL SALTO | 2023 | JALISCO | 1982 | S/D | S/D | MASCULINO |
| 1090 | JALISCO | SAN PEDRO TLAQUEPAQUE | 2025 | CIUDAD DE MEXICO | 1969 | S/D | S/D | MASCULINO |

**CASE_ITEM** (key: `case_id` + `item_type`)

| case_id | item_type | item_status |
|---|---|---|
| 58 | SIGN | recorded, text suppressed |
| 58 | CLOTHING_OR_ACCESSORY | recorded, text suppressed |
| 61 | SIGN | recorded, text suppressed |
| 854 | SCAR | recorded, text suppressed |
| 1046 | SIGN | recorded, text suppressed |
| 1046 | TATTOO | recorded, text suppressed |
| 1046 | CLOTHING_OR_ACCESSORY | recorded, text suppressed |
| 1090 | SIGN | recorded, text suppressed |
| 1090 | CLOTHING_OR_ACCESSORY | recorded, text suppressed |

---

## Step 3 — 2NF → 3NF

**What was wrong:** in `CASE_DATA`, some columns depend on `case_id` only **through another column**.
**Type of problem:** *transitive dependency*.

| Chain | Meaning | Fix |
|---|---|---|
| `case_id → place (found_state + found_municipality)` | state and municipality together describe the *place* where the body was found, not the case itself. A municipality name alone is not enough: **TUXPAN exists in both Jalisco and Veracruz** in this data, so the pair (state, municipality) identifies a place | table `LOCATION` |
| state names (found, birth, electoral) | the same state text appears in 3 columns and is repeated many times (Chihuahua alone appears in 511 rows as found-state) | table `STATE` |
| `case_id → person → gender, birth_year, age, physical description` | these describe the *person*, while admission year and capture date describe the *admission event* | tables `DECEASED_PERSON` and `FORENSIC_CASE` |

`CASE_ITEM` is also split, because the two kinds of item depend on different owners:

- marks on the body (sign, scar, tattoo) belong to the **person** → `IDENTIFYING_MARK`
- things found with the body (clothing, objects) belong to the **case** → `BELONGING`

**Why:** every non-key column now depends on the key, the whole key, and nothing but the key.

**STATE**

| state_id | state_name |
|---|---|
| 7 | CIUDAD DE MEXICO |
| 9 | COLIMA |
| 15 | JALISCO |

**LOCATION**

| location_id | state_id | municipality_or_zone |
|---|---|---|
| 26 | 9 | COLIMA |
| 53 | 15 | ZAPOPAN |
| 36 | 15 | EL SALTO |
| 43 | 15 | SAN PEDRO TLAQUEPAQUE |

**DECEASED_PERSON**

| person_id | gender | birth_year | age_min | age_max | birth_state_id | complexion | skin | eyes |
|---|---|---|---|---|---|---|---|---|
| 58 | MASCULINO | S/D | 103 | 103 | 15 | S/D | MORENO | S/D |
| 61 | MASCULINO | S/D | 60 | 65 | S/D | S/D | MORENO | S/D |
| 854 | MASCULINO | 1962 | S/D | S/D | 15 | DELGADA | MORENO | CAFES |
| 1046 | MASCULINO | 1982 | S/D | S/D | 15 | NO DETERMINABLE | NO DETERMINABLE | NO DETERMINABLE, COLOR NO DETERMINABLE |
| 1090 | MASCULINO | 1969 | S/D | S/D | 7 | ECTOMORFO | MORENO MEDIO | MEDIANOS, COLOR CAFE OSCURO |

**FORENSIC_CASE**

| case_id | person_id | location_id | admission_year | admission_identity (source: NOMBRE DE INGRESO) | record_capture_date |
|---|---|---|---|---|---|
| 58 | 58 | 26 | 2025 | S/D | 24/06/2026 |
| 61 | 61 | 26 | 2020 | S/D | 24/06/2026 |
| 854 | 854 | 53 | 2022 | PFSI | 24/06/2026 |
| 1046 | 1046 | 36 | 2023 | PFSI | 24/06/2026 |
| 1090 | 1090 | 43 | 2025 | PFSI | 24/06/2026 |

**IDENTIFYING_MARK**

| mark_id | person_id | mark_type |
|---|---|---|
| 1 | 58 | SIGN |
| 2 | 61 | SIGN |
| 3 | 854 | SCAR |
| 4 | 1046 | SIGN |
| 5 | 1046 | TATTOO |
| 6 | 1090 | SIGN |

**BELONGING**

| belonging_id | case_id | belonging_type |
|---|---|---|
| 1 | 58 | CLOTHING_OR_ACCESSORY |
| 2 | 1046 | CLOTHING_OR_ACCESSORY |
| 3 | 1090 | CLOTHING_OR_ACCESSORY |

> The IDs above (`state_id`, `location_id`) are provisional numbers for this document (alphabetical order). Final IDs are created in Phase IV.

### Honest note for the presentation

In this public dataset every row is both one person and one admission, so `DECEASED_PERSON` and `FORENSIC_CASE` will have the same number of rows (1,405) and the link is effectively 1-to-1 today. We still separate them because *a person* and *an admission event* are different things, and a real KinTrace system must be able to record a person who is admitted more than once. If your lecturer prefers fewer tables, these two can be merged without breaking the other tables.

### Final result: 6 tables

`STATE`, `LOCATION`, `DECEASED_PERSON`, `FORENSIC_CASE`, `IDENTIFYING_MARK`, `BELONGING`
