# ChargeInsight | MySQL reconciliation results

**Passed in MySQL Community Server 9.0.1.** Scope is September 30–October 27, 2026 inclusive, using New York local dates and simulated records. The isolated local instance ran with `ONLY_FULL_GROUP_BY` and `STRICT_TRANS_TABLES`. The full setup loaded 336 site-days and 7,904 session records spanning September 2–October 27. The results below cover the final 28 days.

## Recomputed and reported values

In each row, the session recomputation and the daily rollup had the same values shown below. Planned minutes were independently modeled as the site's snapshot port count multiplied by its configured operating minutes per port per day. The simulation assumes fixed ports and hours across the window. Revenue, kWh and occupied minutes include every recorded session, and only sessions with the completed flag contribute to the completed count.

| Site | Fees (USD) | Recorded | Completed | Energy (kWh) | Occupied min | Planned min | Utilization |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Bronx Neighborhood | $4,015.16 | 444 | 434 | 10,228.2 | 103,777 | 241,920 | 42.90% |
| Columbia University – Demo | $6,001.76 | 538 | 527 | 14,353.6 | 86,297 | 171,360 | 50.36% |
| Downtown Brooklyn | $9,131.54 | 709 | 692 | 17,916.4 | 78,816 | 241,920 | 32.58% |
| Fort Lee Demo Site | $2,609.36 | 270 | 270 | 6,876.3 | 66,593 | 161,280 | 41.29% |
| Midtown Garage | $28,652.01 | 1,290 | 1,216 | 47,133.1 | 97,124 | 255,360 | 38.03% |
| Queens Retail | $6,871.79 | 710 | 691 | 14,741.8 | 75,548 | 161,280 | 46.84% |

### Differences by site

Each difference is session recomputation minus daily rollup. For planned minutes it is the fixed-schedule model minus the daily rollup. A site-day counted as a mismatch if any exact additive input differed. Utilization was then recomputed as occupied minutes divided by planned minutes. All six utilization values matched.

| Site | Days checked | Missing | Mismatch | Δ fees (USD) | Δ recorded | Δ completed | Δ kWh | Δ occupied min | Δ planned min |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Bronx Neighborhood | 28 | 0 | 0 | 0.00 | 0 | 0 | 0.0 | 0 | 0 |
| Columbia University – Demo | 28 | 0 | 0 | 0.00 | 0 | 0 | 0.0 | 0 | 0 |
| Downtown Brooklyn | 28 | 0 | 0 | 0.00 | 0 | 0 | 0.0 | 0 | 0 |
| Fort Lee Demo Site | 28 | 0 | 0 | 0.00 | 0 | 0 | 0.0 | 0 | 0 |
| Midtown Garage | 28 | 0 | 0 | 0.00 | 0 | 0 | 0.0 | 0 | 0 |
| Queens Retail | 28 | 0 | 0 | 0.00 | 0 | 0 | 0.0 | 0 | 0 |

**All 168 expected site-days matched** with zero missing inputs and zero differing days. In this fixture, sessions are present on every site-day. Q6 flags missing session aggregates for review.

## JOIN checks

| Check | Observed | Result |
| --- | --- | --- |
| Raw session → port → site | 3,961 source session IDs, 3,961 join rows and 3,961 matched rows. Zero unmatched or duplicated sessions. Fees were $57,281.62 before and after. | Pass |
| Raw aggregate → daily rollup | Aggregate sessions to one row per `(site_id, local_date)` before joining to the daily table at the same grain. Check both sides against an expected calendar to expose missing rows. | Pass |
| Deliberate site-day → port fan-out | Correct site-day total was 168 rows and $57,281.62. The deliberately incorrect join on `site_id` created 1,064 rows and $414,038.10, because a daily fee repeats once for each port at that site. | Fan-out detected |
| Incident → port → site | Three incidents produced seven rows, including the unlinked business incident. Zero linked ports belonged to another site. | Pass |

## Additional checks

| Check | Observed |
| --- | --- |
| Run the supplied analysis | All nine statements ran against the full setup. The seven applicable statements returned identical output against the practice setup. |
| Reproduce the existing `site_weekly` exercise | Recreated the existing DB Fiddle schema and 24 visible rows in local MySQL. They matched the local view row for row and returned identical Q1 results. Full-suite execution used local MySQL. |
| Roll totals up two ways | Six site totals and four weekly buckets each tied to the network for fees, completed sessions and kWh. Q1 totals tied to Q3 for the two weeks. Each four-week trend bucket contained 42 site-days. |
| Check snapshot totals | Serviceable, faulted, unavailable and unknown counts add to the port count at every site. One snapshot timestamp covers all 38 ports. |
| Test offsetting discrepancies | Added $1 to a Midtown day and subtracted $1 from the following day in a rolled-back test. The site total still tied and Q6 flagged both dates. |
| Test a missing day | Removed one Midtown daily row in a rolled-back test. Q6 flagged one missing input and left the site fee difference undefined. |
| Test zero and missing weekly baselines | Two temporary test cases left the percentage change undefined. The zero-baseline case retained the dollar change. The missing-baseline case left both changes undefined. |

Load the [full MySQL data](ChargeInsight_Network_Full_MySQL.sql) into an empty database and run Q6 and Q7 from the [annotated SQL](ChargeInsight_Network_Analysis_MySQL.sql) to regenerate the reconciliation. Validation establishes consistency between two rollups of the same simulation. See the [MySQL setup commands](README.md#reproduce-in-mysql). Data preparation, SQL and verification were AI-assisted.
