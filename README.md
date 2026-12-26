# ChargeInsight | EV charging network performance in SQL

[**Live demo**](https://chargeinsight-capstone.vercel.app/) · [**SQL queries**](ChargeInsight_Network_Analysis_MySQL.sql) · [**MySQL verification**](ChargeInsight_MySQL_Reconciliation.md)

**Start with a remote check at Bronx Neighborhood (CI-101).** Four of six ports reported Faulted or Unavailable at the October 28 snapshot, all with fresh reports. The operations analyst should check current port logs and session-start errors, and the site lead should verify charging. Repeatable failures or persistent unavailability support dispatch. Successful starts across the affected ports lower the priority.

**Investigate Downtown Brooklyn’s fee decline in parallel.** It had the largest weekly drop, **$1,247.47 (48.49%)**, and eight of eight ports reported serviceable at the later snapshot. Review access, session attempts and data completeness before attributing the historical decline.

This case uses a six-site New York metro simulation from September 30 through October 27, 2026. The historical window uses New York local dates. Equipment is shown as of October 28 at 08:45 New York time (12:45 UTC).

## Six-site performance

I designed the ChargeInsight capstone and independently ran the initial revenue and completed-session aggregations in DB Fiddle, and Codex assisted with the subsequent analysis and verification.

| Site | Charging fees (USD) | Completed sessions | Energy delivered (kWh) | Utilization |
| --- | ---: | ---: | ---: | ---: |
| Midtown Garage | $28,652.01 | 1,216 | 47,133.1 | 38.03% |
| Downtown Brooklyn | $9,131.54 | 692 | 17,916.4 | 32.58% |
| Queens Retail | $6,871.79 | 691 | 14,741.8 | 46.84% |
| Columbia University – Demo | $6,001.76 | 527 | 14,353.6 | 50.36% |
| Bronx Neighborhood | $4,015.16 | 434 | 10,228.2 | 42.90% |
| Fort Lee Demo Site | $2,609.36 | 270 | 6,876.3 | 41.29% |
| **Network** | **$57,281.62** | **3,830** | **111,249.4** | **41.21%** |

Fees include partial-session charges. Completed sessions count completion flags. Utilization is total occupied minutes divided by total planned open port minutes. The network rate uses pooled minutes.

## Four-week revenue trend

![Weekly network charging fees were $14,812.30, $14,744.33, $14,518.59 and $13,206.40 across four consecutive weeks.](ChargeInsight_Four_Week_Revenue.png)

Network fees fell **$1,312.19 (9.04%)** in the final week. Completed sessions fell from 1,003 to 876, and delivered energy fell from 28,353.1 to 25,682.2 kWh.

## Week-over-week site changes

The prior week is **October 14–20** and the latest week is **October 21–27**. Changes use the prior week as the baseline.

| Site | Prior fees | Latest fees | Change (USD) | Change (%) | Completed sessions | Energy delivered (kWh) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Downtown Brooklyn | $2,572.56 | $1,325.09 | −$1,247.47 | −48.49% | 196 → 102 | 5,045.3 → 2,596.6 |
| Bronx | $1,024.64 | $822.66 | −$201.98 | −19.71% | 115 → 90 | 2,604.4 → 2,097.7 |
| Queens | $1,771.71 | $1,723.78 | −$47.93 | −2.71% | 179 → 173 | 3,806.3 → 3,701.7 |
| Fort Lee | $689.19 | $731.63 | +$42.44 | +6.16% | 69 → 75 | 1,821.0 → 1,929.7 |
| Columbia | $1,559.85 | $1,612.53 | +$52.68 | +3.38% | 136 → 140 | 3,737.9 → 3,857.4 |
| Midtown | $6,900.64 | $6,990.71 | +$90.07 | +1.31% | 308 → 296 | 11,338.2 → 11,499.1 |
| **Network** | **$14,518.59** | **$13,206.40** | **−$1,312.19** | **−9.04%** | **1,003 → 876** | **28,353.1 → 25,682.2** |

Downtown Brooklyn accounted for about **95%** of the net network fee decline. It recorded **94 fewer completions** and delivered **2,448.7 fewer kWh**. Fees per delivered kWh rounded to $0.51 both weeks. The weekly records establish the volume decline. Hourly attempt logs, access records and ingestion checks can help identify its cause.

## Incident drill-down

The fixed snapshot showed **32 of 38 ports serviceable** (Available or Charging), with two Faulted, two Unavailable and two Unknown. First-observed times identify when the incident register flagged each issue. The snapshot describes equipment at its capture time.

| Incident | First observed (UTC) | Snapshot detail | Proposed action |
| --- | --- | --- | --- |
| **CI-101 · Bronx Neighborhood** | 2026-10-26 11:15 | 2 Faulted on `BN-L2-02`. 2 Unavailable on `BN-L2-03`. All 4 linked ports reported Online. | Operations analyst checks port errors and the site lead verifies charging. |
| **CI-102 · Columbia University – Demo** | 2026-10-27 20:45 | `CU-L2-02` had 2 Offline / Unknown ports with reports 11h 15m old. | Operations analyst checks heartbeats and the campus lead tests local charging. |
| **CI-103 · Downtown Brooklyn** | 2026-10-28 12:45 | 8 of 8 serviceable. The business incident has no linked port. | Site lead checks access and hours. Operations analyst compares attempt logs and ingestion. |

Bronx takes priority for remote equipment triage. Columbia moves up if Bronx recovers and the campus confirms continuing failed starts or broader impact. At Downtown Brooklyn, align attempt and failure logs to the two historical weeks before opening an equipment investigation. The [full case report](ChargeInsight_Network_Performance_Case_Study.md) details the evidence that would change each decision.

## Reproduce in MySQL

Run from the directory containing this README with a MySQL client and an account allowed to create a database, tables and a view. Replace `YOUR_MYSQL_USER` with your account name. The database name below assumes a fresh setup. For another clean run, use a new name consistently in all three commands.

```sh
mysql -u YOUR_MYSQL_USER -p -e 'CREATE DATABASE chargeinsight_full CHARACTER SET utf8mb4;'
mysql -u YOUR_MYSQL_USER -p chargeinsight_full < ChargeInsight_Network_Full_MySQL.sql
mysql -u YOUR_MYSQL_USER -p chargeinsight_full < ChargeInsight_Network_Analysis_MySQL.sql
```

In MySQL Workbench, create and select an empty schema, open and execute the full setup script, then open and execute the analysis script in that schema. For the lighter setup, import the practice file into its own empty schema and run **Q1, Q2, Q2B, Q3, Q4, Q5 and Q7B**. Both setup files create the `site_weekly` view. The full setup also supplies the individual sessions required by Q6 and Q7A.

## Verified results

**MySQL Community Server 9.0.1** ran all nine analysis statements against the full setup. The seven practice-compatible statements returned identical results in the practice database. All **168 site-days** matched on each measure, and **3,961 session records** mapped once each to a port and site. The deliberate site-day-to-port join expanded **168 rows to 1,064**, illustrating how an aggregate can inflate. See the [per-site reconciliation and checks](ChargeInsight_MySQL_Reconciliation.md).

## Project files and credit

- [Full case report](ChargeInsight_Network_Performance_Case_Study.md) and [reconciliation results](ChargeInsight_MySQL_Reconciliation.md)
- [Annotated SQL](ChargeInsight_Network_Analysis_MySQL.sql), [practice data](ChargeInsight_Network_Practice_MySQL.sql) and [full data](ChargeInsight_Network_Full_MySQL.sql)
- [Revenue trend image](ChargeInsight_Four_Week_Revenue.png) and [Chinese SQL exercises](ChargeInsight_SQL_Interview_Workouts.md)

**All charging, financial and equipment records are simulated.** Terry Xiao designed the Columbia University Technology Management capstone and independently ran the introductory site aggregation for revenue and completed sessions in DB Fiddle. Codex assisted with data preparation, extended SQL, MySQL verification, the chart and the write-up. [ChargeInsight capstone demo](https://chargeinsight-capstone.vercel.app/)
