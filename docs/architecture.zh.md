# herdr-ensemble 架构说明

[English](architecture.md) | 简体中文

本文说明仓库实际由哪些部分组成、运行时边界在哪里，以及任务和协作状态如何落地。安装与用法见[中文说明](../README.zh.md)或[英文说明](../README.md)，规范设计与验收标准见[现行设计](refactoring-plan.md)，已测范围与待验证项见[路线图](roadmap.md)。

## 1. 定位与边界

`herdr-ensemble` 是面向宿主 Agent 的技能合集，不是独立服务或编排引擎。仓库包含 Markdown 技能、参考、模板与相关设计记录；实际的终端生命周期由外部 [herdr-core](https://github.com/herdrdev/herdr-core) 的 `hc` 命令管理，任务由宿主启动的子 CLI 会话执行，会话历史由各 CLI 自己维护。

主 Agent 读取技能后，按其中约定核对策略与授权、补齐分工、派发任务、核对成果并按约定交付。仓库中的三个技能都是供主 Agent 阅读和执行的指令集，不会在后台自行运行。

| 层次 | 位置 | 职责 |
|---|---|---|
| 分发与入口 | `skills/*/SKILL.md` | 每个技能的必读入口，声明触发条件、核心约束和按需阅读路径 |
| 按需参考 | `skills/*/references/` | CLI 启动、恢复流程、协作拆分与审查、策略选型等细节，只在需要时读取 |
| 工件模板 | `skills/*/templates/` | brief、report、tree、leaf brief 与个人配置示例 |
| 外部运行时 | `hc` 与子 CLI | 启动或复用终端、事件等待、读取屏幕、续发、终止、清理；维护交互会话 |
| 状态层 | 用户配置目录与项目目录 | 保存个人策略、任务白板、协作记录和可选项目经验 |
| 文档与验证记录 | `README.md`、`README.zh.md`、`docs/` | 使用说明、规范设计、验收场景与实测范围 |

外部依赖：

| 依赖 | 作用 | 说明 |
|---|---|---|
| [herdr-core](https://github.com/herdrdev/herdr-core) `hc` | 终端与事件管理 | 实测版本 `0.1.23`；技能中的命令写法围绕该版本维护 |
| `pi`、`opencode mini`、`codex`、`agy` | 交互式子 CLI 会话 | 按任务需要安装并登录 |
| PowerShell 5.1+ 或 `pwsh`、Git | Windows 环境与并行 worktree | 技能中的 Windows 操作和隔离约定依赖 Git worktree |

## 2. 总体架构

```mermaid
flowchart TB
    User["用户 / 宿主用户指令"]
    Lead["主 Agent（宿主）"]

    subgraph Skills["skills/ 技能包（Markdown 指令）"]
        Voices["hc-voices<br/>策略核对、选型与审批范围"]
        Chorus["hc-chorus<br/>契约、依赖、审查与集成"]
        Baton["hc-baton<br/>派工、终端交互、恢复与清理"]
    end

    subgraph Runtime["外部运行时（不在本仓库）"]
        HC["herdr-core / hc CLI"]
        Child["pi / opencode mini / codex / agy<br/>交互式子会话"]
    end

    subgraph Local["本地状态与工件"]
        Roster["~/.config/herdr-ensemble/voices.local.md<br/>私有资源与策略"]
        Task[".hc/task-id/<br/>brief.md、report.md、artifacts/"]
        ChorusDir[".hc-chorus/run-id/<br/>tree.md、decisions.md、tasks/"]
        FieldGuide[".field-guide/<br/>可选项目经验"]
    end

    User --> Lead
    Lead --> Voices
    Lead --> Chorus
    Lead --> Baton
    Chorus -->|"终端操作经 baton"| Baton
    Voices -->|"只读"| Roster
    Baton --> HC
    HC --> Child
    Lead --> Task
    Lead --> ChorusDir
    Child -->|"写入报告与工件"| Task
    Child --> ChorusDir
    Child -.-> FieldGuide
```

主 Agent 是唯一的调度与验收方。`hc-voices` 独立给出策略核对结果或选型建议；`hc-baton` 承担所有终端操作；`hc-chorus` 只在任务之间存在共享契约、依赖、审查或集成需求时使用，并且每个终端、工作树和任务交接都通过 `hc-baton` 完成。

## 3. 三个技能包

| 技能 | 职责 | 依赖 | 主要文件 |
|---|---|---|---|
| [hc-baton](../skills/hc-baton/SKILL.md) | 跨 CLI 启动或复用、状态核验、多轮交互、任务恢复、交付验收与清理 | 可单独安装；运行时使用外部 `hc` | [CLI 规格](../skills/hc-baton/references/cli-specs.md)、[操作与恢复](../skills/hc-baton/references/ops-and-recovery.md)、[任务交接](../skills/hc-baton/references/task-delegation.md)、[brief](../skills/hc-baton/templates/brief.md)、[report](../skills/hc-baton/templates/report.md) |
| [hc-voices](../skills/hc-voices/SKILL.md) | 核对个人资源策略与审批范围，补齐团队、模型、档位和工具字段，或给出推荐配置 | 可单独使用；不执行派工 | [选型参考](../skills/hc-voices/references/selection.md)、[harness 特性](../skills/hc-voices/references/harness-traits.md)、[模型卡片](../skills/hc-voices/references/model-cards.md)、[配置示例](../skills/hc-voices/templates/voices.local.example.md) |
| [hc-chorus](../skills/hc-chorus/SKILL.md) | 协调共享契约、写入范围、任务依赖、审查、集成与恢复 | 依赖 `hc-baton`；选型可选使用 `hc-voices` | [拆分方法](../skills/hc-chorus/references/decomposition.md)、[审查与集成](../skills/hc-chorus/references/merge-and-review.md)、[任务树模板](../skills/hc-chorus/templates/tree.md)、[叶子任务字段](../skills/hc-chorus/templates/leaf-brief.md) |

技能采用按需披露结构：入口 `SKILL.md` 只保留触发条件、必经约束和路径，细节放在 `references/`，工件格式放在 `templates/`。独立安装任一技能时，其入口链接到的文档随包携带，避免依赖其他技能的私有资料。

## 4. 协作与任务执行流程

```mermaid
sequenceDiagram
    actor User as 用户
    participant Lead as 主 Agent
    participant Voices as hc-voices
    participant Chorus as hc-chorus
    participant Baton as hc-baton
    participant HC as hc CLI
    participant Worker as 子 Agent 会话

    User->>Lead: 目标、分工、顺序与交付边界
    Lead->>Voices: 核对策略、授权与待补字段
    Voices-->>Lead: 有效配置、限制与审批状态
    alt 共享契约、依赖、审查或集成
        Lead->>Chorus: 建立任务树、契约与交付约定
        Chorus->>Baton: 按任务树派工、续发与回收
    else 独立任务
        Lead->>Baton: 直接委派并核对结果
    end
    Baton->>HC: hc run / get / wait / read / send
    HC->>Worker: 启动或复用会话并下发任务
    Worker->>Worker: 在指定工作区执行并写入工件
    Worker-->>HC: 终端输出、报告与提交
    HC-->>Baton: 事件、屏幕与退出状态
    Baton-->>Lead: 交付物与核验证据
    Lead->>Lead: 对照当前契约与验收条件
    Lead->>Baton: 回收工件、释放或保留资源
    Lead-->>User: 按约定交付成果与遗留项
```

流程中的职责边界：

- 启用个人派工规则时，主 Agent 在首次派工前及每次启动、重试、备用切换、续发和恢复时核对适用策略、实际配置和剩余授权；固定分工同样适用。
- `hc-voices` 只核对和选型，不授予权限。私人绑定与审批记录留在本地，不写入共享 brief。
- `hc-chorus` 管共享契约、所有权、依赖、审查与集成；写入任务隔离在独立 worktree 中，合并与联合测试按风险及用户指定的交付边界执行。
- `hc-baton` 管终端与交接；只有核对并回收所需工件、遵守保留或接管要求后，才清理临时终端与工作树。

## 5. 状态与工件约定

| 路径 | 维护者 | 内容与约定 |
|---|---|---|
| `~/.config/herdr-ensemble/voices.local.md` | 用户 | 可选六章节：Inventory、Policies、Preferences、Knowledge、Voices、Teams。静态维护，不在选型过程中写回批准、覆盖或探测结果 |
| `.hc/<task-id>/` | 主 Agent 与当前执行者 | 主 Agent 写 `brief.md`，当前执行者写 `report.md`，长材料放 `artifacts/`。可复用已有项目记录或调用方指定位置 |
| `.hc-chorus/<run-id>/` | 主 Agent | `tree.md` 记录目标、子任务、所有权、依赖、终端与工作树地址、验收与集成状态；共享决定用 `decisions.md` 或已有规格；叶子任务可复用 `tasks/<leaf>/` 下的任务白板 |
| `.field-guide/` | 主 Agent | 仅当项目已采用或明确选择时使用，记录经核实的可复用经验、准确路径和失败方案 |
| `handoffs/` | 本地私有归档 | 被 `.gitignore` 忽略，不随仓库发布；用于保存本地交接、快照或验证材料 |

兼容约定：`hc-chorus` 仍读取旧布局中的平面 `tree.md`、`briefs/` 和 `results/`，缺失字段从现场核实；进行中的协作沿用原回传位置。`hc-baton` 和 `hc-chorus` 不直接引用私有 roster 文件路径，私人策略只由 `hc-voices` 或宿主指令读取。

## 6. 分发方式

技能通过完整目录分发：可将 `skills/` 下所需技能目录复制或链接到宿主技能目录，也可通过 `npx skills add` 安装。每个技能包自包含入口、参考和模板；组合使用 `hc-chorus` 时需同时安装 `hc-baton`。`handoffs/` 是本地私有归档，被 `.gitignore` 忽略，不随仓库发布。

## 7. 架构约束

- **提示词约定而非代码强制**：策略、授权、隔离和验收由主 Agent 遵循技能与宿主用户指令执行；技能选择本身不授予权限。
- **单一事实来源**：CLI 启动与模型核验细节归 `hc-baton`，资源策略与选型归 `hc-voices`，共享契约、所有权、审查与集成归 `hc-chorus`，避免同一规则多处漂移。
- **渐进披露**：入口保持精简，扩展细节放在按需读取的参考与模板中，减少不必要的上下文占用。
- **私有信息隔离**：个人 roster 与审批只在本地读取和保存，不进入共享 brief，也不被 baton/chorus 直接引用。
- **Windows 优先且承认实测边界**：并行写任务依赖 Git worktree，CLI 的实际读写与 Git 权限取决于宿主沙箱；没有实测覆盖的组合须按验收场景补证。
