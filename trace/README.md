# SQL Trace and TKPROF Performance Comparison (Phase VI, Task 5)

**Student:** Umwariwase Ineza Ange  
**Student ID:** 28278 · **Group:** i  
**PDB:** `I_28278_KINTRACE_DB` (Oracle Database 21c XE)  
**Script:** `trace/01_trace_transactions.sql`

## 1. Transactions Traced

| Attribute | Transaction 1 (`KT_TX1_REGISTER`) | Transaction 2 (`KT_TX2_BULK`) |
|---|---|---|
| Business task | Register 1 deceased person + 1 forensic case + 3 relatives | Generate & dispatch overdue 24h notifications for all eligible cases |
| PL/SQL subprogram | `SP_REGISTER_DECEASED` | `PKG_KINTRACE_NOTIFY.GENERATE_NOTIFICATIONS` |
| Processing style | Individual transactional statements + trigger audit logging | Explicit parameterized cursor + `BULK COLLECT LIMIT 500` + `FORALL` |
| TKPROF report | [tx1_register.prf](tx1_register.prf) | [tx2_bulk.prf](tx2_bulk.prf) |

## 2. Actual TKPROF Performance Comparison

Formatted with:
```cmd
tkprof "<trace_file>" "trace/<output>.prf" sys=no sort=prsela,exeela,fchela waits=yes
```

| Measure (Actual TKPROF Results) | Transaction 1 — Registration (`tx1_register.prf`) | Transaction 2 — Bulk Notification (`tx2_bulk.prf`) |
|---|---|---|
| **Non-recursive Parse** (count / CPU / elapsed) | `4 / 0.05s / 0.05s` | `4 / 0.00s / 0.00s` |
| **Non-recursive Execute** (count / CPU / elapsed) | `5 / 0.01s / 0.03s` | `5 / 0.00s / 0.01s` |
| **Non-recursive Fetch** (count / CPU / elapsed) | `0 / 0.00s / 0.00s` | `0 / 0.00s / 0.00s` |
| **Recursive Parse** (count / CPU / elapsed) | `130 / 0.05s / 0.05s` | `31 / 0.00s / 0.00s` |
| **Recursive Execute** (count / CPU / elapsed) | `268 / 0.21s / 0.23s` | `231 / 0.31s / 0.41s` |
| **Recursive Fetch** (count / CPU / elapsed) | `365 / 0.03s / 0.04s` | `37 / 0.01s / 0.03s` |
| **Total Rows Processed (recursive)** | `1,359` | `11,614` |
| **SQL Statements in Trace** | `18` user / `68` internal (`50` unique) | `9` user / `12` internal (`20` unique) |
| **`INSERT INTO NOTIFICATION`** (executes / rows / elapsed) | Not present | **`8` executes / `3,798` rows / `0.21s`** |
| **Cursor `SELECT`** (fetches / rows / elapsed) | Not present | **`8` fetches / `3,798` rows / `0.06s`** |
| **`UPDATE NOTIFICATION`** (executes / rows / elapsed) | Not present | **`1` execute / `3,798` rows / `0.13s`** (`IDX_NOTIFICATION_STATUS_SCHEDULED`) |
| **Largest Elapsed Time Statement** | Anonymous PL/SQL registration block (`0.07s` non-recursive) | `INSERT INTO NOTIFICATION` via `FORALL` (`0.21s` for 3,798 rows) |

## 3. Key Takeaways
- **`FORALL` verified by TKPROF:** Inserting **3,798 rows** required only **8 SQL executions** (`ceil(3798 / 500) = 8`), eliminating 3,790 PL/SQL-to-SQL context switches (~0.055 ms per notification).
- **`BULK COLLECT` verified by TKPROF:** Fetching **3,798 rows** took only **8 fetches** (`0.06s`).
- **Phase IV Index Verified in Execution Plan:** The dispatch `UPDATE` used `INDEX RANGE SCAN IDX_NOTIFICATION_STATUS_SCHEDULED` to update all 3,798 notifications in `0.13s`.
