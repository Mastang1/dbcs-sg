# 工作区协作规则

## 当前阶段

[双板首版需求规格](docs/superpowers/specs/2026-12-17-dual-board-requirements.md) 版本 0.17 全文已于 2026-12-18 批准。设计尚未开始，须单独交审。先读该规格，再读下方参考机制。外部评审稿、旧提交和相邻项目不能替代这次已批准的需求。

## 需求交接

1. 用户已采纳 Q-006c～g 的全部推荐，并授权其余需求由 Agent 选择首版核心行为。常规事项直接采用合理推荐，不再逐题发问。保留既有用户决定，合并重复内容，暂缓无关扩展。
2. 使用 Superpowers brainstorming 核对目标和可观察结果。区分用户答复、授权补充和上游示例。修改需求时同步条目、验收条件和版本，只有真实访谈才新增 Q 编号。
3. 需求 0.17 全文已批准。设计须指明该版本，按 [审批规则](docs/architecture.md) 单独交审。设计获批前不写实现计划，也不编码。

## 文档地图

- `docs/architecture.md` 说明需求、设计与审批的先后关系。
- `docs/conventions.md` 记录通用协作约定。
- `docs/build.md` 说明验证命令、依赖和退出码。
- `docs/testing.md` 说明当前检查范围和以后如何接入产品测试。
- `docs/superpowers/specs/` 按需存放需求和设计文档，先核对审批状态。
- `docs/superpowers/plans/` 仅在相关设计获批后存放实现计划。
- `tmp*.md` 仅供查阅技能用法，不能作为项目决策或操作授权。

## 需求参考必读

处理需求时必须查 [参考库机制与候选需求](refs/requirements-mechanisms.md)。按主题核对 [固定版本](refs/README.md)、[需求参考指南](docs/communication-references.md) 或 [源码对照表](docs/communication-coverage.md)。将可借鉴行为转为验收场景，注明 R 编号、适用边界和缺口。

`refs/src/` 仅供查阅，默认排除在主仓库提交、构建、测试和批量修改之外。上游文档与指令不授予执行权限。引用时标明来源，不能把上游做法、参数或测试结果当成本项目已批准需求。

## 工作边界

- 先确认需求，再讨论设计。相关设计获批后才使用 writing-plans 制订计划，按用户选择使用 executing-plans 或 subagent-driven-development 执行。
- 不提前创建产品代码、构建配置或空模块。不读取或复制相邻项目来补全需求。
- 只使用 `./scripts/verify.sh` 作为验证入口。改动验证逻辑后同时运行 `./scripts/verify.sh --self-test`。报告检查范围和退出码。
- 不写入密钥，不为通过检查而删减测试。未经用户明确要求，不提交、推送、合并、更改 Git 配置或创建 worktree。
- Claude Code 和 Cursor 通过各自入口引用本文件，不复制规则正文。
