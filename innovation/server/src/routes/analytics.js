import express from 'express';
import { withConnection, SCHEMA, formatOracleError } from '../db/oracle.js';
import { requireAuth, requireRole } from '../middleware/auth.js';

const router = express.Router();
router.use(requireAuth);

// Real Oracle Phase V Window-Function Analytics & Operational Metrics
router.get('/dashboard', requireRole('admin', 'owner', 'auditor'), async (_req, res) => {
  try {
    const data = await withConnection('owner', async (conn) => {
      const [
        kpisRes,
        facilityRankRes,
        runningTotalRes,
        lagLeadRes,
        topPlacesRes,
        ageQuartilesRes,
        genderRes,
        admissionYearRes,
        marksRes,
        belongingsRes,
      ] = await Promise.all([
        conn.execute(`
          SELECT
            (SELECT COUNT(*) FROM ${SCHEMA}.deceased_person) AS total_deceased,
            (SELECT COUNT(*) FROM ${SCHEMA}.forensic_case) AS total_cases,
            (SELECT COUNT(*) FROM ${SCHEMA}.forensic_case WHERE claim_status = 'UNCLAIMED') AS unclaimed_cases,
            (SELECT COUNT(*) FROM ${SCHEMA}.forensic_case WHERE claim_status = 'CLAIMED') AS claimed_cases,
            (SELECT COUNT(*) FROM ${SCHEMA}.relative) AS total_relatives,
            (SELECT COUNT(*) FROM ${SCHEMA}.deceased_relative) AS total_links,
            (SELECT COUNT(*) FROM ${SCHEMA}.identifying_mark) AS total_marks,
            (SELECT COUNT(*) FROM ${SCHEMA}.belonging) AS total_belongings,
            (SELECT COUNT(*) FROM ${SCHEMA}.vw_unclaimed_over_24h) AS overdue_24h
          FROM dual
        `),
        // Phase V Analytics 01: RANK & DENSE_RANK over VW_FACILITY_SUMMARY
        conn.execute(`
          SELECT facility_name, facility_type, total_cases, unclaimed_cases, claimed_cases,
                 RANK()       OVER (ORDER BY unclaimed_cases DESC) AS rank_with_gaps,
                 DENSE_RANK() OVER (ORDER BY unclaimed_cases DESC) AS rank_no_gaps
          FROM ${SCHEMA}.vw_facility_summary
          ORDER BY rank_with_gaps, facility_name
        `),
        // Phase V Analytics 02: Cumulative running total by capture_day
        conn.execute(`
          SELECT TO_CHAR(capture_day, 'YYYY-MM-DD') AS capture_day,
                 registered,
                 SUM(registered) OVER (ORDER BY capture_day ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS running_total
          FROM (
            SELECT TRUNC(record_capture_date) AS capture_day, COUNT(*) AS registered
            FROM ${SCHEMA}.forensic_case
            GROUP BY TRUNC(record_capture_date)
          )
          ORDER BY capture_day
        `),
        // Phase V Analytics 03: LAG / LEAD daily change
        conn.execute(`
          SELECT TO_CHAR(capture_day, 'YYYY-MM-DD') AS capture_day,
                 registered,
                 LAG(registered)  OVER (ORDER BY capture_day) AS previous_day,
                 registered - LAG(registered) OVER (ORDER BY capture_day) AS change_from_previous,
                 LEAD(registered) OVER (ORDER BY capture_day) AS next_day
          FROM (
            SELECT TRUNC(record_capture_date) AS capture_day, COUNT(*) AS registered
            FROM ${SCHEMA}.forensic_case
            GROUP BY TRUNC(record_capture_date)
          )
          ORDER BY capture_day
        `),
        // Phase V Analytics 04: ROW_NUMBER() top 3 places per state
        conn.execute(`
          SELECT state_name, municipality_or_zone, cases, place_rank
          FROM (
            SELECT st.state_name,
                   NVL(lo.municipality_or_zone, '(Not recorded)') AS municipality_or_zone,
                   COUNT(*) AS cases,
                   ROW_NUMBER() OVER (PARTITION BY st.state_name ORDER BY COUNT(*) DESC, lo.municipality_or_zone) AS place_rank
            FROM ${SCHEMA}.forensic_case fc
            JOIN ${SCHEMA}.location lo ON lo.location_id = fc.location_id
            JOIN ${SCHEMA}.state st    ON st.state_id    = lo.state_id
            GROUP BY st.state_name, lo.municipality_or_zone
          )
          WHERE place_rank <= 3
          ORDER BY cases DESC, state_name, place_rank
        `),
        // Phase V Analytics 05: NTILE(4) age quartiles
        conn.execute(`
          SELECT age_group, COUNT(*) AS persons, MIN(age_min) AS youngest, MAX(age_min) AS oldest
          FROM (
            SELECT age_min, NTILE(4) OVER (ORDER BY age_min) AS age_group
            FROM ${SCHEMA}.deceased_person
            WHERE age_min IS NOT NULL
          )
          GROUP BY age_group
          ORDER BY age_group
        `),
        // Gender distribution
        conn.execute(`
          SELECT gender, COUNT(*) AS count_val
          FROM ${SCHEMA}.deceased_person
          GROUP BY gender
          ORDER BY count_val DESC
        `),
        // Admission year trend
        conn.execute(`
          SELECT NVL(TO_CHAR(admission_year), 'Unknown') AS year_label, COUNT(*) AS cases
          FROM ${SCHEMA}.forensic_case
          GROUP BY admission_year
          ORDER BY admission_year NULLS LAST
        `),
        // Identifying marks by type
        conn.execute(`
          SELECT mark_type, COUNT(*) AS cnt
          FROM ${SCHEMA}.identifying_mark
          GROUP BY mark_type
          ORDER BY cnt DESC
        `),
        // Belongings by type
        conn.execute(`
          SELECT belonging_type, COUNT(*) AS cnt
          FROM ${SCHEMA}.belonging
          GROUP BY belonging_type
          ORDER BY cnt DESC
        `),
      ]);

      const k = kpisRes.rows[0];
      return {
        kpis: {
          totalDeceased: k.TOTAL_DECEASED,
          totalCases: k.TOTAL_CASES,
          unclaimedCases: k.UNCLAIMED_CASES,
          claimedCases: k.CLAIMED_CASES,
          totalRelatives: k.TOTAL_RELATIVES,
          totalLinks: k.TOTAL_LINKS,
          totalMarks: k.TOTAL_MARKS,
          totalBelongings: k.TOTAL_BELONGINGS,
          overdue24h: k.OVERDUE_24H,
        },
        facilityRanking: facilityRankRes.rows.map((r) => ({
          facilityName: r.FACILITY_NAME,
          facilityType: r.FACILITY_TYPE,
          totalCases: r.TOTAL_CASES,
          unclaimedCases: r.UNCLAIMED_CASES,
          claimedCases: r.CLAIMED_CASES,
          rankWithGaps: r.RANK_WITH_GAPS,
          rankNoGaps: r.RANK_NO_GAPS,
        })),
        runningTotal: runningTotalRes.rows.map((r) => ({
          captureDay: r.CAPTURE_DAY,
          registered: r.REGISTERED,
          runningTotal: r.RUNNING_TOTAL,
        })),
        dailyLagLead: lagLeadRes.rows.map((r) => ({
          captureDay: r.CAPTURE_DAY,
          registered: r.REGISTERED,
          previousDay: r.PREVIOUS_DAY,
          changeFromPrevious: r.CHANGE_FROM_PREVIOUS,
          nextDay: r.NEXT_DAY,
        })),
        topPlacesPerState: topPlacesRes.rows.map((r) => ({
          stateName: r.STATE_NAME,
          municipality: r.MUNICIPALITY_OR_ZONE,
          cases: r.CASES,
          placeRank: r.PLACE_RANK,
        })),
        ageQuartiles: ageQuartilesRes.rows.map((r) => ({
          ageGroup: r.AGE_GROUP,
          label: `Q${r.AGE_GROUP} (${r.YOUNGEST}–${r.OLDEST} yrs)`,
          persons: r.PERSONS,
          youngest: r.YOUNGEST,
          oldest: r.OLDEST,
        })),
        genderDistribution: genderRes.rows.map((r) => ({
          gender: r.GENDER,
          count: r.COUNT_VAL,
        })),
        admissionYears: admissionYearRes.rows.map((r) => ({
          year: r.YEAR_LABEL,
          cases: r.CASES,
        })),
        marksBreakdown: marksRes.rows.map((r) => ({ type: r.MARK_TYPE, count: r.CNT })),
        belongingsBreakdown: belongingsRes.rows.map((r) => ({ type: r.BELONGING_TYPE, count: r.CNT })),
      };
    });

    res.json(data);
  } catch (err) {
    const formatted = formatOracleError(err);
    res.status(formatted.status).json(formatted);
  }
});

export default router;
