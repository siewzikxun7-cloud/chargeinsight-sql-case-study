-- ChargeInsight | Simulated EV charging network
-- Q1 runs in the existing DB Fiddle site_weekly schema or either supplied setup.
-- Q2–Q5 run on either setup. Q6–Q7A require the full setup with charging_sessions.
-- Q7B runs on either setup. Load just one setup file per empty database.
-- Reporting dates are New York local dates. Equipment timestamps are UTC.
-- The reporting window starts on Sep 30 and ends before Oct 28, 2026.

-- Q1. Latest two complete weeks | one row per site.
-- Change the dates in week_dates together to compare a different pair of weeks.
WITH week_dates AS (
    SELECT DATE('2026-10-14') AS prior_week, DATE('2026-10-21') AS latest_week
),
site_comparison AS (
    SELECT w.site_name,
           SUM(CASE WHEN w.week_start = d.prior_week THEN w.revenue_usd END) AS prior_revenue_usd,
           SUM(CASE WHEN w.week_start = d.latest_week THEN w.revenue_usd END) AS latest_revenue_usd,
           SUM(CASE WHEN w.week_start = d.prior_week THEN w.completed_sessions END) AS prior_completed,
           SUM(CASE WHEN w.week_start = d.latest_week THEN w.completed_sessions END) AS latest_completed,
           SUM(CASE WHEN w.week_start = d.prior_week THEN w.energy_kwh END) AS prior_kwh,
           SUM(CASE WHEN w.week_start = d.latest_week THEN w.energy_kwh END) AS latest_kwh
    FROM site_weekly AS w
    CROSS JOIN week_dates AS d  -- Exactly one row supplies the two dates.
    WHERE w.week_start IN (d.prior_week, d.latest_week)
    GROUP BY w.site_name
)
SELECT site_name, prior_revenue_usd, latest_revenue_usd,
       latest_revenue_usd - prior_revenue_usd AS revenue_change_usd,
       ROUND(100.0 * (latest_revenue_usd - prior_revenue_usd) /
             NULLIF(prior_revenue_usd, 0), 2) AS revenue_change_pct,
       prior_completed, latest_completed,
       latest_completed - prior_completed AS completed_change,
       prior_kwh, latest_kwh, latest_kwh - prior_kwh AS kwh_change
FROM site_comparison
-- Keep missing comparisons visible, at the bottom. Zero baseline leaves only the percent undefined.
ORDER BY revenue_change_usd IS NULL, revenue_change_usd, site_name;

-- Q2. 28-day site performance | one row per site.
-- Both utilization inputs add across dates. Round only the final ratio.
SELECT s.site_name,
       SUM(d.recorded_revenue_usd) AS revenue_usd,
       SUM(d.completed_sessions) AS completed_sessions,
       SUM(d.energy_kwh) AS energy_kwh,
       SUM(d.occupied_minutes) AS occupied_minutes,
       SUM(d.planned_open_port_minutes) AS planned_open_port_minutes,
       ROUND(100.0 * SUM(d.occupied_minutes) /
             NULLIF(SUM(d.planned_open_port_minutes), 0), 2) AS utilization_pct
FROM site_daily_performance AS d
JOIN sites AS s ON s.site_id = d.site_id
WHERE d.local_date >= '2026-09-30' AND d.local_date < '2026-10-28'
GROUP BY s.site_id, s.site_name
ORDER BY revenue_usd DESC, s.site_name;

-- Q2B. Network totals | one row across all sites and days.
SELECT SUM(recorded_revenue_usd) AS revenue_usd,
       SUM(completed_sessions) AS completed_sessions,
       SUM(energy_kwh) AS energy_kwh,
       SUM(occupied_minutes) AS occupied_minutes,
       SUM(planned_open_port_minutes) AS planned_open_port_minutes,
       ROUND(100.0 * SUM(occupied_minutes) /
             NULLIF(SUM(planned_open_port_minutes), 0), 2) AS utilization_pct
FROM site_daily_performance
WHERE local_date >= '2026-09-30' AND local_date < '2026-10-28';

-- Q3. Four-week network trend | one row per seven-day bucket.
-- Subtract the offset within each seven-day bucket to find its start date.
WITH dated AS (
    SELECT DATE_SUB(local_date,
                    INTERVAL MOD(DATEDIFF(local_date, '2026-09-30'), 7) DAY) AS week_start,
           recorded_revenue_usd, completed_sessions, energy_kwh
    FROM site_daily_performance
    WHERE local_date >= '2026-09-30' AND local_date < '2026-10-28'
)
SELECT week_start, DATE_ADD(week_start, INTERVAL 6 DAY) AS week_end,
       COUNT(*) AS site_days, SUM(recorded_revenue_usd) AS revenue_usd,
       SUM(completed_sessions) AS completed_sessions, SUM(energy_kwh) AS energy_kwh
FROM dated
GROUP BY week_start
ORDER BY week_start;

-- Q4. Equipment snapshot | one row per site. Communication and service states are separate.
SELECT s.site_name,
       COUNT(p.port_id) AS total_ports,
       SUM(CASE WHEN p.port_status IN ('Available', 'Charging') THEN 1 ELSE 0 END) AS serviceable_ports,
       SUM(CASE WHEN p.port_status = 'Faulted' THEN 1 ELSE 0 END) AS faulted_ports,
       SUM(CASE WHEN p.port_status = 'Unavailable' THEN 1 ELSE 0 END) AS unavailable_ports,
       SUM(CASE WHEN p.port_status = 'Unknown' THEN 1 ELSE 0 END) AS unknown_ports,
       SUM(CASE WHEN p.communication_status = 'Offline' THEN 1 ELSE 0 END) AS offline_ports,
       MIN(p.reported_at_utc) AS oldest_report_utc,
       MAX(p.snapshot_at_utc) AS snapshot_utc,
       MAX(TIMESTAMPDIFF(MINUTE, p.reported_at_utc, p.snapshot_at_utc)) AS max_report_age_min
FROM sites AS s
LEFT JOIN port_snapshot AS p ON p.site_id = s.site_id
GROUP BY s.site_id, s.site_name
ORDER BY s.site_name;

-- Q5. Incident evidence | one row per incident-port link or unlinked incident.
-- The first LEFT JOIN preserves business incidents with no links.
SELECT i.incident_id, s.site_name, i.incident_type,
       i.first_observed_utc, i.last_reported_utc,
       ip.port_id, p.device_id, p.communication_status, p.port_status,
       p.reported_at_utc, p.snapshot_at_utc,
       TIMESTAMPDIFF(MINUTE, p.reported_at_utc, p.snapshot_at_utc) AS report_age_min
FROM incidents AS i
JOIN sites AS s ON s.site_id = i.site_id
LEFT JOIN incident_ports AS ip ON ip.incident_id = i.incident_id
LEFT JOIN port_snapshot AS p ON p.port_id = ip.port_id
ORDER BY i.incident_id, ip.port_id;

-- Q6. Reconcile raw sessions to daily totals | one output row per site.
-- Build all expected site-days, independently aggregate sessions by site/day,
-- and compare at that grain before totaling by site. Run Q7A to verify the
-- session-to-port join required by raw_by_day.
WITH RECURSIVE dates AS (
    SELECT DATE('2026-09-30') AS day_start, DATE('2026-10-28') AS end_exclusive
),
calendar AS (
    SELECT day_start AS local_date, end_exclusive FROM dates
    UNION ALL
    SELECT DATE_ADD(local_date, INTERVAL 1 DAY), end_exclusive
    FROM calendar
    WHERE DATE_ADD(local_date, INTERVAL 1 DAY) < end_exclusive
),
port_counts AS (
    SELECT site_id, COUNT(*) AS port_count FROM port_snapshot GROUP BY site_id
),
raw_by_day AS (
    SELECT p.site_id, c.local_start_date AS local_date,
           SUM(c.recorded_fee_usd) AS revenue_usd,
           COUNT(*) AS recorded_sessions,
           SUM(c.completed) AS completed_sessions,
           SUM(c.energy_kwh) AS energy_kwh,
           SUM(c.duration_minutes) AS occupied_minutes
    FROM charging_sessions AS c
    JOIN port_snapshot AS p ON p.port_id = c.port_id
    CROSS JOIN dates AS w
    WHERE c.local_start_date >= w.day_start AND c.local_start_date < w.end_exclusive
    GROUP BY p.site_id, c.local_start_date
),
paired AS (
    SELECT s.site_id, s.site_name,
           r.revenue_usd AS raw_fee, d.recorded_revenue_usd AS daily_fee,
           r.recorded_sessions AS raw_records, d.recorded_sessions AS daily_records,
           r.completed_sessions AS raw_completed, d.completed_sessions AS daily_completed,
           r.energy_kwh AS raw_kwh, d.energy_kwh AS daily_kwh,
           r.occupied_minutes AS raw_occupied, d.occupied_minutes AS daily_occupied,
           p.port_count * s.open_minutes_per_port AS modeled_planned,
           d.planned_open_port_minutes AS daily_planned,
           CASE WHEN r.site_id IS NULL OR d.site_id IS NULL OR p.port_count IS NULL THEN 1 ELSE 0 END AS missing_input
    FROM sites AS s
    CROSS JOIN calendar AS c
    LEFT JOIN port_counts AS p ON p.site_id = s.site_id
    LEFT JOIN raw_by_day AS r ON r.site_id = s.site_id AND r.local_date = c.local_date
    LEFT JOIN site_daily_performance AS d ON d.site_id = s.site_id AND d.local_date = c.local_date
)
SELECT site_name, COUNT(*) AS expected_site_days,
       SUM(missing_input) AS site_days_missing_input,
       SUM(CASE WHEN missing_input = 0 AND
                     (raw_fee <> daily_fee OR raw_records <> daily_records OR
                      raw_completed <> daily_completed OR raw_kwh <> daily_kwh OR
                      raw_occupied <> daily_occupied OR modeled_planned <> daily_planned)
                THEN 1 ELSE 0 END) AS site_days_with_differences,
       SUM(raw_fee) AS raw_revenue_usd, SUM(daily_fee) AS daily_revenue_usd,
       SUM(raw_records) AS raw_recorded, SUM(daily_records) AS daily_recorded,
       SUM(raw_completed) AS raw_completed, SUM(daily_completed) AS daily_completed,
       SUM(raw_kwh) AS raw_kwh, SUM(daily_kwh) AS daily_kwh,
       SUM(raw_occupied) AS raw_occupied_min, SUM(daily_occupied) AS daily_occupied_min,
       SUM(modeled_planned) AS modeled_planned_min, SUM(daily_planned) AS daily_planned_min,
       ROUND(100.0 * SUM(raw_occupied) / NULLIF(SUM(modeled_planned), 0), 2) AS recomputed_util_pct,
       ROUND(100.0 * SUM(daily_occupied) / NULLIF(SUM(daily_planned), 0), 2) AS daily_util_pct,
       CASE WHEN SUM(missing_input) = 0 THEN SUM(raw_fee) - SUM(daily_fee) END AS revenue_diff_usd,
       CASE WHEN SUM(missing_input) = 0 THEN SUM(raw_records) - SUM(daily_records) END AS recorded_diff,
       CASE WHEN SUM(missing_input) = 0 THEN SUM(raw_completed) - SUM(daily_completed) END AS completed_diff,
       CASE WHEN SUM(missing_input) = 0 THEN SUM(raw_kwh) - SUM(daily_kwh) END AS energy_diff_kwh,
       CASE WHEN SUM(missing_input) = 0 THEN SUM(raw_occupied) - SUM(daily_occupied) END AS occupied_diff_min,
       CASE WHEN SUM(missing_input) = 0 THEN SUM(modeled_planned) - SUM(daily_planned) END AS planned_diff_min
FROM paired
GROUP BY site_id, site_name
ORDER BY site_name;

-- Q7A. Check the raw session -> port -> site join | one row for the window.
-- Start with a LEFT JOIN so an unmatched session remains visible to the check.
-- Compare per-session match counts to catch duplication and drops separately.
WITH per_session AS (
    SELECT c.session_id,
           COUNT(*) AS left_join_rows,
           COUNT(p.port_id) AS port_matches,
           COUNT(s.site_id) AS site_matches,
           MAX(c.recorded_fee_usd) AS input_fee_usd,
           SUM(CASE WHEN s.site_id IS NOT NULL THEN c.recorded_fee_usd ELSE 0 END) AS joined_fee_usd
    FROM charging_sessions AS c
    LEFT JOIN port_snapshot AS p ON p.port_id = c.port_id
    LEFT JOIN sites AS s ON s.site_id = p.site_id
    WHERE c.local_start_date >= '2026-09-30' AND c.local_start_date < '2026-10-28'
    GROUP BY c.session_id
)
SELECT COUNT(*) AS input_sessions,
       SUM(left_join_rows) AS left_join_rows,
       SUM(site_matches) AS matched_join_rows,
       SUM(CASE WHEN port_matches = 0 OR site_matches = 0 THEN 1 ELSE 0 END) AS unmatched_sessions,
       SUM(CASE WHEN port_matches > 1 OR site_matches > 1 THEN 1 ELSE 0 END) AS duplicated_sessions,
       SUM(input_fee_usd) AS input_revenue_usd,
       SUM(joined_fee_usd) AS joined_revenue_usd
FROM per_session;

-- Q7B. Show the effect of joining site-days to individual ports before summing.
-- Baseline first. The second row deliberately uses the wrong aggregation grain.
WITH site_days AS (
    SELECT site_id, recorded_revenue_usd
    FROM site_daily_performance
    WHERE local_date >= '2026-09-30' AND local_date < '2026-10-28'
)
SELECT 'site_days' AS row_source, COUNT(*) AS row_count, SUM(recorded_revenue_usd) AS summed_revenue_usd
FROM site_days
UNION ALL
SELECT 'site_days_joined_to_ports', COUNT(*), SUM(d.recorded_revenue_usd)
FROM site_days AS d
JOIN port_snapshot AS p ON p.site_id = d.site_id;
