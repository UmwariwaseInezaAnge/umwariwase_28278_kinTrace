import dotenv from 'dotenv';
import path from 'path';
import { fileURLToPath } from 'url';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);

dotenv.config({ path: path.resolve(__dirname, '../.env') });

export const config = {
  port: Number(process.env.PORT || 4000),
  nodeEnv: process.env.NODE_ENV || 'development',
  clientOrigin: process.env.CLIENT_ORIGIN || 'http://localhost:5173',
  jwtSecret: process.env.JWT_SECRET || 'dev-only-change-me-in-env',
  projectRoot: path.resolve(__dirname, '../../..'),

  oracle: {
    host: process.env.ORACLE_HOST || 'localhost',
    port: Number(process.env.ORACLE_PORT || 1521),
    service: process.env.ORACLE_SERVICE || 'i_28278_kintrace_db',
    schemaOwner: (process.env.ORACLE_SCHEMA_OWNER || 'UMWARIWASE_ADMIN').toUpperCase(),
    get connectString() {
      return `${this.host}:${this.port}/${this.service}`;
    },
    pools: {
      visitor: {
        user: process.env.ORACLE_VISITOR_USER || 'kt_web_user',
        password: process.env.ORACLE_VISITOR_PASSWORD || '',
      },
      employee: {
        user: process.env.ORACLE_EMPLOYEE_USER || 'kt_employee1',
        password: process.env.ORACLE_EMPLOYEE_PASSWORD || '',
      },
      auditor: {
        user: process.env.ORACLE_AUDITOR_USER || 'kt_auditor',
        password: process.env.ORACLE_AUDITOR_PASSWORD || '',
      },
      owner: {
        user: process.env.ORACLE_OWNER_USER || 'umwariwase_admin',
        password: process.env.ORACLE_OWNER_PASSWORD || '',
      },
    },
  },

  appAccounts: [
    {
      username: process.env.APP_ADMIN_USERNAME || 'kt_employee1',
      password: process.env.APP_ADMIN_PASSWORD || '',
      role: 'admin',
      oracleUser: (process.env.ORACLE_EMPLOYEE_USER || 'KT_EMPLOYEE1').toUpperCase(),
      oracleRole: 'KT_ADMIN_ROLE',
      displayName: 'Institutional Staff Administrator',
      description: 'Manages deceased persons, forensic cases, relatives, and claims (subject to Phase VI weekday/holiday triggers).',
    },
    {
      username: process.env.APP_AUDITOR_USERNAME || 'kt_auditor',
      password: process.env.APP_AUDITOR_PASSWORD || '',
      role: 'auditor',
      oracleUser: (process.env.ORACLE_AUDITOR_USER || 'KT_AUDITOR').toUpperCase(),
      oracleRole: 'KT_AUDITOR_ROLE',
      displayName: 'Compliance & Security Auditor',
      description: 'Read-only access to AUDIT_LOG, VW_AUDIT_SUMMARY, HOLIDAYS, and SQL-injection-safe SP_SEARCH_AUDIT.',
    },
    {
      username: process.env.APP_OWNER_USERNAME || 'umwariwase_admin',
      password: process.env.APP_OWNER_PASSWORD || '',
      role: 'owner',
      oracleUser: (process.env.ORACLE_OWNER_USER || 'UMWARIWASE_ADMIN').toUpperCase(),
      oracleRole: 'DBA / SCHEMA OWNER',
      displayName: 'Database Supervisor (Schema Owner)',
      description: 'Full administrative, analytics, notification dispatch, and holiday governance privileges.',
    },
  ],

  gemini: {
    apiKey: (process.env.GEMINI_API_KEY || '').trim(),
    model: process.env.GEMINI_MODEL || 'gemini-2.5-flash',
  },
};
