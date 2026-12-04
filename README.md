# AI Skills 仓库

> 语言：[中文](README.md) | [English](README_en.md)

AI 编码代理技能和语言规范的文档仓库，为多个 AI 编码工具提供统一的技能定义。

## 重要前提

**环境变量配置是必须的**：在使用任何脚本前，必须设置 `AI_SPEC_ROOT` 环境变量指向本仓库的根目录。

**为什么需要环境变量**：

- 支持符号链接部署到任意目录
- 允许仓库移动到不同位置
- 简化脚本调用，无需指定完整路径
- 统一资源文件定位方式

所有脚本和模板都使用 `${AI_SPEC_ROOT}` 引用资源文件，不再使用硬编码路径。

```bash
# 设置 AI_SPEC_ROOT 指向本仓库目录
export AI_SPEC_ROOT="/path/to/your/self-ai-spec-directory"

# 永久设置（添加到 ~/.bashrc 或 ~/.zshrc）
echo 'export AI_SPEC_ROOT="/path/to/your/self-ai-spec-directory"' >> ~/.bashrc
source ~/.bashrc
```

**验证配置**：

```bash
echo $AI_SPEC_ROOT                     # 应该显示正确的路径
ls $AI_SPEC_ROOT/bin/                  # 应该能看到脚本文件
ls $AI_SPEC_ROOT/agent-templates/      # 应该能看到模板文件
```

## 目录结构

```text
self-ai-spec/
├── skills/             # 技能定义，每个技能一个 kebab-case 目录 + SKILL.md
├── lang-spec/          # 语言规范：spec.{lang}.md 编码规范 + review.{lang}.md 审查规则
├── agent-templates/    # 代理模板：AGENTS.{lang}.md + interaction.rules.md
├── bin/                # AI 工具快速启动脚本与公共函数库
├── docs/               # 框架设计文档（代码审查框架、解构报告等）
├── pi-extensions/      # pi 扩展（memrec 等，符号链接）
├── dsh-plugins/        # dsh 插件（memrec 等，符号链接）
├── CHANGELOG.md        # 更新历史
├── CHANGELOG_en.md     # 更新历史（英文）
├── README.md
└── README_en.md        # 项目说明（英文）
```

## 可用技能

### 核心分析技能

| 技能 | 用途 |
| :--- | :--- |
| `code-review` | 多语言代码审查（Java/Kotlin/Python/C++/Rust/JS/ANSI C）+ 数据库审查 |
| `code-deconstruct` | 源代码解构为设计文档、ER图（设计层面） |
| `sync-dev-spec` | 同步设计规约：基于 code-deconstruct 产物提炼开发规约，写入 AGENTS.md 纳入日常开发约束 |
| `requirement-collect` | 源代码解构为需求文档（需求层面） |
| `code-detect-problem` | 项目问题侦测、评分、重构/重建方案 |
| `code-detect-dup` | 代码重复度检测（Simian + JSCPD） |
| `code-refactor` | 重构方法论 |
| `code-part-modification` | 局部代码修改：最小化修改完成功能，确保无蝴蝶效应，支持独立测试验证 |
| `full-analysis` | 完整分析流程：设计解构→代码审查→重复检测→问题侦测→定性评估 |
| `qualitative-assessment` | 系统定性评估：基于全面分析输出，从设计、开发、运维、非功能等维度总结系统性质 |
| `long-term-task` | 单次长任务执行协议：理解、澄清、计划确认、连续执行、完成总结（循环系统设计见 `lets-loop`） |
| `lets-loop` | 循环系统设计框架：L1-L4 模型、循环模式与配置模板（单任务执行见 `long-term-task`） |

### 静态分析工具

| 技能 | 用途 |
| :--- | :--- |
| `cpp-static-analysis` | C/C++ 静态分析统一入口：Cppcheck 免编译快筛 / clang-tidy AST 精修与自动修复 / TscanCode 规则集，输出分级问题清单 |
| `shell-check` | ShellCheck 静态分析：Shell 脚本代码质量检测（语法错误、潜在缺陷、代码风格） |
| `rust-clippy` | Clippy 静态分析：Rust 代码质量检测（错误、风格、性能、安全），支持 cargo fix 自动修复 |
| `java-static-analysis` | Java 静态分析统一入口：PMD 源码规范与坏味道 / SpotBugs 字节码缺陷与安全，可串联归并，输出分级问题清单 |
| `ast-grep-block` | 基于 ast-grep 与 code-checklist 的审查门禁：六语言（Java/C++/ANSI C/Rust/JS/TS）分级扫描，支持 `.vue`/`.html` 内联脚本抽取，输出 CI 退出码 |

### Java 开发工具

| 技能 | 用途 |
| :--- | :--- |
| `java-env` | Java 环境信息 |
| `java-g2m` | Gradle 转 Maven |
| `java-asprof` | Java 性能分析（async-profiler） |
| `jmh-bench` | JMH 基准测试 |
| `java-coverage` | Java 测试覆盖率提升策略：80%+ 行覆盖/60%+ 分支覆盖，支持增量/全量测试 |
| `java-quality-loop` | Java 质量防腐循环：扫描→排序→选靶→重构→验证→审查→单轮提交，周期性治理存量技术债 |

### 性能与运行时分析

| 技能 | 用途 |
| :--- | :--- |
| `gdb-heap-analysis` | GDB 堆内存分析：core dump 中的 glibc ptmalloc 内存泄漏/arena 分析，含 mmap 统计与大 core 扫描 |
| `rust-flamegraph` | Rust 火焰图：CPU 热点分析、性能瓶颈定位（cargo flamegraph） |

### 构建与交叉编译

| 技能 | 用途 |
| :--- | :--- |
| `rust-crossing-compile` | Rust macOS 交叉编译：用 zig 在 Linux/Windows 产出 arm64/x86_64 的 Mach-O 与 `.app`，含 SDK 与框架链接、ad-hoc 签名、Mach-O 校验、打包与排错 |

### 文档与图表生成

| 技能 | 用途 |
| :--- | :--- |
| `multype2txt` | Office/PDF 文档转纯文本：本地二进制转换，零 token 消耗（doc/docx/ppt/pptx/xls/xlsx/pdf） |
| `md2pdf` | Markdown 转 PDF，支持 Mermaid 和 PlantUML 图表自动渲染 |
| `creating-mermaid-diagrams` | Mermaid 图表生成与导出（PNG/SVG/PDF），支持 11+ 图表类型 |
| `plantuml-skill` | PlantUML 图表生成与导出（Kroki API，无需本地安装） |
| `drawio-skill` | draw.io 图表生成与导出（本地桌面 CLI） |
| `excalidraw-diagram` | Excalidraw 手绘风格图表 JSON 生成 |
| `html-ppt` | HTML 静态演示文稿生成（多风格、多布局、键盘导航） |
| `ppt-master` | 专业 PPT 设计制作（PptxGenJS + SVG 图表模板） |

### 工程与记忆

| 技能 | 用途 |
| :--- | :--- |
| `merge-agents-md` | 合并语言模板到项目 AGENTS.md |
| `sql-extract` | SQL 抽取：从 C++/Java/XML 源代码中抽取内嵌 SQL 语句，识别 SQL 拼接点 |
| `dev-balance` | 开发平衡基线：七维度询问项目预期，生成基线并将执行结论写入 AGENTS.md，约束后续编码与架构决策 |
| `memrec` | AI 记忆持久化：跨会话记忆存储、检索、项目隔离、混合检索（KNN+BM25） |
| `semble-search` | 代码检索子代理：按意图查找实现、理解代码、发现相关代码（语义检索） |
| `gui-auto-test` | GUI 自动化测试：adb + Android 模拟器、Chromium/Edge headless、Xvfb + xdotool 截图比对、VirtualBox 覆盖 Windows/macOS，统一“启动→截图→交互→断言→留证”闭环 |
| `vbox-test-env` | VirtualBox 测试环境：三台 Debian 虚拟机（互信与 sudo）用于集群/分布式测试，另有一台 Windows Server 2019 构建机（VS2022 + Rust）用于 MSVC 编译 |
| `sync-repo-docs` | 仓库文档同步：基于 git 提交记录同步 README/CHANGELOG/MANUAL，规范双语命名与互链，并联动 `merge-agents-md` 同步 AGENTS.md |

## 语言规范（lang-spec）

每个编程语言提供以下关联文件（`ci` 为部分语言提供）：

| 文件类型           | 用途                                     | 示例             |
| :----------------- | :--------------------------------------- | :--------------- |
| `spec.{lang}.md`   | 编码规范、最佳实践、语言特性指南         | `spec.java.md`   |
| `review.{lang}.md` | 代码审查规则、静态分析规则、问题模式检测 | `review.java.md` |
| `ci.{lang}.md`     | 构建/CI 指引（部分语言提供）             | `ci.java.md`     |

- **编码时**：参考 `spec.{lang}.md` 确保代码符合规范
- **审查时**：同时参考 `spec.{lang}.md` 和 `review.{lang}.md` 进行全面检查
- **技能集成**：`/code-review` 技能自动加载对应语言的规范文件和审查规则

## 代理模板配置

语言特定的代理模板位于 `agent-templates/` 目录，用于配置 AI 工具的项目模板：

- `AGENTS.java.md` - Java 项目配置
- `AGENTS.kotlin.md` - Kotlin 项目配置
- `AGENTS.ansi_c.md` - ANSI C 项目配置
- `AGENTS.cpp.md` - C++ 项目配置
- `AGENTS.rust.md` - Rust 项目配置
- `AGENTS.python.md` - Python 项目配置
- `AGENTS.js.md` - JavaScript 项目配置
- `AGENTS.shell.md` - Shell/Bash 项目配置
- `AGENTS.blank.md` - 空白模板

## 交互规则

- `rules/interaction.rules.md` - 通用交互规则

### 使用方式

1. **手动复制**：将模板复制到项目根目录并重命名为 `AGENTS.md`
2. **脚本复制**：使用 `bin/` 目录的启动脚本自动配置
3. **技能合并**：使用 `/merge-agents-md` 将模板合并到已存在的 `AGENTS.md`

## 快速启动脚本

`bin/` 目录包含 AI 编码工具的快速启动脚本，支持会话恢复和语言模板自动配置：会话 ID 保存在项目根目录的隐藏文件中，各工具独立管理。

| 启动脚本 | 工具 | 会话 ID 文件 | 会话恢复 |
| :------- | :--- | :----------- | :------- |
| `bin/oc` | opencode | `.opencode_id` | 支持 |
| `bin/cdbd` | codebuddy | `.codebuddy_id` | 支持 |
| `bin/clc` | claudecode | `.claudecode_id` | 支持 |
| `bin/pc` | pi | `.pi_id` | 支持 |
| `bin/qcc` | qodercli | - | 不支持 |
| `bin/common.sh` | 公共函数库（被上述脚本 source） | - | - |

```bash
# 新会话：需要指定语言参数
./bin/oc java          # 启动 opencode 处理 Java 项目
./bin/cdbd java        # 启动 codebuddy 处理 Java 项目
./bin/clc java         # 启动 claudecode 处理 Java 项目
./bin/pc java          # 启动 pi 处理 Java 项目

# 恢复会话：无需参数，自动恢复
./bin/oc              # 自动恢复 opencode 会话
./bin/cdbd            # 自动恢复 codebuddy 会话
./bin/clc             # 自动恢复 claudecode 会话
./bin/pc              # 自动恢复 pi 会话

# qodercli 不支持会话恢复
./bin/qcc <language>  # 启动 qodercli
```

**支持的语言参数**：`java`、`kotlin`、`ansi_c`、`cpp`、`rust`、`python`、`js`、`shell`、`blank`

### 会话ID更新脚本

```bash
./bin/updocid          # 更新 opencode 会话ID（从剪贴板）
./bin/updcbid          # 更新 codebuddy 会话ID（从剪贴板）
./bin/updccid          # 更新 claudecode 会话ID（从剪贴板）
./bin/updpiid          # 更新 pi 会话ID（从剪贴板）
```

### 智能恢复逻辑

- 检测到会话ID文件存在 → 直接恢复会话，跳过模板复制
- 无会话ID → 需要语言参数来设置项目模板
- 各工具独立：opencode、codebuddy、claudecode、pi 各自管理会话状态

## 符号链接部署（推荐）

为了方便使用，可以将脚本符号链接到个人 bin 目录：

```bash
# 确保 ~/bin 在 PATH 中
export PATH="$HOME/bin:$PATH"
mkdir -p ~/bin

# 创建符号链接
for s in oc cdbd clc qcc pc updocid updcbid updccid updpiid; do
  ln -sf $AI_SPEC_ROOT/bin/$s ~/bin/$s
done

# 验证链接
ls -la ~/bin/ | grep -E 'oc|cdbd|clc|qcc|pc|upd'

# 现在可以在任何目录使用：
oc java
cdbd python
updocid
```

## 扩展与插件

- `pi-extensions/` - pi 工具扩展目录（以符号链接方式引入外部实现）
- `dsh-plugins/` - dsh 工具插件目录（以符号链接方式引入外部实现）

目前两者均链接到 `memrec` 的对应实现（`pi-extension` / `dsh-plugin`）。

### 技能目录的来源形态

`skills/` 下的技能并非全部纳入本仓库版本管理，存在四种形态：

- **本仓库维护**：目录与 `SKILL.md` 直接跟踪（如 `code-review`、`java-env`、`vbox-test-env`）。
- **符号链接到自维护仓库**：`memrec`、`multype2txt` 的 `SKILL.md` 软链接到本人独立维护的仓库（地址见下表），本仓库只保留软链接入口与索引说明，软链接已在 `skills/.gitignore` 中忽略。
- **符号链接到第三方仓库**：图表与演示类技能指向独立仓库（`creating-mermaid-diagrams`、`drawio-skill`、`excalidraw-diagram`、`html-ppt`、`plantuml-skill`、`ppt-master`），已在 `skills/.gitignore` 中忽略。
- **本地维护、不纳入版本控制**：`semble-search` 等，仅存在于本机，不发布到公共仓库。

### 自维护技能仓库

以下技能的实现在独立仓库中维护，本仓库通过软链接引入 `SKILL.md`：

| 技能 | GitHub | Gitee |
| :--- | :--- | :--- |
| `memrec` | [itcraft-cn/memrec](https://github.com/itcraft-cn/memrec) | [itcraft-cn/memrec](https://gitee.com/itcraft-cn/memrec) |
| `multype2txt` | [itcraft-cn/multype2txt](https://github.com/itcraft-cn/multype2txt) | [itcraft-cn/multype2txt](https://gitee.com/itcraft-cn/multype2txt) |

> 注：`.system` 为工具生成的运行态目录，同样被忽略。

## 安全审查原则

**重要**：敏感数据审查是所有代码审查的必须项，无论使用何种编程语言：

- 密码、密钥、令牌、API Key 等是否硬编码
- 敏感信息是否被记录到日志/调试输出
- 内存中的敏感数据是否被安全清除
- 是否使用安全日志宏过滤敏感字段

## 详细文档

- 交互规则与仓库约定：[AGENTS.md](AGENTS.md)、[rules/interaction.rules.md](rules/interaction.rules.md)
- 代码审查框架设计：[docs/code-review-framework.md](docs/code-review-framework.md)
- 完整更新历史：[CHANGELOG.md](CHANGELOG.md)
- English version：[README_en.md](README_en.md) | [CHANGELOG_en.md](CHANGELOG_en.md)
