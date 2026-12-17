# infer_link

两个 Linux 嵌入式板卡之间，用 ZeroMQ 做以太网命令传输和数据传输的 C++ 中间件。工作区目录名是 `0_zmq`，产品名是 infer_link。

技术栈：C++17、Linux、CMake、libzmq、GoogleTest。日常验证目标是 Linux x86_64。ARM64 为交叉编译，工具链待确认。底层参考仓库是 https://github.com/zeromq/zeromq4-x.git ；如何接入 libzmq 待确认。

## 当前阶段与下一次会话

2026-12-17，工程骨架已建立，产品需求尚未访谈。下次继续本项目时先读 `docs/architecture.md`，使用 Superpowers brainstorming 交互梳理需求。先请用户描述一个完整的板间业务场景，再根据回答逐项确认命令、数据、异常和可验收的结果。不要一次抛出全部技术选项。

先整理出用户可审阅的需求草稿，标明范围、验收条件和未决项。用户明确批准前不进入实现计划或产品开发。阶段变化时更新本节，后续会话从已有草稿和未决项接续。

## 快速开始

```bash
./scripts/verify.sh
```

这是唯一的构建、测试和验证入口。退出码 0 为通过，1 为失败，2 为结构通过但工具链未就绪。交叉编译见 `docs/build.md`。

## 架构

协议尚未确定。传输使用 libzmq。以后出现的 `zmq_*` 调用只能留在同一个传输边界内，边界的目录尚未确定。命令与数据的 socket、帧格式和序列化见 `docs/architecture.md` 的待确认清单，不得提前编造。

## 目录

- `docs/` — 架构约束、编码规范、测试规范、构建说明
- `cmake/toolchain-aarch64.cmake` — ARM64 工具链入口，编译器路径未写死
- `scripts/verify.sh` — 统一验证入口
- `CMakeLists.txt` — C++17 工程壳，尚无产品目标
- `.clang-format` — 格式化约束
- `tmp*.md` — 历史参考笔记，工程约定以本文件和 `docs/` 为准

产品源码在规格批准前不创建。

## 必须遵守

1. 先读本文件，再按文档地图打开相关文件。规格须标明审批状态。只有用户明确批准的 `approved` 版本可作为实现依据。审批和未决项管理见 `docs/architecture.md`。
2. 未确认的协议、地址、端口、序列化、版本、板卡和编译器保持待确认。规格自检发现歧义时先问用户，不得擅自写成事实。
3. 规格、架构和实现计划使用已安装的 Superpowers：brainstorming，然后 writing-plans。执行使用它的 subagent 或 executing-plans。不要另写 PLAN.md、任务板或自研编排。
4. 完成改动后运行 `./scripts/verify.sh`。这是 Superpowers 的测试命令。退出码不是 0 时，不得宣称产品验证已通过。退出码 2 表示工具链未就绪。
5. 未经用户明确要求，不执行 git commit、git push，也不要改 git 配置。Superpowers 技能里的提交、worktree、合并和推送先跳过；规格和计划仍写入工作区。
6. 语言标准固定 C++17。编码见 `docs/conventions.md`，测试见 `docs/testing.md`。
7. 以 zeromq4-x 为行为参考。未确认前，不要改用 libzmq master 的新 API。
8. 不添加与 `scripts/verify.sh` 平行的第二套验证入口，不复制相邻仓库的业务代码。

## 文档地图

- 架构约束与待确认项：`docs/architecture.md`
- 需求草稿及规格（先查状态）：`docs/superpowers/specs/`
- 实现计划：`docs/superpowers/plans/`
- 编码规范：`docs/conventions.md`
- 测试规范：`docs/testing.md`
- 构建、交叉编译、退出码：`docs/build.md`

## 常见任务

- 检查工程：`./scripts/verify.sh`。改动验证逻辑后还要运行 `./scripts/verify.sh --self-test`
- 判断某项技术是否已决定：读 `docs/architecture.md` 的待确认清单
- 编写规格和架构：Superpowers brainstorming，写入 `docs/superpowers/specs/`
- 写实现计划：Superpowers writing-plans，写入 `docs/superpowers/plans/`
- Grok Build、Cursor、Codex：规则就是本文件
- Claude Code：从 `CLAUDE.md` 进入，该文件只引用本文件

## 权限

可以修改工程文件并运行验证。提交和推送遵守上文第 5 条。禁止写入密钥、删除测试或把待确认项实现成既定协议。
