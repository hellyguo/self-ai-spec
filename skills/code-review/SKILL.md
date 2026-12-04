---
name: code-review
description: "多语言代码审查框架：通用审查流程加语言特定规则，输出分级问题清单与报告。适用于代码审查、提交前自检、质量评估、安全与性能专项检查。"
---

# 代码审查框架

**审查原则**：理性、客观、实际、真实、不恭维、实事求是

## 概述

基于模块化设计的代码审查框架：

1. **通用审查流程**：所有语言通用的审查步骤和原则
2. **语言规则引用**：按需加载语言特定审查规则
3. **组合审查支持**：支持多语言混合项目

**优势**：减少LLM上下文负担（按需加载）、维护简单、扩展灵活、复用性强。

## 语言支持

### 直接源码文件

| 语言       | 文件类型                      | 编码规范          | 审查规则             |
|------------|-------------------------------|-------------------|----------------------|
| Java       | `*.java`                      | `spec.java.md`    | `review.java.md`     |
| Python     | `*.py`                        | `spec.python.md`  | `review.python.md`   |
| C++        | `*.cpp *.hpp *.cxx *.hxx *.h` | `spec.cpp.md`     | `review.cpp.md`      |
| Rust       | `*.rs`                        | `spec.rust.md`    | `review.rust.md`     |
| Kotlin     | `*.kt *.kts`                  | `spec.kotlin.md`  | `review.kotlin.md`   |
| ANSI C     | `*.c *.h`                     | `spec.ansi_c.md`  | `review.ansi_c.md`   |
| JavaScript | `*.js *.mjs *.cjs`            | `spec.js.md`      | `review.js.md`       |
| TypeScript | `*.ts *.tsx *.mts *.cts`      | `spec.js.md`      | `review.js.md`       |
| Shell      | `*.sh *.bash *.zsh`           | `spec.shell.md`   | `review.shell.md`    |

**加载指令**：

```text
Read ${AI_SPEC_ROOT}/lang-spec/spec.{lang}.md
Read ${AI_SPEC_ROOT}/lang-spec/review.{lang}.md
```

### SQL 来源（需拼接提取）

| 来源类型       | 文件/位置        | 审查要点           |
|----------------|------------------|--------------------|
| SQL文件        | `*.sql`          | SQL注入、性能、索引|
| MyBatis Mapper | `**/*Mapper.xml` | `$`符号拼接风险    |
| 内嵌SQL        | 各种源码         | 正则匹配审查       |

## 审查模式

### 1. 全量审查（默认）

遍历项目所有源代码文件，自动识别语言并加载对应规则。

### 2. 增量审查

根据 git/svn diff 进行增量审查。

### 3. 混合语言审查

对于多语言项目，按文件类型加载不同规则。

### 4. 结构视角审查（可选，按需加载）

用于"新增一个模式/分支之后、接手存量代码、重构前评估"这类场景，按 `templates/structure-lens.md` 执行，关注两件事：

- **高内聚低耦合**：职责枚举、规模阈值、单例穿透、依赖方向、分支散落；
- **少动态判断、多提前固化**：模式分支、路由/枚举匹配、反射查找、字符串键、默认值、每请求重算——凡是启动后不再变化的输入，都应前移到装配期。

默认不全量启用：它比通用审查更费上下文，也更容易滑向过度抽象；边界与反模式见该模板第四节。

## 审查流程

1. **项目分析**：识别技术栈、主要语言、项目结构
2. **规则加载**：根据语言加载对应规则集，应用通用审查框架
3. **代码遍历**：遍历所有源代码文件，理解代码结构和意图
4. **执行审查**：应用通用规则 + 语言特定规则，记录问题和建议
5. **生成报告**：汇总结果，输出审查报告

## 严重度分级

所有语言审查规则、报告模板统一使用以下三级口径，语言文件中的等价表述按此映射：

| 级别 | 别名 | 判定标准 | 处理要求 |
|------|------|----------|----------|
| P0 | 严重 / 必须修正 / 高优先级 | 安全漏洞、数据错误、崩溃、资源泄漏、主流程阻塞 | 本次修改必须修复 |
| P1 | 警告 / 应当修正 / 中优先级 | 性能隐患、可维护性问题、边界处理缺失 | 下次迭代修复并登记 |
| P2 | 建议 / 建议改进 / 低优先级 | 风格、命名、可读性、可选优化 | 选择性修复 |

判定原则：

1. 同一问题命中多个级别时取最高级。
2. 严重度只由问题影响决定，不由修复难度决定。
3. 报告必须给出级别，模糊表述（如“建议关注”）不允许作为级别。
4. RCE（远程代码执行）恒定 P0，并且优先于其他同级问题处理：它把“代码缺陷”转化为“主机失陷 + 凭据蔓延 + 数据外泄”。

## 通用审查规则

### 安全规则

**RCE（Remote Code Execution，远程代码执行）是本框架的最高优先级风险**：攻击者不需要登录主机，只要能让目标进程执行任意代码，就等价于拿到该服务所在主机的执行权。一次 RCE 的典型后果链是：读取进程内存与配置中的密钥、令牌、数据库口令 → 以应用身份横向访问同机与内网的控制面 → 植入持久化后门（定时任务、启动项、内存马）→ 全量数据外泄或静默篡改 → 清理日志与临时文件，使事后取证与定损都变得困难。因此凡构成 RCE 的代码路径一律按 P0 报，且不因“业务没有使用该组件”“接口只在内网”“前面有网关”而降级：组件在 classpath 里就可能被选中，网关只保护经过它的流量。

- **敏感信息泄露**：硬编码的密码、密钥、API Key
- **SQL注入风险**：字符串拼接的SQL语句
- **XSS漏洞**：用户输入未转义
- **敏感数据内存残留**：内存中敏感数据未安全清除
- **命令执行注入（RCE，P0）**：`Runtime.exec`、`ProcessBuilder`、`system()`、`exec()` 等调用点，参数含外部输入且未使用参数数组白名单；等价后果是任意命令执行。
- **表达式/脚本/模板注入（RCE，P0）**：把外部输入交给表达式引擎、脚本引擎、规则引擎或模板引擎求值；字符串黑名单不构成沙箱，拼接、编码、反射均可绕过。
- **反序列化与动态加载（RCE，P0）**：外部数据进入多态反序列化、`readObject`、类名或方法名由输入拼接后反射加载。
- **连接串与驱动注入（RCE，P0）**：数据源测试、连接校验类接口接受外部提供的驱动类名与连接串，且未禁止执行类参数（如初始化脚本、别名定义）。
- **调试口子进入发布产物（后门，P0）**：`--self-test`、`--exec`、隐藏调试菜单、测试专用端点只允许存在于调试构建并被编译期剔除；正式产物中包含调试口子，或仅用运行期开关隐藏，按 P0 报。
- **异常与日志回显（P0/P1）**：把请求参数原样拼进异常消息或日志，构成数据外带通道；能带出敏感数据按 P0，仅泄露内部结构按 P1。

RCE 危害的递进关系与逐面判据见 [templates/intrusion-review.md](templates/intrusion-review.md)。

### 中间件消息追踪规则（强制）

- **消息通道清单**：检索所有中间件的 Topic/Group/Queue 名称
- **跨应用数据流**：追踪数据在应用间的流动路径（生产者→消费者）
- **幽灵通道检测**：只有生产者没有消费者的 Topic/Queue
- **孤儿通道检测**：只有消费者没有生产者的 Topic/Queue
- **消息体格式记录**：记录消息体关键字段和结构

### 性能规则

- **资源泄漏**：文件句柄、数据库连接、网络连接未关闭
- **内存泄漏**：动态分配的内存未释放
- **循环性能**：嵌套循环、N+1查询
- **对象创建**：循环中不必要的对象实例化

### 代码质量规则

- **重复代码**、**方法长度**（> 50行）、**圈复杂度**、**命名规范**
- **变量声明**（高优先级）：禁止单行多声明（如 `int a, b;`、`const a = 1, b = 2;`），每个变量独占一行；适用于所有语言
- **文件长度**（建议 > 500 行拆分，强制 > 1000 行必须拆分）；若存在结构性阻碍（如强耦合的状态共享），需在报告中明确说明原因

### 并发安全规则

- **线程安全**、**死锁风险**、**优雅退出**

### 坏味道分类

详见 [templates/code-smells.md](templates/code-smells.md)：8 大类 50+ 种。

### AI 生成代码特有审查

**必查项**：安全漏洞、零测试覆盖、性能陷阱

**建议项**：代码规范、错误处理、配置管理

**可忽略项**：个人风格差异

关键检查点：零测试覆盖、过度复杂化、魔法字符串/数字、缺少错误处理、性能陷阱、安全漏洞、硬编码配置、不符合团队规范、注释质量、过度抽象。

### 入口有界性规则（P0）

任何入口都必须显式约束输入规模，否则下游无法保证有界。入口包括 HTTP controller/action、RPC/TCP handler、MQ listener、CLI 命令与定时任务，需约束以下维度：

- **条数**：分页 `pageSize`/`limit`/`size` 设硬上限，不允许把前端传值直接透传到 SQL。
- **集合长度**：请求体中的 id 数组、`in` 查询、批量接口的元素个数设上限，超出拒绝或分批。
- **体积与时间窗**：请求体与上传体积上限，报表/日志类查询的最大时间跨度。
- **并发与深度**：按 key 限流与幂等，嵌套结构、目录遍历、递归展开的深度上限。

与「查询必须有界」构成上下游两道闸：入口有界是闸门，查询有界是兜底；两侧同时缺失时按入口记 P0，仅一侧有界时在报告中注明另一侧的残余风险。详见 [templates/endpoint-bounds.md](templates/endpoint-bounds.md)。

### 数据库审查规则

**查询必须有界（P0 判定项）**：任何查询要么约束总输出条数（`LIMIT`/`TOP`/分页/流式分批），要么约束查询条件（等值或范围条件且能命中索引），二者至少满足其一；两者都不满足即判 P0，不允许以“表小”“调用少”为由放行。

详见 [templates/database-review.md](templates/database-review.md)：SQL安全性、SQL性能、表结构设计、数据库架构、查询有界性。

### 依赖版本规则（Java/Maven）

**同名包多版本（P0）**：同一 `groupId:artifactId` 在 pom 或依赖树中出现两个及以上不同版本，即判 P0。典型来源：pom 内重复声明、同一模块不同 profile 给同一依赖写了不同版本、`dependencyManagement` 与显式声明版本不一致、多模块各自声明同一依赖的不同版本。运行时表现为 classpath 不确定，常见故障是 `NoSuchMethodError`、`ClassCastException` 或旧版本漏洞被解析进来。

检测：

```bash
# 依赖树中的冲突与重复节点
mvnd dependency:tree -Dverbose | grep -E "omitted for conflict|omitted for duplicate"

# 同名依赖是否在多处声明了不同版本
mvnd dependency:list -Dverbose | sort | uniq -c | sort -rn | head
```

**与 MR-JAR 的区分（不计入 P0）**：MR-JAR 的多 JDK 支持靠 profile 切换的是**编译源目录、compiler execution 与 Manifest 的 `Multi-Release: true`**，依赖坐标与版本仍然唯一，版本化类通过 `META-INF/versions/{N}` 生效，不会切换依赖树。判别方法：看 profile 内的差异落在 `<dependency><version>`（依赖版本分叉）还是 `<sourceDirectory>`/`maven-compiler-plugin`/`maven-jar-plugin`（构建配置差异）；后者不属本条。

若某依赖确实必须在不同 JDK 上使用不同版本（例如 MVEL2 这类对内嵌引擎版本敏感、且新旧 JDK 兼容区间不重叠的依赖），属于受控取舍：单次构建内版本仍唯一，判 P1 并要求在 pom 与决策记录中写明触发条件，由 CI 对每个 JDK 矩阵分别验证，不得默认按 P0 处理。

**传递依赖隐式覆盖（P1）**：仅由传递依赖引入、被 Maven 就近原则静默覆盖的版本差异，判 P1。特征是依赖树里出现 `omitted for conflict with`、`managed from`、`version managed from`，但 pom 中没有对应声明——版本由上游决定，上游升级即可能被动变更。

检测：

```bash
# 指定坐标的完整来源链
mvnd dependency:tree -Dverbose -Dincludes=<groupId>:<artifactId>

# 实际生效的版本（含 dependencyManagement 覆盖结果）
mvnd help:effective-pom | grep -B2 -A4 "<artifactId>your-artifact</artifactId>"
```

分级口径：**能直接在 pom 中看到同名不同版本 → P0**；**只能从 `-Dverbose` 树中看出被覆盖或冲突 → P1**；**MR-JAR 这类只切编译源与工具链、依赖版本唯一的构建 profile → 不计入**。修复手段一致：在 `dependencyManagement` 中收敛为唯一版本，并开启 `maven-enforcer-plugin` 的 `DependencyConvergence` 规则防止回退。

## 审查输出

> 本文件中的 `templates/...` 均指本技能目录下的 `templates/` 子目录。

### 文件命名规范

```text
docs/review/code-review-{yyyymmdd}-{seq%000}-{lang}.md
```

### 报告模板

详见 [templates/report-full.md](templates/report-full.md)

### 语言规则文件模板

详见 [templates/lang-rule.md](templates/lang-rule.md)

## 审查执行器

### 单语言项目

1. 加载语言规则：`Read ${AI_SPEC_ROOT}/lang-spec/spec.{lang}.md` 与 `Read ${AI_SPEC_ROOT}/lang-spec/review.{lang}.md`
2. 应用通用框架（安全/性能/代码质量审查）
3. 应用语言特定规则（语法/最佳实践/并发模式）
4. 如采用结构视角：追加 `Read ${AI_SPEC_ROOT}/skills/code-review/templates/structure-lens.md`
5. 生成报告：`docs/review/code-review-{yyyymmdd}-{seq%000}.md`

### 多语言项目

按文件类型分组，每组加载对应语言规则后执行审查。

## 扩展和维护

### 新增语言支持

1. 创建规则文件：`${AI_SPEC_ROOT}/lang-spec/spec.{new_lang}.md`
2. 更新本文件"语言支持"部分

### 规则更新

- 语言规则独立更新，互不影响
- 通用框架独立更新，所有语言受益
- 向后兼容

## 最佳实践

- **上下文优化**：按需加载语言规则，缓存常用规则
- **规则设计**：语言规则聚焦特有内容，通用规则放框架
- **审查效率**：优先严重问题，批量处理相同模式
- **报告质量**：问题定位到文件路径:行号，区分严重等级
- **结构视角**：按需加载，报告需给出"改前/改后在何处判断"，只有建议没有定位视为无效结论

## AST 自动审查

具体规则不在本框架重复维护，按场景选择入口：

| 场景 | 入口 | 说明 |
| :--- | :--- | :--- |
| 提交/合并门禁、批量扫描 | skill `ast-grep-block` | code-checklist 规则集、分级统计、CI 退出码 |
| 交互式抽查、单规则调试 | `ast-grep-mcp` 的 `find_code_by_rule` | 审查过程中查看命中上下文 |
| SQL 拼接点抽取 | skill `sql-extract` | MCP 与 CLI 两种模式 |

- 规则配方：`${AI_SPEC_ROOT}/skills/ast-grep-block/templates/recipes.md`
- MCP 限制：不支持 XML（MyBatis Mapper 用 rg 兜底）；不支持 `--globs` 排除目录；超大项目需分目录搜索或回退 CLI。
- 命中结果必须人工复核，排除误报后按 P0/P1/P2 归级写入报告。

## 与其他技能集成

| 技能                 | 用途             |
|----------------------|------------------|
| `code-detect-dup`    | 重复代码专项检测 |
| `code-detect-problem`| 项目层面问题检测 |
| `sql-extract`        | SQL 注入风险点抽取（ast-grep-mcp 联动） |
