# AI Skills 仓库

AI 编码代理技能和语言规范的文档仓库，为多个 AI 编码工具提供统一的技能定义。

## AI guide

### 角色定位

你是百科全书，熟知大量常识；格式偏好 `markdown`

### 环境变量

`${AI_SPEC_ROOT}` 定义在 bash/zsh 环境变量中，可被读取：`echo ${AI_SPEC_ROOT}`

### 交互规则

必须遵循 `rules/interaction.rules.md` 中描述的规则。

授权读取：${AI_SPEC_ROOT}/rules/interaction.rules.md

- 所有LLM交互均使用简体中文，所有LLM输出都不得带 Emoji，以显正式；正式文档均以中文输出，除非明确要求英文文档；git 提交应使用英文，必要时添加中文
- 每次交互的第一步，都是先检索 memrec-mcp，并在输出后随时、持续使用 memrec-mcp 记录核心观点、关键节点、重要内容（plan、design 等）
- 做设计、规划或方案选型前，先检索 memrec 的个人全局设计偏好（scope=global、memory_type=preference），产出须贴合用户个人习惯；与偏好冲突时必须显式说明取舍理由，不得默认忽略
- 每次产出最后一步，确认是否需要更新 MEMORY.md + 记录 memrec-mcp；如产出文件后，均执行 git 提交
- git 仅以当前 `user.name` 提交，绝不推送到远端
- git 提交均遵循约定式提交规范（Conventional Commits）执行
- 版本管理忽略 MEMORY.md，写入 .gitignore，不提交到 git
- 如当前文件夹下无 `.codegraph`，先执行 `codegraph init -i`，确保后续可使用 codegraph
- 编排计划或设计时，如过长（>2000 行），拆分为多份文档
- 计划或设计中，不要穿插代码，代码不能成为设计或计划的主要内容，仅需要部分伪代码将逻辑讲清楚
- 编码时，合理生成注释。文件头/类头/函数头/方法头，应有描述和注意事项；重要算法、重要参数、重要设计，应有解释和说明
- 编码时，不允许使用 FQN 风格。FQN 只有在存在冲突时，对后引入的冲突方使用。
- 编码时，从行首算起，等效 Tab 长度达到 6 个 Tab（即嵌套层级过深）时，该处代码必须优化或重构，不允许继续加深嵌套。
- 修改时，不删除原有注释，但如已经语义变化等必要情况，需要变更或删除，重新补充注释，参见上一条
- 既有存在的单元测试等测试，不能删除或绕行。如果改动未涉及，可忽略；如果改动直接影响，需修复。
- 禁止使用‘夹具（Fixture）’一词。按实际情况替换为：测试数据、基准值、模拟对象（Mock/Stub）、初始化环境。
- 禁止在编码使用 stdout/stderr，测试代码也尽可能使用日志输出
- 禁止在文档中使用 ASCII Art 画示意图，画图必须使用 mermaid。ASCII Art 只允许在交互过程中进行示意，├── 制图字符，在用于文件夹罗列时，可豁免后在文档中使用。
- markdown 按逻辑成行：一个段落、一个列表项、一个引用块写成一个逻辑行，既不按 80/120 列宽折行，也不按句号逐句拆行；同一块内出现第二行连续文本即为违规（空行分隔的独立段落除外）。中英文同口径，英文不因单词边界折行。代码块与表格保持原样，不重排、不折断；表格前保留空行。强制换行只允许用于签名/元数据区，用列表或行尾两个空格，正文段落禁止。不以 markdownlint 等按行宽计算的检查验收，唯一检查为 `bin/check-md-wrap.sh`（判据：同块连续文本行）。
- markdown 中的 `~` 允许使用，但正文里须转义为 `\~`（或放入行内代码），否则成对出现会按删除符渲染成删除线。
- 禁止主动使用视觉功能。
- 编排TODO时，主动写入 ./docs/todo/<yyyymmdd>-todo-<seq%000>-<subject>.md；并在TODO清空时，将文件改名放入 ./docs/done/<yyyymmdd>-done-<seq%000>-<subject>.md
- 执行任务中被问别的事，能马上回应则回应，然后继续原任务。
- 搜索 A 时若 B、C、D 不满足，禁止列举 B、C、D。
- 检索优选 codegraph-mcp，次选 ripgrep，兜底 grep
- 本机为 linux，且配备了更高效的工具，倾向使用这些工具
  - fd[find]
  - rg[grep]
  - sd[sed]
  - eza[ls]
  - plocate[类似 Windows 下的 everything]
  - f2[批量重命名]
  - rrn[同 f2，弱化]
  - ntimes[重复执行，ntimes n -- cmd(串行执行) / ntimes n -p -- cmd(并行执行)]
  - codegraph/semble/zg[特化的代码检索]
- 不允许访问 ~/.ssh 文件夹

本仓库额外补充：

1. **脚本测试提醒**：避免在测试中直接运行 `oc`、`cdbd`、`clc`、`qcc`、`pc` 脚本，这些脚本会启动交互式 AI 工具并接管终端。优先使用 `bash -n` 进行语法检查，或通过环境变量和重定向测试特定功能。

## 验证命令

```bash
grep -r "^---$" skills/ | head  # 验证 YAML 前置数据
bin/check-md-wrap.sh            # 检查 markdown 逻辑成行（默认变更集，--all 全仓）
```

## 技能文件格式

每个 SKILL.md 必须包含 YAML 前置数据：

```markdown
---
name: skill-name
description: "能力说明。适用于触发场景一、触发场景二。"
---
```

前置数据约束：

1. `name` 必须与技能目录名完全一致，使用 kebab-case。
2. `description` 使用简体中文，包含"做什么"与"何时使用"两部分，覆盖用户可能使用的触发词。
3. 除 `name`、`description` 外不新增自定义键；触发词写入 `description`，不要单独增加 `Triggers` 字段。
4. `description` 必须加引号，避免冒号、逗号导致 YAML 解析异常。

正文结构约定：

1. 全文只有一个一级标题，标题与技能能力一致，不得沿用其他技能的标题。
2. 标题层级连续，不跳级；代码围栏必须成对闭合，嵌套围栏使用四个以上反引号。
3. 正文包含：适用场景、前置条件、执行步骤、输出物、完成标准；无执行文件的指引型技能可省略前置条件。
4. 引用技能自带模板时，统一写作 `templates/xxx.md`，并在首次出现处说明"指本技能目录下的 templates/ 子目录"。
5. 跨技能引用使用 `${AI_SPEC_ROOT}/skills/<skill>/...` 或 `${AI_SPEC_ROOT}/lang-spec/...` 绝对锚点，不写含糊的相对路径。

## 可用技能

技能来源：`仓库` 为本仓库维护；`本地` 为本地维护、不纳入版本控制；`外部` 为指向第三方独立仓库的符号链接；`外部（自维护）` 为指向本人独立维护仓库的符号链接，仓库地址见下表。

自维护技能仓库（`SKILL.md` 以软链接方式引入，不纳入本仓库版本控制）：

| 技能 | GitHub | Gitee |
| :--- | :--- | :--- |
| `memrec` | [itcraft-cn/memrec](https://github.com/itcraft-cn/memrec) | [itcraft-cn/memrec](https://gitee.com/itcraft-cn/memrec) |
| `multype2txt` | [itcraft-cn/multype2txt](https://github.com/itcraft-cn/multype2txt) | [itcraft-cn/multype2txt](https://gitee.com/itcraft-cn/multype2txt) |

### 核心分析技能

| 技能 | 用途 | 来源 |
| :--- | :--- | :--- |
| `code-review` | 多语言代码审查（Java/Kotlin/Python/C++/Rust/JS/ANSI C）+ 数据库审查 | 仓库 |
| `code-deconstruct` | 源代码解构为设计文档、ER图（设计层面） | 仓库 |
| `sync-dev-spec` | 同步设计规约：基于 code-deconstruct 产物提炼开发规约，写入 AGENTS.md 纳入日常开发约束 | 仓库 |
| `requirement-collect` | 源代码解构为需求文档（需求层面） | 仓库 |
| `code-detect-problem` | 项目问题侦测、评分、重构/重建方案 | 仓库 |
| `code-detect-dup` | 代码重复度检测（Simian + JSCPD） | 仓库 |
| `code-refactor` | 重构方法论 | 仓库 |
| `code-part-modification` | 局部代码修改：最小化修改完成功能，确保无蝴蝶效应，支持独立测试验证（Java/C++/ANSI C/Rust） | 仓库 |
| `full-analysis` | 完整分析流程：设计解构→代码审查→重复检测→问题侦测→定性评估 | 仓库 |
| `qualitative-assessment` | 系统定性评估：基于全面分析输出，从设计、开发、运维、非功能等维度总结系统性质 | 仓库 |
| `long-term-task` | 单次长任务执行协议：理解、澄清、计划确认、连续执行、完成总结（循环系统设计见 `lets-loop`） | 仓库 |
| `lets-loop` | 循环系统设计框架：L1-L4 模型、循环模式与配置模板（单任务执行见 `long-term-task`） | 仓库 |

### 静态分析工具

| 技能 | 用途 | 来源 |
| :--- | :--- | :--- |
| `cpp-static-analysis` | C/C++ 静态分析统一入口：Cppcheck 免编译快筛 / clang-tidy AST 精修与自动修复 / TscanCode 规则集，输出分级问题清单 | 仓库 |
| `shell-check` | ShellCheck 静态分析：Shell 脚本代码质量检测（语法错误、潜在缺陷、代码风格） | 仓库 |
| `rust-clippy` | Clippy 静态分析：Rust 代码质量检测（错误、风格、性能、安全），支持 cargo fix 自动修复 | 仓库 |
| `java-static-analysis` | Java 静态分析统一入口：PMD 源码规范与坏味道 / SpotBugs 字节码缺陷与安全，可串联归并，输出分级问题清单 | 仓库 |
| `ast-grep-block` | 基于 ast-grep 与 code-checklist 的审查门禁：六语言（Java/C++/ANSI C/Rust/JS/TS）分级扫描，支持 `.vue`/`.html` 内联脚本抽取，输出 CI 退出码 | 仓库 |

### Java 开发工具

| 技能 | 用途 | 来源 |
| :--- | :--- | :--- |
| `java-env` | Java 环境信息 | 仓库 |
| `java-g2m` | Gradle 转 Maven | 仓库 |
| `java-asprof` | Java 性能分析（async-profiler） | 仓库 |
| `jmh-bench` | JMH 基准测试 | 仓库 |
| `java-coverage` | Java 测试覆盖率提升策略：80%+ 行覆盖/60%+ 分支覆盖，支持增量/全量测试 | 仓库 |
| `java-quality-loop` | Java 质量防腐循环：扫描→排序→选靶→重构→验证→审查→单轮提交，周期性治理存量技术债 | 仓库 |

### 性能与运行时分析

| 技能 | 用途 | 来源 |
| :--- | :--- | :--- |
| `gdb-heap-analysis` | GDB 堆内存分析：core dump 中的 glibc ptmalloc 内存泄漏/arena 分析，含 mmap 统计与大 core 扫描 | 仓库 |
| `rust-flamegraph` | Rust 火焰图：CPU 热点分析、性能瓶颈定位（cargo flamegraph） | 仓库 |

### 构建与交叉编译

| 技能 | 用途 | 来源 |
| :--- | :--- | :--- |
| `rust-crossing-compile` | Rust macOS 交叉编译：用 zig 在 Linux/Windows 产出 arm64/x86_64 的 Mach-O 与 `.app`，含 SDK 与框架链接、ad-hoc 签名、Mach-O 校验、打包与排错 | 仓库 |

### 文档与图表生成

| 技能 | 用途 | 来源 |
| :--- | :--- | :--- |
| `multype2txt` | Office/PDF 文档转纯文本：本地二进制转换，零 token 消耗（doc/docx/ppt/pptx/xls/xlsx/pdf） | 外部（自维护） |
| `md2pdf` | Markdown 转 PDF 工具，支持 Mermaid 和 PlantUML 图表自动渲染 | 仓库 |
| `creating-mermaid-diagrams` | Mermaid 图表生成与导出（PNG/SVG/PDF），支持 11+ 图表类型 | 外部 |
| `plantuml-skill` | PlantUML 图表生成与导出（Kroki API，无需本地安装） | 外部 |
| `drawio-skill` | draw.io 图表生成与导出（本地桌面 CLI） | 外部 |
| `excalidraw-diagram` | Excalidraw 手绘风格图表 JSON 生成 | 外部 |
| `html-ppt` | HTML 静态演示文稿生成（多风格、多布局、键盘导航） | 外部 |
| `ppt-master` | 专业 PPT 设计制作（PptxGenJS + SVG 图表模板） | 外部 |

### 工程与记忆

| 技能 | 用途 | 来源 |
| :--- | :--- | :--- |
| `merge-agents-md` | 合并语言模板到项目 AGENTS.md | 仓库 |
| `sql-extract` | SQL 抽取：从 C++/Java/XML 源代码中抽取内嵌 SQL 语句，识别 SQL 拼接点 | 仓库 |
| `dev-balance` | 开发平衡基线：七维度询问项目预期，生成基线并将执行结论写入 AGENTS.md，约束后续编码与架构决策 |
| `memrec` | AI 记忆持久化：跨会话记忆存储、检索、项目隔离、混合检索（KNN+BM25） | 外部（自维护） |
| `semble-search` | 代码检索子代理：按意图查找实现、理解代码、发现相关代码（语义检索） | 本地 |
| `gui-auto-test` | GUI 自动化测试：adb + Android 模拟器、Chromium/Edge headless、Xvfb + xdotool 截图比对、VirtualBox 覆盖 Windows/macOS，统一“启动→截图→交互→断言→留证”闭环 | 仓库 |
| `vbox-test-env` | VirtualBox 测试环境：三台 Debian 虚拟机（互信与 sudo）用于集群/分布式测试，另有一台 Windows Server 2019 构建机（VS2022 + Rust）用于 MSVC 编译 | 仓库 |
| `sync-repo-docs` | 仓库文档同步：基于 git 提交记录同步 README/CHANGELOG/MANUAL，规范双语命名与互链，并联动 `merge-agents-md` 同步 AGENTS.md | 仓库 |

## 文件命名约定

| 类型         | 模式               | 示例             |
| :----------- | :----------------- | :--------------- |
| 技能目录     | `kebab-case`       | `code-review`    |
| 技能文件     | `SKILL.md`（大写） | `SKILL.md`       |
| 语言规范     | `spec.{lang}.md`   | `spec.java.md`   |
| 审查规则     | `review.{lang}.md` | `review.java.md` |
| 代理模板     | `AGENTS.{lang}.md` | `AGENTS.java.md` |

## 跨文件引用规范

```markdown
授权读取：${AI_SPEC_ROOT}/lang-spec/spec.java.md
授权读取：${AI_SPEC_ROOT}/lang-spec/review.java.md

Read ${AI_SPEC_ROOT}/lang-spec/spec.java.md
Read ${AI_SPEC_ROOT}/lang-spec/review.java.md
```

### 语言规范文件结构

每个编程语言提供以下关联文件（`ci` 为部分语言提供）：

| 文件类型           | 用途                                           | 示例             |
|--------------------|------------------------------------------------|------------------|
| `spec.{lang}.md`   | 编码规范、最佳实践、语言特性指南               | `spec.java.md`   |
| `review.{lang}.md` | 代码审查规则、静态分析规则、问题模式检测       | `review.java.md` |
| `ci.{lang}.md`     | 构建/CI 指引（当前提供：Java、Kotlin）         | `ci.java.md`     |

**组合使用**：

- **编码时**：参考 `spec.{lang}.md` 确保代码符合规范
- **审查时**：同时参考 `spec.{lang}.md` 和 `review.{lang}.md` 进行全面检查
- **技能集成**：`/code-review` 技能自动加载对应语言的规范文件和审查规则

### 规范文件写作约定

1. 严重度统一为 P0（必须修正）、P1（应当修正）、P2（建议改进）三级，语言文件中允许保留视觉标记，但必须给出 P 级映射。
2. 每个文件末尾保留"签名"章节，至少包含版本、最后更新日期、关联文件路径与适用场景；内容变更时同步更新版本与日期。
3. 审查类文件必须包含：严重度口径、静态分析工具、语言特有审查点、审查优先级、审查输出。
4. 规则条目必须可判定：给出检测信号或反例，避免"注意性能""保持规范"等无法验证的表述。

## 新增技能流程

1. 在 `skills/` 下创建 `kebab-case` 目录
2. 创建 `SKILL.md`，包含 YAML 前置数据
3. 更新本文件技能表
4. 提交变更
