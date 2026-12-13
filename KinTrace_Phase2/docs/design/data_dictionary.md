# Data Dictionary (Logical Design)

Covers all **6 tables** of the KinTrace Phase II design. Oracle data types and sizes are **not** included: they belong to Phase IV.

**Required** = the column must always have a value (NOT NULL). **Unique** = no two rows may share the same value.
A column is *not required* when the real dataset has missing values for it (`S/D`, blank or `ANONIMIZADO`).

## STATE

Reference list of states (plus one special value for people born abroad). Used by LOCATION and DECEASED_PERSON so state names are stored once.

| Column | Meaning | Required | Unique |
|---|---|---|---|
| state_id | Unique number that identifies a state. | Yes | Yes |
| state_name | Name of the state, e.g. JALISCO. Also contains `NACIDO EN EL EXTRANJERO` for a person born outside Mexico (not a state). | Yes | Yes |

## LOCATION

A place where a body was found: a state plus a municipality or forensic zone.

| Column | Meaning | Required | Unique |
|---|---|---|---|
| location_id | Unique number that identifies a place. | Yes | Yes |
| state_id | The state of this place (link to STATE). | Yes | No |
| municipality_or_zone | Municipality, Mexico City borough, or forensic zone where the body was found (source field has `S/D` in 349 rows). | No | No (but the pair state_id + municipality_or_zone must be unique) |

## DECEASED_PERSON

One identified deceased person and their recorded description.

| Column | Meaning | Required | Unique |
|---|---|---|---|
| person_id | Unique number that identifies a person. | Yes | Yes |
| gender | Gender recorded on the family-search sheet: MASCULINO, FEMENINO or FEMENINO TRANS (MUJER TRANS). | Yes | No |
| birth_year | Year of birth (full birth date is hidden in the dataset). | No | No |
| age_min | Lowest age at death in years. For an exact age it equals age_max. | No | No |
| age_max | Highest age at death in years (the source sometimes gives a range such as 60-65). | No | No |
| birth_state_id | State of birth according to the electoral register (link to STATE). | No | No |
| electoral_state_id | State of the registered electoral address (link to STATE). | No | No |
| complexion | Body build, e.g. DELGADA, MEDIANA, ROBUSTA. | No | No |
| height_m | Height in metres. | No | No |
| hair | Free description of hair (type, colour, length). | No | No |
| skin | Skin colour or tone. | No | No |
| teeth | Condition and features of the teeth (free text). | No | No |
| facial_hair | Beard, moustache and sideburns description. | No | No |
| eyes | Eye colour and features. | No | No |

## FORENSIC_CASE

One admission of a deceased person to a forensic service. One row of the source sheet = one case.

| Column | Meaning | Required | Unique |
|---|---|---|---|
| case_id | Unique number that identifies a case. | Yes | Yes |
| person_id | The deceased person of this case (link to DECEASED_PERSON). | Yes | No (see note) |
| location_id | Where the body was found (link to LOCATION). | Yes | No |
| admission_year | Year the person was admitted to the forensic service (day and month are hidden). | No | No |
| admission_identity | How the person was known at admission: UNIDENTIFIED_AT_ADMISSION (source `PFSI`) or NAME_SUPPRESSED (a name existed but was removed). Empty when unknown. | No | No |
| record_capture_date | Date when the case was entered in this dataset. | Yes | No |

## IDENTIFYING_MARK

A distinctive mark on the body of a person (sign, scar or tattoo). A row exists when the source says a mark was recorded.

| Column | Meaning | Required | Unique |
|---|---|---|---|
| mark_id | Unique number that identifies a mark. | Yes | Yes |
| person_id | The person who has this mark (link to DECEASED_PERSON). | Yes | No |
| mark_type | Kind of mark: SIGN (particular sign), SCAR or TATTOO. | Yes | No |
| description | Description and position of the mark. Empty in this public dataset because the text was removed for privacy. | No | No |

## BELONGING

An item (clothing, accessory or object) found with the body in a case. A row exists when the source says an item was recorded.

| Column | Meaning | Required | Unique |
|---|---|---|---|
| belonging_id | Unique number that identifies an item. | Yes | Yes |
| case_id | The case in which the item was found (link to FORENSIC_CASE). | Yes | No |
| belonging_type | Kind of item: CLOTHING_OR_ACCESSORY or OTHER_OBJECT. | Yes | No |
| description | Description of the item. Empty in this public dataset because the text was removed for privacy. | No | No |

## Notes

- **FORENSIC_CASE.person_id** is not unique in the design (a person could be admitted twice). In this dataset each person has exactly one case.
- **LOCATION**: the *pair* (state_id, municipality_or_zone) is unique. The municipality name alone is not, e.g. TUXPAN exists in both Jalisco and Veracruz.
- **Primary keys** are new numbers created in Phase IV. The source file has no key.
- **Foreign keys:** LOCATION.state_id, DECEASED_PERSON.birth_state_id, DECEASED_PERSON.electoral_state_id → STATE; FORENSIC_CASE.person_id → DECEASED_PERSON; FORENSIC_CASE.location_id → LOCATION; IDENTIFYING_MARK.person_id → DECEASED_PERSON; BELONGING.case_id → FORENSIC_CASE.
