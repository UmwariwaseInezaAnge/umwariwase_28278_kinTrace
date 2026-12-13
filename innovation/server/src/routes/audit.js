import express from 'express';
import { withConnection, oracledb, SCHEMA, formatOracleError } from '../db/oracle.js';
import { requireAuth, requireRole } from '../middleware/auth.js';

const router = express.Router();
router.use(requireAuth);

// Full Audit Monitoring Dashboard — powered strictly by KT_AUDITOR least-privilege pool!
router.get('/overview', requireRole('auditor', 'owner'), async (_req, res) => {
  try {
    const data = await withConnection('auditor', async (conn) => {
      const [
        latestRes,
        resultSplitRes,
        deniedReasonsRes,
        perUserRes,
        perTableRes,
        summaryViewRes,
        usersListRes,
      ] = await Promise.all([
        conn.execute(`
          SELECT audit_id, db_user, os_user, host, action_time, table_name,
                 operation, result, reason, rows_affected, TO_CHAR(rule_date, 'YYYY-MM-DD') AS rule_date
          FROM ${SCHEMA}.audit_log
          ORDER BY audit_id DESC
          FETCH FIRST 50 ROWS ONLY
        `),
        conn.execute(`
          SELECT result, COUNT(*) AS total_attempts
          FROM ${SCHEMA}.audit_log
          GROUP BY result
          ORDER BY result
        `),
        conn.execute(`
          SELECT reason, COUNT(*) AS total_denied
          FROM ${SCHEMA}.audit_log
          WHERE result = 'DENIED'
          GROUP BY reason
          ORDER BY total_denied DESC
        `),
        conn.execute(`
          SELECT db_user,
                 COUNT(*) AS total_attempts,
                 SUM(CASE WHEN result = 'ALLOWED' THEN 1 ELSE 0 END) AS allowed_attempts,
                 SUM(CASE WHEN result = 'DENIED' THEN 1 ELSE 0 END) AS denied_attempts
          FROM ${SCHEMA}.audit_log
          GROUP BY db_user
          ORDER BY total_attempts DESC
        `),
        conn.execute(`
          SELECT table_name, operation, result, COUNT(*) AS total_attempts
          FROM ${SCHEMA}.audit_log
          GROUP BY table_name, operation, result
          ORDER BY table_name, operation, result
        `),
        conn.execute(`
          SELECT db_user, table_name, operation, result, attempts, first_attempt, last_attempt
          FROM ${SCHEMA}.vw_audit_summary
          ORDER BY db_user, table_name, operation, result
        `),
        conn.execute(`
          SELECT DISTINCT db_user FROM ${SCHEMA}.audit_log ORDER BY db_user
        `),
      ]);

      const splitMap = { ALLOWED: 0, DENIED: 0 };
      for (const row of resultSplitRes.rows) {
        splitMap[row.RESULT] = row.TOTAL_ATTEMPTS;
      }

      return {
        executedAsOracleUser: 'KT_AUDITOR',
        kpis: {
          totalAttempts: splitMap.ALLOWED + splitMap.DENIED,
          allowedAttempts: splitMap.ALLOWED,
          deniedAttempts: splitMap.DENIED,
          distinctUsers: perUserRes.rows.length,
        },
        latestLogs: latestRes.rows.map((r) => ({
          auditId: r.AUDIT_ID,
          dbUser: r.DB_USER,
          osUser: r.OS_USER,
          host: r.HOST,
          actionTime: r.ACTION_TIME,
          tableName: r.TABLE_NAME,
          operation: r.OPERATION,
          result: r.RESULT,
          reason: r.REASON,
          rowsAffected: r.ROWS_AFFECTED,
          ruleDate: r.RULE_DATE,
        })),
        resultSplit: resultSplitRes.rows.map((r) => ({ result: r.RESULT, count: r.TOTAL_ATTEMPTS })),
        deniedReasons: deniedReasonsRes.rows.map((r) => ({ reason: r.REASON, count: r.TOTAL_DENIED })),
        perUser: perUserRes.rows.map((r) => ({
          dbUser: r.DB_USER,
          totalAttempts: r.TOTAL_ATTEMPTS,
          allowedAttempts: r.ALLOWED_ATTEMPTS,
          deniedAttempts: r.DENIED_ATTEMPTS,
        })),
        perTable: perTableRes.rows.map((r) => ({
          tableName: r.TABLE_NAME,
          operation: r.OPERATION,
          result: r.RESULT,
          count: r.TOTAL_ATTEMPTS,
        })),
        auditSummaryView: summaryViewRes.rows.map((r) => ({
          dbUser: r.DB_USER,
          tableName: r.TABLE_NAME,
          operation: r.OPERATION,
          result: r.RESULT,
          attempts: r.ATTEMPTS,
          firstAttempt: r.FIRST_ATTEMPT,
          lastAttempt: r.LAST_ATTEMPT,
        })),
        availableDbUsers: usersListRes.rows.map((r) => r.DB_USER),
      };
    });

    res.json(data);
  } catch (err) {
    const formatted = formatOracleError(err);
    res.status(formatted.status).json(formatted);
  }
});

// SQL-Injection-Safe Audit Search strictly via Oracle Phase VI procedure SP_SEARCH_AUDIT (SYS_REFCURSOR)
router.get('/search', requireRole('auditor', 'owner'), async (req, res) => {
  const dbUser = String(req.query.dbUser || '').trim();
  const resultFilter = req.query.result ? String(req.query.result).trim().toUpperCase() : null;
  const sortColumn = String(req.query.sortColumn || 'ACTION_TIME').trim();

  if (!dbUser) {
    return res.status(400).json({ error: 'MISSING_USER', message: 'Please specify a database user to search.' });
  }

  try {
    const rows = await withConnection('auditor', async (conn) => {
      const execRes = await conn.execute(
        `BEGIN
           ${SCHEMA}.sp_search_audit(
             p_db_user     => :p_db_user,
             p_result      => :p_result,
             p_sort_column => :p_sort_column,
             p_rows        => :p_rows
           );
         END;`,
        {
          p_db_user: dbUser,
          p_result: resultFilter || null,
          p_sort_column: sortColumn,
          p_rows: { dir: oracledb.BIND_OUT, type: oracledb.CURSOR },
        }
      );

      const cursor = execRes.outBinds.p_rows;
      try {
        const fetched = await cursor.getRows(200);
        return fetched.map((r) => ({
          auditId: r.AUDIT_ID,
          dbUser: r.DB_USER,
          actionTime: r.ACTION_TIME,
          tableName: r.TABLE_NAME,
          operation: r.OPERATION,
          result: r.RESULT,
          reason: r.REASON,
          rowsAffected: r.ROWS_AFFECTED,
        }));
      } finally {
        await cursor.close();
      }
    });

    res.json({
      procedure: `${SCHEMA}.SP_SEARCH_AUDIT`,
      executedAsOracleUser: 'KT_AUDITOR',
      sortColumn,
      count: rows.length,
      rows,
    });
  } catch (err) {
    const formatted = formatOracleError(err);
    res.status(formatted.status).json(formatted);
  }
});

// Live Oracle RBAC Grants & Users Matrix
router.get('/rbac', requireRole('auditor', 'owner'), async (_req, res) => {
  try {
    const data = await withConnection('owner', async (conn) => {
      const [usersRes, grantsRes] = await Promise.all([
        conn.execute(`
          SELECT u.username, u.account_status,
                 NVL((SELECT LISTAGG(rp.granted_role, ', ') WITHIN GROUP (ORDER BY rp.granted_role)
                      FROM dba_role_privs rp WHERE rp.grantee = u.username), 'NONE') AS granted_roles
          FROM dba_users u
          WHERE u.username IN ('UMWARIWASE_ADMIN','KT_WEB_USER','KT_EMPLOYEE1','KT_AUDITOR')
          ORDER BY u.username
        `),
        conn.execute(`
          SELECT grantee, table_name,
                 LISTAGG(privilege, ', ') WITHIN GROUP (ORDER BY privilege) AS privileges
          FROM user_tab_privs_made
          WHERE grantee LIKE 'KT%'
          GROUP BY grantee, table_name
          ORDER BY grantee, table_name
        `),
      ]);
      return {
        users: usersRes.rows.map((u) => ({
          username: u.USERNAME,
          accountStatus: u.ACCOUNT_STATUS,
          grantedRoles: u.GRANTED_ROLES,
        })),
        grants: grantsRes.rows.map((g) => ({
          role: g.GRANTEE,
          objectName: g.TABLE_NAME,
          privileges: g.PRIVILEGES,
        })),
      };
    });
    res.json(data);
  } catch (err) {
    const formatted = formatOracleError(err);
    res.status(formatted.status).json(formatted);
  }
});

export default router;
