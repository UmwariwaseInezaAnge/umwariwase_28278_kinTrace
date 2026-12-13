import oracledb from 'oracledb';
import { config } from '../config.js';

oracledb.outFormat = oracledb.OUT_FORMAT_OBJECT;
oracledb.fetchAsString = [oracledb.CLOB];

const pools = new Map();

export const SCHEMA = config.oracle.schemaOwner;

export async function initOraclePools() {
  const poolConfigs = [
    { key: 'visitor', min: 1, max: 6 },
    { key: 'employee', min: 1, max: 6 },
    { key: 'auditor', min: 1, max: 4 },
    { key: 'owner', min: 1, max: 6 },
  ];

  for (const pc of poolConfigs) {
    const creds = config.oracle.pools[pc.key];
    try {
      const pool = await oracledb.createPool({
        user: creds.user,
        password: creds.password,
        connectString: config.oracle.connectString,
        poolMin: pc.min,
        poolMax: pc.max,
        poolIncrement: 1,
        poolAlias: `kintrace_${pc.key}`,
      });
      pools.set(pc.key, pool);
      console.log(`[Oracle] Pool "${pc.key}" connected as ${creds.user.toUpperCase()} -> ${config.oracle.connectString}`);
    } catch (err) {
      console.error(`[Oracle] Pool "${pc.key}" (${creds.user}) failed to initialize: ${err.message}`);
    }
  }

  if (pools.size === 0) {
    throw new Error('Failed to initialize any Oracle connection pool. Verify Oracle 21c XE is running and .env credentials are valid.');
  }
}

export async function closeOraclePools() {
  for (const [key, pool] of pools.entries()) {
    try {
      await pool.close(5);
      console.log(`[Oracle] Pool "${key}" closed.`);
    } catch (err) {
      console.error(`[Oracle] Error closing pool "${key}":`, err.message);
    }
  }
  pools.clear();
}

export function getPoolStatus() {
  return {
    host: config.oracle.host,
    port: config.oracle.port,
    service: config.oracle.service,
    pdb: 'I_28278_KINTRACE_DB',
    activePools: Array.from(pools.keys()).map((key) => ({
      pool: key,
      oracleUser: config.oracle.pools[key].user.toUpperCase(),
      connected: true,
    })),
  };
}

export async function withConnection(poolKey, fn) {
  const pool = pools.get(poolKey);
  if (!pool) {
    throw new Error(`Oracle connection pool "${poolKey}" is unavailable.`);
  }
  let conn;
  try {
    conn = await pool.getConnection();
    return await fn(conn);
  } finally {
    if (conn) {
      try {
        await conn.close();
      } catch (closeErr) {
        console.error('[Oracle] Connection close error:', closeErr.message);
      }
    }
  }
}

export function formatOracleError(err) {
  const code = err?.errorNum || null;
  const raw = err?.message || 'Unexpected database error';

  // Extract clean first line of ORA-20xxx user-defined messages without stack trace
  const firstLine = raw.split('\n')[0].replace(/^ORA-\d+:\s*/i, '').trim();

  const knownErrors = {
    20001: { status: 400, type: 'INVALID_ID', message: firstLine },
    20002: { status: 409, type: 'DUPLICATE_RECORD', message: firstLine },
    20003: { status: 404, type: 'NOT_FOUND', message: firstLine },
    20004: { status: 409, type: 'AMBIGUOUS_MATCH', message: firstLine },
    20005: { status: 400, type: 'MIN_RELATIVES_REQUIRED', message: firstLine },
    20006: { status: 409, type: 'ALREADY_CLAIMED', message: firstLine },
    20007: { status: 400, type: 'VALIDATION_ERROR', message: firstLine },
    20101: { status: 403, type: 'RULE_WEEKDAY_DENIED', message: firstLine },
    20102: { status: 403, type: 'RULE_HOLIDAY_DENIED', message: firstLine },
    20103: { status: 503, type: 'AUDIT_UNAVAILABLE', message: firstLine },
    20105: { status: 400, type: 'INVALID_SORT_COLUMN', message: firstLine },
    1031: { status: 403, type: 'INSUFFICIENT_PRIVILEGES', message: 'Insufficient Oracle database privileges for this operation (enforced by Phase VI RBAC).' },
    942: { status: 403, type: 'OBJECT_NOT_ACCESSIBLE', message: 'This database object is not visible to your assigned least-privilege Oracle role.' },
    1: { status: 409, type: 'UNIQUE_CONSTRAINT', message: 'A record with this unique value already exists.' },
    2290: { status: 400, type: 'CHECK_CONSTRAINT', message: 'Submitted data violates a KinTrace check constraint (verify 16-digit ID, +phone format, or valid range).' },
    2291: { status: 400, type: 'FOREIGN_KEY_ERROR', message: 'Referenced parent record (state, location, facility, or person) does not exist.' },
    2292: { status: 409, type: 'CHILD_RECORDS_EXIST', message: 'Cannot delete this record because dependent child records exist.' },
  };

  if (code && knownErrors[code]) {
    return { ...knownErrors[code], oracleCode: `ORA-${String(code).padStart(5, '0')}` };
  }

  return {
    status: 500,
    type: 'DATABASE_ERROR',
    oracleCode: code ? `ORA-${String(code).padStart(5, '0')}` : 'DB_ERROR',
    message: config.nodeEnv === 'production' ? 'A database error occurred.' : firstLine,
  };
}

export { oracledb };
