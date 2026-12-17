# infer_link Harness 文件说明

状态：2026-12-17。本文件说明当前仓库里每个 Harness 文件做什么。它不是工程契约。规则以 `AGENTS.md` 为准。

Harness 是给在本仓库工作的 Agent 用的环境：规定它看到什么、不能做什么、怎样判断自己做对了。模型负责推理。本仓库只放模型自己守不住、而且现在就需要的部分。规格、架构正文和实现计划交给已安装的 Superpowers，不在这里再做一套。

## 技能分层在本仓库的落地

| 技能层 | 参考 | 本仓库 |
| --- | --- | --- |
| 项目设置 | `01-project-setup.md` | `AGENTS.md`、`CLAUDE.md`、`.cursor/rules/project.mdc`、`docs/` |
| Context | `02-context-engineering.md` | `AGENTS.md` 只做路由；细节在 `docs/`。已批准的设计以后在 `docs/superpowers/specs/` |
| 约束 | `03-constraints.md` | `docs/architecture.md`、`docs/conventions.md`、`.clang-format`、`CMakeLists.txt` 的警告选项 |
| Eval | `05-eval-feedback.md` | `scripts/verify.sh`、`docs/testing.md`、`docs/build.md` |
| 多 Agent | `04-multi-agent.md` | 不自建。执行计划时用 Superpowers 的 subagent 或 executing-plans |
| 长任务 | `06-long-running.md` | 不自建 `progress.md`。计划在 `docs/superpowers/plans/`。执行草稿在 `.superpowers/`，已忽略 |
| 循环 | `08-loops.md` | 没有无人值守循环。没有单独的验证器之前不添加 |
| 记忆 | `09-memory.md` | 仓库内没有项目级记忆文件。跨会话事实写进 `docs/` 或 Superpowers 规格 |
| 诊断 | `07-diagnosis.md` | 没有固定文件。Agent 反复犯错时，补一条可检查的规则，而不是换模型 |

## 现有文件

### `AGENTS.md`

项目设置层的入口，也是 Context 层始终加载的路由。Grok Build、Cursor、Codex 以它为规则。里面有产品名、技术栈、验证命令、目录、八条必须遵守的规则，以及文档地图。

它不承载协议和模块设计。行数由 `scripts/verify.sh` 限制在 100 行以内，避免入口长到被跳读。

### `CLAUDE.md`

项目设置层给 Claude Code 的入口。内容只有对 `AGENTS.md` 的引用。Claude Code 用 `@AGENTS.md` 加载规则。这里不写第二份规则。

### `.cursor/rules/project.mdc`

项目设置层给 Cursor 的入口。`alwaysApply` 让 Cursor 始终回到根目录 `AGENTS.md`。这里不复制规则正文。

### `docs/architecture.md`

约束层，兼作 Context 层的未决清单。记录已经确认的边界：两块 Linux 板卡、以太网、命令与数据两类流量、libzmq、C++17、CMake，以及 `zmq_*` 必须集中在一个传输边界内。依赖方向是应用逻辑到传输边界，再到 libzmq。

待确认的协议、地址、版本、板卡和工具链留在这个清单里。已批准的架构正文不写在这里，而写在 Superpowers 规格中。某条待确认被规格决定后，从清单删除，并在已确认处加上规格路径。

### `docs/conventions.md`

约束层里格式化工具覆盖不了的编码规则：只使用 C++17、RAII、头文件约定、命名、命名空间 `infer_link`、注释写意图。异常还是错误码仍待确认，指向 `docs/architecture.md`。

### `.clang-format`

约束层的格式化配置。基于 Google 风格，行宽 100，标准 C++17。`docs/conventions.md` 不重复这些版式细节。

### `CMakeLists.txt`

约束层和构建壳。工程名 `infer_link`，标准固定为 C++17，并关闭编译器扩展。GCC 和 Clang 打开 `-Wall -Wextra -Wpedantic -Werror`。`enable_testing()` 让以后的 GoogleTest 能进入 CTest。

尚无产品目标。libzmq 和 GoogleTest 的获取方式未确认，所以这里不调用 `find_package`。

### `cmake/toolchain-aarch64.cmake`

约束层的交叉编译入口。系统名是 Linux，处理器是 aarch64。C 和 C++ 编译器只从 `INFER_LINK_AARCH64_CC`、`INFER_LINK_AARCH64_CXX` 读取。需要 sysroot 时读取 `INFER_LINK_AARCH64_SYSROOT`。未设置编译器时，配置失败。仓库里不写死发行版上的编译器路径。

### `docs/build.md`

Eval 层的构建说明。写明唯一命令 `./scripts/verify.sh`、它在 Linux x86_64 上实际调用的 CMake 命令、退出码 0、1、2 的含义，以及交叉编译要设置的环境变量。Windows 上退出码 2 是预期结果。

### `docs/testing.md`

Eval 层的测试规范。单元测试使用 GoogleTest，由 CTest 执行，接入时用 `gtest_discover_tests`。当前没有产品源文件，允许 0 个测试。一旦出现 C++ 源文件，至少要有 1 个 CTest 测试。

Superpowers 的基线检查、实现和收尾都运行 `./scripts/verify.sh`，不改跑 npm、pytest、cargo 或单独的 ctest。

### `scripts/verify.sh`

Eval 层的唯一验证入口，也是约束的执行点。它检查 `AGENTS.md`、`CLAUDE.md` 和上述文档与构建文件是否存在，检查 `AGENTS.md` 不超过 100 行，检查 CMake 把标准固定为 17。有 C++ 源文件时，要求 CTest 至少发现 1 个测试。

主机模式只在 Linux x86_64 上配置、编译并运行 CTest。`--cross` 在编译器环境变量已设置时做 ARM64 配置和编译。退出码：0 通过，1 结构或构建失败，2 结构通过但工具链未就绪。

### `.gitignore`

项目设置层的忽略规则。忽略生成目录 `build/`、Superpowers 执行草稿 `.superpowers/`、本地文件 `CLAUDE.local.md`，以及 CMake 用户预设和 `compile_commands.json`。已批准的规格和计划在 `docs/superpowers/` 下，不在忽略范围内。

### `tmp.md`

Harness 技能的提示词笔记，记录各层可以怎样调用。它不是 infer_link 的技术方案，也不是规则入口。

### `tmp_harness_readme.md`

本说明。读完可以知道每个文件属于哪一层。改规则时改 `AGENTS.md` 和对应的 `docs/` 文件，不把新规则只写在这里。

## 目录里还没有、以后由 Superpowers 创建的位置

这些路径现在不存在。预先建空目录没有信息量，所以没有创建。

| 路径 | 谁创建 | 作用 |
| --- | --- | --- |
| `docs/superpowers/specs/YYYY-MM-DD-<topic>-design.md` | Superpowers brainstorming | 用户批准后的规格和架构 |
| `docs/superpowers/plans/YYYY-MM-DD-<feature>.md` | Superpowers writing-plans | 可执行的实现计划 |
| `.superpowers/sdd/progress.md` | Superpowers 执行阶段 | 会话内进度草稿。已在 `.gitignore` 中忽略 |

产品源码和测试在对应规格获得批准之前不创建。

## 当前刻意没有的文件

技能允许这些文件，本仓库没有放，是因为对应的失败还没有发生，或者那一层已经由 Superpowers 承担。

- 没有 `PLAN.md`、`PROGRESS.md`、`features.json` 或自研任务板。计划和进度走 Superpowers。
- 没有第二份 `verify.ps1` 或另一套质量门。
- 没有项目级 `MEMORY.md`。重要决定写入 `docs/` 或规格。
- 没有无人值守循环的停止条件和轮数配置。
- 没有业务源文件、协议文档和空的分层目录。

## 阅读顺序

1. `AGENTS.md` 看规则和地图。
2. 改代码前看 `docs/architecture.md` 的待确认清单，以及 `docs/conventions.md`。
3. 生产规格时用 Superpowers brainstorming，写入 `docs/superpowers/specs/`。
4. 改完运行 `./scripts/verify.sh`。退出码 2 表示当前机器还不能做 Linux x86_64 编译验证。
