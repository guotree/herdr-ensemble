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

主 Agent 可直接派发独立检查。需要分工时，编排技能决定工作顺序、写入权归属与审查方式，在并发和总调用预算内只启动就绪且已授权的会话。Score 从共享记录中剔除私有路由和受限授权。正常派发与交回按任务模板执行。故障、中断、换人、路径受保护、拆分重聚或明确清理时查恢复参考。

Baton 分别验证启动与每次任务送达。发送前预留，确认后核销一次，仅在证实该次发送被拒且无输入或有其他确切未送达证据时释放。未知送达在恢复期间保持挂起。补按 Enter 的意图尚未核清时禁止重交。中断后须有独立证据证明未补按且原提交未被接受。原授权有效时，先记意图，即时核对原终端空闲输入区仍是完整原草稿、无新回合、无阻塞门禁，再沿用原预留补按一次，另行核实送达。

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

任务使用 `<root>/<slot> A# R# #n` 标识（例如 `catalog/web A1 R1 #2`，`catalog/web` 对应根目录下的 `tasks/web/task.md`）：`A` 标记分配轮次（换人递增并从 `#1` 重算），`R` 标记读取的任务版本（仅要求、输入或检查变化时递增），`#n` 在同一 `A` 内跨版本连续编号。主 Agent 按完整 ID、轮次与序号去重，核对版本、输入与成果，并分别记录交付、验收与集成。验收须有当前有效分配且输入与裁决匹配。释放不会恢复被替换或撤销轮次的验收资格。完整示例见[拆分与收尾示例](../skills/hc-score/references/recovery.md#split-and-rejoin)。

重新开写前核实授权与独占范围，重开受影响验收和联合检查，记录 `active` 与已核实的报告末号。即使 A/R 未变，也只有此后用于交回本次写权的 `done` 可支持验收。通过进程或写权限控制独立证实停写。本次写入未交回即崩溃时，保存部分修改，核实终止和停写后只可释放供接续。一次性风险动作结果不明时冻结该次授权，直到证实未执行或用户另行明确授权。

## 5. 保存与恢复

根任务保留需求来源、用户纠正和交付边界；子任务只携带适用约束、决策含义与必要输入，大体积证据按路径与版本引用。`hc-score` 通过宿主原生文件工具维护极简 `task.md`/`.hc/.gitignore`，以 Git 原生命令记录写前基线与隔离（[写入前的现场记录](../skills/hc-score/references/recovery.md#before-writes)），直接对照实际证据验收，并默认在本地保留记录（仅在用户明确要求时非递归清理；[释放与清理规则](../skills/hc-score/references/recovery.md#release-and-cleanup)）。

目标目录只读时使用可写外部记录目录，私有配置与授权留在宿主侧，严禁递归删除共享 `.hc/`。项目已有 `.field-guide/` 或明确启用时，由主 Agent 保存经验证的可复用经验；`handoffs/` 是本地私有归档。`active`/`fenced`/`released`/`readonly` 写入权、`confirmed`/`not_delivered`/`unconfirmed` 发送三态、报告状态（`working`/`checkpoint`/`needs_context`/`needs_replan`/`blocked`/`done`/`failed`）、分配与验收门禁、逐次授权核算及权限域的唯一权威定义位于 `hc-score`、`hc-baton` 与 `hc-voices`。
