# ChargeInsight | EV charging network performance and triage

Terry Xiao · Columbia University Technology Management capstone  
New York metro simulation · September 30–October 27, 2026

## Executive summary

**Start equipment triage at Bronx Neighborhood (CI-101).** Four of six ports reported faulted or unavailable at the October 28 snapshot. The operations analyst should check fresh telemetry and session-start evidence with the site lead before requesting field service.

**Investigate Downtown Brooklyn’s revenue decline in parallel.** Charging fees fell by **$1,247.47 (48.49%)** at the site, about 95% of the network’s net weekly decline. Completed sessions and delivered energy each fell by about 48%. Eight of eight ports reported serviceable at the later snapshot. The historical driver remains open.

## Six-site performance

The six sites recorded **$57,281.62** in charging fees, **3,830** completed sessions and **111,249.4 kWh**. Midtown accounted for 50.0% of fees and led in completed sessions and delivered energy. Columbia had the highest utilization at 50.36%. [Source 1](#sources-and-reproduction)

| Site | Charging fees (USD) | Completed sessions | Energy delivered (kWh) | Utilization |
| --- | ---: | ---: | ---: | ---: |
| Midtown Garage | $28,652.01 | 1,216 | 47,133.1 | 38.03% |
| Downtown Brooklyn | $9,131.54 | 692 | 17,916.4 | 32.58% |
| Queens Retail | $6,871.79 | 691 | 14,741.8 | 46.84% |
| Columbia University – Demo | $6,001.76 | 527 | 14,353.6 | 50.36% |
| Bronx Neighborhood | $4,015.16 | 434 | 10,228.2 | 42.90% |
| Fort Lee Demo Site | $2,609.36 | 270 | 6,876.3 | 41.29% |
| **Network** | **$57,281.62** | **3,830** | **111,249.4** | **41.21%** |

Utilization pools occupied minutes over planned open port minutes. The network calculation uses 508,155 occupied minutes and 1,233,120 planned minutes.

## Four weeks of charging fees

![Four seven-day network revenue totals from September 30 to October 27, 2026. The first three totals range from $14,518.59 to $14,812.30. The last week falls to $13,206.40.](ChargeInsight_Four_Week_Revenue.png)

Network fees fell from **$14,518.59** to **$13,206.40** in the final week, a change of **−$1,312.19 (−9.04%)**. Completed sessions fell from 1,003 to 876 (−12.66%), and delivered energy fell from 28,353.1 to 25,682.2 kWh (−9.42%). [Source 1](#sources-and-reproduction)

## October 14–20 vs. October 21–27

| Site | Prior fees | Latest fees | Change (USD) | Change (%) | Completed sessions | Energy delivered (kWh) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Downtown Brooklyn | $2,572.56 | $1,325.09 | −$1,247.47 | −48.49% | 196 → 102 | 5,045.3 → 2,596.6 |
| Bronx | $1,024.64 | $822.66 | −$201.98 | −19.71% | 115 → 90 | 2,604.4 → 2,097.7 |
| Queens | $1,771.71 | $1,723.78 | −$47.93 | −2.71% | 179 → 173 | 3,806.3 → 3,701.7 |
| Fort Lee | $689.19 | $731.63 | +$42.44 | +6.16% | 69 → 75 | 1,821.0 → 1,929.7 |
| Columbia | $1,559.85 | $1,612.53 | +$52.68 | +3.38% | 136 → 140 | 3,737.9 → 3,857.4 |
| Midtown | $6,900.64 | $6,990.71 | +$90.07 | +1.31% | 308 → 296 | 11,338.2 → 11,499.1 |
| **Network** | **$14,518.59** | **$13,206.40** | **−$1,312.19** | **−9.04%** | **1,003 → 876** | **28,353.1 → 25,682.2** |

Downtown Brooklyn delivered **2,448.7 fewer kWh** and completed **94 fewer sessions**. Its recorded fees per delivered kWh rounded to $0.51 in both weeks. At the prior week’s average fee per kWh, the lower energy volume would reduce fees by about $1,249, close to the observed change. Possible reasons include fewer arrivals, fewer successful starts, reduced access or missing records. Midtown illustrates why session counts alone are incomplete. Its completed sessions fell by 12 while delivered energy increased by 160.9 kWh and fees rose by $90.07. [Source 1](#sources-and-reproduction)

## Triage at the October 28 snapshot

The snapshot was taken at **08:45 New York time (12:45 UTC)**. Of 38 ports, 32 reported Available or Charging, two Faulted, two Unavailable and two Unknown. The first-observed timestamp records when each issue was flagged. A single snapshot cannot establish conditions across the preceding week or link an incident to a revenue decline. [Source 2](#sources-and-reproduction)

| Priority | Historical results and equipment evidence | Proposed owner and action | Evidence that changes the decision |
| --- | --- | --- | --- |
| **1. Bronx · CI-101** | Weekly fees fell $201.98, with 25 fewer completions and 506.7 fewer kWh. On October 28, BN-L2-02 had two faulted ports and BN-L2-03 had two unavailable ports. All four reported online. The incident was first observed October 26 at 11:15 UTC. | The operations analyst pulls per-port status and session-start errors. The site lead checks access and runs a current charging test where feasible. | Fresh logs showing repeatable failed starts or unavailable ports after the remote check support service-partner dispatch. Fresh successful starts on all four affected ports plus site confirmation lower the priority. |
| **2. Columbia · CI-102** | Weekly fees rose $52.68. Both ports on CU-L2-02 were offline and Unknown, with reports 11 hours 15 minutes old. Four other ports reported serviceable. | The operations analyst checks heartbeats and connectivity. The campus site lead checks whether the affected device can start a local session. | Move Columbia ahead in the equipment queue if Bronx recovers and the campus confirms persistent failed starts or wider impact. Fresh telemetry and successful starts lower the priority. |
| **Parallel. Downtown Brooklyn · CI-103** | Largest weekly fee decline. Eight ports reported serviceable at the October 28 snapshot. The business incident has no linked port. | The site lead checks opening hours, access and price changes. The operations analyst compares hourly attempt and failure logs across both weeks and checks ingestion completeness. | Start equipment triage if time-aligned telemetry shows widespread failed starts or downtime. If source and warehouse counts diverge, correct the reporting gap and review the site ranking again. |

## What MySQL verified

MySQL Community Server **9.0.1** matched all **168 site-days** across six sites. The **3,961** reporting-window session records mapped once each to a port and site, with zero dropped or duplicated records. Recomputed fees, recorded and completed sessions, kWh and occupied minutes matched the daily rollup. Planned port minutes also matched a separate calculation using the simulation’s fixed port inventory and site operating minutes. See the per-site results and deliberate fan-out test. [Reconciliation results](ChargeInsight_MySQL_Reconciliation.md)

## Sources and reproduction

For the command-line and Workbench steps, see [Reproduce in MySQL](README.md#reproduce-in-mysql).

1. **Historical performance and trend.** Use the supplied 56-day site-day export. Q1–Q3 use the final 28 complete New York local days. Week buckets are seven days starting September 30. Revenue and energy sum recorded fees and kWh including partial sessions. Completed sessions sum completion flags. Percent changes divide by the previous week’s fees and stay undefined for a zero or missing baseline. [Annotated MySQL](ChargeInsight_Network_Analysis_MySQL.sql) · [Full data](ChargeInsight_Network_Full_MySQL.sql)
2. **Equipment snapshot and incident records.** Q4–Q5 use the fixed October 28 equipment snapshot, the incident register and incident-port links. Port and incident timestamps in SQL are UTC. [Practice data](ChargeInsight_Network_Practice_MySQL.sql) · [Annotated MySQL](ChargeInsight_Network_Analysis_MySQL.sql)

All financial, charging and equipment records are **simulated**. The data covers recorded charging fees. Payment settlement, profit and confirmed incident causes are outside the available evidence. Terry Xiao designed the capstone and independently ran the introductory site aggregation for revenue and completed sessions in DB Fiddle. **Codex** assisted with data preparation, extended SQL, MySQL verification, the chart and the write-up. [ChargeInsight demo](https://chargeinsight-capstone.vercel.app/)
