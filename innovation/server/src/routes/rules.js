import express from 'express';
import { withConnection, SCHEMA, formatOracleError } from '../db/oracle.js';
import { requireAuth, requireRole } from '../middleware/auth.js';

const router = express.Router();
router.use(requireAuth);

// Rules status, holidays, upcoming holidays, and live Oracle triggers
router.get('/', requireRole('admin', 'owner', 'auditor'), async (_req, res) => {
  try {
    const data = await withConnection('owner', async (conn) => {
      const [todayRes, holidaysRes, upcomingRes, triggersRes] = await Promise.all([
        conn.execute(`
          SELECT
            ${SCHEMA}.fn_day_status() AS today_status,
            TO_CHAR(SYSDATE, 'YYYY-MM-DD') AS today_date,
            TO_CHAR(SYSDATE, 'FMDay', 'NLS_DATE_LANGUAGE=ENGLISH') AS day_name,
            ${SCHEMA}.pkg_kintrace_rules.holiday_name(TRUNC(SYSDATE)) AS today_holiday,
            ${SCHEMA}.pkg_kintrace_rules.upcoming_holiday_count(TRUNC(SYSDATE)) AS upcoming_count
          FROM dual
        `),
        conn.execute(`
          SELECT holiday_id,
                 TO_CHAR(holiday_date, 'YYYY-MM-DD') AS holiday_date,
                 TO_CHAR(holiday_date, 'FMDay', 'NLS_DATE_LANGUAGE=ENGLISH') AS day_name,
                 holiday_name
          FROM ${SCHEMA}.holidays
          ORDER BY holiday_date ASC
        `),
        conn.execute(`
          SELECT TO_CHAR(holiday_date, 'YYYY-MM-DD') AS holiday_date,
                 holiday_name,
                 day_name
          FROM ${SCHEMA}.vw_upcoming_holidays
          ORDER BY holiday_date ASC
        `),
        conn.execute(`
          SELECT trigger_name, table_name, trigger_type, triggering_event, status
          FROM user_triggers
          ORDER BY table_name, trigger_name
        `),
      ]);

      const t = todayRes.rows[0];
      return {
        today: {
          status: t.TODAY_STATUS,
          date: t.TODAY_DATE,
          dayName: t.DAY_NAME,
          holidayName: t.TODAY_HOLIDAY,
          upcomingHolidayCount: t.UPCOMING_COUNT,
        },
        holidays: holidaysRes.rows.map((h) => ({
          holidayId: h.HOLIDAY_ID,
          holidayDate: h.HOLIDAY_DATE,
          dayName: h.DAY_NAME,
          holidayName: h.HOLIDAY_NAME,
        })),
        upcomingHolidays: upcomingRes.rows.map((u) => ({
          holidayDate: u.HOLIDAY_DATE,
          holidayName: u.HOLIDAY_NAME,
          dayName: u.DAY_NAME,
        })),
        triggers: triggersRes.rows.map((tr) => ({
          triggerName: tr.TRIGGER_NAME,
          tableName: tr.TABLE_NAME,
          triggerType: tr.TRIGGER_TYPE,
          triggeringEvent: tr.TRIGGERING_EVENT,
          status: tr.STATUS,
        })),
      };
    });

    res.json(data);
  } catch (err) {
    const formatted = formatOracleError(err);
    res.status(formatted.status).json(formatted);
  }
});

// Evaluate ANY date using live Oracle FN_DAY_STATUS(p_date)
router.get('/check-date', requireRole('admin', 'owner', 'auditor'), async (req, res) => {
  const dateStr = String(req.query.date || '').trim();
  if (!/^\d{4}-\d{2}-\d{2}$/.test(dateStr)) {
    return res.status(400).json({ error: 'INVALID_DATE', message: 'Provide date in YYYY-MM-DD format.' });
  }

  try {
    const row = await withConnection('owner', async (conn) => {
      const r = await conn.execute(
        `SELECT
           ${SCHEMA}.fn_day_status(TO_DATE(:d, 'YYYY-MM-DD')) AS status,
           TO_CHAR(TO_DATE(:d, 'YYYY-MM-DD'), 'FMDay', 'NLS_DATE_LANGUAGE=ENGLISH') AS day_name,
           ${SCHEMA}.pkg_kintrace_rules.holiday_name(TO_DATE(:d, 'YYYY-MM-DD')) AS holiday_name,
           ${SCHEMA}.pkg_kintrace_rules.upcoming_holiday_count(TO_DATE(:d, 'YYYY-MM-DD')) AS upcoming_count
         FROM dual`,
        { d: dateStr }
      );
      return r.rows[0];
    });

    res.json({
      date: dateStr,
      status: row.STATUS,
      dayName: row.DAY_NAME,
      holidayName: row.HOLIDAY_NAME,
      upcomingHolidayCount: row.UPCOMING_COUNT,
    });
  } catch (err) {
    const formatted = formatOracleError(err);
    res.status(formatted.status).json(formatted);
  }
});

// Add a public holiday (Owner / DBA only — matches Phase VI RBAC!)
router.post('/holidays', requireRole('owner'), async (req, res) => {
  const { holidayDate, holidayName } = req.body || {};
  if (!/^\d{4}-\d{2}-\d{2}$/.test(String(holidayDate || '')) || !String(holidayName || '').trim()) {
    return res.status(400).json({
      error: 'INVALID_INPUT',
      message: 'Provide a valid holiday date (YYYY-MM-DD) and holiday name.',
    });
  }

  try {
    await withConnection('owner', async (conn) => {
      await conn.execute(
        `INSERT INTO ${SCHEMA}.holidays (holiday_date, holiday_name)
         VALUES (TRUNC(TO_DATE(:d, 'YYYY-MM-DD')), :name)`,
        { d: holidayDate, name: String(holidayName).trim() },
        { autoCommit: true }
      );
    });
    res.status(201).json({ success: true, message: `Holiday "${holidayName}" (${holidayDate}) added.` });
  } catch (err) {
    const formatted = formatOracleError(err);
    res.status(formatted.status).json(formatted);
  }
});

// Delete a public holiday (Owner / DBA only)
router.delete('/holidays/:holidayId', requireRole('owner'), async (req, res) => {
  const holidayId = Number(req.params.holidayId);
  if (!Number.isInteger(holidayId)) {
    return res.status(400).json({ error: 'INVALID_ID', message: 'Invalid holiday ID.' });
  }

  try {
    const deleted = await withConnection('owner', async (conn) => {
      const r = await conn.execute(
        `DELETE FROM ${SCHEMA}.holidays WHERE holiday_id = :id`,
        { id: holidayId },
        { autoCommit: true }
      );
      return r.rowsAffected;
    });

    if (!deleted) {
      return res.status(404).json({ error: 'NOT_FOUND', message: 'Holiday not found.' });
    }
    res.json({ success: true, message: 'Holiday removed.' });
  } catch (err) {
    const formatted = formatOracleError(err);
    res.status(formatted.status).json(formatted);
  }
});

export default router;
