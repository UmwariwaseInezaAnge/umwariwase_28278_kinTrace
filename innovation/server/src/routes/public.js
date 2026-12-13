import express from 'express';
import rateLimit from 'express-rate-limit';
import { withConnection, oracledb, SCHEMA, formatOracleError, getPoolStatus } from '../db/oracle.js';

const router = express.Router();

const verifyLimiter = rateLimit({
  windowMs: 60 * 1000,
  max: 30,
  standardHeaders: true,
  legacyHeaders: false,
  message: {
    error: 'RATE_LIMITED',
    message: 'Too many verification requests. Please wait one minute before trying again.',
  },
});

// Public aggregate statistics ONLY — zero personal identifiers exposed
router.get('/stats', async (_req, res) => {
  try {
    const data = await withConnection('owner', async (conn) => {
      const counts = await conn.execute(`
        SELECT
          (SELECT COUNT(*) FROM ${SCHEMA}.deceased_person) AS total_deceased,
          (SELECT COUNT(*) FROM ${SCHEMA}.forensic_case) AS total_cases,
          (SELECT COUNT(*) FROM ${SCHEMA}.forensic_case WHERE claim_status = 'UNCLAIMED') AS unclaimed_cases,
          (SELECT COUNT(*) FROM ${SCHEMA}.forensic_case WHERE claim_status = 'CLAIMED') AS claimed_cases,
          (SELECT COUNT(*) FROM ${SCHEMA}.facility) AS total_facilities,
          (SELECT COUNT(*) FROM ${SCHEMA}.relative) AS total_relatives,
          (SELECT COUNT(*) FROM ${SCHEMA}.state) AS total_states,
          (SELECT COUNT(*) FROM ${SCHEMA}.audit_log) AS total_audit_events,
          ${SCHEMA}.fn_day_status() AS today_rule_status,
          TO_CHAR(SYSDATE, 'YYYY-MM-DD') AS db_date,
          TO_CHAR(SYSDATE, 'FMDay', 'NLS_DATE_LANGUAGE=ENGLISH') AS db_day_name,
          SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb_name
        FROM dual
      `);
      return counts.rows[0];
    });

    res.json({
      stats: {
        totalDeceased: data.TOTAL_DECEASED,
        totalCases: data.TOTAL_CASES,
        unclaimedCases: data.UNCLAIMED_CASES,
        claimedCases: data.CLAIMED_CASES,
        totalFacilities: data.TOTAL_FACILITIES,
        totalRelatives: data.TOTAL_RELATIVES,
        totalStates: data.TOTAL_STATES,
        totalAuditEvents: data.TOTAL_AUDIT_EVENTS,
        todayRuleStatus: data.TODAY_RULE_STATUS,
        dbDate: data.DB_DATE,
        dbDayName: data.DB_DAY_NAME,
        pdbName: data.PDB_NAME,
      },
      database: getPoolStatus(),
    });
  } catch (err) {
    const formatted = formatOracleError(err);
    res.status(formatted.status).json(formatted);
  }
});

// Public partner facility directory (non-sensitive institutional directory)
router.get('/facilities', async (_req, res) => {
  try {
    const rows = await withConnection('owner', async (conn) => {
      const result = await conn.execute(`
        SELECT facility_id, facility_name, facility_type, city
        FROM ${SCHEMA}.facility
        ORDER BY facility_id
      `);
      return result.rows;
    });
    res.json({
      facilities: rows.map((r) => ({
        facilityId: r.FACILITY_ID,
        facilityName: r.FACILITY_NAME,
        facilityType: r.FACILITY_TYPE,
        city: r.CITY,
      })),
    });
  } catch (err) {
    const formatted = formatOracleError(err);
    res.status(formatted.status).json(formatted);
  }
});

// CORE PUBLIC WORKFLOW: Verify visitor relationship strictly via Oracle PL/SQL SP_VERIFY_VISITOR
router.post('/verify', verifyLimiter, async (req, res) => {
  const deceasedSearch = String(req.body?.deceasedSearch || '').trim();
  const visitorId = String(req.body?.visitorId || '').trim();

  if (!deceasedSearch) {
    return res.status(400).json({
      error: 'MISSING_SEARCH',
      message: "Please enter the deceased person's full name or 16-digit identification number.",
    });
  }

  if (!/^\d{16}$/.test(visitorId)) {
    return res.status(400).json({
      error: 'INVALID_VISITOR_ID',
      message: 'Your identification number must be exactly 16 numeric digits.',
    });
  }

  try {
    const result = await withConnection('visitor', async (conn) => {
      const call = await conn.execute(
        `BEGIN
           ${SCHEMA}.sp_verify_visitor(
             p_search     => :p_search,
             p_visitor_id => :p_visitor_id,
             p_result     => :p_result,
             p_full_name  => :p_full_name,
             p_location   => :p_location
           );
         END;`,
        {
          p_search: { dir: oracledb.BIND_IN, type: oracledb.STRING, val: deceasedSearch },
          p_visitor_id: { dir: oracledb.BIND_IN, type: oracledb.STRING, val: visitorId },
          p_result: { dir: oracledb.BIND_OUT, type: oracledb.STRING, maxSize: 30 },
          p_full_name: { dir: oracledb.BIND_OUT, type: oracledb.STRING, maxSize: 200 },
          p_location: { dir: oracledb.BIND_OUT, type: oracledb.STRING, maxSize: 400 },
        }
      );

      const status = call.outBinds.p_result;
      const fullName = status === 'GRANTED' ? call.outBinds.p_full_name : null;
      const location = status === 'GRANTED' ? call.outBinds.p_location : null;

      return { status, fullName, location };
    });

    const messages = {
      GRANTED:
        'Identity verified via Oracle SP_VERIFY_VISITOR. Authorized holding-location details are displayed below.',
      DENIED:
        'Verification denied. Your identification number does not match a registered relative for this record. For privacy protection, no holding details are disclosed.',
      NOT_FOUND:
        'No matching deceased person record was found. Please verify the spelling of the full name or search using their 16-digit identification number.',
      AMBIGUOUS:
        'Multiple records share this name. Please search using the deceased person’s exact 16-digit identification number to narrow your request.',
    };

    return res.json({
      verified: result.status === 'GRANTED',
      status: result.status,
      message: messages[result.status] || 'Verification completed.',
      record:
        result.status === 'GRANTED'
          ? {
              fullName: result.fullName,
              location: result.location,
            }
          : null,
      procedure: `${SCHEMA}.SP_VERIFY_VISITOR`,
      checkedAt: new Date().toISOString(),
    });
  } catch (err) {
    const formatted = formatOracleError(err);
    return res.status(formatted.status).json(formatted);
  }
});

// Project Showcase (Phases 0-VI) backed by live Oracle metadata (non-PII)
router.get('/phases', async (_req, res) => {
  try {
    const liveData = await withConnection('owner', async (conn) => {
      const objectsRes = await conn.execute(`
        SELECT object_type, object_name, status
        FROM user_objects
        WHERE object_type IN ('TABLE','VIEW','FUNCTION','PROCEDURE','PACKAGE','TRIGGER')
        ORDER BY object_type, object_name
      `);

      const cleaningRes = await conn.execute(`
        SELECT step_no, step_name, rows_changed
        FROM ${SCHEMA}.cleaning_log
        ORDER BY step_no
      `).catch(() => ({ rows: [] }));

      const testSummaryRes = await conn.execute(`
        SELECT
          COUNT(*) AS total_tests,
          SUM(CASE WHEN UPPER(result) = 'PASS' THEN 1 ELSE 0 END) AS passed_tests
        FROM ${SCHEMA}.test_log
      `).catch(() => ({ rows: [{ TOTAL_TESTS: 0, PASSED_TESTS: 0 }] }));

      const constraintsRes = await conn.execute(`
        SELECT constraint_type, COUNT(*) AS cnt
        FROM user_constraints
        WHERE table_name IN (
          'STATE','LOCATION','FACILITY','DECEASED_PERSON','FORENSIC_CASE',
          'IDENTIFYING_MARK','BELONGING','RELATIVE','DECEASED_RELATIVE','NOTIFICATION','HOLIDAYS','AUDIT_LOG'
        )
        GROUP BY constraint_type
      `);

      return {
        objects: objectsRes.rows,
        cleaningLog: cleaningRes.rows,
        testSummary: testSummaryRes.rows[0] || { TOTAL_TESTS: 0, PASSED_TESTS: 0 },
        constraints: constraintsRes.rows,
      };
    });

    res.json({
      student: {
        name: 'Umwariwase Ineza Ange',
        studentId: '28278',
        group: 'Group i',
        course: 'INSY 8311 — Database Development with PL/SQL',
        institution: 'Adventist University of Central Africa (AUCA)',
        pdb: 'I_28278_KINTRACE_DB',
        schemaOwner: SCHEMA,
      },
      objects: liveData.objects.map((o) => ({
        type: o.OBJECT_TYPE,
        name: o.OBJECT_NAME,
        status: o.STATUS,
      })),
      cleaningLog: liveData.cleaningLog.map((c) => ({
        stepNo: c.STEP_NO,
        stepName: c.STEP_NAME,
        rowsChanged: c.ROWS_CHANGED,
      })),
      testSummary: {
        totalTests: liveData.testSummary.TOTAL_TESTS || 0,
        passedTests: liveData.testSummary.PASSED_TESTS || 0,
      },
      constraints: liveData.constraints.map((c) => ({
        type: c.CONSTRAINT_TYPE,
        count: c.CNT,
      })),
    });
  } catch (err) {
    const formatted = formatOracleError(err);
    res.status(formatted.status).json(formatted);
  }
});

export default router;
