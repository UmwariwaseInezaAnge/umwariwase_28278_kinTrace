# Data Dictionary (Phase IV - Oracle design)

This file extends the Phase II dictionary with Oracle data types, constraints, table justifications, the foreign-key decision table, index and view notes.
It is generated from the same definition as the SQL scripts, so the ERD (`erd.png`), this file and `database/ddl/` always match.

![ERD](erd.png)

**Real data and demo data.** The Mexico dataset has no relatives, no hospital or mortuary, and hides every name and identification number (`ANONIMIZADO`). KinTrace needs them, so the load script generates **demo values** for: `facility`, `deceased_person.full_name`, `deceased_person.id_number`, `relative` and the facility of each case. This follows the project rule that the administrator enters a local sample dataset (no connection to NIDA). Demo identification numbers start with `9` and demo phones with `+25078`. Everything else comes from the real dataset.

**Changes from the Phase II design:** four new tables (`FACILITY`, `RELATIVE`, `DECEASED_RELATIVE`, `NOTIFICATION`) for the KinTrace functions; new columns `deceased_person.full_name`, `deceased_person.id_number`, `forensic_case.facility_id`, `registered_at`, `claim_status`, `claimed_at`; the Phase II link person-to-case is drawn as zero-or-many on the case side because a foreign key cannot force at least one child (the rule "every person has a case" is handled by the load and by Phase V procedures). 10 tables in total.

**Constraint names:** `nn_` (not null), `pk_`, `fk_`, `uq_`, `ck_`, `idx_`, `vw_`. The two foreign keys from `deceased_person` to `state` need a column name in the name (`fk_deceased_person_birth_state`, `fk_deceased_person_electoral_state`) because the plain form `fk_<child>_<parent>` would be used twice.

## 1. STATE

**Purpose:** Reference list of states (32 Mexican states plus one special value for people born abroad). Used for the place a body was found, the birth state and the electoral-address state.

**Normalization (3NF):** 3NF: the state name is stored once here instead of being repeated in three columns of 1,189 rows (a transitive/repetition problem found in Phase II).

**Keys:** Surrogate PK (identity): the state name is text that could be corrected later, and a short number is cheaper in foreign keys. `state_name` must be UNIQUE so a state cannot be entered twice.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| state_id | NUMBER(5) | No | PK (identity) | Surrogate primary key; identity so Oracle generates it. |
| state_name | VARCHAR2(50) | No | UQ uq_state_state_name; NOT NULL | Name of the state as written in the dataset (longest value is 23 characters). Required, because a state row without a name is meaningless. |

## 2. LOCATION

**Purpose:** A place where a body was found: a state plus a municipality or forensic zone.

**Normalization (3NF):** 3NF: municipality and state describe the place, not the case. A place used by many cases is stored once. The pair (state, municipality) is the real key because the name TUXPAN exists in both Jalisco and Veracruz.

**Keys:** Surrogate PK (identity). The natural key is the pair (state_id, municipality_or_zone), enforced by a composite UNIQUE constraint.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| location_id | NUMBER(6) | No | PK (identity) | Surrogate primary key. |
| state_id | NUMBER(5) | No | UQ uq_location_state_municipality; FK -> STATE (NO ACTION); NOT NULL | State of the place. Required: every place belongs to a state. |
| municipality_or_zone | VARCHAR2(60) | Yes | UQ uq_location_state_municipality | Municipality, Mexico City borough or forensic zone. Optional because the dataset has no value (S/D) for 349 rows. Longest value is 29 characters. |

## 3. FACILITY

**Purpose:** A hospital or mortuary where a deceased person's body is kept. This is what the visitor is told after identity verification.

**Normalization (3NF):** 3NF: facility name, type and city depend only on the facility. Stored once instead of being repeated on every case.

**Keys:** Surrogate PK (identity); `facility_name` UNIQUE so the same facility is not entered twice.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| facility_id | NUMBER(4) | No | PK (identity) | Surrogate primary key. |
| facility_name | VARCHAR2(100) | No | UQ uq_facility_facility_name; NOT NULL | Name of the hospital or mortuary. Required and unique. |
| facility_type | VARCHAR2(10) | No | CK ck_facility_facility_type; NOT NULL | HOSPITAL or MORTUARY. A CHECK keeps only these two values so reports can group by type. |
| city | VARCHAR2(50) | No | NOT NULL | City or district of the facility. Required so relatives know where to go. |

**CHECK rules in this table:**

| Name | Rule | Why |
|---|---|---|
| `ck_facility_facility_type` | `facility_type IN ('HOSPITAL','MORTUARY')` | Only two kinds of facility exist in the system. |

## 4. DECEASED_PERSON

**Purpose:** One deceased person and their description. Real dataset fields (gender, birth year, age, birth and electoral state, physical description) plus the demo identification fields full_name and id_number required by the KinTrace search.

**Normalization (3NF):** 3NF: every column depends only on person_id. State names moved to STATE (transitive dependency). Marks moved to IDENTIFYING_MARK (repeating group). Relatives moved to RELATIVE/DECEASED_RELATIVE (many-to-many).

**Keys:** Surrogate PK (identity), because the dataset has no ID. `id_number` is the natural identifier used by the search screen, so it is UNIQUE and must be 16 digits.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| person_id | NUMBER(10) | No | PK (identity) | Surrogate primary key. |
| full_name | VARCHAR2(120) | No | NOT NULL | Full name searched by visitors. DEMO value: the dataset hides all names (ANONIMIZADO), so the load generates a sample name. |
| id_number | VARCHAR2(16) | No | UQ uq_deceased_person_id_number; CK ck_deceased_person_id_number; NOT NULL | Identification number searched by visitors. DEMO value (starts with 9, so it cannot be a real national ID). Unique, exactly 16 digits. |
| gender | VARCHAR2(30) | No | CK ck_deceased_person_gender; NOT NULL | MASCULINO, FEMENINO or FEMENINO TRANS (MUJER TRANS) (28 characters). Filled in all 1,405 source rows, so it is required. |
| birth_year | NUMBER(4) | Yes | CK ck_deceased_person_birth_year | Year of birth. Optional: S/D in 290 source rows. Full birth date is hidden in the dataset. |
| age_min | NUMBER(3) | Yes | CK ck_deceased_person_age_min; CK ck_deceased_person_age_range | Lowest age at death. Optional (S/D in 1,312 rows). For an exact age it equals age_max. |
| age_max | NUMBER(3) | Yes | CK ck_deceased_person_age_max; CK ck_deceased_person_age_range | Highest age at death. The source sometimes gives a range such as 60-65. |
| birth_state_id | NUMBER(5) | Yes | FK -> STATE (SET NULL) | State of birth. Optional; becomes NULL if that state row is deleted. |
| electoral_state_id | NUMBER(5) | Yes | FK -> STATE (SET NULL) | State of the electoral address. Optional; becomes NULL if that state row is deleted. |
| complexion | VARCHAR2(40) | Yes | - | Body build after merging spelling variants (longest source value 29). |
| height_m | NUMBER(3,2) | Yes | CK ck_deceased_person_height_m | Height in metres, e.g. 1.73. Optional (S/D in 1,363 rows). |
| hair | VARCHAR2(100) | Yes | - | Free description of hair (longest source value 62). |
| skin | VARCHAR2(50) | Yes | - | Skin colour or tone (longest source value 28). |
| teeth | VARCHAR2(500) | Yes | - | Free text on teeth; the longest source value is 485 characters. |
| facial_hair | VARCHAR2(150) | Yes | - | Beard and moustache description. |
| eyes | VARCHAR2(80) | Yes | - | Eye colour and features (longest source value 45). |

**CHECK rules in this table:**

| Name | Rule | Why |
|---|---|---|
| `ck_deceased_person_id_number` | `REGEXP_LIKE(id_number, '^[0-9]{16}$')` | An identification number is exactly 16 digits. |
| `ck_deceased_person_gender` | `gender IN ('MASCULINO','FEMENINO','FEMENINO TRANS (MUJER TRANS)')` | Only the three values that exist in the dataset. |
| `ck_deceased_person_birth_year` | `birth_year BETWEEN 1900 AND 2026` | A birth year outside this range is a typing error. |
| `ck_deceased_person_age_min` | `age_min BETWEEN 0 AND 120` | Age must be realistic. |
| `ck_deceased_person_age_max` | `age_max BETWEEN 0 AND 120` | Age must be realistic. |
| `ck_deceased_person_age_range` | `age_min <= age_max` | The lowest age cannot be above the highest age. |
| `ck_deceased_person_height_m` | `height_m BETWEEN 0.30 AND 2.50` | Blocks heights typed in centimetres (165 instead of 1.65). |

## 5. FORENSIC_CASE

**Purpose:** One admission (registration) of a deceased person to a hospital or mortuary. Holds where the body was found, where it is kept now, when it was registered and whether it has been claimed.

**Normalization (3NF):** 3NF: all columns depend on case_id only. Person facts are in DECEASED_PERSON, place facts in LOCATION and FACILITY.

**Keys:** Surrogate PK (identity). A person may in future be admitted twice, so person_id is NOT unique here.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| case_id | NUMBER(10) | No | PK (identity) | Surrogate primary key. |
| person_id | NUMBER(10) | No | FK -> DECEASED_PERSON (NO ACTION); NOT NULL | The deceased person of this case. Required. |
| location_id | NUMBER(6) | No | FK -> LOCATION (NO ACTION); NOT NULL | Place where the body was found. Required. |
| facility_id | NUMBER(4) | No | FK -> FACILITY (NO ACTION); NOT NULL | Hospital or mortuary where the body is kept. Required (DEMO assignment: the dataset has no facility). |
| admission_year | NUMBER(4) | Yes | CK ck_forensic_case_admission_year | Year of admission. Optional (S/D in 464 rows). Cleaning sets 3 impossible years (2027, 2028, 3027) to NULL. |
| admission_identity | VARCHAR2(30) | Yes | CK ck_forensic_case_admission_identity | UNIDENTIFIED_AT_ADMISSION (source PFSI) or NAME_SUPPRESSED (a name existed but was removed). NULL when unknown. |
| record_capture_date | DATE | No | CK ck_forensic_case_capture_date; NOT NULL | Date the case was entered in the source dataset. Present in all rows. |
| registered_at | TIMESTAMP | No | CK ck_forensic_case_claimed_at; NOT NULL; DEFAULT SYSTIMESTAMP | Registration date and time. Starts the 24-hour rule. Defaults to now for new registrations; the loaded rows use the capture date. |
| claim_status | VARCHAR2(10) | No | CK ck_forensic_case_claim_status; CK ck_forensic_case_claim_consistency; NOT NULL; DEFAULT 'UNCLAIMED' | UNCLAIMED or CLAIMED. Default UNCLAIMED because every new registration starts unclaimed. |
| claimed_at | TIMESTAMP | Yes | CK ck_forensic_case_claim_consistency; CK ck_forensic_case_claimed_at | When the body was claimed. NULL while unclaimed. |

**CHECK rules in this table:**

| Name | Rule | Why |
|---|---|---|
| `ck_forensic_case_claim_status` | `claim_status IN ('UNCLAIMED','CLAIMED')` | Only two states of a case. |
| `ck_forensic_case_admission_year` | `admission_year BETWEEN 2005 AND 2026` | The dataset covers 2005 to 2026. |
| `ck_forensic_case_admission_identity` | `admission_identity IN ('UNIDENTIFIED_AT_ADMISSION','NAME_SUPPRESSED')` | Only the two codes produced from the source. |
| `ck_forensic_case_capture_date` | `record_capture_date >= DATE '2005-01-01'` | A capture date before the dataset period is an error. |
| `ck_forensic_case_claim_consistency` | `(claim_status = 'CLAIMED' AND claimed_at IS NOT NULL) OR (claim_status = 'UNCLAIMED' AND claimed_at IS NULL)` | A claimed case must have a claim time; an unclaimed one must not. |
| `ck_forensic_case_claimed_at` | `claimed_at IS NULL OR claimed_at >= registered_at` | A body cannot be claimed before it was registered. |

## 6. IDENTIFYING_MARK

**Purpose:** A distinctive mark on a person's body (sign, scar or tattoo). A row exists when the source says a mark was recorded.

**Normalization (3NF):** 3NF: created to remove the repeating group SENAS PARTICULARES / CICATRICES / TATUAJES (three columns of the same kind of fact).

**Keys:** Surrogate PK (identity); a person can have many marks of the same type, so no natural key exists.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| mark_id | NUMBER(10) | No | PK (identity) | Surrogate primary key. |
| person_id | NUMBER(10) | No | FK -> DECEASED_PERSON (CASCADE); NOT NULL | Person who has the mark. Required. |
| mark_type | VARCHAR2(10) | No | CK ck_identifying_mark_mark_type; NOT NULL | SIGN, SCAR or TATTOO. |
| description | VARCHAR2(500) | Yes | - | Description and position of the mark. Always NULL in this public dataset (text removed for privacy). |

**CHECK rules in this table:**

| Name | Rule | Why |
|---|---|---|
| `ck_identifying_mark_mark_type` | `mark_type IN ('SIGN','SCAR','TATTOO')` | Only the three kinds in the source. |

## 7. BELONGING

**Purpose:** An item (clothing, accessory or object) found with the body in a case.

**Normalization (3NF):** 3NF: created to remove the repeating group PRENDAS Y/U OBJETOS / OBJETOS.

**Keys:** Surrogate PK (identity); no natural key.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| belonging_id | NUMBER(10) | No | PK (identity) | Surrogate primary key. |
| case_id | NUMBER(10) | No | FK -> FORENSIC_CASE (CASCADE); NOT NULL | Case in which the item was found. Required. |
| belonging_type | VARCHAR2(25) | No | CK ck_belonging_belonging_type; NOT NULL | CLOTHING_OR_ACCESSORY or OTHER_OBJECT. |
| description | VARCHAR2(500) | Yes | - | Description of the item. Always NULL in this public dataset. |

**CHECK rules in this table:**

| Name | Rule | Why |
|---|---|---|
| `ck_belonging_belonging_type` | `belonging_type IN ('CLOTHING_OR_ACCESSORY','OTHER_OBJECT')` | Only the two kinds in the source. |

## 8. RELATIVE

**Purpose:** A registered relative of one or more deceased persons: identification number and contact details used for verification and notification. All rows are DEMO data typed in by the administrator in the real system; the dataset contains no relatives.

**Normalization (3NF):** 3NF: the relative's name, phone and e-mail depend on the relative, not on the deceased person, so they are stored once. Created together with DECEASED_RELATIVE to resolve a many-to-many relationship (one relative can belong to several deceased persons).

**Keys:** Surrogate PK (identity). `id_number` is UNIQUE: it is what the visitor types for verification, so two relatives cannot share it.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| relative_id | NUMBER(10) | No | PK (identity) | Surrogate primary key. |
| full_name | VARCHAR2(120) | No | NOT NULL | Name of the relative. Required. |
| id_number | VARCHAR2(16) | No | UQ uq_relative_id_number; CK ck_relative_id_number; NOT NULL | Identification number compared with the visitor's number. Unique, exactly 16 digits. |
| phone | VARCHAR2(20) | No | CK ck_relative_phone; NOT NULL | Phone number for SMS notification, international format (+250...). Required because notification is automatic. |
| email | VARCHAR2(120) | Yes | CK ck_relative_email | Optional e-mail for e-mail notification. |

**CHECK rules in this table:**

| Name | Rule | Why |
|---|---|---|
| `ck_relative_id_number` | `REGEXP_LIKE(id_number, '^[0-9]{16}$')` | An identification number is exactly 16 digits. |
| `ck_relative_phone` | `REGEXP_LIKE(phone, '^\+[0-9]{8,15}$')` | Phone must start with + and have 8 to 15 digits. |
| `ck_relative_email` | `email IS NULL OR email LIKE '%@%'` | An e-mail must contain @. |

## 9. DECEASED_RELATIVE

**Purpose:** Junction table: links a deceased person to a registered relative and says how they are related. The system requires at least three relatives per deceased person.

**Normalization (3NF):** 3NF: `relationship` depends on the pair (person, relative), so it belongs in the junction. The composite key has no partial dependency.

**Keys:** Composite natural PK (person_id, relative_id): the same relative cannot be linked twice to the same person. No surrogate is needed.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| person_id | NUMBER(10) | No | PK pk_deceased_relative; FK -> DECEASED_PERSON (CASCADE); NOT NULL | The deceased person. Part of the primary key. |
| relative_id | NUMBER(10) | No | PK pk_deceased_relative; FK -> RELATIVE (NO ACTION); NOT NULL | The relative. Part of the primary key. |
| relationship | VARCHAR2(10) | No | CK ck_deceased_relative_relationship; NOT NULL | PARENT, CHILD, SPOUSE, SIBLING or OTHER. |

**CHECK rules in this table:**

| Name | Rule | Why |
|---|---|---|
| `ck_deceased_relative_relationship` | `relationship IN ('PARENT','CHILD','SPOUSE','SIBLING','OTHER')` | Controlled list of relationships. |

## 10. NOTIFICATION

**Purpose:** A message to a relative about an unclaimed body (SMS or e-mail). Created automatically after 24 hours; cancelled when the body is claimed.

**Normalization (3NF):** 3NF: all columns depend on notification_id. The recipient contact is copied at send time so the history stays correct if the relative's details change.

**Keys:** Surrogate PK (identity); several messages can be sent for the same case and relative.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| notification_id | NUMBER(10) | No | PK (identity) | Surrogate primary key. |
| case_id | NUMBER(10) | No | FK -> FORENSIC_CASE (CASCADE); NOT NULL | Case the message is about. Required. |
| relative_id | NUMBER(10) | Yes | FK -> RELATIVE (SET NULL) | Relative who receives the message. Optional so the message history stays if the relative row is deleted. |
| channel | VARCHAR2(5) | No | CK ck_notification_channel; NOT NULL; DEFAULT 'SMS' | SMS or EMAIL. Default SMS. |
| recipient | VARCHAR2(120) | No | NOT NULL | Phone number or e-mail the message was sent to (copied when created). |
| message_text | VARCHAR2(500) | No | NOT NULL | Text sent to the relative: deceased person's name and the hospital or mortuary. |
| status | VARCHAR2(10) | No | CK ck_notification_status; CK ck_notification_sent_at; NOT NULL; DEFAULT 'PENDING' | PENDING, SENT, CANCELLED or FAILED. Default PENDING. Set to CANCELLED when the body is claimed. |
| scheduled_at | TIMESTAMP | No | NOT NULL; DEFAULT SYSTIMESTAMP | When the message is due. |
| sent_at | TIMESTAMP | Yes | CK ck_notification_sent_at | When it was sent. NULL until sent. |

**CHECK rules in this table:**

| Name | Rule | Why |
|---|---|---|
| `ck_notification_channel` | `channel IN ('SMS','EMAIL')` | Only two channels. |
| `ck_notification_status` | `status IN ('PENDING','SENT','CANCELLED','FAILED')` | Controlled list of statuses. |
| `ck_notification_sent_at` | `(status = 'SENT' AND sent_at IS NOT NULL) OR (status <> 'SENT' AND sent_at IS NULL)` | A message is SENT exactly when it has a sent time. |

## Referential actions (Task 4)

### Rules available in Oracle

| Rule | Oracle support | What happens when the parent changes | When and why to apply it |
|---|---|---|---|
| ON DELETE CASCADE | Supported | When the parent row is deleted, Oracle automatically deletes all its child rows. | When the child has no meaning without the parent: a mark without its person, a belonging without its case. It saves the application from deleting children one by one. Dangerous for history tables, so it is used only for dependent details. |
| ON DELETE SET NULL | Supported (FK column must be nullable) | The parent is deleted and the child row stays, but its foreign key column becomes NULL. | When the child is still valuable on its own: a notification kept as history after a relative is removed, a person kept after a state row is removed. |
| NO ACTION / RESTRICT | NO ACTION is the default (no clause written). RESTRICT is not supported in Oracle. | Oracle refuses to delete the parent while any child row exists (ORA-02292). Nothing changes. | When history must never be lost: a person who has a case, a facility that holds bodies, a relative still linked to a deceased person. The user must delete or move the children first, on purpose. |
| ON UPDATE CASCADE | Not supported in Oracle | Not available: Oracle cannot copy a changed parent key to the child rows. | Not needed here: all primary keys are surrogate identity numbers that never change. |

### Foreign-key decision table

| Foreign key name | Child table | Parent table | Rule chosen | Why this rule |
|---|---|---|---|---|
| `fk_location_state` | LOCATION | STATE | NO ACTION | A state that has places must not be deleted by accident; the delete is refused. |
| `fk_deceased_person_birth_state` | DECEASED_PERSON | STATE | ON DELETE SET NULL | The person stays on record if the state row is removed. |
| `fk_deceased_person_electoral_state` | DECEASED_PERSON | STATE | ON DELETE SET NULL | The person stays on record if the state row is removed. |
| `fk_forensic_case_person` | FORENSIC_CASE | DECEASED_PERSON | NO ACTION | Case history must never be lost by deleting the person. |
| `fk_forensic_case_location` | FORENSIC_CASE | LOCATION | NO ACTION | A place used by cases cannot be deleted. |
| `fk_forensic_case_facility` | FORENSIC_CASE | FACILITY | NO ACTION | A facility that holds bodies cannot be deleted. |
| `fk_identifying_mark_person` | IDENTIFYING_MARK | DECEASED_PERSON | ON DELETE CASCADE | A mark has no meaning without its person. |
| `fk_belonging_case` | BELONGING | FORENSIC_CASE | ON DELETE CASCADE | An item found with a body has no meaning without its case. |
| `fk_deceased_relative_person` | DECEASED_RELATIVE | DECEASED_PERSON | ON DELETE CASCADE | Links are meaningless without the person. |
| `fk_deceased_relative_relative` | DECEASED_RELATIVE | RELATIVE | NO ACTION | A relative who is still linked to a deceased person cannot be deleted; the link must be removed first. |
| `fk_notification_case` | NOTIFICATION | FORENSIC_CASE | ON DELETE CASCADE | Messages about a case are deleted with the case. |
| `fk_notification_relative` | NOTIFICATION | RELATIVE | ON DELETE SET NULL | The message history stays even if the relative is removed (the recipient column keeps the contact). |

12 foreign keys: 4 CASCADE, 3 SET NULL, 5 NO ACTION. Each rule is demonstrated in `database/tests/09_cascade_tests.sql`.

### How key updates are handled without ON UPDATE CASCADE

Oracle cannot cascade a changed primary key to child rows. In KinTrace this is avoided by design: every primary key is a surrogate identity number (`GENERATED ALWAYS AS IDENTITY`) that nobody can edit and that has no business meaning. Values that people may correct, such as `full_name` or `id_number`, are not keys of any foreign key. If a natural key ever had to change, the safe way is to insert the new parent row, update the child rows to point to it, and then delete the old parent row inside one transaction.

## Indexes (Task 5)

| Index | Table | Column(s) | Kind | Why (one line) |
|---|---|---|---|---|
| `idx_deceased_person_birth_state_id` | DECEASED_PERSON | birth_state_id | FK | Join and delete-check on the birth-state foreign key. |
| `idx_deceased_person_electoral_state_id` | DECEASED_PERSON | electoral_state_id | FK | Join and delete-check on the electoral-state foreign key. |
| `idx_forensic_case_person_id` | FORENSIC_CASE | person_id | FK | Finds the cases of a person; avoids a full scan when a person is deleted. |
| `idx_forensic_case_location_id` | FORENSIC_CASE | location_id | FK | Joins to LOCATION and reports by place. |
| `idx_forensic_case_facility_id` | FORENSIC_CASE | facility_id | FK | Joins to FACILITY; lists the bodies held by a facility. |
| `idx_identifying_mark_person_id` | IDENTIFYING_MARK | person_id | FK | Marks of a person; cascade delete from the person. |
| `idx_belonging_case_id` | BELONGING | case_id | FK | Belongings of a case; cascade delete from the case. |
| `idx_deceased_relative_relative_id` | DECEASED_RELATIVE | relative_id | FK | Finds all persons linked to a relative (the verification step); person_id is already covered by the primary key index. |
| `idx_notification_case_id` | NOTIFICATION | case_id | FK | Notifications of a case; cascade delete from the case. |
| `idx_notification_relative_id` | NOTIFICATION | relative_id | FK | Notifications of a relative; SET NULL when the relative is deleted. |
| `idx_deceased_person_upper_name` | DECEASED_PERSON | UPPER(full_name) | FUNCTION-BASED | The visitor search finds a person by name without caring about upper/lower case: WHERE UPPER(full_name) = UPPER(:name) can use this index. |
| `idx_forensic_case_claim_registered` | FORENSIC_CASE | claim_status, registered_at | COMPOSITE | The 24-hour job looks for UNCLAIMED cases registered more than 24 hours ago. |
| `idx_notification_status_scheduled` | NOTIFICATION | status, scheduled_at | COMPOSITE | The sender looks for PENDING notifications that are due. |

`location.state_id` is the first column of the unique index of `uq_location_state_municipality`, and `deceased_relative.person_id` is the first column of the primary key index, so both foreign keys are already indexed and no extra index is created.
All indexes, and the indexes behind every PK and UNIQUE constraint, are stored in the index tablespace `kintrace_idx`. The execution plan before and after an index is in `queries/index_plan_demo.sql`.

## Views (Task 6)

| View | What it is for | Protection |
|---|---|---|
| `vw_case_report` | Reporting view: joins 5 tables (case, person, location, state, facility) into one readable result for the administrator. | Plain view |
| `vw_facility_summary` | Summary view: GROUP BY facility with totals of cases, unclaimed and claimed. | Plain view |
| `vw_public_deceased_info` | Protected view: only name, hospital/mortuary and claim status; this is what a verified visitor may see. | WITH READ ONLY: it is for looking up only, and no one can insert, update or delete through it; it hides identification numbers and relatives. |
| `vw_unclaimed_over_24h` | Work view: unclaimed cases older than 24 hours with their number of relatives; the list the notification step uses in Phase V. | WITH READ ONLY |
