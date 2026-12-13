import express from 'express';
import { config } from '../config.js';
import { withConnection, oracledb, SCHEMA, formatOracleError } from '../db/oracle.js';
import { requireAuth, requireRole } from '../middleware/auth.js';

const router = express.Router();

// All admin routes require authentication
router.use(requireAuth);

// Helper: pick employee pool for staff DML so Phase VI triggers audit KT_EMPLOYEE1, or owner for owner role
function dmlPoolFor(req) {
  return req.user?.role === 'owner' ? 'owner' : 'employee';
}

// Reference lists (states, locations, facilities, current day rule status)
router.get('/reference', requireRole('admin', 'owner', 'auditor'), async (_req, res) => {
  try {
    const data = await withConnection('owner', async (conn) => {
      const [states, locations, facilities, status] = await Promise.all([
        conn.execute(`SELECT state_id, state_name FROM ${SCHEMA}.state ORDER BY state_name`),
        conn.execute(`
          SELECT l.location_id, l.state_id, s.state_name, NVL(l.municipality_or_zone, '(Unspecified)') AS municipality_or_zone
          FROM ${SCHEMA}.location l
          JOIN ${SCHEMA}.state s ON s.state_id = l.state_id
          ORDER BY s.state_name, l.municipality_or_zone
        `),
        conn.execute(`SELECT facility_id, facility_name, facility_type, city FROM ${SCHEMA}.facility ORDER BY facility_id`),
        conn.execute(`
          SELECT ${SCHEMA}.fn_day_status() AS day_status,
                 TO_CHAR(SYSDATE, 'YYYY-MM-DD') AS today_date,
                 TO_CHAR(SYSDATE, 'FMDay', 'NLS_DATE_LANGUAGE=ENGLISH') AS day_name
          FROM dual
        `),
      ]);
      return {
        states: states.rows.map((r) => ({ stateId: r.STATE_ID, stateName: r.STATE_NAME })),
        locations: locations.rows.map((r) => ({
          locationId: r.LOCATION_ID,
          stateId: r.STATE_ID,
          stateName: r.STATE_NAME,
          municipality: r.MUNICIPALITY_OR_ZONE,
        })),
        facilities: facilities.rows.map((r) => ({
          facilityId: r.FACILITY_ID,
          facilityName: r.FACILITY_NAME,
          facilityType: r.FACILITY_TYPE,
          city: r.CITY,
        })),
        ruleStatus: {
          status: status.rows[0].DAY_STATUS,
          date: status.rows[0].TODAY_DATE,
          dayName: status.rows[0].DAY_NAME,
        },
      };
    });
    res.json(data);
  } catch (err) {
    const formatted = formatOracleError(err);
    res.status(formatted.status).json(formatted);
  }
});

// List deceased persons with search, gender filter, status filter & pagination
router.get('/deceased', requireRole('admin', 'owner'), async (req, res) => {
  const search = String(req.query.search || '').trim();
  const gender = String(req.query.gender || '').trim();
  const status = String(req.query.status || '').trim();
  const page = Math.max(1, Number(req.query.page || 1));
  const limit = Math.min(50, Math.max(5, Number(req.query.limit || 20)));
  const offset = (page - 1) * limit;

  try {
    const pool = dmlPoolFor(req);
    const data = await withConnection(pool, async (conn) => {
      const binds = {
        searchLike: search ? `%${search.toUpperCase()}%` : null,
        gender: gender || null,
        status: status || null,
      };

      const whereClause = `
        WHERE (:searchLike IS NULL OR UPPER(dp.full_name) LIKE :searchLike OR dp.id_number LIKE :searchLike)
          AND (:gender IS NULL OR dp.gender = :gender)
          AND (:status IS NULL OR fc.claim_status = :status)
      `;

      const countRes = await conn.execute(
        `SELECT COUNT(*) AS total
         FROM ${SCHEMA}.deceased_person dp
         LEFT JOIN ${SCHEMA}.forensic_case fc ON fc.person_id = dp.person_id
         ${whereClause}`,
        binds
      );

      const rowsRes = await conn.execute(
        `SELECT dp.person_id, dp.full_name, dp.id_number, dp.gender, dp.birth_year,
                dp.age_min, dp.age_max, dp.complexion, dp.height_m,
                fc.case_id, fc.claim_status, fc.registered_at, fc.claimed_at,
                fa.facility_name, fa.facility_type, fa.city AS facility_city,
                st.state_name AS found_state,
                (SELECT COUNT(*) FROM ${SCHEMA}.deceased_relative dr WHERE dr.person_id = dp.person_id) AS relative_count
         FROM ${SCHEMA}.deceased_person dp
         LEFT JOIN ${SCHEMA}.forensic_case fc ON fc.person_id = dp.person_id
         LEFT JOIN ${SCHEMA}.facility fa ON fa.facility_id = fc.facility_id
         LEFT JOIN ${SCHEMA}.location lo ON lo.location_id = fc.location_id
         LEFT JOIN ${SCHEMA}.state st ON st.state_id = lo.state_id
         ${whereClause}
         ORDER BY dp.person_id DESC
         OFFSET :offset ROWS FETCH NEXT :limit ROWS ONLY`,
        { ...binds, offset, limit }
      );

      return {
        total: countRes.rows[0].TOTAL,
        page,
        limit,
        items: rowsRes.rows.map((r) => ({
          personId: r.PERSON_ID,
          fullName: r.FULL_NAME,
          idNumber: r.ID_NUMBER,
          gender: r.GENDER,
          birthYear: r.BIRTH_YEAR,
          ageMin: r.AGE_MIN,
          ageMax: r.AGE_MAX,
          complexion: r.COMPLEXION,
          heightM: r.HEIGHT_M,
          caseId: r.CASE_ID,
          claimStatus: r.CLAIM_STATUS,
          registeredAt: r.REGISTERED_AT,
          claimedAt: r.CLAIMED_AT,
          facilityName: r.FACILITY_NAME,
          facilityType: r.FACILITY_TYPE,
          facilityCity: r.FACILITY_CITY,
          foundState: r.FOUND_STATE,
          relativeCount: r.RELATIVE_COUNT,
        })),
      };
    });

    res.json(data);
  } catch (err) {
    const formatted = formatOracleError(err);
    res.status(formatted.status).json(formatted);
  }
});

// Single deceased person profile with marks, belongings, cases, and relatives
router.get('/deceased/:personId', requireRole('admin', 'owner'), async (req, res) => {
  const personId = Number(req.params.personId);
  if (!Number.isInteger(personId)) {
    return res.status(400).json({ error: 'INVALID_ID', message: 'Invalid person ID.' });
  }

  try {
    const pool = dmlPoolFor(req);
    const data = await withConnection(pool, async (conn) => {
      const personRes = await conn.execute(
        `SELECT dp.*, bs.state_name AS birth_state_name, es.state_name AS electoral_state_name
         FROM ${SCHEMA}.deceased_person dp
         LEFT JOIN ${SCHEMA}.state bs ON bs.state_id = dp.birth_state_id
         LEFT JOIN ${SCHEMA}.state es ON es.state_id = dp.electoral_state_id
         WHERE dp.person_id = :personId`,
        { personId }
      );

      if (personRes.rows.length === 0) return null;

      const [casesRes, marksRes, relativesRes] = await Promise.all([
        conn.execute(
          `SELECT fc.case_id, fc.admission_year, fc.admission_identity, fc.record_capture_date,
                  fc.registered_at, fc.claim_status, fc.claimed_at,
                  fa.facility_id, fa.facility_name, fa.facility_type, fa.city,
                  st.state_name, lo.municipality_or_zone
           FROM ${SCHEMA}.forensic_case fc
           JOIN ${SCHEMA}.facility fa ON fa.facility_id = fc.facility_id
           JOIN ${SCHEMA}.location lo ON lo.location_id = fc.location_id
           JOIN ${SCHEMA}.state st ON st.state_id = lo.state_id
           WHERE fc.person_id = :personId
           ORDER BY fc.registered_at DESC`,
          { personId }
        ),
        conn.execute(
          `SELECT mark_id, mark_type, description
           FROM ${SCHEMA}.identifying_mark
           WHERE person_id = :personId
           ORDER BY mark_id`,
          { personId }
        ),
        conn.execute(
          `SELECT r.relative_id, r.full_name, r.id_number, r.phone, r.email, dr.relationship
           FROM ${SCHEMA}.deceased_relative dr
           JOIN ${SCHEMA}.relative r ON r.relative_id = dr.relative_id
           WHERE dr.person_id = :personId
           ORDER BY r.relative_id`,
          { personId }
        ),
      ]);

      let belongings = [];
      if (casesRes.rows.length > 0) {
        const caseId = casesRes.rows[0].CASE_ID;
        const belRes = await conn.execute(
          `SELECT belonging_id, case_id, belonging_type, description
           FROM ${SCHEMA}.belonging
           WHERE case_id = :caseId
           ORDER BY belonging_id`,
          { caseId }
        );
        belongings = belRes.rows.map((b) => ({
          belongingId: b.BELONGING_ID,
          caseId: b.CASE_ID,
          belongingType: b.BELONGING_TYPE,
          description: b.DESCRIPTION,
        }));
      }

      const p = personRes.rows[0];
      return {
        person: {
          personId: p.PERSON_ID,
          fullName: p.FULL_NAME,
          idNumber: p.ID_NUMBER,
          gender: p.GENDER,
          birthYear: p.BIRTH_YEAR,
          ageMin: p.AGE_MIN,
          ageMax: p.AGE_MAX,
          birthState: p.BIRTH_STATE_NAME,
          electoralState: p.ELECTORAL_STATE_NAME,
          complexion: p.COMPLEXION,
          heightM: p.HEIGHT_M,
          hair: p.HAIR,
          skin: p.SKIN,
          teeth: p.TEETH,
          facialHair: p.FACIAL_HAIR,
          eyes: p.EYES,
        },
        cases: casesRes.rows.map((c) => ({
          caseId: c.CASE_ID,
          admissionYear: c.ADMISSION_YEAR,
          admissionIdentity: c.ADMISSION_IDENTITY,
          recordCaptureDate: c.RECORD_CAPTURE_DATE,
          registeredAt: c.REGISTERED_AT,
          claimStatus: c.CLAIM_STATUS,
          claimedAt: c.CLAIMED_AT,
          facilityId: c.FACILITY_ID,
          facilityName: c.FACILITY_NAME,
          facilityType: c.FACILITY_TYPE,
          facilityCity: c.CITY,
          foundState: c.STATE_NAME,
          foundMunicipality: c.MUNICIPALITY_OR_ZONE,
        })),
        marks: marksRes.rows.map((m) => ({
          markId: m.MARK_ID,
          markType: m.MARK_TYPE,
          description: m.DESCRIPTION,
        })),
        belongings,
        relatives: relativesRes.rows.map((r) => ({
          relativeId: r.RELATIVE_ID,
          fullName: r.FULL_NAME,
          idNumber: r.ID_NUMBER,
          phone: r.PHONE,
          email: r.EMAIL,
          relationship: r.RELATIONSHIP,
        })),
      };
    });

    if (!data) {
      return res.status(404).json({ error: 'NOT_FOUND', message: 'Deceased person not found.' });
    }
    res.json(data);
  } catch (err) {
    const formatted = formatOracleError(err);
    res.status(formatted.status).json(formatted);
  }
});

// Register deceased person + case + >=3 relatives atomically via SP_REGISTER_DECEASED
router.post('/deceased/register', requireRole('admin', 'owner'), async (req, res) => {
  const { fullName, idNumber, gender, locationId, facilityId, relatives } = req.body || {};

  if (!fullName || !idNumber || !gender || !locationId || !facilityId) {
    return res.status(400).json({
      error: 'MISSING_FIELDS',
      message: 'Full name, 16-digit ID number, gender, location, and facility are required.',
    });
  }

  const relList = Array.isArray(relatives) ? relatives : [];
  if (relList.length === 0) {
    return res.status(400).json({
      error: 'MIN_RELATIVES_REQUIRED',
      message: 'KinTrace requires at least 3 relatives per deceased person.',
    });
  }

  try {
    // Use owner pool when building pkg_kintrace_config.t_relative_tab (pkg_kintrace_config is schema-owner typed),
    // or call via employee if preferred. Note: Phase VI triggers apply equally to UMWARIWASE_ADMIN and KT_EMPLOYEE1!
    const result = await withConnection('owner', async (conn) => {
      const binds = {
        p_full_name: String(fullName).trim(),
        p_id_number: String(idNumber).trim(),
        p_gender: String(gender).trim(),
        p_location_id: Number(locationId),
        p_facility_id: Number(facilityId),
        p_person_id: { dir: oracledb.BIND_OUT, type: oracledb.NUMBER },
        p_case_id: { dir: oracledb.BIND_OUT, type: oracledb.NUMBER },
      };

      const relAssigns = relList.map((r, idx) => {
        const n = idx + 1;
        binds[`r_name_${n}`] = String(r.fullName || '').trim();
        binds[`r_id_${n}`] = String(r.idNumber || '').trim();
        binds[`r_phone_${n}`] = String(r.phone || '').trim();
        binds[`r_email_${n}`] = r.email ? String(r.email).trim() : null;
        binds[`r_rel_${n}`] = String(r.relationship || 'OTHER').trim().toUpperCase();
        return `
          v_rels(${n}).full_name    := :r_name_${n};
          v_rels(${n}).id_number    := :r_id_${n};
          v_rels(${n}).phone        := :r_phone_${n};
          v_rels(${n}).email        := :r_email_${n};
          v_rels(${n}).relationship := :r_rel_${n};
        `;
      }).join('\n');

      const plsql = `
        DECLARE
          v_rels ${SCHEMA}.pkg_kintrace_config.t_relative_tab;
        BEGIN
          ${relAssigns}
          ${SCHEMA}.sp_register_deceased(
            p_full_name   => :p_full_name,
            p_id_number   => :p_id_number,
            p_gender      => :p_gender,
            p_location_id => :p_location_id,
            p_facility_id => :p_facility_id,
            p_relatives   => v_rels,
            p_person_id   => :p_person_id,
            p_case_id     => :p_case_id
          );
        END;
      `;

      const execRes = await conn.execute(plsql, binds);
      return {
        personId: execRes.outBinds.p_person_id,
        caseId: execRes.outBinds.p_case_id,
      };
    });

    res.status(201).json({
      success: true,
      message: `Registered deceased person #${result.personId} and forensic case #${result.caseId} atomically via SP_REGISTER_DECEASED.`,
      ...result,
    });
  } catch (err) {
    const formatted = formatOracleError(err);
    res.status(formatted.status).json(formatted);
  }
});

// Forensic Cases list powered by VW_CASE_REPORT
router.get('/cases', requireRole('admin', 'owner'), async (req, res) => {
  const search = String(req.query.search || '').trim();
  const status = String(req.query.status || '').trim();
  const facility = String(req.query.facility || '').trim();
  const page = Math.max(1, Number(req.query.page || 1));
  const limit = Math.min(50, Math.max(5, Number(req.query.limit || 20)));
  const offset = (page - 1) * limit;

  try {
    const data = await withConnection('owner', async (conn) => {
      const binds = {
        searchLike: search ? `%${search.toUpperCase()}%` : null,
        status: status || null,
        facility: facility || null,
      };
      const whereClause = `
        WHERE (:searchLike IS NULL OR UPPER(full_name) LIKE :searchLike OR id_number LIKE :searchLike OR UPPER(found_state) LIKE :searchLike)
          AND (:status IS NULL OR claim_status = :status)
          AND (:facility IS NULL OR facility_name = :facility)
      `;

      const countRes = await conn.execute(
        `SELECT COUNT(*) AS total FROM ${SCHEMA}.vw_case_report ${whereClause}`,
        binds
      );

      const rowsRes = await conn.execute(
        `SELECT case_id, person_id, full_name, id_number, gender, age_min, age_max,
                found_state, found_municipality, facility_name, facility_type, facility_city,
                registered_at, claim_status, claimed_at,
                ${SCHEMA}.fn_hours_unclaimed(case_id) AS hours_unclaimed
         FROM ${SCHEMA}.vw_case_report
         ${whereClause}
         ORDER BY CASE WHEN claim_status = 'CLAIMED' THEN 0 ELSE 1 END, case_id DESC
         OFFSET :offset ROWS FETCH NEXT :limit ROWS ONLY`,
        { ...binds, offset, limit }
      );

      return {
        total: countRes.rows[0].TOTAL,
        page,
        limit,
        items: rowsRes.rows.map((r) => ({
          caseId: r.CASE_ID,
          personId: r.PERSON_ID,
          fullName: r.FULL_NAME,
          idNumber: r.ID_NUMBER,
          gender: r.GENDER,
          ageMin: r.AGE_MIN,
          ageMax: r.AGE_MAX,
          foundState: r.FOUND_STATE,
          foundMunicipality: r.FOUND_MUNICIPALITY,
          facilityName: r.FACILITY_NAME,
          facilityType: r.FACILITY_TYPE,
          facilityCity: r.FACILITY_CITY,
          registeredAt: r.REGISTERED_AT,
          claimStatus: r.CLAIM_STATUS,
          claimedAt: r.CLAIMED_AT,
          hoursUnclaimed: r.HOURS_UNCLAIMED,
        })),
      };
    });

    res.json(data);
  } catch (err) {
    const formatted = formatOracleError(err);
    res.status(formatted.status).json(formatted);
  }
});

// Mark a forensic case as CLAIMED via SP_MARK_CLAIMED (runs via employee/owner pool so triggers & auditing fire!)
router.post('/cases/:caseId/claim', requireRole('admin', 'owner'), async (req, res) => {
  const caseId = Number(req.params.caseId);
  if (!Number.isInteger(caseId)) {
    return res.status(400).json({ error: 'INVALID_CASE_ID', message: 'Invalid case ID.' });
  }

  try {
    const pool = dmlPoolFor(req);
    const result = await withConnection(pool, async (conn) => {
      const execRes = await conn.execute(
        `BEGIN
           ${SCHEMA}.sp_mark_claimed(
             p_case_id    => :p_case_id,
             p_claimed_at => :p_claimed_at,
             p_cancelled  => :p_cancelled
           );
         END;`,
        {
          p_case_id: { dir: oracledb.BIND_IN, type: oracledb.NUMBER, val: caseId },
          p_claimed_at: { dir: oracledb.BIND_INOUT, type: oracledb.DATE, val: null },
          p_cancelled: { dir: oracledb.BIND_OUT, type: oracledb.NUMBER },
        }
      );

      return {
        caseId,
        claimedAt: execRes.outBinds.p_claimed_at,
        notificationsCancelled: execRes.outBinds.p_cancelled,
      };
    });

    res.json({
      success: true,
      message: `Case #${caseId} marked as CLAIMED via SP_MARK_CLAIMED. ${result.notificationsCancelled} pending notification(s) cancelled.`,
      ...result,
    });
  } catch (err) {
    const formatted = formatOracleError(err);
    res.status(formatted.status).json(formatted);
  }
});

// Relatives directory
router.get('/relatives', requireRole('admin', 'owner'), async (req, res) => {
  const search = String(req.query.search || '').trim();
  const page = Math.max(1, Number(req.query.page || 1));
  const limit = Math.min(50, Math.max(5, Number(req.query.limit || 20)));
  const offset = (page - 1) * limit;

  try {
    const pool = dmlPoolFor(req);
    const data = await withConnection(pool, async (conn) => {
      const binds = { searchLike: search ? `%${search.toUpperCase()}%` : null };
      const whereClause = `
        WHERE (:searchLike IS NULL OR UPPER(r.full_name) LIKE :searchLike OR r.id_number LIKE :searchLike OR r.phone LIKE :searchLike)
      `;
      const countRes = await conn.execute(
        `SELECT COUNT(*) AS total FROM ${SCHEMA}.relative r ${whereClause}`,
        binds
      );
      const rowsRes = await conn.execute(
        `SELECT r.relative_id, r.full_name, r.id_number, r.phone, r.email,
                (SELECT COUNT(*) FROM ${SCHEMA}.deceased_relative dr WHERE dr.relative_id = r.relative_id) AS linked_persons,
                (SELECT LISTAGG(dp.full_name || ' (' || dr.relationship || ')', '; ') WITHIN GROUP (ORDER BY dp.person_id)
                 FROM ${SCHEMA}.deceased_relative dr
                 JOIN ${SCHEMA}.deceased_person dp ON dp.person_id = dr.person_id
                 WHERE dr.relative_id = r.relative_id) AS linked_summary
         FROM ${SCHEMA}.relative r
         ${whereClause}
         ORDER BY r.relative_id DESC
         OFFSET :offset ROWS FETCH NEXT :limit ROWS ONLY`,
        { ...binds, offset, limit }
      );
      return {
        total: countRes.rows[0].TOTAL,
        page,
        limit,
        items: rowsRes.rows.map((r) => ({
          relativeId: r.RELATIVE_ID,
          fullName: r.FULL_NAME,
          idNumber: r.ID_NUMBER,
          phone: r.PHONE,
          email: r.EMAIL,
          linkedPersons: r.LINKED_PERSONS,
          linkedSummary: r.LINKED_SUMMARY,
        })),
      };
    });
    res.json(data);
  } catch (err) {
    const formatted = formatOracleError(err);
    res.status(formatted.status).json(formatted);
  }
});

// Add / link relative via SP_ADD_RELATIVE (runs through employee/owner pool so triggers & auditing fire!)
router.post('/relatives', requireRole('admin', 'owner'), async (req, res) => {
  const { personId, fullName, idNumber, phone, email, relationship } = req.body || {};
  if (!personId || !fullName || !idNumber || !phone || !relationship) {
    return res.status(400).json({
      error: 'MISSING_FIELDS',
      message: 'Deceased person ID, relative name, 16-digit ID, phone (+...), and relationship are required.',
    });
  }

  try {
    const pool = dmlPoolFor(req);
    const result = await withConnection(pool, async (conn) => {
      const execRes = await conn.execute(
        `BEGIN
           ${SCHEMA}.sp_add_relative(
             p_person_id    => :p_person_id,
             p_full_name    => :p_full_name,
             p_id_number    => :p_id_number,
             p_phone        => :p_phone,
             p_relationship => :p_relationship,
             p_relative_id  => :p_relative_id,
             p_email        => :p_email
           );
           COMMIT;
         END;`,
        {
          p_person_id: Number(personId),
          p_full_name: String(fullName).trim(),
          p_id_number: String(idNumber).trim(),
          p_phone: String(phone).trim(),
          p_relationship: String(relationship).trim().toUpperCase(),
          p_email: email ? String(email).trim() : null,
          p_relative_id: { dir: oracledb.BIND_OUT, type: oracledb.NUMBER },
        }
      );
      return { relativeId: execRes.outBinds.p_relative_id };
    });

    res.status(201).json({
      success: true,
      message: `Relative #${result.relativeId} registered and linked to deceased person #${personId} via SP_ADD_RELATIVE.`,
      ...result,
    });
  } catch (err) {
    const formatted = formatOracleError(err);
    res.status(formatted.status).json(formatted);
  }
});

// Facilities summary powered by VW_FACILITY_SUMMARY
router.get('/facilities', requireRole('admin', 'owner', 'auditor'), async (_req, res) => {
  try {
    const rows = await withConnection('owner', async (conn) => {
      const resData = await conn.execute(`
        SELECT fs.facility_id, fs.facility_name, fs.facility_type, f.city,
               fs.total_cases, fs.unclaimed_cases, fs.claimed_cases, fs.first_registration
        FROM ${SCHEMA}.vw_facility_summary fs
        JOIN ${SCHEMA}.facility f ON f.facility_id = fs.facility_id
        ORDER BY fs.total_cases DESC, fs.facility_name
      `);
      return resData.rows;
    });
    res.json({
      facilities: rows.map((r) => ({
        facilityId: r.FACILITY_ID,
        facilityName: r.FACILITY_NAME,
        facilityType: r.FACILITY_TYPE,
        city: r.CITY,
        totalCases: r.TOTAL_CASES,
        unclaimedCases: r.UNCLAIMED_CASES,
        claimedCases: r.CLAIMED_CASES,
        firstRegistration: r.FIRST_REGISTRATION,
      })),
    });
  } catch (err) {
    const formatted = formatOracleError(err);
    res.status(formatted.status).json(formatted);
  }
});

// Local-development-only authenticated helper to privately populate Find Someone with one real existing record (READ-ONLY)
router.get('/test-sample', requireRole('admin', 'owner'), async (req, res) => {
  if (config.nodeEnv === 'production') {
    return res.status(404).json({ error: 'NOT_FOUND', message: 'Not available in production.' });
  }

  const requestedPersonId = req.query.personId ? Number(req.query.personId) : 232;

  try {
    const row = await withConnection('owner', async (conn) => {
      const result = await conn.execute(
        `SELECT dp.person_id,
                dp.full_name AS deceased_name,
                dp.id_number AS deceased_id,
                r.relative_id,
                r.full_name AS relative_name,
                r.id_number AS relative_id_number,
                dr.relationship
         FROM ${SCHEMA}.deceased_person dp
         JOIN ${SCHEMA}.deceased_relative dr ON dr.person_id = dp.person_id
         JOIN ${SCHEMA}.relative r ON r.relative_id = dr.relative_id
         JOIN ${SCHEMA}.forensic_case fc ON fc.person_id = dp.person_id
         WHERE (
           dp.person_id = :personId
           OR (SELECT COUNT(*) FROM ${SCHEMA}.deceased_person x WHERE UPPER(x.full_name) = UPPER(dp.full_name)) = 1
         )
         ORDER BY CASE WHEN dp.person_id = :personId THEN 0 ELSE 1 END, dp.person_id ASC, r.relative_id ASC
         FETCH FIRST 1 ROW ONLY`,
        { personId: Number.isInteger(requestedPersonId) ? requestedPersonId : 232 }
      );
      return result.rows[0] || null;
    });

    if (!row) {
      return res.status(404).json({ error: 'NOT_FOUND', message: 'No eligible existing test record found.' });
    }

    const mask = (id) => `${String(id).slice(0, 4)}••••••••${String(id).slice(-4)}`;

    res.json({
      personId: row.PERSON_ID,
      deceasedName: row.DECEASED_NAME,
      deceasedId: row.DECEASED_ID,
      deceasedIdMasked: mask(row.DECEASED_ID),
      relativeId: row.RELATIVE_ID,
      relativeName: row.RELATIVE_NAME,
      relativeIdNumber: row.RELATIVE_ID_NUMBER,
      relativeIdMasked: mask(row.RELATIVE_ID_NUMBER),
      relationship: row.RELATIONSHIP,
    });
  } catch (err) {
    const formatted = formatOracleError(err);
    res.status(formatted.status).json(formatted);
  }
});

export default router;
