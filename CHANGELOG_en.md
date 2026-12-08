# Change History

> Back to index: [README_en.md](README_en.md) | 中文：[CHANGELOG.md](CHANGELOG.md)

## 2026-12-08

### code-review: Date and Time Review Rules (Java/Rust/JS/TS)

- Material comes from a date-defect retrospective: dates treated as integers, only the month changed while the day was carried over, a leap day offset by years, and `YYYY` mixed with `yyyy`; these only surface at month end, on leap days and around ISO week-year boundaries, so mid-month testing never reproduces them
- `skills/code-review/SKILL.md` gains a "Date and Time Rules (Java/Rust/JS/TS)" section: no integer date arithmetic (P0), month navigation without a day component, offsets via library methods, format tokens per library, parse-format round-trip validation, and mandatory boundary-date tests; the AI-generated-code checklist also gains "date/time treated as integer arithmetic"
- New `templates/date-time-review.md`: a criteria table for seven problem families, concrete patterns and fixes for Java, Rust, JS and TS, boundary test cases and anti-patterns; grading follows business impact (wrong billing period, validity date or reporting month is P0, display-only shifts are P1)
- Token differences are called out per library: Java `SimpleDateFormat` uses `yyyy` while `java.time` uses `uuuu`; Rust uses `%Y` (week-based year is `%G`); dayjs `YYYY` is the calendar year and `GGGG` the week-based year; date-fns is the opposite
- Time validation is added: `09:59:59`, `10:00:00` and `23:59:59` are valid, while `24:00:00`, `25:00:00`, minute or second `60`, unpadded `0:0:0`, trailing spaces and full-width colons are invalid; entries must reject them with a strict regex, avoid lenient parsing (`ResolverStyle.STRICT`, `from_hms_opt` `None` branch, no `Date` parsing of time strings) and still round-trip validate
- The database review rules gain a "Time and Date Conditions" section: bind real `date`/`time`/`timestamp` parameters, never compare unpadded strings or integer encodings (`yyyyMMdd`, `HHmmss`); use half-open ranges `>= start and < end_exclusive` so `between ... and the same day` does not drop the boundary day; never wrap indexed columns in `date()`/`substr()`; includes a six-pattern consequence table and ties the entry, application and SQL layers together

## 2026-12-04

### Interaction Rule: Read Global Design Preferences Before Designing

- Both `rules/interaction.rules.md` and the inline list in `AGENTS.md` gain a rule: before design, planning or option selection, search memrec for the user's global design preferences (`scope=global`, `memory_type=preference`) and align the output with them; any conflict must be stated with the trade-off, never silently ignored
- Supporting change: that preference is stored in memrec as `preference` with `is_global`, starting with "the backend never trusts front-end input"

### code-review: Trust-Boundary Principle (Core)

- The general review rules in `skills/code-review/SKILL.md` open with a core principle: the backend never trusts front-end input. Front-end validation, hiding, masking and rate limiting are UX measures, not security or stability guarantees; every inbound parameter is assumed possibly missing, out of range, forged, or sent by a non-UI caller such as a script, crawler, AI agent or self-service data extraction job
- Three corollaries follow: parameter contracts, permissions and switches, and resource caps are all enforced by the server; the "hiding is not disabling" and "server-side parameter validation" rules are called out as instances of this principle
- The executor's general-framework order now starts with the trust boundary before security; the stability section in `templates/endpoint-bounds.md` is marked as this principle applied at the entry layer

### code-review: Debug Backdoors and Dynamic Execution Surfaces (P0)

- The security rules in `skills/code-review/SKILL.md` now put RCE (remote code execution) first: a harm narrative (host execution, credential spread, internal lateral movement, persistence, data exfiltration, hard forensics) plus four RCE surfaces — command execution, expression/script/template injection, deserialization and dynamic loading, connection-string and driver injection — all graded P0, with "we don't use that component", "internal only" and "behind a gateway" explicitly ruled out as downgrade reasons
- Grading principle 4 is added: RCE is always P0 and outranks other P0 findings
- A new rule, "hiding in the front end is not disabling in the back end (P0/P1)": entries, buttons, fields or login methods hidden only by front-end parameters, CSS, `v-if` or build flags while the endpoint stays directly callable (for example, a password login hidden after QR login shipped but its endpoint still works) are a "UI as security" anti-pattern; P0 when authentication or authorization is involved, P1 for unlaunched features without data exposure; the switch must live on the server
- The intrusion walkthrough gains an entry-surface item for front-end-only hiding, a sixth detection signal, and a remediation step that aligns hidden entries with server-side checks
- The entry-point boundedness rule adds "parameters are validated by the server (stability)": front-end checks only improve the experience, while the server must independently verify required fields, ranges, enums, lengths, array caps and time spans; a missing or empty parameter must never degrade into "no filter / query everything". The floor is P2, P1 when SQL conditions are also too loose, and P0 when it can already cause OOM, timeouts or connection-pool exhaustion; the rule also states that requests must not be assumed to come from the product's own UI, since scripts, crawlers, AI agents and self-service data extraction call the endpoints directly
- `templates/endpoint-bounds.md` gains a "Missing Parameters and Trusting Front-End Checks (stability)" section: five patterns (skipping the filter when a parameter is absent, defaults picking the widest range, empty collections treated as no filter, front-end limits not enforced server-side, type-only validation without range checks), five criteria with a three-tier grading, and a review action to check missing-parameter behaviour per endpoint
- Two non-RCE rules remain: debug hooks reaching release artifacts (backdoor, P0) and exception/log echo graded P0/P1 by sensitive-data leakage
- New `templates/intrusion-review.md`: a walkthrough across entry, execution, lateral movement, credentials, data and monitoring surfaces with per-surface criteria, opening with a "why RCE comes first" harm chain, plus detection signals, remediation priority and a sanitization red line
- The template keeps review criteria only, with no organizational or system identifiers, addresses, accounts, table names or reusable payloads

### New gui-auto-test Skill

- Consolidates four GUI testing channels: adb with Android emulators, Chromium/Edge headless, Xvfb + xdotool + screenshots, and VirtualBox (deferring machine lists and password conventions to `vbox-test-env`)
- Standardizes them on a start → wait-ready → screenshot → interact → screenshot → assert → collect-evidence loop, asserting on structured signals (UI tree, DOM, window list, logs) with screenshots as supporting evidence; includes an evidence/failure table and six anti-patterns
- Every command was verified on this machine: adb 34.0.5, AVD `Medium_Phone_API_36.1`, Chromium 156, Edge 144, Xvfb/xdotool/import/scrot/ffmpeg, VBoxManage 7.2.22; it also records that `controlvm screenshotpng` can fail with `NS_ERROR_FAILURE` on headless VMs without VRDE
- New "Security Constraints for Test Hooks" section: automation hooks such as `--self-test`, `--exec` and hidden menus must exist only in debug builds and be removed at compile time, with per-language gating (`#[cfg(debug_assertions)]`, `#ifdef DEBUG`, a `src/debug` source set, `import.meta.env.DEV`); it forbids passing arbitrary commands through, forbids bypassing authorization, and requires verifying release artifacts with `strings`/`nm`/unpacking; the anti-pattern list and done criteria are updated accordingly
- Skill tables in `AGENTS.md`, `README.md`, and `README_en.md` gain the new entry under Engineering and Memory

## 2026-12-03

### spec.rust.md: API Design Rules (1.4.0 → 1.5.0)

The material comes from the external article "Rust API Design in Practice: Building a Library People Love to Use" and is rewritten into decidable clauses to match this repository's style rather than copied verbatim.

- New "API Design (Public Contract)" section: the guiding principle is pushing constraints earlier; subsections cover explicit errors (return `Result` with `thiserror` enums that carry context; libraries never use `String`/`Box<dyn Error>` as the error type, and `anyhow` stays in the application layer), permissive inputs and borrowed returns (`Into`/`AsRef`, `&str` over `&String`, return borrows instead of `String`), trait extension points (`dyn` versus generics, trait granularity, `'static` bounds), Builder and Default (`mut self` chaining, `build()` returning `Result`, no Builder for a few required parameters, safe common defaults), invariants and field visibility, plus a six-row anti-pattern table
- "Error Handling" is aligned: `unwrap`/`expect` stay banned, `panic!` is limited to documented precondition violations and must be described under `# Panics`; `thiserror` and `anyhow` are split between libraries and application code
- "Doc Comments" gains the doctest contract: examples on public items are tests, `no_run` for IO/concurrency/random examples, and `# Errors`/`# Panics`/`# Safety` sections describing behaviour boundaries
- Version 1.4.0 → 1.5.0, last updated 2026-12-03

## 2026-11-27

### code-review: Java/Maven Dependency Version Rules

- `skills/code-review/SKILL.md` gains a "Dependency Versions (Java/Maven)" section: the same `groupId:artifactId` resolving to two or more versions is a P0 (non-deterministic classpath; typical failures are `NoSuchMethodError`, `ClassCastException`, or an old vulnerable version being resolved), while version drift introduced only through transitive dependencies and silently overridden by Maven's nearest-wins rule is a P1
- Detection commands are included: `mvnd dependency:tree -Dverbose` filtered for `omitted for conflict`/`omitted for duplicate`, `dependency:list -Dverbose` to find duplicate declarations, and `help:effective-pom` for the effective version; the shared fix is collapsing versions in `dependencyManagement` and enabling the enforcer `DependencyConvergence` rule
- The rule is explicitly separated from MR-JAR: MR-JAR profiles switch the source directory, compiler execution and `Multi-Release: true` while the dependency version stays single, so they are not a P0; the distinguishing check is whether the profile diff lands on `<dependency><version>` or on `<sourceDirectory>`/`maven-compiler-plugin`/`maven-jar-plugin`
- When a dependency genuinely must differ per JDK (for example MVEL2), it is a controlled trade-off: graded P1, with the trigger documented in the pom and decision records and verified by a per-JDK CI matrix, never defaulted to P0
- Grading rule: duplicates visible in the pom are P0, overrides only visible in the verbose tree are P1, and MR-JAR-style build profiles are excluded

## 2026-11-26

### code-review: Bounded Entry Points and Bounded Queries (P0)

- `skills/code-review/SKILL.md` gains an "Entry-Point Boundedness (P0)" section: HTTP controller/action, RPC/TCP handlers, MQ listeners, CLI commands and scheduled jobs must explicitly bound counts, collection lengths, payload size and time windows, and concurrency/depth
- The database review section adds its own gate: every query must bound its output (via `LIMIT`, a paging cap, or bounded streaming batches) or its conditions (equality/range that hits an index); failing both is a P0, and "the table is small" or "we call it rarely" is not an excuse
- New `templates/endpoint-bounds.md`: five dimensions that must be bounded, per-endpoint checklists for four entry types, review actions, exemptions, and a four-quadrant table pairing entry-point and query boundedness (the entry point is the gate, the query is the backstop)
- `templates/database-review.md` gains a "Bounded Query Review (P0)" section: two criteria, seven violation patterns with detection methods (unconditional full scan, unbounded ORM `findAll`, unbounded `pageSize`, one-shot export loading, unbounded user-supplied `in` lists, N+1 lazy loading, pagination that skips rows), three memory-side checks (full retention, batch cap, in-memory filter/sort that belongs in SQL), and four exemptions; a missing upstream bound is recorded as an entry-point P0

### rust-crossing-compile: Layered Restructure

- `SKILL.md` shrinks from 243 to 155 lines: the three overlapping decision tables (use cases, worth-it check, option comparison) merge into one "Applicability and Selection" section, the main path keeps only the macOS verification chain, and "Outputs", "Done Criteria" and "Reference Index" are added to match the body structure required by `AGENTS.md`
- Content moves into `references/troubleshooting.md` (13 common symptoms, 6 Rust heavy-dependency cross notes, triage order), `references/verification.md` (three-platform verification commands plus an 11-item acceptance checklist), and `references/ci-release.md` (CI advice, universal binaries and other Apple platforms, security and compliance); nothing is dropped, only reorganized
- Skill tables: `AGENTS.md`, `README.md`, and `README_en.md` gain a "Build and Cross-Compilation" category with the `rust-crossing-compile` entry, which had been committed earlier without an index row

### ast-grep-block: Six Languages and SFC Extraction

- Language coverage grows from Java/C++/ANSI C to Java/C++/ANSI C/Rust/JavaScript/TypeScript with a uniform high/medium/low grading scale
- New `--extract-sfc` flag: extracts inline `<script>` blocks from `.vue`/`.html`/`.htm` and scans them as `js`/`ts`; available only for those two `--lang` values
- `templates/recipes.md`, `templates/report-summary.md`, and `templates/run-cli.sh` gain the matching commands and report format

### vbox-test-env: Windows Build VM

- The skill splits into "Linux three-machine cluster" and "Windows build VM" sections; the Linux behaviour is unchanged
- Adds a Windows Server 2019 build VM (VS2022 + Rust) covering headless start/stop, `guestcontrol` authentication via password files, toolchain paths, `scp`/7z transfer, and Windows build notes
- Documents the UAC constraint that guests cannot run as administrator, and stores no passwords or host account secrets in the skill

## 2026-11-25

### java-env: Decompiler Tools

- The diagnostics table in `skills/java-env/SKILL.md` gains `cfr` (`${HOME}/bin/cfr`, wrapping `~/app/cfr/cfr-0.152.jar`, arguments passed through) and `fernflower` (`${HOME}/bin/fernflower`, wrapping `~/bin/fernflower.jar`)
- Call constraints added below the table: `cfr` writes to stdout when no output directory is given; `fernflower` accepts exactly two arguments (input, output directory) and only prints Usage otherwise, with fixed flags `-hes=0 -hdc=0 -rbr=0 -rsy=0 -rer=0`; both use the `java` on PATH, so switch JDKs when the bytecode version is too new

## 2026-11-23

### Markdown Tilde Escaping Rule

- A new bullet in the Constraints section of `rules/interaction.rules.md`: `~` is allowed in Markdown body text but must be escaped as `\~` or placed in an inline code span, otherwise a pair of them renders as strikethrough
- A scan of tracked documents found no accidental `~~` pairs, so no legacy fixes were needed; the rule is not enforced by `bin/check-md-wrap.sh`, which only covers logical-line layout and blank lines before tables

### code-detect-dup: Corrected Simian Path

- The Simian command in `skills/code-detect-dup/SKILL.md` referenced `~/app/simian/simian-4.2.1.jar`, which does not exist on this machine, so the command could never succeed; the working jar is `~/app/simian/simian.jar` (Simian 4.2.1, verified with `-version` and a `-language=java` run), and the path is corrected

## 2026-11-18

### Stricter Markdown Layout Rule: One Logical Block Per Line

- **Rule rewrite**: `rules/interaction.rules.md` replaces the former no-column-wrapping bullet with "one paragraph, one list item, one blockquote occupies one logical line", explicitly making one-sentence-per-line a violation, and adds parity for Chinese and English, no reflowing of code blocks and tables, a blank line before tables, and explicit breaks limited to signature/metadata areas
- **Criterion change**: detection now keys on "a second consecutive text line inside the same logical block" instead of "the previous line lacks closing punctuation". The punctuation test was decidable but bypassable: splitting one sentence per line passed it, so the criterion must sit on the logical block. The author still owns the grouping decision; the script only enforces one block per line
- **New checker**: `bin/check-md-wrap.sh` reports WRAP (in-block line break) and TABLE (missing blank line before a table), checks the change set by default, supports `--all`, skips symlinks so external skill repositories are never rewritten, and exits 0/1/2
- **markdownlint disabled**: `.markdownlint.json` is removed and the repository no longer validates against width-based checks such as MD013; the rule verification command in `docs/code-review-framework.md` now calls the new script
- **Legacy normalization**: first the 160 wrapped continuation lines in `CHANGELOG.md`, `CHANGELOG_en.md`, `README.md`, and `README_en.md`, then the remaining 179 spots across 51 files in one pass — prose continuations joined into the previous line, label pairs separated by a blank line, parallel items inside blockquotes separated by a bare `>` line — bringing `--all` to zero. Excluding the 13 bare-quote separator lines added, non-whitespace character counts are identical to before, with no Chinese/ASCII gluing

## 2026-11-17

### MR-JAR Chapter Added to AGENTS.java.md

- Documents the multi-release jar source layout: `src/main/java` holds only JDK-version-neutral code, `java8` compiles into the jar root, and `java{N}` compiles into `META-INF/versions/{N}`; MR-JAR has no `versions/8`
- Fixes the Maven wiring: `build-helper-maven-plugin:add-source` for `src/main/java8`, a dedicated compiler execution with `compileSourceRoots` override for versioned sources, a JDK-range activated profile, and `Multi-Release: true`
- Distills seven hard constraints: base classes cannot be built with `--release 8` when using Unsafe, versioned classes only apply when loaded from the jar, same name and signature plus no old-JDK API in versioned code, a single backend switch shared by access and bridge layers, restricted methods need native-access, bridge hot paths rely on constant folding and must avoid `layout.varHandle()`, and codegen must not emit version-specific instructions
- Adds an acceptance checklist: JDK8 clean test, jar structure verification, probes on both JDKs, benchmark comparison, and complete source jars

### Static Analysis Skills Merged by Capability (5 → 2)

- **Merge criterion**: skills are split along *capability*, not language prefix. Same-language, same-capability analyzers that differ only by engine are true duplicates, so they become router-style skills (`SKILL.md` selection plus on-demand `references/`); any skill beyond 300 lines must be layered
- **`java-static-analysis`**: merges `java-check-pmd` and `java-check-spotbugs`, adds `references/combined-workflow.md` for chained runs and de-duplication, unifies three-level severity (PMD priority 1-2 / SpotBugs high → P0), and prefixes templates with `pmd-` / `spotbugs-`
- **`cpp-static-analysis`**: merges `cpp-check`, `cpp-clang-tidy`, and `cpp-tscancode`, adds an engine comparison table and a triage-then-refine strategy, and requires reports to flag the missing-`compile_commands.json` false positive risk
- **Not merged**: `rust-clippy` (static analysis) vs `rust-flamegraph` (CPU sampling) are unrelated capabilities; `java-asprof` and `jmh-bench` cover runtime sampling versus microbenchmarks. Merging by language prefix would blur descriptions and degrade triggering
- **Index sync**: the skill tables in `AGENTS.md`, `README.md`, and `README_en.md` shrink from 5 rows to 2, taking the skill entry count from 42 to 39

## 2026-11-13

### sync-repo-docs Chains into merge-agents-md

- **New chained step in the workflow**: `skills/sync-repo-docs/SKILL.md` now runs `merge-agents-md` as step 5 after cross-links are completed, synchronizing `AGENTS.md`; the former "output change list" step moves to step 6 and the list must include the AGENTS.md merge result
- **New "Chaining into AGENTS.md" section**: defines the template reference anchor, language resolution order (user-specified > extension inference > ask the user), inherits the merge hard gate of the called skill (project facts first, incremental merge without full overwrite), and specifies skip conditions plus recording requirements
- **Conflict handling and checklist**: adds rules for asking the user and skipping when `AGENTS.md` is missing and the language cannot be determined; the checklist gains an item confirming the AGENTS.md merge or the skip reason
- **Index sync**: the skill tables in `README.md` and `README_en.md` update the `sync-repo-docs` description

## 2026-11-11

### gdb-heap-analysis: Large-Core Forensics and Mmap Accounting

- **Mmap accounting (Step 4.5)**: `IS_MMAPPED` allocations sit outside the arena chain and are not counted in `system_mem`, so they were previously a blind spot. New `scripts/mmap_scan.c` parses `PT_LOAD` and `NT_FILE` and reports file/anonymous mapping counts, anonymous size buckets, suspected `IS_MMAPPED` chunks, and large non-chunk ANON mappings; `min_size` defaults to 128KB
- **Large-core direct scanning (Step 6)**: `references/large-core-chunk-scan.md` documents file-level scanning for cores over 4GB or with millions of chunks, covering the `p_offset` vs `p_vaddr` mismatch, chunk-chain traversal, size-fingerprint bucketing, content clustering, reachability judgement, and zero-page/RSS comparison
- **New scripts**: `heap_scan.c` (arena chain statistics with last-chunk bounds protection, `bad>0` warnings, and `memcpy` unaligned reads), `scan_zero_pages.c` (zero-page statistics), `arena_walk.py` (arena traversal by glibc version)
- **Cross-architecture page size fix**: page size is now read from the core's `NT_AUXV` (`AT_PAGESZ`) instead of the host `sysconf`; this fixes wrong page counts and MiB totals when an x86 host analyses an aarch64 core with 64KB pages
- **Portability and scope**: corrected glibc 2.28 aarch64 offsets (`top=0x60`, `next=0x870`, `system_mem=0x888`); added `references/scope-and-limits.md` defining visibility across glibc ptmalloc, non-glibc allocators, JVM heap/Metaspace, and Netty allocation paths; added `templates/leak-profile-output.md`
- **Sanitization**: removed project-specific traits from the skill (product names, core file names, concrete addresses, business fields, measured numbers) in favour of placeholders; deleted the unused `agents/openai.yaml`

### Skill Origin Correction and Documentation Sync

- **Self-maintained skill labeling**: the `SKILL.md` files of `memrec` and `multype2txt` are symbolic links to repositories maintained independently by the author; `AGENTS.md` previously labeled them as "local"
  - `AGENTS.md` adds an `External (self-maintained)` origin category and lists the GitHub / Gitee URLs of both skills
  - The "Origins of Skills" sections of `README.md` and `README_en.md` are split into four forms: maintained in this repository, symlinked to self-maintained repositories, symlinked to third-party repositories, and local-only; a "Self-maintained Skill Repositories" table is added
  - `semble-search` is still classified as locally maintained and unpublished
- **Index completion**: `AGENTS.md`, `README.md`, and `README_en.md` now list `java-quality-loop`, and the `gdb-heap-analysis` description now covers IS_MMAPPED/mmap accounting and large-core scanning
- **Documentation sync**: reviewed the naming and cross-links of the three document types per the `sync-repo-docs` plan; the existing decision to omit MANUAL stands; changes between 2026-11-05 and 2026-11-11 that were missing from the changelog are recorded here

## 2026-11-10

### Interaction Rule Addition

- **No access to `~/.ssh`**: `rules/interaction.rules.md` now states that agents must not access the `~/.ssh` directory

## 2026-11-09

### New java-quality-loop Skill

- **New `java-quality-loop`**: an execution-oriented loop SOP for multi-module Maven/Gradle Java projects; each round runs `Scan → Rank → Select → Baseline → Refactor → Verify → Review → Commit → Record`, with rollback and verification as hard requirements
- **Governance boundary**: states explicitly that the skill is a continuous pressure-relief stage and cannot replace testing, CI gates, architecture governance, observability, or security governance; success means continuously reducing decay increment, not driving duplication or complexity to zero
- **Refactoring references and scripts**: adds duplication, complexity, and structural-dispatch refactoring guides plus three scanners (`dup_clusters.py`, `pattern_scan.py`, `complexity_scan.py`), with backlog, round-report, metrics, decision-record, cycle-summary, state.json, and loop-config.yaml templates
- **`code-review` structure lens**: adds `templates/structure-lens.md` so structural dispatch, similar paradigms, and complexity signals become review viewpoints

## 2026-11-06

### Interaction Language Rules Scoped by Output Type

- **Rules scoped per output type**: LLM interaction and output use Simplified Chinese without Emoji; formal documents use Chinese unless English is explicitly requested; git commits use English with Chinese when necessary
- **Thinking-language clause removed**: the language of hidden reasoning cannot be enforced or verified, so the clause only added noise
- **Synchronized locations**: the inline copy in `AGENTS.md` and the commit examples of `code-detect-problem`, `long-term-task`, and `merge-agents-md` now follow the clarified rule

## 2026-11-05

### requirement-collect: Root Requirements First

- **Root requirements first (mandatory)**: technical implementation is a reference implementation, not the requirement itself; each requirement states the root requirement, then the reference implementation, then the code evidence, and "the system does X" may not replace "the system must guarantee Y"
- **Templates and checklist**: the module, business-rule, and global-requirement templates now explain root requirements and reference implementations, and the completeness checklist gains a "root requirement" output
- **Neutral wording**: industry-specific terms in templates (such as price source, quote, pricing) were replaced with neutral wording

### Interaction Rule: Maximum Nesting Depth

- **Maximum nesting depth**: from the start of a line, code reaching the equivalent of 6 tabs must be optimized or refactored, and nesting may not deepen further

## 2026-11-04

### Skill Boundary Alignment

- **Clear division between `lets-loop` and `long-term-task`**: the former designs loop systems (L1-L4 model, loop patterns, configuration templates), while the latter defines the execution protocol for a single long task (clarification, plan confirmation, continuous execution, completion summary)
  - `lets-loop` gained a "Scope: framework design vs task execution" section with a scenario routing table, and designates patterns 4 (Reflexion) and 7 (plan → execute → replan) for use during execution
  - `long-term-task` gained a "Relationship with lets-loop" section defining the boundary and how patterns are borrowed, without changing the HARD-GATE, plan confirmation gate, or TODO recording requirements
  - Both skill `description` fields now cross-reference each other so skill routing can distinguish their triggers
- **Index synchronization**: skill table descriptions in `AGENTS.md`, `README.md`, and `README_en.md` updated to the boundary-aware wording
- **Wrong reference fixes**: removed the incorrect `lets-loop` row from the "Integration with other skills" table in `skills/code-review/SKILL.md`; the AI-generated-code performance pitfall in `lang-spec/review.java.md` no longer points to `lets-loop` and now states the review requirement inline

## 2026-10-26

### Documentation Bilingualization

- **New English documents**: `README_en.md` and `CHANGELOG_en.md`, semantically consistent with the Chinese versions
- **Cross-links completed**: `README.md` / `README_en.md` link to each other, `CHANGELOG.md` / `CHANGELOG_en.md` link to each other, and each bilingual README references the CHANGELOG in its own language
- **MANUAL decision**: this repository does not provide `MANUAL.md`; usage guidance is carried by `README.md` and the skill documents under `skills/`

### Skill and Specification Consolidation

- **Skill merges**: removed `java-compile` and `java-gen-unittest`
  - The compile commands of `java-compile` moved into `lang-spec/ci.java.md`; environment verification remains the responsibility of `java-env`
  - The test-writing workflow of `java-gen-unittest` moved into the "Test Writing Workflow" of `java-coverage`, so the coverage skill now covers both generation and measurement
  - `README.md`, `AGENTS.md`, `skills/code-part-modification`, and `skills/lets-loop/templates` updated accordingly
- **java-coverage fixes**: removed delegation to the non-existent `131-java-testing-unit-testing` and `spring-boot-test`, inlining the test guidance instead; added a "Scope" section clarifying its role in the fixed-file workflow; unified `mvn test` as `mvnd test`
- **AST rule deduplication**: `code-review` no longer maintains concrete rules and now points to `ast-grep-block` and `sql-extract`; five commonly used rules moved to section 11 of `ast-grep-block/templates/recipes.md`
- **Skill origin labels**: the skill table in `AGENTS.md` gained a "Source" column distinguishing this repository, locally untracked, and external symlinked skills
- **Template deduplication**: the local Java tool table moved from `AGENTS.java.md` into `java-env`, leaving only a pointer in the template; the rarely used `jitwatch-ui` was removed from `java-env`
- **Python review rules**: merged the overlapping "Code Quality Review Rules" and "Code Quality and Bad Smells" in `review.python.md`, with the bad smells table kept as section 3 (1.3.0 -> 1.3.1)
- **README correction**: `sync-repo-doc` corrected to `sync-repo-docs`
- **spec.java.md split assessment**: not splitting for now. Although the concurrency chapter is long, splitting would require synchronizing `review.java.md`, `AGENTS.java.md`, and all referenced anchors; the benefit is lower than the risk of broken links. Reassess when on-demand loading becomes a requirement

## 2026-10-23

### Prohibit Multiple Variable Declarations on a Single Line Across All Languages

- **Eight language coding standards**: added a high-priority "Variable Declarations" rule prohibiting multiple declarations on one line
  - Declaring several variables with commas in one statement is forbidden; each variable must occupy its own line
  - Mixed pointer and plain variable declarations (`int* p, q;`) must be split to avoid misreading
  - Multiple loop variables in a `for` loop must be split or initialized in advance
  - Pattern destructuring (Rust tuple destructuring, Kotlin destructuring declarations, Python tuple unpacking) is a single-assignment pattern match and is not treated as a multi-variable declaration
  - Affected files: `lang-spec/spec.js.md`, `spec.cpp.md`, `spec.ansi_c.md`, `spec.rust.md`, `spec.java.md`, `spec.shell.md`, `spec.kotlin.md`, `spec.python.md`
- **Code review framework**: the code quality rules in `skills/code-review/SKILL.md` gained a variable declaration check marked as high priority and applicable to all languages
- **Review rules**: the "Must Fix (High Priority)" lists in `review.java.md`, `review.cpp.md`, `review.ansi_c.md`, and `review.kotlin.md` gained the same single-line declaration check

## 2026-10-21

### Fan-in and Fan-out Design Rules Added to the Java Coding Standard

- **Java coding standard**: added a "Fan-in and Fan-out" subsection under "Design Patterns" (version 1.3.0 -> 1.4.0)
  - Core principle: abstraction follows fan-in, constraints follow fan-out; abstraction benefit is approximately `fan-in × change frequency`
  - Modules are split by reason for change, not by functional relatedness or technical layering
  - Business data must not directly control flow; split into a decision-rule interface, a rule-parameter data interface, and a route strategy
  - Behavioral interfaces return immutable decision objects and distinguish success/business rejection/system failure/unknown result; data interfaces are typed and distinguish missing/empty/zero states
  - Unit test boundaries equal interface boundaries; "at which stage does a change explode" is the inverse indicator for design trade-offs; hot paths eliminate hard branching on business data
- **Interface design correction**: "interface fan-out should not be limited" corrected to "interface fan-in should not be limited, while an interface's own fan-out must be controlled", removing the contradiction with the fan-in/fan-out principle
- **File size limit alignment**: the Java single-file line limit changed from "recommended not to exceed 2000 lines" to "split above 500 lines, must split above 1000 lines", consistent with `skills/code-review/SKILL.md`
- Source: memrec design preference record (2026-10-21, module design principles / fan-in and fan-out)

## 2026-10-16

### Computation and Branching Rules Added to Language Specifications

- **Java / C++ / ANSI C / Rust coding standards**: added a "Computation and Branching" chapter
  - Precompute where possible: perform computations that can be determined in advance at program, class, or module initialization to reduce runtime work
  - Loop-invariant expressions: expressions whose result is unchanged across iterations should be hoisted out of the loop and computed once
  - Whole-loop invariants: values that stay constant throughout the loop should be moved outside the loop rather than computed inside
  - Branches should read positively (affirmatively) rather than negatively; negated conditions increase reading difficulty
  - Affected files: `lang-spec/spec.java.md`, `spec.cpp.md`, `spec.ansi_c.md`, `spec.rust.md` (version 1.2.0 -> 1.3.0)

## 2026-10-12

### New Design Specification Skill

- **sync-dev-spec skill**: distills the descriptive output of code-deconstruct into normative development specifications
  - Checks the completeness of deconstruction artifacts first; runs code-deconstruct when artifacts are missing or shallow
  - Each rule has five fields: identifier (DS-{seq}), constraint, rationale, evidence, and scope
  - Inconsistencies, open questions, and gaps are escalated to the user for a decision rather than applying generic best practices absent from the code
  - The complete specification is written to `docs/dev-spec/design-charter.md`; constraint entries go into the `## 设计规约` section of the project's `AGENTS.md`; can be rerun for incremental synchronization
  - Location: `skills/sync-dev-spec/SKILL.md`, templates `templates/design-charter.md`, `templates/agents-section.md`
- Commits:
  - Commit: `41f7da3` feat: add sync-dev-spec skill turning deconstruct outputs into design charter
- Background: dev-balance (a seven-dimension questionnaire baseline, tag `20261012_dropped_dev-balance`) was retired because a fixed option menu cannot cover project diversity; replaced by deriving specifications from code facts

## 2026-10-08

### New Document Synchronization Skill

- **sync-repo-doc skill**: synchronizes repository documents based on git commits (`skills/sync-repo-docs/SKILL.md`)
  - File naming: all caps; Chinese versions without a suffix and English versions ending with `_en`
  - Three document pairs: README.md/README_en.md, CHANGELOG.md/CHANGELOG_en.md, MANUAL.md/MANUAL_en.md
  - Each pair cross-links, and each README references the CHANGELOG/MANUAL in its own language
  - Missing README/CHANGELOG are added automatically; adding MANUAL and expanding to bilingual requires user confirmation
- Commits:
  - Commit: `b2c16be` doc: new skill sync-repo-docs
  - Commit: `62bc591` doc: update skill sync-repo-docs
  - Commit: `0511a60` doc: update skill sync-repo-docs

### Document Synchronization

- **`sync-repo-doc` added to the skill tables in README.md and AGENTS.md** (Engineering and Memory category)
- **CHANGELOG.md and README.md cross-links completed**: added a back-to-README link at the top of CHANGELOG

## 2026-10-03

### Documentation Refresh

- **README.md / AGENTS.md skill tables refreshed**: filled in skill entries missing from the documents and clarified skill directory forms
  - Added `multype2txt` to the Document and Diagram Generation category
  - Added `semble-search` and `vbox-test-env` to the Engineering and Memory category
  - Added the `ci.{lang}.md` row to the language specification file structure in AGENTS.md
  - Extended the Extensions and Plugins chapter of README.md to describe the three origins of skills under `skills/` (maintained here, symlinked to external repositories, maintained locally without version control)
- **CHANGELOG.md completed**: added changes from 2026-08-12 through 2026-10-03

### New Test Environment Skill

- **vbox-test-env skill**: a VirtualBox three-machine test environment for cluster/distributed system testing
  - Provides three virtual machines, debian001/002/003, all configured with mutual trust and sudo privileges
  - Location: `skills/vbox-test-env/SKILL.md`
- Commits:
  - Commit: `3bd8047` doc: new skill vbox-test-env
  - Commit: `6f35975` doc: update skill vbox-test-env
  - Commit: `b647229` doc: update skill vbox-test-env

## 2026-09-27

### New Document Conversion Skill

- **multype2txt skill**: converts Office/PDF documents to plain text with local binaries at zero token cost
  - Supports doc/docx/ppt/pptx/xls/xlsx/pdf
  - Location: `skills/multype2txt/SKILL.md`

### Skill Placement Adjustments

- **memrec skill localized**: removed from git tracking and maintained by local/external sources instead
  - The corresponding directory is ignored in `skills/.gitignore`
- Commit: `d8340c9` chore: new skill

## 2026-09-24

### Interaction Rules Enhanced: Specialized Code Retrieval Guidance

- Added three retrieval guidance sections to `agent-template/interaction.rules.md`
  - **CodeGraph**: project knowledge graph, preferred for understanding and locating code
  - **Semble**: semantic code retrieval
  - **zvec-grep**: workspace hybrid retrieval (vector + lexical)
- Commit: `deffe89` doc: add codegraph/semble/zvec-grep guide

## 2026-09-18 ~ 2026-09-26

### Interaction Rule Revisions

- `agent-template/interaction.rules.md` revised multiple times (interaction conventions and tool guidance)
- Commits: `4f277b7`, `2d3e939`, `82efe64`

## 2026-09-16

### Documentation Cleanup

- **AGENTS.md and README.md skill documentation cleanup**: unified skill list categories and descriptions
  - Commit: `ad9d5fe` docs: reorganize AGENTS.md and README skill documentation

### Ignore Rules and External Extensions

- **Ignore rules split**: `skills/.gitignore`, `pi-extensions/.gitignore`, and `dsh-plugins/.gitignore` maintained separately
  - Commit: `00fd1c0` chore: ignore
- **memrec externalized**: removed the inline `pi-extensions/memrec.ts` and pulled in the external implementation via symbolic link
  - Commit: `e5edf30` chore: remove

## 2026-09-01

### jmh-bench Generalized

- Removed the jbpe project-specific example and switched to a generic execution approach
- Commits: `cd57240`, `777fcd7`, `8f14e59`

## 2026-08-31

### Java Environment Skill and Template

- Streamlined the `java-env` skill documentation and supplemented the content of the `AGENTS.java.md` template
- Commits: `c1abad3`, `5d0ae90`, `12e926e`, `12ef55b`

## 2026-08-28 ~ 2026-08-29

### memrec Skill Documentation Update

- Updated `skills/memrec/SKILL.md`
- Commits: `50c0bf7`, `95556d7`

## 2026-08-27

### Paths and Interaction Rules

- **Hard-coded paths removed**: `cpp-tscancode`, `java-asprof`, `java-check-pmd`, `java-check-spotbugs`, `java-env`, and other skills now use environment variables consistently
  - Commit: `fa828a2` doc: remove hard-code path
- Updated `agent-template/interaction.rules.md`
  - Commit: `2818386` doc: update interaction

## 2026-08-26

### Skill Templates

- Removed the plan document and added a Shell skill template
- Commit: `6e3f625` doc: remove plan; add skill template: shell

## 2026-08-20

### pi Extension

- **New pi extension**: `pi-extensions/memrec.ts`
- Commit: `2c6eec9` feat: pi extension, memrec

## 2026-08-12 ~ 2026-08-13

### Kotlin Support Added

- **Language specifications**: `lang-spec/spec.kotlin.md`, `review.kotlin.md`, `ci.kotlin.md`
- **Agent template**: `agent-template/AGENTS.kotlin.md`
- **Skill adaptation**: Kotlin added to `code-review` and `merge-agents-md`
- **Startup scripts**: `bin/common.sh` supports the kotlin language argument
- Commit: `16fea28` feat: add kotlin language spec, review rules and AGENTS template

### pi Quick-Start Scripts

- **New scripts**: `bin/pc` (start pi), `bin/updpiid` (update the pi session ID)
- Commit: `b58b22b` feat: add pi quick-start scripts (pc, updpiid)

### Specification Revisions

- Added entries to `lang-spec/spec.kotlin.md`
- Commit: `746f1a7` doc: update lang spec

## 2026-07-30

### Documentation Refresh

- **README.md refreshed**: reorganized the skill list and added several skill categories
  - Added the `code-part-modification` skill to the core skills
  - Added the `sql-extract` skill: SQL extraction
  - Added the `memrec` skill: AI memory persistence
  - Added the `gdb-heap-analysis` skill to the performance analysis category
  - Added the `rust-flamegraph` skill to the performance analysis category
  - Added the `java-coverage` skill to the Java development tools category
  - Added the `cpp-clang-tidy` skill to the static analysis category
  - Added the `ast-grep-block` skill to the static analysis category
  - Adjusted the skill category structure: static analysis tools and performance analysis tools became independent categories

- **AGENTS.md refreshed**: synchronized the skill list

### Skill Completeness Fill-In

This refresh added the following skills that existed but were missing from the documentation:

- `code-part-modification` (added 2026-07-12, missing from documentation)
- `gdb-heap-analysis` (long-standing, missing from documentation)
- `java-coverage` (long-standing, missing from documentation)
- `rust-flamegraph` (long-standing, missing from documentation)
- `sql-extract` (long-standing, missing from documentation)
- `cpp-clang-tidy` (long-standing, missing from documentation)
- `memrec` (long-standing, missing from documentation)
- `ast-grep-block` (long-standing, missing from documentation)

## 2026-07-12

### New Local Code Modification Skill

- **code-part-modification skill**: local code modification with minimal changes
  - Core principles: avoid butterfly effects, support standalone test verification and full related checks
  - Location: `skills/code-part-modification/SKILL.md`

### Commits

- Commit: `cab4697` feat: add code-part-modification skill for minimal code modification

## 2026-07-10

### New Static Analysis Skills

- **cpp-check skill**: Cppcheck static analysis for C/C++ defects, undefined behavior, and security vulnerabilities
  - Location: `skills/cpp-check/SKILL.md`
- **cpp-tscancode skill**: TscanCode (Tencent open source) C/C++ code checker
  - Location: `skills/cpp-tscancode/SKILL.md`
- **shell-check skill**: ShellCheck static analysis for shell script syntax errors and potential defects
  - Location: `skills/shell-check/SKILL.md`

### New Qualitative Assessment Skill

- **qualitative-assessment skill**: summarizes system properties across design, development, operations, and non-functional dimensions based on full analysis output
  - Location: `skills/qualitative-assessment/SKILL.md`
- **full-analysis skill enhanced**: added a qualitative assessment stage at the end of the full analysis pipeline
  - Pipeline: design deconstruction -> code review -> duplication detection -> problem detection -> qualitative assessment

### code-deconstruct Skill Enhanced

- Added a network estimation workflow to support analysis at the network level

### Script System Improvements

- **No-argument startup logic improved**: refined how the oc/cdbd/clc scripts start without arguments
  - Shows detailed help when there is neither a session ID nor an AGENTS.md
- **Financial quote system classification corrected**: clarified the financial quote system classification in qualitative assessment

### Commits

- Commit: `a530ae6` feat: add cpp-check and cpp-tscancode skills
- Commit: `20a4791` feat: add shell-check skill for shell script static analysis
- Commit: `39ccfda` feat(analysis): add qualitative-assessment skill and enhance full-analysis
- Commit: `f3bc9fd` feat: add network estimation workflow to code-deconstruct skill
- Commit: `1001687` fix: improve no-argument startup logic of AI tool scripts
- Commit: `c4adc53` fix(assessment): clarify financial quote system classification

## 2026-07-09

### code-review Skill Modularization

- **Modular framework**: refactored code-review into a layered architecture of a generic review framework plus language-specific rules
  - Generic framework: `skills/code-review/SKILL.md` + `docs/code-review-framework.md`
  - Language rules: `lang-spec/spec.{lang}.md` loaded on demand
- **Content deconstruction completed**: finished decomposing code-review skill content into the modular architecture
- **Code example simplification**: trimmed code examples in the code-review skill

### Enterprise-Level Java Code Review Rules

- **Enterprise rules restored**: restored enterprise-level Java code review rules from backup
- **Java thread creation and management standard**: added enterprise-level rules for creating and managing threads
  - Covers thread creation methods, management strategies, and risk prevention

### Security Review Rules Enhanced

- **Clock rollback attack detection**: added clock rollback attack detection rules for C++ and ANSI C
- **Infinite loop review standard**: enhanced infinite loop review, emphasizing the problems of ungraceful exit

### Path Reference Unification

- **Environment variable replaces hard-coded paths**: unified all path references by replacing hard-coded paths with the `${AI_SPEC_ROOT}` environment variable

### New Java Static Analysis Skills

- **java-check-spotbugs skill**: SpotBugs static analysis skill with Find Security Bugs and fb-contrib plugin integration
  - Detection scope: code defects, security vulnerabilities, performance issues
  - Tool version: SpotBugs 4.7.3 (supports up to Java 17)
  - Location: `skills/java-check-spotbugs/SKILL.md`

- **java-check-pmd skill**: PMD code quality analysis skill
  - Detection scope: coding standards, code smells, complexity analysis, security vulnerabilities
  - Tool version: PMD 6.19.0 (supports Java 25)
  - Location: `skills/java-check-pmd/SKILL.md`

### Tool Verification Results

- **PMD verified**: the tool works and correctly detected issues such as empty catch blocks and unused variables
- **SpotBugs version compatibility**: SpotBugs 4.7.3 does not support Java 25 due to ASM version limits and requires Java 17 or earlier
- **Skill documentation updated**: added version compatibility notes and solutions to the SpotBugs skill

### Skill List Updates

- Added the two new skills to the Java development tools section of README.md
- Updated skill descriptions and applicable scenarios

### Commits

- Commit: `a3cfa32` refactor: unify path references using environment variables instead of hard-coded paths
- Commit: `1bcce76` feat: enhance infinite loop review rules, emphasizing ungraceful exit
- Commit: `d733948` refactor: simplify code examples in the code-review skill
- Commit: `0ec5e64` feat: refactor code-review skill to modular framework
- Commit: `069c4ee` feat: add enterprise-level Java code review rules from backup
- Commit: `6cc8b1e` feat: add clock rollback attack detection for C++ and ANSI C
- Commit: `2503f25` feat: complete code-review skill content decomposition to modular architecture
- Commit: `9281533` feat: add Java thread creation and management standard (enterprise requirements)
- Commit: `a193e16` feat: add java-check-spotbugs and java-check-pmd skills

## 2025-07-07

### New Features

- **Shell support added**: language specifications and agent templates for Shell/Bash projects
- **Script system refactored**: symbolic link deployment and environment-variable-driven architecture
- **Architecture optimization**: shared functions centralized in `common.sh`, each script validates the environment variable independently

### Technical Improvements

- **Path reference unification**: replaced all hard-coded `/disk2/helly_data/code/markdown/self-ai-spec` paths with the `${AI_SPEC_ROOT}` environment variable
- **Script error handling**: fixed friendly messages in the `oc`/`cdbd`/`clc` scripts when there are no arguments and no session ID
- **Documentation standards**: separated change history from README.md into CHANGELOG.md
- **Security awareness**: added an AI tool script testing safety reminder to AGENTS.md

### Skill Updates

- **Java coding standard**: refined ForkJoinPool usage rules and added a chapter on task queuing and delay risks
- **AI tool testing reminder**: recorded in memrec to avoid running interactive tool scripts directly during tests

## 2025-07-06

### Major code-review Skill Update

- **Sensitive data review generalized**: sensitive data review is explicitly a mandatory item for all languages (not specific to C/C++)
- **Security review expanded**: added the following review points:
  - Sensitive information leakage
  - Sensitive data residue in memory
  - Sensitive field output
  - Secure logging
- **Special check renamed**: special check 6 renamed to "Sensitive Field Output Review (all languages)"
- **Multi-language examples**: provided code examples of sensitive information leakage in Java/Python/JavaScript

### New Language Specifications

- **Shell/Bash specifications**: `spec.shell.md` and `ci.shell.md` language specifications
- **Shell agent template**: `AGENTS.shell.md` agent configuration file

## 2025-07-05

### Script System Refactor

- **Environment-variable driven**: all scripts use the `AI_SPEC_ROOT` environment variable to locate resources
- **Symbolic link support**: scripts can be symlinked to any directory (for example `~/bin/`)
- **Session management**: optimized session ID saving and resume logic
- **Error handling**: improved error messages when the environment variable is missing

### New Skill

- **merge-agents-md**: a general AGENTS.md merge skill supporting multiple programming language templates

## Architecture Evolution

### Path Reference Pattern Evolution

- **Original pattern**: hard-coded absolute paths → inflexible, the repository cannot be moved
- **Current pattern**: the `${AI_SPEC_ROOT}` environment variable → flexible deployment with symbolic link support
- **Example**:

  ```
  old: Read /disk2/helly_data/code/markdown/self-ai-spec/lang-spec/spec.java.md
  new: Read ${AI_SPEC_ROOT}/lang-spec/spec.java.md
  ```

### Script Architecture Optimization

- **Shared functions extracted**: `common.sh` holds the core session management logic
- **Independent validation**: each script validates the `AI_SPEC_ROOT` environment variable independently
- **Friendly error messages**: detailed help is shown when there are no arguments and no session ID

## Technical Notes

### Important Technical Decisions

1. **Path reference standardization**: all resource file references use the `${AI_SPEC_ROOT}` prefix
2. **Mandatory environment variable**: `AI_SPEC_ROOT` is required for scripts to run
3. **Symbolic link first**: deploying to the user bin directory via symbolic links is recommended
4. **Session isolation**: opencode, codebuddy, and claudecode each manage their own session state

### Security Reminders

- **Script testing caution**: avoid running the `oc`, `cdbd`, `clc`, and `qcc` scripts directly during tests
- **Interactive tool risk**: these scripts start interactive AI tools that take over the terminal and are hard to exit
- **Safe testing approach**: prefer `bash -n` syntax checks, or test through environment variables and redirection
