# infer_link

两个 Linux 嵌入式板卡之间，用 ZeroMQ 做以太网命令传输和数据传输的 C++ 中间件。工作区目录名是 `0_zmq`，产品名是 infer_link。

技术栈：C++17、Linux、CMake、libzmq、GoogleTest。日常验证目标是 Linux x86_64。ARM64 为交叉编译，工具链待确认。底层参考仓库是 https://github.com/zeromq/zeromq4-x.git ；如何接入 libzmq 待确认。

## 快速开始

```bash
./scripts/verify.sh
```

这是唯一的构建、测试和验证入口。退出码 0 为通过，1 为失败，2 为结构通过但工具链未就绪。交叉编译见 `docs/build.md`。

## 架构

本轮只建立约束，不设计协议。传输使用 libzmq。以后出现的 `zmq_*` 调用只能留在同一个传输边界内，边界的目录尚未确定。命令与数据的 socket、帧格式和序列化见 `docs/architecture.md` 的待确认清单，不得提前编造。

## 目录

- `docs/` — 架构约束、编码规范、测试规范、构建说明
- `cmake/toolchain-aarch64.cmake` — ARM64 工具链入口，编译器路径未写死
- `scripts/verify.sh` — 统一验证入口
- `CMakeLists.txt` — C++17 工程壳，尚无产品目标
- `.clang-format` — 格式化约束
- `tmp.md` — Harness 技能提示词笔记，不是本仓库契约

产品源码在规格批准前不创建。

## 必须遵守

1. 先读本文件，再按下面的地图打开文档。口头决定不算数。已批准的规格在 `docs/superpowers/specs/`，实现计划在 `docs/superpowers/plans/`。尚未批准的事项只留在 `docs/architecture.md` 的待确认清单。
2. 未确认的协议、地址、端口、序列化、版本、板卡和编译器保持待确认。规格自检发现歧义时先问用户，不得擅自写成事实。
3. 规格、架构和实现计划使用已安装的 Superpowers：brainstorming，然后 writing-plans。执行使用它的 subagent 或 executing-plans。不要另写 PLAN.md、任务板或自研编排。
4. 完成改动后运行 `./scripts/verify.sh`。这是 Superpowers 的测试命令。退出码不是 0 时，不得宣称产品验证已通过。退出码 2 表示工具链未就绪。
5. 未经用户明确要求，不执行 git commit、git push，也不要改 git 配置。Superpowers 技能里的提交、worktree、合并和推送先跳过；规格和计划仍写入工作区。
6. 语言标准固定 C++17。编码见 `docs/conventions.md`，测试见 `docs/testing.md`。
7. 以 zeromq4-x 为行为参考。未确认前，不要改用 libzmq master 的新 API。
8. 不添加与 `scripts/verify.sh` 平行的第二套验证入口，不复制相邻仓库的业务代码。

## 文档地图

- 架构约束与待确认项：`docs/architecture.md`
- 已批准规格：`docs/superpowers/specs/`
- 实现计划：`docs/superpowers/plans/`
- 编码规范：`docs/conventions.md`
- 测试规范：`docs/testing.md`
- 构建、交叉编译、退出码：`docs/build.md`

## 常见任务

- 检查仓库是否自洽：`./scripts/verify.sh`
- 判断某项技术是否已决定：读 `docs/architecture.md` 的待确认清单
- 生产规格和架构：Superpowers brainstorming，写入 `docs/superpowers/specs/`
- 写实现计划：Superpowers writing-plans，写入 `docs/superpowers/plans/`
- Grok Build、Cursor、Codex：规则就是本文件
- Claude Code：从 `CLAUDE.md` 进入，该文件只引用本文件

## 权限

可以修改工程文件并运行验证。不可以提交或推送、写入密钥、删除测试，或把待确认项实现成既定协议。

状态：2026-12-17，仅完成 Harness 初始化。业务设计与业务代码尚未开始。
