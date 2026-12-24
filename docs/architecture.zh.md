# herdr-ensemble 架构说明

[English](architecture.md) | 简体中文

安装与使用见[中文说明](../README.zh.md)。[验收场景](refactoring-plan.md)列出预期行为，[验证记录](roadmap.md)说明实测范围。

## 1. 运行边界

仓库发布供宿主 Agent 按需读取的 Markdown 技能、参考与模板。主 Agent 根据用户要求协调派发、裁决和验收。外部 [herdr-core](https://github.com/herdrdev/herdr-core) 管理终端和事件，pi、opencode mini、codex、agy 各自维护会话历史。跨会话工作由主 Agent 和执行者按协议读写项目中的任务记录。

当前命令基于 Windows、PowerShell 5.1+ 或 pwsh、`hc 0.1.23` 的实测记录。并行写入使用 Git worktree。实际的文件、Git 元数据与远端访问能力需要在执行者的环境中核实。

## 2. 协作关系

```mermaid
flowchart TD
    User["用户要求与纠正"] --> Lead["主 Agent"]
    Lead --> Mode["单执行者 Maestro / 多人协调 Chorus"]
    Lead --> Voices["Voices · 资源与策略"]
    Lead --> Score["Score · 任务与交接"]
    Lead --> Baton["Baton · 终端与工作树"]
    Mode --> Voices
    Mode --> Score
    Mode --> Baton
    Voices --> Private["用户私有配置"]
    Score --> Task["最小 task.md + 渐进追加裁决与状态"]
    Baton --> HC["hc 终端与事件"]
    HC <--> Worker["执行者：调查、方案、实现、自测"]
    Task --> Worker
    Worker --> Result["报告与实际成果"]
    Result --> Lead
```

主 Agent 可以直接派发独立检查。需要分工时，编排技能决定工作顺序、写入范围和验收方式。Score 首次建档只填最小核心并随执行渐进追加裁决、状态与独立验收。Baton 将空终端启动证据与任务有效送达证据分开核验。资源策略适用于初次派发、续发、升档、替换和恢复。

## 3. 技能包

| 技能 | 负责的工作 | 入口之外的资料 |
| --- | --- | --- |
| [hc-voices](../skills/hc-voices/SKILL.md) | 固定指派简短策略核对、按已知能力选型与升档授权 | [选型](../skills/hc-voices/references/selection.md)、[配置模板](../skills/hc-voices/templates/voices.local.example.md) |
| [hc-score](../skills/hc-score/SKILL.md) | 最小初始任务书、渐进历史、报告、验收依据与自有范围清理 | [任务书](../skills/hc-score/templates/task.md)、[报告](../skills/hc-score/templates/report.md)、[依赖更新](../skills/hc-score/references/decisions.md)、[中断恢复](../skills/hc-score/references/recovery.md) |
| [hc-baton](../skills/hc-baton/SKILL.md) | 先派工、启动与送达分别取证、等待、续发、接管与释放 | [CLI 规格](../skills/hc-baton/references/cli-specs.md)、[工作树与恢复](../skills/hc-baton/references/ops-and-recovery.md)、[终端交接](../skills/hc-baton/references/task-delegation.md) |
| [hc-maestro](../skills/hc-maestro/SKILL.md) | 单个执行者负责调查、方案、实现与自测，主 Agent 裁决与独立验收 | [继续执行或换人](../skills/hc-maestro/references/protocol.md) |
| [hc-chorus](../skills/hc-chorus/SKILL.md) | 就绪独立工作先行启动，随回报动态更新依赖、所有权与集成 | [拆分](../skills/hc-chorus/references/decomposition.md)、[审查与集成](../skills/hc-chorus/references/merge-and-review.md) |

技能按完整目录分发。Baton 可以单独派发单轮只读检查，Score 可以单独整理交接记录。委派写入、多轮交互和恢复任务时，Baton 配合 Score 使用。Chorus 依赖 Baton 与 Score，Maestro 依赖 Baton、Score 和 Voices。需要选型或启用个人派工规则时使用 Voices。[安装依赖表](../README.zh.md#安装)

## 4. 同一个任务如何换人和拆分

以需要兼容旧客户端的接口升级为例。下文用 `catalog` 简写带时间戳的根任务 ID。`catalog/web` 对应根目录下的 `tasks/web/task.md`。[拆分与收尾示例](../skills/hc-score/references/recovery.md#split-and-rejoin)

| 阶段 | 要读写的记录 | 继续条件 |
| --- | --- | --- |
| 一人准备样例 | 最小根 `task.md` 保存目标、范围和写前机械基线。执行者在 `report.md` 追加 `A1 R0 #1` | 主 Agent 独立核对样例内容、追加验收证据并确认写入权交回 |
| 分成 API 和 Web | 根任务记录新的分工并保留原执行者历史。`tasks/api/task.md` 和 `tasks/web/task.md` 分别从 `A1 R0` 开始。共享决定放在根目录的 `decisions.md` | 复制未跟踪的样例，逐个工作树核对内容。依赖生成的 SDK 时，等待对应版本和接口定义通过验证 |
| 用户修改契约 | 记录新决定和被替代的决定。沿依赖关系重开受影响的验收，更新相应任务版本 | 执行者确认具体行为，主 Agent 复核实际结果，已合并的工作保留历史 |
| 一人收尾 | 核对合并后的目标和原有修改，在根任务记录剩余工作。新执行者用 `A2` 追加报告 | 对照用户最新要求执行联合检查，按约定交付 |

以 `catalog/web A1 R1 #2` 为例，`A1` 代表首次分配，`R1` 代表本次执行者读取的任务版本，`#2` 是本次分配下的第二条报告。要求、输入版本或验收条件有变才更新相应任务的 `R`。同一执行者续做时报告连续编号，换人或重新分配后递增 `A`，从 `#1` 重新编号。

主 Agent 按完整任务 ID、分配轮次和报告序号识别重复通知，再核对任务版本、适用决定、输入与实际成果。遇到缺号或不完整的报告时，先查终端和工作区。执行者报告 `done` 后，主 Agent 独立记录交付、验收与集成结果。

## 5. 保存与恢复

根任务保留需求来源、用户纠正和最终交付边界。子任务只携带适用约束、决策含义和必要输入。详细证据可放入 `artifacts/`，按路径与版本引用。执行者在工作树或远端只能访问副本时，主 Agent 负责核对版本并在释放前回收报告。只读执行者通过终端回报，主 Agent 按任务需要代记。

Git 项目用一份 `.hc/.gitignore` 忽略任务记录。写入前保存起始提交、暂存和未暂存差异，并为受保护的已有修改、未跟踪文件及相关忽略文件记录内容摘要或私有快照。需要还原内容时保留可恢复的副本。[写入前的现场记录](../skills/hc-score/references/recovery.md#before-writes)

目标目录只读时使用可写的外部记录目录。严禁递归删除共享 `.hc/`：最终验收并回收证据后，仅按清单移除本次创建且拥有的可释放非 Git 文件和已空的自有子目录，保留兄弟任务、未知文件、`.hc/.gitignore`、链接目标、并发与中断记录及历史格式（[释放与清理规则](../skills/hc-score/references/recovery.md#release-and-cleanup)）。项目已有 `.field-guide/` 或明确启用时，由主 Agent 保存经验证的可复用经验。`handoffs/` 是本地私有归档。

用户私有配置与批准信息留在宿主侧。会话中断后，主 Agent 从任务记录、终端和实际工作区核实进度，从宿主恢复授权依据。剩余授权无法确认时暂停受影响的调用。写入权记录为 active、fenced 或 released：fenced（未能证实停写与交回，fenced != released）的分配不可验收且其工作区与路径保持受保护；发送结果使用 confirmed、not_delivered 或 unconfirmed，unconfirmed 须先核实再考虑重发。
