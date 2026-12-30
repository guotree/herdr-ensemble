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
    Lead --> Maestro["单执行者 Maestro"]
    Lead --> Audition["Audition · 赛马与会诊"]
    Lead --> Chorus["多人协调 Chorus"]
    Lead --> Voices["Voices · 资源与策略"]
    Lead --> Score["Score · 上下文与恢复"]
    Lead --> Baton["Baton · 终端与工作树"]
    Maestro --> Voices
    Maestro --> Score
    Maestro --> Baton
    Audition --> Voices
    Audition --> Score
    Audition --> Baton
    Audition -. Tier 3 或高风险 .-> Chorus
    Chorus -. 可选 .-> Voices
    Chorus --> Score
    Chorus --> Baton
    Voices --> Private["用户私有配置"]
    Score --> Task["最小 task.md + 渐进追加裁决与状态"]
    Baton --> HC["hc 终端与事件"]
    HC <--> Worker["执行者：调查、方案、实现、自测"]
    Task --> Worker
    Worker --> Result["报告与实际成果"]
    Result --> Lead
```

主 Agent 可以直接派发独立检查。需要分工时，编排技能决定工作顺序、写入权归属与审查方式。Score 首次建档只填可共享给执行者的最小核心（剔除私有模型绑定、路由与受限授权）并随执行渐进追加裁决、状态与独立验收。Baton 将空终端启动证据与任务有效送达证据分开核验。资源限制适用于初次派发、续发、升档、替换和恢复。正常派发与交回直接按任务模板执行；仅在故障或中断、换人、`fenced` 路径、拆分/重聚或明确清理时进入恢复流程。授权预留于发送前建立，`confirmed` 送达后核销一次，仅证明该次 `not_delivered` 时释放，`unconfirmed` 在恢复期间保持挂起且不对同一动作重复计次；仅在有正面证据证明原提交未被接受、空闲提示符仍保留完整原草稿、无新回合、无阻塞门禁（含信任、认证或权限提示）、原授权仍有效且此前没有补按过 Enter 时，先记录意图再按键，仅补按一次 Enter 并沿用原预留一次不重复计次，等待可归因证据；任何不确定时继续暂停。

## 3. 技能包

| 技能 | 负责的工作 | 入口之外的资料 |
| --- | --- | --- |
| [hc-voices](../skills/hc-voices/SKILL.md) | 固定指派简短策略核对、按已知能力选型与升档授权 | [选型](../skills/hc-voices/references/selection.md)、[配置模板](../skills/hc-voices/templates/voices.local.example.md) |
| [hc-score](../skills/hc-score/SKILL.md) | 最小初始任务书、渐进历史、报告、验收依据与自有范围清理 | [任务书](../skills/hc-score/templates/task.md)、[报告](../skills/hc-score/templates/report.md)、[依赖更新](../skills/hc-score/references/decisions.md)、[中断恢复](../skills/hc-score/references/recovery.md) |
| [hc-baton](../skills/hc-baton/SKILL.md) | 先派工、启动与送达分别取证、等待、续发、接管与释放 | [CLI 规格](../skills/hc-baton/references/cli-specs.md)、[工作树与恢复](../skills/hc-baton/references/ops-and-recovery.md)、[终端交接](../skills/hc-baton/references/task-delegation.md) |
| [hc-maestro](../skills/hc-maestro/SKILL.md) | 单个执行者负责调查、方案、实现与自测，主 Agent 裁决与独立验收 | [继续执行或换人](../skills/hc-maestro/references/protocol.md) |
| [hc-audition](../skills/hc-audition/SKILL.md) | 同基线候选赛马或只读多视角会诊；主 Agent 校验门禁、诚实评分并给出 Tier 1/2 落地建议 | [评测](../skills/hc-audition/references/evaluation.md)、[落地与恢复](../skills/hc-audition/references/landing-and-recovery.md) |
| [hc-chorus](../skills/hc-chorus/SKILL.md) | 就绪独立工作先行启动，随回报动态更新依赖、所有权与集成 | [拆分](../skills/hc-chorus/references/decomposition.md)、[审查与集成](../skills/hc-chorus/references/merge-and-review.md) |

技能按完整目录分发。Baton 可以单独派发可重复的只读检查（含同会话、原范围内的追问与续发），Score 可以单独整理交接记录。委派写入、依赖、跨会话交接和恢复任务时，Baton 配合 Score 使用。Audition 依赖 Baton、Score 和 Voices，Tier 3 融合、写冲突仲裁和高风险合入前双审移交 Chorus。Chorus 依赖 Baton 与 Score，Maestro 依赖 Baton、Score 和 Voices。需要选型或启用个人派工规则时使用 Voices。[安装依赖表](../README.zh.md#安装)

## 4. 同一个任务如何换人和拆分

任务使用 `<root>/<slot> A# R# #n` 标识（例如 `catalog/web A1 R1 #2`，`catalog/web` 对应根目录下的 `tasks/web/task.md`）：`A` 标记分配轮次（换人递增并从 `#1` 重算），`R` 标记读取的任务版本（仅要求、输入或检查变化时递增），`#n` 在同一 `A` 内跨版本连续编号。主 Agent 按完整 ID、轮次与序号去重，核对版本、输入与成果，并分别记录交付、验收与集成。验收须有当前有效分配且输入与裁决匹配；释放不会恢复被替换或撤销轮次的验收资格，原会话重新写入前须核实分配、输入、授权与独占范围并记录新的 `active` 区间。完整示例见[拆分与收尾示例](../skills/hc-score/references/recovery.md#split-and-rejoin)。

## 5. 保存与恢复

根任务保留需求来源、用户纠正和交付边界；子任务只携带适用约束、决策含义与必要输入，大体积证据按路径与版本引用。`hc-score` 通过宿主原生文件工具维护极简 `task.md`/`.hc/.gitignore`，以 Git 原生命令记录写前基线与隔离（[写入前的现场记录](../skills/hc-score/references/recovery.md#before-writes)），直接对照实际证据验收，并默认在本地保留记录（仅在用户明确要求时非递归清理；[释放与清理规则](../skills/hc-score/references/recovery.md#release-and-cleanup)）。

目标目录只读时使用可写外部记录目录，私有配置与授权留在宿主侧，严禁递归删除共享 `.hc/`。项目已有 `.field-guide/` 或明确启用时，由主 Agent 保存经验证的可复用经验；`handoffs/` 是本地私有归档。`active`/`fenced`/`released`/`readonly` 写入权、`confirmed`/`not_delivered`/`unconfirmed` 发送三态、报告状态（`working`/`checkpoint`/`needs_context`/`needs_replan`/`blocked`/`done`/`failed`）、分配与验收门禁、逐次授权核算及权限域的唯一权威定义位于 `hc-score`、`hc-baton` 与 `hc-voices`。
