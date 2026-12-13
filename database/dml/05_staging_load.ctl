OPTIONS (SKIP=1)
LOAD DATA
CHARACTERSET UTF8
INFILE 'data/staging/deceased_persons_mexico_staging.csv'
APPEND
INTO TABLE stg_deceased_raw
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
TRAILING NULLCOLS
(
  src_row CHAR(1000),
  found_state CHAR(1000),
  found_municipality CHAR(1000),
  found_address CHAR(1000),
  admission_day_month CHAR(1000),
  admission_year CHAR(1000),
  full_name_raw CHAR(1000),
  admission_name CHAR(1000),
  birth_state CHAR(1000),
  birth_municipality CHAR(1000),
  birth_day_month CHAR(1000),
  birth_year CHAR(1000),
  age CHAR(1000),
  gender CHAR(1000),
  curp CHAR(1000),
  electoral_state CHAR(1000),
  electoral_municipality CHAR(1000),
  complexion CHAR(1000),
  height CHAR(1000),
  hair CHAR(1000),
  skin CHAR(1000),
  teeth CHAR(1000),
  facial_hair CHAR(1000),
  eyes CHAR(1000),
  particular_signs CHAR(1000),
  scars CHAR(1000),
  tattoos CHAR(1000),
  clothing CHAR(1000),
  objects CHAR(1000),
  case_file CHAR(1000),
  capture_date CHAR(1000)
)
