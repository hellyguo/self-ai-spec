---
name: code-part-modification
description: "以最小改动完成缺陷修复或功能变更，通过影响分析、自愈验证与全量关联检查避免蝴蝶效应，覆盖 Java/C++/ANSI C/Rust 工具链与检查点。适用于局部代码修改、Bug 修复、小功能增量等需要控制影响面的场景。"
---

# 局部代码修改技能（code-part-modification）

## 核心原则

> 本文件中的 `templates/...` 均指本技能目录下的 `templates/` 子目录。

- **最小化修改**：只修改完成目标功能所需的最小代码范围，避免"顺手优化"
- **无蝴蝶效应**：确保修改不影响其他功能，不引入隐性依赖，不破坏现有契约

## 适用场景

| 场景 | 说明 |
| ------ | ------ |
| Bug修复 | 修复特定缺陷，确保不影响其他功能 |
| 功能增加 | 添加新功能，最小化对现有代码的影响 |
| 功能修改 | 修改现有功能，保持向后兼容 |
| 功能封闭 | 废弃或关闭功能，清理相关代码 |

## 多语言适配总览

本技能默认以 Java 生态示例为主，同时覆盖 C++、ANSI C 与 Rust。实际执行时按项目主力语言替换定位命令、测试方式、验证命令与专项检查点，流程和产物结构保持一致。

| 语言 | 符号定位语言参数 | 构建/测试入口 | 静态分析 | 测试框架或方式 | 修改高风险点 |
| ------ | ------ | ------ | ------ | ------ | ------ |
| Java | `java` | `mvn test -Dtest=XxxTest`、`mvn verify` | checkstyle、spotbugs、SonarQube | JUnit | 公开签名、异常、序列化、依赖版本 |
| C++ | `cpp` | `cmake --build build -j`、`ctest --test-dir build --output-on-failure` | `${AI_SPEC_ROOT}/skills/cpp-static-analysis/SKILL.md`（Cppcheck、clang-tidy） | GoogleTest、Catch2、独立验证程序 | 头文件与 ABI、资源生命周期、异常安全、并发、全局状态、返回值契约 |
| ANSI C | `ansi_c` | `make`、`cc -std=c99 -Wall -Wextra -Werror` | Cppcheck（`--std=c99` 或项目标准） | CUnit、Unity、Check、独立验证程序 | C ABI、`malloc/free` 配对、`errno`、整数溢出、格式串、结构体布局 |
| Rust | `rust` | `cargo test --all-targets` | `${AI_SPEC_ROOT}/skills/rust-clippy/SKILL.md`（`cargo clippy --all-targets -- -D warnings`）、`cargo fmt --check` | 模块内 `#[cfg(test)]`、`tests/` 集成测试 | 公开 API 与 trait、所有权/生命周期、`Send/Sync`、错误类型、`unsafe`、`unwrap` |

补充约定：

- C++ 与 ANSI C 的定位、规则扫描可配合 `ast-grep-block` 的 `--lang cpp`、`--lang ansi_c` 使用，规则口径见 `${AI_SPEC_ROOT}/skills/ast-grep-block/SKILL.md`。
- Rust 的定位可用 `ast-grep` 的 `--lang rust`，静态检查优先复用项目已有 `cargo clippy`、`cargo test` 与 CI 配置。
- 编码与审查规则分别读取 `${AI_SPEC_ROOT}/lang-spec/spec.{lang}.md` 与 `${AI_SPEC_ROOT}/lang-spec/review.{lang}.md`，语言取 `java`、`cpp`、`ansi_c`、`rust`。

## 执行流程

```dot
digraph code_part {
    rankdir=TB;
    "理解需求" -> "定位修改点";
    "定位修改点" -> "影响范围分析";
    "影响范围分析" -> "分解子任务";
    "分解子任务" -> "有可测试环境?";
    "有可测试环境?" -> "编写单元测试" [label="是"];
    "有可测试环境?" -> "提取代码到测试" [label="否"];
    "编写单元测试" -> "实现最小修改";
    "提取代码到测试" -> "实现最小修改";
    "实现最小修改" -> "验证修改";
    "验证修改" -> "验证通过?";
    "验证通过?" -> "全量关联检查" [label="是"];
    "验证通过?" -> "自愈修复" [label="否"];
    "自愈修复" -> "验证修改";
    "全量关联检查" -> "关联检查通过?";
    "关联检查通过?" -> "修改完成" [label="是"];
    "关联检查通过?" -> "关联细节修复" [label="否"];
    "关联细节修复" -> "全量关联检查";
}
```

---

## Phase 1: 需求理解与修改点定位

### 1.1 需求理解

明确修改目标：

- **Bug修复**：复现路径、错误信息、期望行为
- **功能增加**：新功能描述、输入输出、边界条件
- **功能修改**：修改前行为、修改后行为、兼容性要求
- **功能封闭**：关闭范围、保留功能、清理范围

使用模板 `templates/requirement.md`，产物写入 `docs/code-part-modification/task-{yyyymmdd}-{seq}/requirement.md`。

### 1.2 定位修改点

| 方法 | 工具 | 适用场景 |
| ------ | ------ | ---------- |
| AST 精准搜索 | ast-grep-mcp `find_code_by_rule` | 按方法签名、调用模式精准定位 |
| 简单模式搜索 | ast-grep-mcp `find_code` | 按方法名/字段名快速搜索引用点 |
| 关键字搜索 | grep/rg | 根据错误信息定位（兜底） |
| 调用链追踪 | IDE/代码分析 | 理解数据流 |
| 日志追踪 | 日志文件 | 定位运行时位置 |
| 堆栈分析 | 异常堆栈 | Bug修复定位 |

**ast-grep-mcp 用法（按语言选择 `language`：`java`、`cpp`、`ansi_c`、`rust`）**：

按方法/函数签名定位：
```
find_code(pattern: 'void $METHOD($$$ARGS)', language: java, project_folder: "<dir>")
find_code(pattern: '$RET $FUNC($$$ARGS) { $$$BODY }', language: cpp, project_folder: "<dir>")
find_code(pattern: '$RET $FUNC($$$ARGS) { $$$BODY }', language: ansi_c, project_folder: "<dir>")
find_code(pattern: 'fn $FUNC($$$ARGS) -> $RET { $$$BODY }', language: rust, project_folder: "<dir>")
```

按方法/函数调用点定位（蝴蝶效应检查用）：
```
find_code(pattern: '$OBJ.methodName($$$ARGS)', language: java, project_folder: "<dir>")
find_code(pattern: '$OBJ->methodName($$$ARGS)', language: cpp, project_folder: "<dir>")
find_code(pattern: '$FUNC($$$ARGS)', language: ansi_c, project_folder: "<dir>")
find_code(pattern: '$OBJ.method_name($$$ARGS)', language: rust, project_folder: "<dir>")
```

按字段/成员读写点定位：
```
find_code(pattern: '$OBJ.fieldName', language: java, project_folder: "<dir>")
find_code(pattern: '$OBJ->fieldName', language: cpp, project_folder: "<dir>")
find_code(pattern: '$OBJ.field_name', language: rust, project_folder: "<dir>")
```

> **注意**：MCP 不支持 `--globs` 排除目录，需限定 `project_folder` 或人工过滤。大型项目（>10k 文件）可能超时；C/C++ 项目需同时检查声明/定义分离、宏分支与条件编译，必要时以编译数据库或构建配置辅助判断实际生效代码。

输出：修改点清单（文件、行号、修改类型、说明）

### 1.3 影响范围分析

| 检查维度 | 检查项 | 方法 |
| ---------- | -------- | ------ |
| 内部调用 | 谁调用了这个方法/函数？ | grep 调用点 |
| 上游系统 | 哪些外部系统调用此接口？ | 接口文档、日志 |
| 下游系统 | 此代码调用了哪些外部系统？ | 代码分析 |
| 数据库 | 涉及哪些表、字段？ | SQL 分析 |
| UI界面 | 界面显示哪些字段？ | 前端代码分析 |
| 配置 | 依赖哪些配置项？ | 配置文件分析 |

使用模板 `templates/impact-analysis.md`，产物写入 `docs/code-part-modification/task-{yyyymmdd}-{seq}/impact-analysis.md`。

---

## Phase 2: 任务分解

将修改任务分解到**可独立验证**的粒度：

| 粒度   | 标准                 | 示例                         |
|--------|----------------------|------------------------------|
| 太大   | 无法独立验证         | "重构订单模块"               |
| 合适   | 有明确的验证器       | "修改订单状态字段校验逻辑"   |
| 太小   | 验证成本高于修改成本 | "修改变量名"                 |

使用模板 `templates/tasks.md`，产物写入 `docs/code-part-modification/task-{yyyymmdd}-{seq}/tasks.md`。

---

## Phase 3: 测试策略

### 3.1 测试环境判断

```dot
digraph test_strategy {
    rankdir=LR;
    "开始" -> "可直接测试?";
    "可直接测试?" -> "编写单元测试" [label="是"];
    "可直接测试?" -> "可隔离?" [label="否"];
    "可隔离?" -> "提取代码到测试" [label="是"];
    "可隔离?" -> "Mock外部依赖" [label="需Mock"];
    "可隔离?" -> "集成测试" [label="集成环境"];
    "可隔离?" -> "手动验证" [label="无法自动化"];
    "提取代码到测试" -> "编写单元测试";
    "Mock外部依赖" -> "编写单元测试";
}
```

### 3.2 代码提取策略

| 策略     | 适用场景               | 方法                           |
|----------|------------------------|--------------------------------|
| 提取方法 | 逻辑可独立但嵌入大方法 | 将目标逻辑提取为独立方法       |
| 提取类   | 依赖复杂无法直接测试   | 提取纯逻辑类，无外部依赖       |
| 复制修改 | 无法隔离的代码         | 复制一份修改，原代码保持不变   |

按语言补充：

- **Java**：优先 JUnit；Spring 场景用 MockMvc 或测试替身隔离外部依赖；需要提取时只做最小可见性调整，不改变公开 API。
- **C++**：优先复用项目已有 GoogleTest/Catch2；依赖网络、curl、数据库或系统调用的函数，可用独立验证程序直接链接目标源文件并配合本地模拟服务、桩函数或链接期替身；只有纯逻辑确有必要时才提取函数，不为了可测试性重构大段生产代码。涉及并发、内存、未定义行为的修改，测试时追加 `-fsanitize=address,undefined`，并发问题追加 `-fsanitize=thread`。
- **ANSI C**：优先复用现有测试框架或 `main` 验证程序；通过 `cc -std=c99 -Wall -Wextra -Werror` 严格编译，外部依赖用桩函数或函数指针替换；验证包含 C89 兼容要求时确认变量声明位置、注释风格与库函数可用性。
- **Rust**：模块内逻辑用 `#[cfg(test)]` 单元测试，跨模块行为放 `tests/` 集成测试；外部 IO 用 trait、闭包或内存实现隔离，避免为测试在生产代码中增加 `#[cfg(test)]` 分支或放宽可见性；并发修改结合 `cargo test --all-targets` 与 `cargo clippy` 验证。
- **无法直接编写单元测试时**：允许在临时目录构造验证程序或脚本，不改生产代码结构；将复现命令、依赖的本地服务、输入与预期结果完整写入 `verification.log`，保证同事可重复执行。

使用模板 `templates/test-cases.md`，产物写入 `docs/code-part-modification/task-{yyyymmdd}-{seq}/test-cases.md`。

---

## Phase 4: 最小化修改实现

| 原则 | 说明 | 反例 |
| ------ | ------ | ------ |
| 单一职责 | 每次修改只做一件事 | 同时修Bug和重构 |
| 最小范围 | 只修改必要的代码 | "顺手"修改其他代码 |
| 保持兼容 | 不破坏现有接口 | 修改返回值结构 |
| 可回滚 | 修改可独立回滚 | 多功能耦合修改 |

按语言补充最小化修改约束：

- **Java**：不顺手调整依赖版本、注解、事务边界与序列化字段；新增错误码或异常类型时核对调用方兼容性。
- **C++**：只改必需的头文件与实现文件；核对头文件可见性、结构体布局、虚函数表、导出符号与 ABI；新增全局/静态状态必须评估并发安全与生命周期；资源使用 RAII，避免裸 `new/delete` 与泄漏；保持返回码/异常契约与原有注释语义一致；不要顺手升级标准或调整构建选项。
- **ANSI C**：遵循项目现有 C 标准（C89/C99/C11），不混入 C++ 语法；保持函数声明、结构体布局与头文件兼容；核对 `malloc/free`、文件描述符、锁的配对释放；检查整数类型、符号扩展、溢出、`errno` 与格式化字符串；不顺手替换内存分配器或日志宏。
- **Rust**：保持公开函数签名、错误类型与 trait 实现兼容；避免引入 `unwrap`/`expect`、`panic!` 与无必要 `clone`；涉及 `Send/Sync`、生命周期、`unsafe` 时逐条说明安全前提；不为了局部修改扩大可见性或引入新依赖。
- **配置与环境变量**：Java/C++/C/Rust 均需检查新增配置项是否可选、默认值是否兼容、非法值是否回退；跨进程接口或错误码变化时在 `impact-analysis.md` 与 `report.md` 中明确通知调用方。

使用模板 `templates/changes.md`，产物写入 `docs/code-part-modification/task-{yyyymmdd}-{seq}/changes.md`。

---

## Phase 5: 自愈循环验证

### 5.1 验证器

| 验证类型 | 验证器 | 命令 |
| ---------- | -------- | ------ |
| Java 编译/单元测试 | Maven/JUnit | `mvn test -Dtest=XxxTest` |
| Java 规范/缺陷 | checkstyle、spotbugs | `mvn checkstyle:check`、`mvn spotbugs:check` |
| Java 集成测试 | Maven | `mvn verify` |
| C++ 构建 | CMake/Make | `cmake -S . -B build && cmake --build build -j` 或项目既有 `make` |
| C++ 测试 | CTest/GoogleTest/Catch2 | `ctest --test-dir build --output-on-failure` 或直接运行测试二进制 |
| C++ 编译告警 | g++/clang++ | 编译修改文件与测试程序时启用 `-Wall -Wextra`，不引入新增告警 |
| C++ 静态分析 | Cppcheck、clang-tidy | 按 `${AI_SPEC_ROOT}/skills/cpp-static-analysis/SKILL.md` 执行，优先报告本次修改文件 |
| ANSI C 编译 | cc/gcc/clang | `cc -std=c99 -Wall -Wextra -Werror -fsyntax-only <files>`，标准以项目为准 |
| ANSI C 静态分析 | Cppcheck | `cppcheck --enable=warning,style,performance,portability --std=c99 <files>` |
| Rust 构建/测试 | Cargo | `cargo test --all-targets`，按需 `cargo test --package <pkg>` |
| Rust 静态分析 | Clippy | `cargo clippy --all-targets -- -D warnings`，细则按 `${AI_SPEC_ROOT}/skills/rust-clippy/SKILL.md` |
| Rust 格式检查 | rustfmt | `cargo fmt --check` |
| 内存/并发验证 | Sanitizer/压测 | 按需使用 `-fsanitize=address,undefined`、`-fsanitize=thread` 或并发/故障注入测试 |

> 验证命令必须来自项目现有构建文件与工具链配置；项目使用 Makefile、Bazel、Meson 或其他构建方式时，以项目实际入口为准，不强行改写构建体系。

### 5.2 自愈循环规则

| 循环次数 | 处理策略 |
| ---------- | ---------- |
| 1-3次 | 自动修复，继续循环 |
| 4-5次 | 重新评估方案，可能需要人工介入 |
| >5次 | 停止，记录问题，请求人工帮助 |

使用模板 `templates/verification.log.md`，产物写入 `docs/code-part-modification/task-{yyyymmdd}-{seq}/verification.log`。

---

## Phase 6: 全量关联检查

### 6.1 关联影响矩阵

| 修改点 | UI | 数据库 | 上游系统 | 下游系统 | 内部模块 |
| -------- | ---- | ---- | ---------- | ---------- | ---------- |
| 参数校验 | ✗ | ✗ | ✗ | ✗ | 需检查 |
| 返回值 | 需检查 | ✗ | ✗ | 需检查 | 需检查 |
| 数据库字段 | ✗ | 需检查 | ✗ | ✗ | 需检查 |
| 接口契约 | 需检查 | ✗ | 需通知 | 需通知 | 需检查 |

### 6.2 蝴蝶效应检查方法

1. **AST 搜索**：ast-grep-mcp `find_code` 按方法名/字段名搜索所有引用点
2. **静态分析**：IDE"查找用法"
3. **调用链追踪**：追踪方法调用链
4. **字段追踪**：追踪字段所有读写点
5. **接口追踪**：追踪接口所有调用点

**ast-grep-mcp 蝴蝶效应检查示例**：

搜索 Java 方法所有调用点：
```
find_code(pattern: '$OBJ.targetMethod($$$ARGS)', language: java, project_folder: "<dir>")
```

搜索 C++ 成员函数/自由函数所有调用点：
```
find_code(pattern: '$OBJ->targetMethod($$$ARGS)', language: cpp, project_folder: "<dir>")
find_code(pattern: '$OBJ.targetMethod($$$ARGS)', language: cpp, project_folder: "<dir>")
find_code(pattern: 'target_func($$$ARGS)', language: cpp, project_folder: "<dir>")
```

搜索 ANSI C 函数所有调用点：
```
find_code(pattern: 'target_func($$$ARGS)', language: ansi_c, project_folder: "<dir>")
```

搜索 Rust 方法/自由函数所有调用点：
```
find_code(pattern: '$OBJ.target_method($$$ARGS)', language: rust, project_folder: "<dir>")
find_code(pattern: 'target_func($$$ARGS)', language: rust, project_folder: "<dir>")
```

搜索 Java 字段所有读写点：
```
find_code(pattern: 'this.targetField', language: java, project_folder: "<dir>")
```

搜索 C++ 成员读写点与 Rust 字段访问点：
```
find_code(pattern: '$OBJ->targetField', language: cpp, project_folder: "<dir>")
find_code(pattern: '$OBJ.target_field', language: rust, project_folder: "<dir>")
```

搜索 Java 接口所有实现类（C++ 抽象基类派生类与 Rust trait 实现可用同类约束方式）：
```
find_code_by_rule(
  project_folder: "<dir>",
  yaml: '''
    id: interface-impl
    language: java
    rule:
      pattern: 'class $NAME implements $IFACE $$$REST'
    constraints:
      IFACE:
        regex: 'TargetInterface'
  '''
)
```

C++/ANSI C/Rust 额外追踪点：

- **C++**：声明与定义、头文件包含链、导出符号与 ABI、结构体布局、虚函数表、静态/全局变量读写、线程同步对象、异常与 `noexcept` 契约、构建选项与宏开关。
- **ANSI C**：函数声明与实现、头文件宏守卫、结构体字段与对齐、`extern` 链接、全局可变状态、资源释放路径、`errno` 读写、平台条件编译分支。
- **Rust**：公开 `pub` 项、trait 实现与 blanket impl、泛型约束、生命周期关系、`Send/Sync`、错误类型转换、feature 条件编译、FFI `extern` 边界。

使用模板 `templates/association-checklist.md` 与 `templates/butterfly-check.md`，产物写入 `docs/code-part-modification/task-{yyyymmdd}-{seq}/`。

---

## Phase 7: 输出文档

使用模板 `templates/report.md`，产物写入 `docs/code-part-modification/task-{yyyymmdd}-{seq}/report.md`。

### 文件结构

```text
docs/code-part-modification/
└── task-{yyyymmdd}-{seq}/
    ├── requirement.md
    ├── impact-analysis.md
    ├── tasks.md
    ├── test-cases.md
    ├── changes.md
    ├── verification.log
    ├── butterfly-check.md
    └── report.md
```

---

## C++ 实现专项指南

以下步骤用于 C++ 局部修改，ANSI C 可复用相同思路并按 C 标准裁剪，Rust 对应替换为 Cargo、Clippy 与 `cfg(test)`。

1. **确认工具链与契约**：从 `CMakeLists.txt`、`Makefile`、`.clang-tidy`、`compile_commands.json`、项目 `AGENTS.md` 确认编译器、C++ 标准、依赖库、导出宏与 ABI 要求；不擅自升级标准或改写构建体系。
2. **定位声明与定义**：同时检索头文件声明、源文件定义和所有调用点；使用 `ast-grep` 的 `language: cpp` 或 `rg`；区分类内方法、自由函数、函数指针回调、宏生成代码与条件编译分支，确认实际参与编译的分支。
3. **最小修改**：优先只改 `.cpp`；必须改头文件时核对包含顺序、前向声明、结构体布局、虚函数表与导出符号；不顺手整理格式、不改无关注释、不改公开签名；新增全局/静态状态必须有并发保护与明确生命周期。
4. **资源与错误处理**：保持 RAII 与 `malloc/free` 或 `new/delete` 配对；检查返回码、错误信息、异常安全与 `noexcept` 契约；网络、超时、句柄、锁等资源在所有失败分支正确释放；新增错误码或行为变化时记录到影响分析与报告。
5. **验证**：使用项目实际构建命令编译修改文件及依赖目标；优先复用现有测试，无现成测试时在临时目录构造独立验证程序，直接链接目标实现或使用测试替身/本地模拟服务；启用 `-Wall -Wextra`，必要时追加 Sanitizer 与并发故障注入测试；结果写入 `verification.log`。
6. **静态分析**：按 `${AI_SPEC_ROOT}/skills/cpp-static-analysis/SKILL.md` 执行 Cppcheck 与 clang-tidy，重点关注空指针、越界、未初始化、资源泄漏、整数溢出、未定义行为与并发问题；对既有代码告警与本次新增告警分开记录。

---

## 最佳实践

| 主题 | 要点 |
| ------ | ------ |
| 修改粒度 | 单Bug=1修改点；功能增强=1功能点；重构=1类/模块 |
| 测试优先级 | 必须：修改点单元测试+直接调用方集成；建议：影响范围回归；可选：全量回归 |
| 回滚策略 | 每次修改可独立回滚，记录回滚命令和影响 |
| 文档同步 | API文档、README、CHANGELOG、内部文档 |

---

## 与其他技能集成

| 技能 | 用途 |
| ------ | ------ |
| `code-review` | 修改完成后审查代码 |
| `code-detect-dup` | 检查是否引入重复代码 |
| `java-coverage` | Java 单元测试生成与覆盖率提升 |
| `cpp-static-analysis` | C/C++ 修改后静态分析（Cppcheck、clang-tidy、TscanCode） |
| `rust-clippy` | Rust 修改后静态分析与自动修复 |
| `ast-grep-block` | 多语言（Java/C++/ANSI C/Rust 等）规则级 AST 扫描门禁 |
| `sql-extract` | SQL 相关修改点的 SQL 语句抽取 |

---

## 常见问题

| 问题 | 方案 |
| ------ | ------ |
| 修改点无法测试 | 提取方法/类 → Mock隔离 → 复制到测试环境 → 集成测试 |
| 如何确保不影响其他功能 | 全量关联检查 → 回归测试 → 检查调用点 → 验证接口兼容性 |
| 多个修改点如何处理 | 识别依赖 → 按序逐一修改 → 独立验证 → 集成验证 |
| 验证一直失败 | 记录次数(>5停止) → 重新评估方案 → 人工介入 → 替代方案 |

---

## 检查清单

**开始前**：需求已明确 / 修改点已定位 / 影响范围已分析

**修改中**：修改遵循最小化原则 / 测试已覆盖修改点 / 自愈循环验证通过

**完成后**：全量关联检查完成 / 蝴蝶效应检查通过 / 文档已更新 / 任务报告已输出
