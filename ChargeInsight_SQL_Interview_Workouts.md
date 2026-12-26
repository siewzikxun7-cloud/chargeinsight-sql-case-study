# ChargeInsight SQL 练习与面试复测

## 第 1 节｜两周收入对比

**为什么查**  
你已经跑过六站收入和完成会话的 `GROUP BY`。这次继续用你 DB Fiddle 里的 `site_weekly`，把同一站的前周和后周并排，回答哪些站收入少了、差多少、会话数和电量是否同向。

### 在你当前页面怎么做

1. 左侧 **Schema SQL** 保留现有内容。那里已经有 `site_weekly` 的建表和 24 行数据，字段为 `site_name`、`week_start`、`revenue_usd`、`completed_sessions`、`energy_kwh`。
2. 在右侧 **Query SQL**，选中现在的 `SELECT * FROM site_weekly`，替换为下方整段。点上方 **Run**，到下方 **Results** 看结果。
3. 想换周时，改最上方 `week_dates` 里的两个日期。前一个是基准周的周起始日，后一个是比较周的周起始日。当前两周分别是 10 月 14–20 日和 10 月 21–27 日。日期引用会跟着一起更新。

**输入和输出粒度**  
输入一行是一个站点的一周。筛选后先得到 12 条站点周记录，再用 `GROUP BY w.site_name` 汇成 6 行。输出一行是一个站点的两周对比。

### 参考查询

```sql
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
```

### 从上到下读

- `week_dates` 只产生一行，给两个周起始日命名。`CROSS JOIN` 给每条数据带上这一对日期。`WHERE ... IN (...)` 只取两周。
- `SUM(CASE WHEN ... THEN ... END)` 给前后两周各开一列。前周行把金额送到前周列，后周行把金额送到后周列。会话和电量沿用这段逻辑。
- 外层 `SELECT` 计算后周减前周，并用前周收入做百分比分母。`NULLIF` 把零分母转成 `NULL`。末尾排序让降幅最大的站排最前，缺少一周的比较排最后。

**怎样判断结果正确**  
结果应有 **6 行**。第一行是 **Downtown Brooklyn**，收入 **$2,572.56 → $1,325.09**，变化 **−$1,247.47 / −48.49%**，完成会话 **196 → 102**，电量 **5,045.3 → 2,596.6 kWh**。手算一遍，`1325.09 - 2572.56 = -1247.47`，再用这笔差额除以 `2572.56`。最后看 Midtown 的美元变化是否为正，确认减法方向一致。

**最容易错**  
把相减顺序写反，或用后周当分母。给 `CASE` 写 `ELSE 0` 会把缺失周伪装成实际收入为零。表若有同站同周重复行，`SUM` 会重复累计，可先按 `site_name, week_start` 分组检查是否每组恰好一行。

**独立复测**  
关闭参考查询。从空白的 **Query SQL** 重写，比较 **2026-10-07** 和 **2026-10-14**，把结果按百分比变化从低到高排列。交 SQL、六行结果，以及美元和百分比排序可能不同的理由。参考查询只展示原题日期。

**面试追问**  
某站前周缺失，另一站前周的收入确实为 0。怎样分别展示金额变化和百分比，并解释给业务方？

## 后续练习用哪个库

后续继续使用 [带注释的参考 SQL](ChargeInsight_Network_Analysis_MySQL.sql)，每次复制指定的整条查询。练习版包含站点、日表、端口和事故，完整版另含逐笔会话。可在 MySQL Workbench 中各建一个空数据库，选中其中一个后执行相应的建表文件，再开一个查询标签执行参考 SQL。每个空库只导入一版。

两版都附带一个与现有 DB Fiddle 表同列的 `site_weekly` 视图。从头建库时可以用视图复现第一节。当前已有表的 DB Fiddle 页面继续用原表即可。

[练习版数据](ChargeInsight_Network_Practice_MySQL.sql) · [完整版数据](ChargeInsight_Network_Full_MySQL.sql)

## 第 2 节｜六站绩效与网络利用率（Q2、Q2B）

**为什么查**  
比较六站近 28 天的收入、完成会话、电量和利用率，看看收入排名与利用率排名有何差异。

**输入和输出粒度**  
`site_daily_performance` 一行是一个站点一天，`sites` 一行是一个站点。Q2 输出六个站点行，Q2B 汇成一行全网结果。

**每段 SQL**  
`FROM ... JOIN ... ON site_id` 给每日记录补站点名。`WHERE` 用 9 月 30 日至 10 月 28 日的左闭右开区间筛选。`GROUP BY` 和各个 `SUM` 汇成站点总量。把占用分钟总和除以计划开放端口分钟总和才得到利用率。Q2B 直接对同一批日记录重新加总分子和分母。

**最容易错**  
直接平均日利用率或站点利用率会改变权重。`site_weekly` 只有收入、会话、电量，算利用率需要日表的两个分钟字段。

**独立复测**  
用 9 月 30 日到 10 月 13 日的数据重做六站表，按交付电量降序。要求输出占用分钟和计划开放端口分钟，并手算一站利用率。  
**面试追问**  
两站的利用率分别为 30% 和 60%。你还需要哪些信息才能计算这两站合起来的利用率？

## 第 3 节｜四周全网收入趋势（Q3）

**为什么查**  
看最近一周是否偏离前三周，并给趋势图准备四个时间点。

**输入和输出粒度**  
输入一行是一个站点一天。中间 CTE 仍是站点日粒度，不过每行多了周起始日。最终一行是全网一个完整的七天区间。

**每段 SQL**  
`WHERE` 保留完整的 28 天。`DATEDIFF` 算相对于 9 月 30 日的偏移，`MOD(..., 7)` 算落在这周的第几天，`DATE_SUB` 倒推周起始日。外层按周聚合六站，`DATE_ADD(..., INTERVAL 6 DAY)` 得到包含在内的最后一天。`COUNT(*)` 检查每周站点日数，原题每周应有 42 行输入。

**最容易错**  
默认自然周可能用不同的起始日。日期边界和分周锚点都需要与图上的周标签相符。行数正常时也可以检查站点日键是否唯一。

**独立复测**  
把趋势移到 **9 月 2–29 日**，仍按四个完整的七天桶输出，加一列本周交付电量。交四行结果，并解释你如何同时修改日期窗口和分周锚点。  
**面试追问**  
最后一周只到周五时，你会如何做一个可公平比较的趋势图？

## 第 4 节｜判断端口快照（Q4）

**为什么查**  
看每站多少端口可服务，多少明确异常，多少目前未知，以及状态报告有多旧。

**输入和输出粒度**  
`sites` 一行一个站点，`port_snapshot` 一行一个端口在固定时点的记录。输出一行是一个站点的端口统计。

**每段 SQL**  
`LEFT JOIN` 让站点没有匹配端口时仍显示，`COUNT(p.port_id)` 统计真实端口数。多个 `SUM(CASE ...)` 分别计数，`Available` 与 `Charging` 计为可服务。`TIMESTAMPDIFF` 比较报告时间与快照时间，`MAX` 取站内最旧报告的年龄。

**最容易错**  
用 `COUNT(*)` 会把空匹配也计成一个端口。通信状态和服务状态是两列，在线端口也能报故障。`Offline` 数和 `Unknown` 数可能重叠，不能加在一起当作额外异常端口。

**独立复测**  
让表保留全部站点，改为统计**通信在线的端口中可服务的比例**，同时保留总端口数和 Unknown 端口数。写出比例分母，说明分母为零时应显示什么。  
**面试追问**  
一个端口超过 11 小时没回报且服务状态为 Unknown。你怎么向运营解释，下一条最有用的证据是什么？

## 第 5 节｜事故与受影响端口下钻（Q5）

**为什么查**  
确认某一事故关联了哪些设备，查看端口状态和报告时间，并让无端口关联的商业事故也能进入排查清单。

**输入和输出粒度**  
事故表一行一个事故，关联表一行一对事故和端口。输出一行是一对事故和端口，或一条没有端口关联的事故。

**每段 SQL**  
从 `incidents` 开始，先用站点键补名字。第一次 `LEFT JOIN` 找关联端口，保留无关联的事故。第二次 `LEFT JOIN` 加上端口快照。输出保留事故首次观察时间、事故最后报告时间和端口自己的报告时间，便于按各自含义解读。

**最容易错**  
在 `WHERE` 里筛右表端口状态，会把端口为空的事故排除。同一事故多行可能只是关联多个端口。算事故数时要按事故 ID 来数，直接求和站点收入会按事故或端口展开重复。

**独立复测**  
只查看 **2026-10-27 00:00 UTC 起首次观察到**的事故，要求仍保留无端口关联的事故。交结果，并解释你过滤的是哪个表的哪一列。  
**面试追问**  
若一个端口同时关联两个事故，怎样分别统计事故数和受影响的唯一端口数？

## 第 6 节｜逐笔复算并按日对账（Q6）

**为什么查**  
验证日表能从逐笔记录复算出来，并避免两个日期方向相反的误差在月底合计时互相抵消。

**输入和输出粒度**  
`charging_sessions` 一行一笔会话，`port_snapshot` 一行一个端口，日表一行一个站点一天。中间对账表一行一个预期站点日。最终一行是一个站点的配对总额、差值和异常日数。

**每段 SQL**  
`dates` 设置开始日和不包含的结束日，递归 `calendar` 生成每天，和站点组合成预期站点日。`port_counts` 先把端口归并到站点。`raw_by_day` 按端口键给会话补站点，再按站点和会话本地开始日聚合。`paired` 用 `site_id` 和 `local_date` 两列对齐，分别保留原始汇总、日表和计划分钟模型。最后先数缺失日与差异日，再汇总到站点，计算两套利用率。Q7A 用于验证这里的会话关联。

**最容易错**  
只按站点连接两个日粒度结果会把不同日期交叉匹配。把缺行先填为 0 会掩盖数据缺失。计划开放分钟需要端口数与开放时长，会话只能提供占用分钟。此数据按本地会话开始日归属，忽略这个字段直接按 UTC 切日会错位。

**独立复测**  
把窗口改为 **9 月 16–22 日**，只交 **Queens Retail Charging** 的结果。展示逐笔与日表的收入、完成会话和电量各是多少，说明怎样区分整周总差值和存在差异的天数。  
**面试追问**  
两天的费用分别多 $5 和少 $5，整站周合计差额为 0。你的查询如何发现问题？

## 第 7 节｜用行数和金额证明 JOIN 正确（Q7A、Q7B）

**为什么查**  
验证会话到端口的关联既没有漏笔也没有重复。再故意用错误的连接，观察站点日收入如何被放大。

**输入和输出粒度**  
Q7A 的输入是一行一笔会话，`per_session` 恢复到一行一个会话 ID，输出一行全网连接检查。Q7B 的输入是一行一个站点日，连到端口后成了一行一个站点日和端口的组合。两行输出分别表示基准与错误连接。

**每段 SQL**  
Q7A 用 `LEFT JOIN` 保留匹配失败的会话。按会话 ID 计算端口和站点匹配次数，外层分别计数 0 次与多次匹配，并核对连接前后的费用。Q7B 先直接汇总日表，再把同一批站点日连到每个端口后汇总，`UNION ALL` 并排保留两种结果。

**最容易错**  
只看全表连接前后的行数，可能恰好有一笔丢失和另一笔重复。`SUM(DISTINCT fee)` 会把金额恰好相同的不同会话一起去重，无法修复连接粒度。

**独立复测**  
在 **9 月 23–29 日**复测 Q7A 和 Q7B。交输入行数、正确关联后的行数、未匹配及重复会话数，并解释错误连接发生在哪个键。  
**面试追问**  
怎样在保留端口级明细的同时展示站点收入，又让读者可以算出正确的网络总收入？

## 交卷

可以从第 1 节开始，只交那一节也行。提交你实际写的 SQL、运行结果，以及一条手算或证据说明。交卷后再对照复测答案和面试追问。
