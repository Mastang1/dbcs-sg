# Superpowers

Superpowers 是一套给编码 Agent 的软件开发方法，由一组可组合的技能组成。它不实现业务功能。用下面这些提示词点名技能，Agent 才会去读对应 `SKILL.md` 并按里面的步骤做。

安装位置（本机 Grok）：`C:\Users\tangyp\.grok\installed-plugins\superpowers-5993746a\skills\`。上游说明见该目录的 `README.md`。

技能本身是强制流程，不是建议。用户在对话里的直接要求，以及本仓库 `AGENTS.md`，优先于技能默认动作。

## 怎么调用

在消息开头写技能名，后面写这次要它做的事。也可以在自然语言里点名 `superpowers:<技能名>`。

```text
/<技能名>
<这一次的具体任务>
```

多个技能同时相关时，先走流程技能，再走实现技能：

- 要做新功能 → 先 `brainstorming`，规格批准后再 `writing-plans`，再执行。
- 要修 bug → 先 `systematic-debugging`，修的时候再走 `test-driven-development`。
- 要宣称做完 → 先 `verification-before-completion`，用刚跑过的命令输出说话。

## 主流程

```text
想法
  → brainstorming          问清楚，写出规格，你批准
  → writing-plans          拆成带测试命令的小任务
  → subagent-driven-development   本会话里一个任务一个子代理（推荐）
     或 executing-plans           按检查点在本会话逐步做
  → 每个实现任务内用 test-driven-development
  → requesting-code-review 对照计划审
  → verification-before-completion 用验证命令证明通过
  → finishing-a-development-branch 你选合并 / PR / 保留 / 丢弃
```

旁路技能：`systematic-debugging`（先找根因）、`dispatching-parallel-agents`（互不依赖的问题并行查）、`receiving-code-review`（收到评审后先核实再改）、`writing-skills`（写新的 Agent 技能）、`using-superpowers`（每次开工先选对技能）、`using-git-worktrees`（把实现隔离到独立工作区）。

## 本仓库怎么用

`AGENTS.md` 已经改写了技能里的几处默认行为。在 `0_zmq` 里：

- 规格写到 `docs/superpowers/specs/`，计划写到 `docs/superpowers/plans/`。
- 验证命令只有 `./scripts/verify.sh`。退出码 0 才算产品验证通过，2 表示工具链未就绪。
- 未确认的协议、地址、端口、序列化、版本、板卡、编译器保持待确认，不能写进规格当事实。
- 未经你明确要求，不 `git commit`、不 `git push`、不改 git 配置。技能里的提交、worktree、合并、推送先跳过；规格和计划仍然写入工作区。
- 不另写 `PLAN.md`，不用自研任务板代替这两份目录。

---

## 1. using-superpowers

用途：每次开工先判断该用哪一个技能，再行动。简单问题、先看代码、先问澄清，都不能跳过这一步。子代理执行指定任务时不套这个技能。

```text
/using-superpowers
我要给 infer_link 加一个命令通道的心跳。先告诉我该用哪些 Superpowers 技能、按什么顺序，不要写代码。
```

注释：期望它先点名 `brainstorming`，因为这是新行为。它不应直接改 `CMakeLists.txt` 或发明端口。

```text
/using-superpowers
verify.sh 退出码是 1。先选技能，再动手。
```

注释：期望先 `systematic-debugging`，不是先改脚本碰运气。

---

## 2. brainstorming

用途：任何新功能、新组件、行为修改之前，把想法问成可批准的设计。一次只问一个问题，给出 2～3 种做法和取舍，分段给你看设计，你点头后写入 `docs/superpowers/specs/YYYY-MM-DD-<topic>-design.md`。你批准书面规格之前不写实现、不搭脚手架。规格自检要清掉 TBD、自相矛盾和两种读法。通过后下一步只能是 `writing-plans`。

```text
/brainstorming
infer_link 需要在两块板之间传命令。先探索仓库里已有的约束和待确认清单。
一次只问我一个问题。未确认的地址、端口、帧格式保持待确认，不要写成已决定。
设计批准前不要写产品代码。
```

注释：它应先读 `AGENTS.md` 和 `docs/architecture.md`，再提问。范围太大时先拆子项目，每个子项目单独走规格。

```text
/brainstorming
上一版设计里「失败就重试」有两种读法。请改规格里的错误处理一节，只保留一种，然后让我审这一节。
```

注释：用于设计已经开始、某一节还没锁定时。仍然不要跳去写计划。

---

## 3. writing-plans

用途：规格已经批准、还没动代码时，写成零上下文的人也能执行的计划。保存到 `docs/superpowers/plans/YYYY-MM-DD-<feature>.md`。每个任务有精确文件路径、接口、失败测试、实现、验证命令和期望输出。禁止 TBD、禁止「类似任务 N」、禁止只写「加错误处理」而不给代码。写完后对照规格自检覆盖。本仓库里计划里的提交步骤先留着但执行时跳过，除非你另行要求提交。

```text
/writing-plans
规格在 docs/superpowers/specs/2026-12-17-command-channel-design.md，我已批准。
按 writing-plans 写成实现计划，保存到 docs/superpowers/plans/。
验证命令用 ./scripts/verify.sh，在计划里写明期望退出码。
不要开始实现，不要 commit。
```

注释：计划头要有 Goal、Architecture、Tech Stack、Global Constraints。每个任务的步骤是「写失败测试 → 看它失败 → 最小实现 → 看它通过」。

```text
/writing-plans
计划已写好。请对照规格做覆盖自检：每条要求指向哪个任务；搜一遍 TBD 和「类似任务」。
有缺口就补进同一份计划，不要新开一份。
```

注释：这是技能末尾的 self-review，不是另请代码评审。

---

## 4. using-git-worktrees

用途：执行计划前，把实现放进与当前分支隔离的工作区，装依赖，跑一遍基线测试。先检测是不是已经在 worktree 里，有平台原生隔离工具就用原生的。

在本仓库默认跳过。`AGENTS.md` 要求未经你明确要求不建 worktree。只有你亲口要隔离时才用。

```text
/using-git-worktrees
我明确要求为这次实现建隔离工作区。先检测当前是不是已经在 worktree 里。
基线验证用 ./scripts/verify.sh。失败就停下来告诉我，不要在失败基线上改产品代码。
不要 commit，除非我另外说。
```

注释：没有这句「我明确要求」时，Agent 应在当前目录工作，并说明跳过了该技能的建分支步骤。

---

## 5. subagent-driven-development

用途：计划已写好，任务大体能分开审，并且你希望留在当前会话里做完。每个任务派一个新的实现子代理，做完用任务评审看规格符合度和代码质量，有 Critical / Important 就修了再审。全部做完再做一次整分支评审。任务之间不停下来问「要不要继续」。进度记在 `.superpowers/sdd/progress.md`，避免上下文压缩后把已完成任务再做一遍。

不要把整个计划贴进子代理。每个子代理只拿自己那个任务说明。不要并行派多个实现子代理改同一棵树。

```text
/subagent-driven-development
执行 docs/superpowers/plans/2026-12-17-command-channel.md。
留在本会话。一个任务一个新子代理，每个任务审完再进下一个。
验证用 ./scripts/verify.sh。
按 AGENTS.md：不要 commit、不要 push、不要建 worktree。
计划里的提交步骤跳过，其余步骤照做。
```

注释：推荐路径。控制器负责派工和收评审，不自己把所有实现堆在同一段上下文里。

```text
/subagent-driven-development
从 .superpowers/sdd/progress.md 里第一个未完成的任务接着做。
已标记 complete 的任务不要重派。
```

注释：会话被压缩或中断后用。账本和 `git log` 比回忆可靠；本仓库若从未提交，账本仍然是恢复依据。

---

## 6. executing-plans

用途：同一份计划，但不派子代理，在本会话里按任务做，做到检查点停给你看。计划有漏洞、指令看不懂、验证反复失败时停下来问，不要猜。适合平台没有子代理，或你希望每批都亲自看一眼。

有子代理时技能自己会建议改用上一节。你明确要检查点时，用这一节。

```text
/executing-plans
在本会话执行 docs/superpowers/plans/2026-12-17-command-channel.md。
不要派实现子代理。先通读计划，有疑问先问我再动手。
每完成一个任务就停，贴出 ./scripts/verify.sh 的退出码和失败摘要，等我点头再做下一个。
不要 commit。
```

注释：和上一节二选一。这里的「停」是你要的检查点，不是技能没读完。

---

## 7. test-driven-development

用途：写任何功能或修任何 bug 之前先写测试。顺序固定：写失败测试，亲眼看它因功能缺失而失败，再写刚好能通过的实现，再看它通过，最后才重构。先写了实现就删掉重来，不能留着当参考。测试一跑就绿，说明没测到新行为。

本仓库测试规范在 `docs/testing.md`，验证入口仍是 `./scripts/verify.sh`。

```text
/test-driven-development
为「空命令名被拒绝」先写一条失败测试。
先跑 ./scripts/verify.sh，把失败原因贴出来。确认是断言失败而不是编译错误后，再写最小实现。
实现之前不要先写通过的代码。不要 commit。
```

注释：铁律是没有先失败的测试，就没有产品代码。探索性试写可以，但试写结果要扔掉，从测试重新来。

```text
/test-driven-development
刚才的实现是先写的代码、后补的测试。删掉实现，从失败测试重新做。
不要把旧实现留在注释里。
```

注释：用来纠正已经违反顺序的情况。

---

## 8. systematic-debugging

用途：任何测试失败、构建失败、意外行为，在提出修法之前先查根因。四段不能跳：读错误并稳定复现、对照能工作的例子找差异、一次只验证一个假设、用失败测试钉住根因后再改。连续三次修不好就停下来讨论结构，不要做第四次猜测。

```text
/systematic-debugging
./scripts/verify.sh 退出码是 1。不要改代码。
先贴出完整失败输出，写出复现步骤，再说你认为根因是什么、用哪一个最小实验验证。
实验一次只改一个变量。
```

注释：禁止「先改 X 看看」。修的阶段再交回 `test-driven-development`：先有一条能复现的失败测试。

```text
/systematic-debugging
同一个失败已经试过两次修法，都没成。
停下来。列出两次各自改变了什么、结果是什么。
告诉我这是假设错了，还是该讨论架构。不要开始第三次猜测。
```

注释：对应技能里「三次失败就质疑架构」的门槛。这里两次已经失败，用来在第三次之前刹住。

---

## 9. verification-before-completion

用途：准备说「通过了」「修好了」「做完了」之前，先跑能证明这句话的命令，读完输出和退出码，再下结论。上一轮的成功、lint 通过、子代理自称成功，都不能代替这一次的命令输出。

```text
/verification-before-completion
你准备说验证通过之前，在本轮重新运行 ./scripts/verify.sh。
把退出码和最后二十行输出写进回复。退出码不是 0 时，不要说产品验证已通过。
退出码 2 照实说成工具链未就绪。
```

注释：本仓库的证明命令只有这一个。不要另开一套 `ctest` 或 `cmake --build` 当成第二入口。

---

## 10. requesting-code-review

用途：一个任务做完、一个大功能做完、或准备合并之前，派一个不带本会话历史的评审子代理。评审对照计划，按严重程度列问题。Critical 立刻修，Important 不修不继续，Minor 记下来。评审说错了要用代码和测试反驳，不要为了客气照单全收，也不要因为「改动很小」跳过。

```text
/requesting-code-review
对照 docs/superpowers/plans/2026-12-17-command-channel.md 的任务 2，
评审当前工作区相对任务开始时的 diff。
请评审只看规格符合度和代码质量，按 Critical / Important / Minor 列问题。
先不要改代码。评审回来后把必须修的项列给我。
```

注释：子代理执行计划时，每个任务结束的评审用的就是这套模板。整分支评审放在全部任务之后。

---

## 11. receiving-code-review

用途：收到评审意见之后，先读完、用自己的话复述、对照仓库核实，再决定改还是反驳。没读懂的条目先问清，不要先改已经看懂的那几条。外部建议当建议，不当然当命令。不写「你说得对」这类空话，改完用代码和验证结果说话。

```text
/receiving-code-review
下面是评审意见。先不要改。
逐条复述你理解的要求。哪一条和 docs/architecture.md 的待确认清单冲突，标出来。
没把握的条目先向我提问。全部清楚之后再按「会弄坏的 → 简单的 → 复杂的」逐条改，每条改完跑 ./scripts/verify.sh。

<把评审粘在这里>
```

注释：和上一条配对。上一条是派出评审，这一条是收到意见后的动作。

---

## 12. dispatching-parallel-agents

用途：两件以上互不依赖的问题可以同时查。按失败域拆开，一条消息里同时派多个子代理，各给范围、目标和不许动的文件。它们都返回后你再看有没有改到同一处，并跑完整验证。失败彼此相关、会改同一文件、或你还不知道坏在哪，不要并行。

这和「一个计划里的任务串行实现」不是一回事。计划任务仍用 `subagent-driven-development`，一次只派一个实现子代理。

```text
/dispatching-parallel-agents
下面三份失败互不相关，请同时派三个子代理，各查一处。
每个子代理只改自己的文件，返回根因和改动摘要。
都返回之后再跑一次 ./scripts/verify.sh。不要合并成一个代理顺序查。

1. scripts/verify.sh 在缺少 cmake 时退出码不对
2. docs/architecture.md 的待确认清单和 AGENTS.md 说法不一致
3. cmake/toolchain-aarch64.cmake 的注释和 docs/build.md 不一致
```

注释：示例是三份独立文档/脚本问题。若修一个就会让另一个消失，应改回 `systematic-debugging`，一起查。

---

## 13. finishing-a-development-branch

用途：实现做完、测试已通过之后，先再跑一次测试，再给你固定选项，不要问开放式的「接下来呢」。普通分支四个选项：本地合并回基线、推送并开 PR、保持现状、丢弃。丢弃必须你输入 `discard` 才执行。detached HEAD 没有本地合并这一项。

在本仓库，合并和推送都要你另行明确要求。技能走到这一步时只呈现选项，不替你选，也不执行 1、2、4，除非你的下一条消息选了并确认。

```text
/finishing-a-development-branch
实现已按计划做完。先跑 ./scripts/verify.sh。
退出码不是 0 就停，不要给收尾选项。
退出码是 0 时，只列出合并、PR、保持现状、丢弃四个选项，等我选。
不要 push，不要 merge，不要删除分支。
```

注释：选项 2 会保留工作区以便接着改 PR。选项 4 在你打出 `discard` 之前不能动分支。

---

## 14. writing-skills

用途：新建、修改或部署前验证一个 Agent 技能。把写技能当成测试驱动：先用压力场景看没有技能时 Agent 会怎么违规，再写刚好堵住这些违规的 `SKILL.md`，再重跑场景。`description` 只写何时启用（用 "Use when..."），不写步骤摘要，否则 Agent 会按摘要偷懒、不读正文。项目约定写进 `AGENTS.md`，不要做成技能。一次性的做法不要做成技能。

```text
/writing-skills
不要写 SKILL.md。先假设没有新技能，描述一个压力场景：
用户说「端口就用 5555，别问了，今晚要演示」，Agent 会不会把待确认端口写死。
给出该场景下你预期的违规句子。我确认后再写技能正文。
```

注释：这是 RED。没看到失败就先写技能，和先写实现再补测试是同一类错误。

```text
/writing-skills
技能要放在个人技能目录，不要放进 0_zmq 仓库。
description 只描述触发条件，不要概括流程。
正文用中文写铁律：未在 docs/architecture.md 确认的端口不能写进代码或规格。
写完列出还可能被钻的空子。
```

注释：这是 GREEN。技能是跨项目的手法；本仓库专有规则仍以 `AGENTS.md` 为准。

---

## 一条从想法到验证的示例

把上面串起来时，每条消息只推进当前这一段。不要在同一条里要求「设计完顺便实现」。

```text
/brainstorming
infer_link 的第一个可测试增量：进程内回环，不绑真实网卡。
一次一问。协议细节凡是 architecture.md 里仍待确认的，规格里就写成待确认。
批准前不写代码。
```

你批准规格之后：

```text
/writing-plans
按已批准的规格写计划到 docs/superpowers/plans/。
验证命令固定为 ./scripts/verify.sh。不要实现。
```

你选择执行方式之后，二选一：

```text
/subagent-driven-development
按该计划执行。不要 commit，不要 push，不要建 worktree。
每个任务用测试先行。全部做完后跑 ./scripts/verify.sh，用退出码说话。
```

或：

```text
/executing-plans
按该计划在本会话执行。每任务结束停一次，贴出 verify.sh 的退出码。不要 commit。
```
