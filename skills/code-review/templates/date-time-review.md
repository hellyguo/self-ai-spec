# 日期与时间审查规则（Java / Rust / JS / TS）

核心判断：**日期是带语义的类型，不是可运算的整数**。把日期拆成数字再拼回去，或者让库去“规范化”一个不存在的日期，都会在边界日期静默改变语义。

## 问题族与判据

| 问题族 | 典型写法 | 判据 |
| :--- | :--- | :--- |
| 日期当整数运算 | `20260229 + 1`、`YYYYMMDD ± n` | 出现对 `yyyyMMdd` 整数做加减即 P0 |
| 拆字段再拼装 | 只改年或只改月，日号原样带过 | 目标月没有该日号时是否产生非法组合 |
| 只设月份不设日期 | `cal.set(MONTH, m)`、`date.setMonth(m)` | 31 日跨到 30 天月时是否进位到下月 |
| 年份加减不校验闰日 | 2 月 29 日加 N 年 | 目标年是否为闰年，非法时行为是否明确 |
| 格式化符号混用 | `YYYY` 与 `yyyy` | 是否明确自己用的是日历年还是 ISO 周历年 |
| 解析被规范化 | `parse` 后未回环校验 | 非法输入是否被悄悄“修正”为另一个日期 |
| 时区与跨日 | 本地日期与 UTC 混用 | `toISOString`、`timestamp` 与本地日历是否混算 |

分级：产生错误的业务结果（账期、有效期、统计月份、对账区间）按 P0；仅展示错位按 P1；注释或日志中的日期格式问题按 P2。

## Java

1. 月份导航不使用带“日”的类型：用 `YearMonth`，`YearMonth.from(d).plusMonths(-1)`，从根上消除 2 月 30 日。
2. 日期偏移用 `plusMonths` / `plusDays`，禁止手工拆 `get(YEAR)/get(MONTH)/get(DAY)` 再拼装。
3. 禁止用 `Calendar.set(Calendar.MONTH, ...)` 做偏移：`set` 只改字段，不处理月末收缩；偏移一律用 `add` 或 `java.time` 的 `plus*`。
4. 格式化：`SimpleDateFormat` 用 `yyyy`（日历年），`YYYY` 是 week-based year，跨年周会错位；`java.time` 用 `uuuu`（proleptic year），`yyyy` 是 year-of-era。
5. 禁止 `new SimpleDateFormat` / `DateTimeFormatter` 在循环内重复创建；禁止把 `java.util.Date` 当“无时区日期”使用。
6. 解析后做回环校验：格式化再解析，比较是否相等；不相等说明发生了规范化。

## Rust

1. 用 `chrono::NaiveDate` / `time::Date` 表达日期，不用 `i32` 或 `u32` 存 `yyyyMMdd`。
2. 构造日期用 `NaiveDate::from_ymd_opt(y, m, d)` 并处理 `None`，不要假设输入合法。
3. 月份偏移用 `checked_add_months(Months::new(n))`（chrono）或 `Date::checked_add(Month)`（time），溢出返回 `None` 而不是静默进到下月。
4. 格式化区分 `%Y`（日历年）与 `%G`（ISO 周历年）、`%V`（ISO 周号）；业务日期默认用 `%Y-%m-%d`。
5. 解析用 `NaiveDate::parse_from_str` 并做回环校验；不要用 `from_timestamp` 直接把时间戳当日期。
6. 跨时区显式用 `DateTime<Tz>` 与 `TimeZone`，禁止手工加减时区偏移量。

## JavaScript / TypeScript

1. 禁止只传月份：`d.setMonth(m)` 在 31 日会溢出到再下一个月；用 `d.setMonth(m, 1)` 或 `new Date(y, m, 1)` 先归到 1 号，再设置日号。
2. 月份导航用 `new Date(y, m + 1, 1)` 或 `Temporal.YearMonth`（可用时），不要对当前日期的日号做保留。
3. `new Date('2026-02-29')` 这类字符串解析会依赖引擎实现（部分环境自动纠正或返回 Invalid Date），禁止依赖该行为；显式构造并校验。
4. `toISOString()` 返回 UTC，跨日会与本地日期差一天；需要本地日期时用本地字段或格式化库，不要拿 `toISOString().slice(0, 10)` 当业务日期。
5. 格式化库的 token 语义不通用：dayjs/moment 的 `YYYY` 是日历年、`GGGG` 是 ISO 周历年；date-fns 的 `YYYY` 反而是 ISO 周历年、`yyyy` 才是日历年。改动前先确认库，不要跨库照抄。
6. 解析后做回环校验；非法日期应显式拒绝，而不是接受库的自动纠正。

## 测试要求

1. 固定一组边界日期作为用例：1 月 31 日、3 月 31 日、5 月 31 日、2 月 28 日、2 月 29 日、12 月 31 日、1 月 1 日，以及跨年周附近的 12 月 26 日至 1 月 7 日。
2. 月份导航至少覆盖四类：大月 → 小月、小月 → 大月、闰年 2 月、跨年。
3. 年份加法覆盖闰日到平年（2 月 29 日 + 1 年、+ 4 年、+ 50 年）。
4. 用例必须固定“当前时间”，不允许依赖运行当天；否则 bug 只在月末复现。

## 反模式

1. 用 `yyyyMMdd` 整数做加减，或用字符串切片拼日期。
2. 认为月、日、时、分是独立变量，各自加减后再拼回。
3. 把库的“自动规范化”当作容错：输入 `2 月 30 日` 得到 `3 月 2 日` 并不是用户想要的结果。
4. 只测“今天”，不测月末、闰日、跨年周。
5. 跨库照抄格式化 token（`YYYY` 在 Java、dayjs、date-fns 中语义并不一致）。
