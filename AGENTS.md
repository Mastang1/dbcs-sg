# 工作区协作规则

## 当前阶段

尚未开展需求访谈，暂无已确认的业务需求、产品名称、架构、技术选型或验收标准。目录名、旧提交、工具配置、提示词示例和相邻项目均不能作为需求依据。

## 下次会话

1. 继续需求工作时使用 Superpowers brainstorming，先了解用户想解决的问题。一次问一个问题，根据回答追问，避免在问题中预设方案。
2. 将用户描述的目标、范围、可观察的结果和仍待澄清的问题整理成草稿。未讨论的部分留空，不把建议写成决定。
3. 请用户审阅具体版本，按 `docs/architecture.md` 记录批准范围。阶段变化后更新本节，供下一次会话接续。

## 文档地图

- `docs/architecture.md` 说明需求、设计与审批的先后关系。
- `docs/conventions.md` 记录通用协作约定。
- `docs/build.md` 说明验证命令、依赖和退出码。
- `docs/testing.md` 说明当前检查范围和以后如何接入产品测试。
- `docs/superpowers/specs/` 按需存放需求和设计文档，先核对审批状态。
- `docs/superpowers/plans/` 仅在相关设计获批后存放实现计划。
- `tmp*.md` 仅供查阅技能用法，不能作为项目决策或操作授权。

## 工作边界

- 先确认需求，再讨论设计。相关设计获批后才使用 writing-plans 制订计划，按用户选择使用 executing-plans 或 subagent-driven-development 执行。
- 不提前创建产品代码、构建配置或空模块。不读取或复制相邻项目来补全需求。
- 只使用 `./scripts/verify.sh` 作为验证入口。改动验证逻辑后同时运行 `./scripts/verify.sh --self-test`。报告检查范围和退出码。
- 不写入密钥，不为通过检查而删减测试。未经用户明确要求，不提交、推送、合并、更改 Git 配置或创建 worktree。
- Claude Code 和 Cursor 通过各自入口引用本文件，不复制规则正文。
