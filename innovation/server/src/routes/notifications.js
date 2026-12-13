import express from 'express';
import { withConnection, oracledb, SCHEMA, formatOracleError } from '../db/oracle.js';
import { requireAuth, requireRole } from '../middleware/auth.js';

const router = express.Router();
router.use(requireAuth);

// Overview of notifications + VW_UNCLAIMED_OVER_24H queue
router.get('/', requireRole('admin', 'owner', 'auditor'), async (req, res) => {
  const statusFilter = String(req.query.status || '').trim();
  const limit = Math.min(100, Math.max(10, Number(req.query.limit || 50)));

  try {
    const data = await withConnection('owner', async (conn) => {
      const [summaryRes, notifRes, overdueCountRes, overdueRes] = await Promise.all([
        conn.execute(`
          SELECT
            COUNT(*) AS total_notifications,
            SUM(CASE WHEN status = 'PENDING' THEN 1 ELSE 0 END) AS pending_count,
            SUM(CASE WHEN status = 'SENT' THEN 1 ELSE 0 END) AS sent_count,
            SUM(CASE WHEN status = 'CANCELLED' THEN 1 ELSE 0 END) AS cancelled_count,
            SUM(CASE WHEN status = 'FAILED' THEN 1 ELSE 0 END) AS failed_count
          FROM ${SCHEMA}.notification
        `),
        conn.execute(
          `SELECT n.notification_id, n.case_id, n.relative_id, n.channel, n.recipient,
                  n.message_text, n.status, n.scheduled_at, n.sent_at,
                  dp.full_name AS deceased_name, r.full_name AS relative_name
           FROM ${SCHEMA}.notification n
           JOIN ${SCHEMA}.forensic_case fc ON fc.case_id = n.case_id
           JOIN ${SCHEMA}.deceased_person dp ON dp.person_id = fc.person_id
           LEFT JOIN ${SCHEMA}.relative r ON r.relative_id = n.relative_id
           WHERE (:statusFilter IS NULL OR n.status = :statusFilter)
           ORDER BY n.notification_id DESC
           FETCH FIRST :limit ROWS ONLY`,
          { statusFilter: statusFilter || null, limit }
        ),
        conn.execute(`SELECT COUNT(*) AS overdue_total FROM ${SCHEMA}.vw_unclaimed_over_24h`),
        conn.execute(`
          SELECT case_id, person_id, full_name, facility_name, registered_at, relatives_registered,
                 ${SCHEMA}.fn_hours_unclaimed(case_id) AS hours_unclaimed
          FROM ${SCHEMA}.vw_unclaimed_over_24h
          ORDER BY registered_at ASC
          FETCH FIRST 30 ROWS ONLY
        `),
      ]);

      const s = summaryRes.rows[0];
      return {
        summary: {
          total: s.TOTAL_NOTIFICATIONS || 0,
          pending: s.PENDING_COUNT || 0,
          sent: s.SENT_COUNT || 0,
          cancelled: s.CANCELLED_COUNT || 0,
          failed: s.FAILED_COUNT || 0,
          overdueCasesOver24h: overdueCountRes.rows[0].OVERDUE_TOTAL || 0,
        },
        notifications: notifRes.rows.map((n) => ({
          notificationId: n.NOTIFICATION_ID,
          caseId: n.CASE_ID,
          relativeId: n.RELATIVE_ID,
          channel: n.CHANNEL,
          recipient: n.RECIPIENT,
          messageText: n.MESSAGE_TEXT,
          status: n.STATUS,
          scheduledAt: n.SCHEDULED_AT,
          sentAt: n.SENT_AT,
          deceasedName: n.DECEASED_NAME,
          relativeName: n.RELATIVE_NAME,
        })),
        overdueQueue: overdueRes.rows.map((o) => ({
          caseId: o.CASE_ID,
          personId: o.PERSON_ID,
          fullName: o.FULL_NAME,
          facilityName: o.FACILITY_NAME,
          registeredAt: o.REGISTERED_AT,
          relativesRegistered: o.RELATIVES_REGISTERED,
          hoursUnclaimed: o.HOURS_UNCLAIMED,
        })),
      };
    });

    res.json(data);
  } catch (err) {
    const formatted = formatOracleError(err);
    res.status(formatted.status).json(formatted);
  }
});

// Trigger PKG_KINTRACE_NOTIFY.GENERATE_NOTIFICATIONS (BULK COLLECT + FORALL)
router.post('/generate', requireRole('owner'), async (req, res) => {
  const caseId = req.body?.caseId ? Number(req.body.caseId) : null;
  const dispatch = req.body?.dispatch ? 'Y' : 'N';

  if (caseId !== null && !Number.isInteger(caseId)) {
    return res.status(400).json({ error: 'INVALID_CASE_ID', message: 'Case ID must be an integer or null.' });
  }

  try {
    const result = await withConnection('owner', async (conn) => {
      const execRes = await conn.execute(
        `BEGIN
           ${SCHEMA}.pkg_kintrace_notify.generate_notifications(
             p_case_id  => :p_case_id,
             p_dispatch => :p_dispatch,
             p_created  => :p_created,
             p_sent     => :p_sent
           );
         END;`,
        {
          p_case_id: { dir: oracledb.BIND_IN, type: oracledb.NUMBER, val: caseId },
          p_dispatch: { dir: oracledb.BIND_IN, type: oracledb.STRING, val: dispatch },
          p_created: { dir: oracledb.BIND_OUT, type: oracledb.NUMBER },
          p_sent: { dir: oracledb.BIND_OUT, type: oracledb.NUMBER },
        }
      );
      return {
        created: execRes.outBinds.p_created || 0,
        sent: execRes.outBinds.p_sent || 0,
      };
    });

    res.json({
      success: true,
      message: `PKG_KINTRACE_NOTIFY.GENERATE_NOTIFICATIONS completed: ${result.created} created, ${result.sent} dispatched.`,
      ...result,
    });
  } catch (err) {
    const formatted = formatOracleError(err);
    res.status(formatted.status).json(formatted);
  }
});

export default router;
