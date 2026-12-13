import express from 'express';
import rateLimit from 'express-rate-limit';
import { GoogleGenAI } from '@google/genai';
import { config } from '../config.js';
import { withConnection, SCHEMA } from '../db/oracle.js';
import { optionalAuth } from '../middleware/auth.js';

const router = express.Router();

const aiLimiter = rateLimit({
  windowMs: 60 * 1000,
  max: 25,
  standardHeaders: true,
  legacyHeaders: false,
  message: {
    error: 'RATE_LIMITED',
    message: 'Too many AI assistant requests. Please wait a moment.',
  },
});

const SYSTEM_INSTRUCTION = `You are the official KinTrace AI Assistant embedded inside KinTrace (Deceased Persons Identification and Family Location Support System, built on Oracle Database 21c XE PDB I_28278_KINTRACE_DB by Umwariwase Ineza Ange, Student ID 28278, AUCA — INSY 8311).

STRICT SECURITY & PRIVACY RULES (NEVER VIOLATE):
1. NEVER bypass identity verification. Visitors seeking a deceased person MUST use the FIND SOMEONE form on the Landing Page, which invokes Oracle PL/SQL procedure SP_VERIFY_VISITOR.
2. NEVER reveal, guess, or fabricate private records (names of deceased persons, 16-digit ID numbers, relative contact details, phone numbers, emails, or holding locations of specific individuals).
3. NEVER disclose database passwords, connection strings with credentials, JWT secrets, or API keys.
4. NEVER suggest workarounds to disable triggers, alter holidays, or bypass Phase VI weekday/holiday DML restrictions.

HOW TO HELP:
- For public visitors: Clearly explain how KinTrace works, what information is needed for FIND SOMEONE (deceased full name or 16-digit ID + visitor's own 16-digit ID), what GRANTED / DENIED / NOT_FOUND / AMBIGUOUS mean, and what to bring when claiming at a hospital or mortuary.
- For authenticated staff/auditors/supervisors: Help interpret the aggregate operational metrics, Phase V window-function analytics (RANK/DENSE_RANK, running totals, LAG/LEAD, ROW_NUMBER, NTILE), Phase VI audit summaries, autonomous audit logging, compound trigger TRG_FORENSIC_CASE_RULES, and least-privilege RBAC roles (KT_VISITOR_ROLE, KT_ADMIN_ROLE, KT_AUDITOR_ROLE).
- Keep answers warm, compassionate (respecting families), structured, concise, and accurate to KinTrace's Oracle implementation.`;

// Fetch strictly non-PII aggregate context from Oracle for grounded answers
async function fetchSafeAggregateContext(user) {
  try {
    return await withConnection('owner', async (conn) => {
      const baseRes = await conn.execute(`
        SELECT
          (SELECT COUNT(*) FROM ${SCHEMA}.deceased_person) AS total_deceased,
          (SELECT COUNT(*) FROM ${SCHEMA}.forensic_case WHERE claim_status = 'UNCLAIMED') AS unclaimed_cases,
          (SELECT COUNT(*) FROM ${SCHEMA}.forensic_case WHERE claim_status = 'CLAIMED') AS claimed_cases,
          (SELECT COUNT(*) FROM ${SCHEMA}.facility) AS total_facilities,
          (SELECT COUNT(*) FROM ${SCHEMA}.vw_unclaimed_over_24h) AS overdue_24h,
          (SELECT COUNT(*) FROM ${SCHEMA}.holidays) AS holidays_count,
          ${SCHEMA}.fn_day_status() AS today_rule_status,
          TO_CHAR(SYSDATE, 'YYYY-MM-DD FMDay', 'NLS_DATE_LANGUAGE=ENGLISH') AS db_today
        FROM dual
      `);

      const b = baseRes.rows[0];
      const ctx = {
        userRole: user ? user.oracleRole : 'PUBLIC_VISITOR',
        dbToday: b.DB_TODAY,
        todayRuleStatus: b.TODAY_RULE_STATUS,
        aggregateMetrics: {
          totalDeceasedRecords: b.TOTAL_DECEASED,
          unclaimedCases: b.UNCLAIMED_CASES,
          claimedCases: b.CLAIMED_CASES,
          partnerFacilities: b.TOTAL_FACILITIES,
          holidaysLoaded: b.HOLIDAYS_COUNT,
        },
      };

      if (user) {
        const auditRes = await conn.execute(`
          SELECT
            COUNT(*) AS total_audit,
            SUM(CASE WHEN result = 'ALLOWED' THEN 1 ELSE 0 END) AS allowed_cnt,
            SUM(CASE WHEN result = 'DENIED' THEN 1 ELSE 0 END) AS denied_cnt
          FROM ${SCHEMA}.audit_log
        `);
        const a = auditRes.rows[0];
        ctx.staffReportContext = {
          overdueCasesOver24h: b.OVERDUE_24H,
          auditTotalAttempts: a.TOTAL_AUDIT,
          auditAllowed: a.ALLOWED_CNT,
          auditDenied: a.DENIED_CNT,
        };
      }
      return ctx;
    });
  } catch {
    return { userRole: user ? user.oracleRole : 'PUBLIC_VISITOR' };
  }
}

// Helpful privacy-preserving local guidance when GEMINI_API_KEY is not yet configured in .env
function buildLocalFallbackReply(message, ctx, pageContext) {
  const q = message.toLowerCase();

  // Privacy guardrail check even in fallback mode
  if (/(bypass|skip verification|give me.*id|list.*names|password|show.*relative|dump|secret)/i.test(q)) {
    return 'For privacy and legal protection, KinTrace never bypasses identity verification or discloses private deceased-person or relative records through the assistant. Please use the **FIND SOMEONE** form on the Landing Page so Oracle PL/SQL procedure `SP_VERIFY_VISITOR` can verify your 16-digit ID securely.';
  }

  if (/(find|search|verify|locate|family|visitor|granted|denied|ambiguous)/i.test(q)) {
    return `To locate a deceased relative in KinTrace:
1. Open the **Landing Page** and go to the **FIND SOMEONE** card.
2. Enter the deceased person's **Full Name** or **16-digit Identification Number**.
3. Enter **your own 16-digit Identification Number** (as registered in KinTrace).
4. Submit to run Oracle procedure \`SP_VERIFY_VISITOR\`.

Possible outcomes:
• **GRANTED**: Your ID matches a registered relative — the holding hospital/mortuary and city are displayed securely.
• **DENIED**: Your ID did not match a registered relative; no private holding details are revealed.
• **NOT_FOUND**: No matching deceased record was found — verify spelling or use the 16-digit ID.
• **AMBIGUOUS**: Multiple records match that name — please retry with the 16-digit ID number.`;
  }

  if (/(audit|security|rbac|role|injection|trigger|holiday|weekday|rule)/i.test(q)) {
    const ruleText = ctx?.todayRuleStatus
      ? `Right now (${ctx.dbToday}), Oracle \`FN_DAY_STATUS()\` returns **${ctx.todayRuleStatus}**.`
      : '';
    const auditText = ctx?.staffReportContext
      ? ` Currently \`AUDIT_LOG\` records **${ctx.staffReportContext.auditTotalAttempts}** total attempts (**${ctx.staffReportContext.auditAllowed}** allowed, **${ctx.staffReportContext.auditDenied}** denied).`
      : '';
    return `KinTrace enforces Phase VI database security directly inside Oracle 21c XE:
• **Weekday & Holiday Rule**: Employees cannot INSERT, UPDATE, or DELETE protected tables on weekdays (Mon–Fri) or public holidays in \`HOLIDAYS\`. ${ruleText}
• **Autonomous Auditing**: \`SP_AUDIT_LOG\` uses \`PRAGMA AUTONOMOUS_TRANSACTION\` so DENIED attempts stay permanently logged even when the triggering DML rolls back.${auditText}
• **Compound Trigger**: \`TRG_FORENSIC_CASE_RULES\` logs one statement-level audit entry and updates \`ROWS_AFFECTED\` accurately without mutating-table errors.
• **Least Privilege**: \`KT_WEB_USER\` can only run \`SP_VERIFY_VISITOR\`; \`KT_EMPLOYEE1\` manages records; \`KT_AUDITOR\` has read-only access to audit views and SQL-injection-safe \`SP_SEARCH_AUDIT\`.`;
  }

  if (/(analytic|report|chart|window|facility|stat|overdue|notification|24)/i.test(q)) {
    const m = ctx?.aggregateMetrics;
    const summary = m
      ? `Live Oracle aggregates show **${m.totalDeceasedRecords}** deceased records, **${m.unclaimedCases}** unclaimed cases, **${m.claimedCases}** claimed cases across **${m.partnerFacilities}** partner facilities.`
      : '';
    return `${summary}

KinTrace's **Analytics Dashboard** runs all five Phase V Oracle window functions live:
• \`RANK()\` / \`DENSE_RANK()\` to prioritize facilities with the highest unclaimed caseloads.
• Running \`SUM() OVER\` to track cumulative case registrations over time.
• \`LAG()\` / \`LEAD()\` to measure day-over-day registration surges.
• \`ROW_NUMBER() OVER (PARTITION BY state_name)\` to highlight the top 3 locations per state.
• \`NTILE(4)\` to divide known ages into four equal quartiles for forensic planning.

Unclaimed cases exceeding **24 hours** appear in \`VW_UNCLAIMED_OVER_24H\` and are batch-notified using \`PKG_KINTRACE_NOTIFY.GENERATE_NOTIFICATIONS\` (\`BULK COLLECT\` + \`FORALL\`).`;
  }

  return `Hello! I'm the **KinTrace AI Assistant** (currently on page: *${pageContext || 'KinTrace'}*).

I can help you:
• Guide visitors step-by-step through **FIND SOMEONE** verification (\`SP_VERIFY_VISITOR\`).
• Explain KinTrace's **Phases 0–VI** Oracle 21c XE architecture, triggers, autonomous auditing, and least-privilege RBAC.
• Help authorized staff interpret **Analytics** window functions, **Audit Monitor** reports, and **24-hour Notification** workflows.

*(Note: Add your \`GEMINI_API_KEY\` in \`innovation/server/.env\` and restart the backend to enable live Google Gemini generative responses.)*`;
}

router.get('/status', (_req, res) => {
  res.json({
    configured: Boolean(config.gemini.apiKey),
    model: config.gemini.model,
    mode: config.gemini.apiKey ? 'gemini-live' : 'guided-fallback',
  });
});

router.post('/chat', aiLimiter, optionalAuth, async (req, res) => {
  const message = String(req.body?.message || '').trim();
  const pageContext = String(req.body?.pageContext || 'KinTrace Portal').slice(0, 80);
  const history = Array.isArray(req.body?.history) ? req.body.history.slice(-6) : [];

  if (!message) {
    return res.status(400).json({ error: 'EMPTY_MESSAGE', message: 'Please enter a question.' });
  }
  if (message.length > 1500) {
    return res.status(400).json({ error: 'MESSAGE_TOO_LONG', message: 'Message must be under 1,500 characters.' });
  }

  const safeContext = await fetchSafeAggregateContext(req.user);

  if (!config.gemini.apiKey) {
    return res.json({
      reply: buildLocalFallbackReply(message, safeContext, pageContext),
      mode: 'guided-fallback',
      model: 'kintrace-guided-assistant',
      privacyGuard: 'ACTIVE',
    });
  }

  try {
    const ai = new GoogleGenAI({ apiKey: config.gemini.apiKey });

    const conversationTurns = history
      .filter((h) => h && (h.role === 'user' || h.role === 'assistant') && typeof h.content === 'string')
      .map((h) => ({
        role: h.role === 'assistant' ? 'model' : 'user',
        parts: [{ text: h.content.slice(0, 1200) }],
      }));

    const contextHeader = `[NON-PII SYSTEM CONTEXT]
Active Page: ${pageContext}
Session Role: ${safeContext.userRole}
Oracle Aggregate Context: ${JSON.stringify(safeContext)}
Remember: Never reveal private individual records or bypass SP_VERIFY_VISITOR.`;

    conversationTurns.push({
      role: 'user',
      parts: [{ text: `${contextHeader}\n\nUser Question: ${message}` }],
    });

    const response = await ai.models.generateContent({
      model: config.gemini.model,
      contents: conversationTurns,
      config: {
        systemInstruction: SYSTEM_INSTRUCTION,
        temperature: 0.4,
        maxOutputTokens: 700,
      },
    });

    const reply = response?.text?.trim() || buildLocalFallbackReply(message, safeContext, pageContext);
    return res.json({
      reply,
      mode: 'gemini-live',
      model: config.gemini.model,
      privacyGuard: 'ACTIVE',
    });
  } catch (err) {
    console.error('[Gemini AI] Falling back due to API error:', err.message);
    return res.json({
      reply: buildLocalFallbackReply(message, safeContext, pageContext),
      mode: 'guided-fallback',
      model: 'kintrace-guided-assistant',
      privacyGuard: 'ACTIVE',
      notice: 'Gemini API temporarily unavailable; responded using KinTrace safe guidance.',
    });
  }
});

export default router;
