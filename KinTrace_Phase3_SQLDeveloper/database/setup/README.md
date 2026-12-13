# Phase III in SQL Developer (KinTrace)

**Student:** Umwariwase Ineza Ange  
**Student ID:** 28278  
**Group:** i  
**Project:** KinTrace  
**PDB:** `I_28278_KINTRACE_DB`

## 1. Database Connections

Two SQL Developer connections are used for this project:

**SYSDBA_XE — Administrative connection**
- Username: `SYS`
- Role: `SYSDBA`
- Hostname: `localhost`
- Port: `1521`
- Service name: `XE`
- Purpose: Creating and managing the KinTrace PDB and performing administrative operations.

**kintrace_admin — KinTrace project connection**
- Username: `UMWARIWASE_ADMIN`
- Role: `Default`
- Hostname: `localhost`
- Port: `1521`
- Service name: `i_28278_kintrace_db`
- Purpose: Connecting directly to the KinTrace PDB for project development and verification.

Use the appropriate connection specified in each task. Do not share database passwords in this README.

## 2. Running the SQL Scripts

Open each script in SQL Developer using **File → Open**. Select the appropriate database connection and press **F5 (Run Script)**.

Run the scripts in the following order:

| Script | Task | Description |
|---|---|---|
| `01_create_pdb.sql` | Task 1 | Create and open the KinTrace PDB. |
| `02_create_user.sql` | Task 2 | Create the database administrator and configure the connection. |
| `03_tablespaces.sql` | Task 3 | Create and configure the project tablespaces. |
| `04_archive_log.sql` | Task 4 | Configure and verify ARCHIVELOG mode. |
| `05_verify.sql` | Task 5 | Verify the PDB, administrator, tablespaces, and ARCHIVELOG configuration. |
| `06_em_express.sql` | Task 6 | Configure and verify the EM Express HTTPS port. |

Use the `SYSDBA_XE` connection for administrative operations and the `kintrace_admin` connection for ordinary project operations where applicable.

## 3. ARCHIVELOG Configuration

Task 4 requires a database restart to enable ARCHIVELOG mode.

- Part A: Configure the archive destination and related settings.
- Part B: Perform the database restart and enable ARCHIVELOG mode using SQL*Plus on the local Windows computer.

The final configuration was verified using `ARCHIVE LOG LIST` and a query on `V$DATABASE`.

Archive destination:

`C:\APP\SMILE\PRODUCT\21C\ORADATA\XE\ARCHIVELOG`

## 4. EM Express Configuration

For Task 6, the HTTPS port was configured using the student ID-based port number:

**HTTPS Port:** `5578`

After running `06_em_express.sql`, open the following address in a web browser:

`https://localhost:5578/em`

Log in using the `UMWARIWASE_ADMIN` account and leave the Container Name field empty.

The EM Express dashboard and **Storage → Tablespaces** were accessed successfully.

## 5. Evidence and Screenshots

Check the Script Output tab after running each SQL script. Capture screenshots showing the relevant commands and successful results.

The screenshots and SQL scripts are retained in the project folders as evidence of the completed tasks.

**Note:** The actual PDB name used throughout this project is `I_28278_KINTRACE_DB`. Do not use the obsolete PDB name `i_28278_umwariwase_kintrace_db`.