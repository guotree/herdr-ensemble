# herdr-ensemble

[English](README.md) | 简体中文

![herdr-ensemble — 跨 CLI Agent 编排](assets/hero.svg)

基于 [herdr-core](https://github.com/herdrdev/herdr-core) 的跨 CLI Agent 技能合集，优先支持 Windows。主 Agent 遵循你指定的分工、顺序和交付范围，补齐其余决策并验收成果。终端管理、事件等待和通信直接使用原生 `hc` 命令。

仓库分层、运行边界与状态约定见[架构说明](docs/architecture.zh.md)。

## 按任务选用

| 你可以这样说 | 使用的技能和交付方式 |
| --- | --- |
| “并行做五项独立的只读检查，汇总结果。” | [hc-baton](skills/hc-baton/SKILL.md) 直接派工并核对回复。 |
| “把范围明确的改动委派给一位执行者并保留可恢复交接记录，完成后核对差异。” | **hc-baton** 配合 **hc-score** 建档并记录基线、跟踪送达与独立核对差异。 |
| “换一个执行者接着做。” | [hc-score](skills/hc-score/SKILL.md) 恢复任务要求、证据和剩余工作并核对当前资格，**hc-baton** 核实原终端状态，在复核输入与授权后派发新轮次。 |
| “启动一位审查者，连续审两轮，主 Agent 退出后我还要接管终端。” | **hc-baton** 配合 **hc-score** 记录任务，启动时加上 `--outlive-parent`，核实后交付 `hc attach` 命令。 |
| “推荐一位低成本检索者。沿用我的团队，这次只换实现模型。” | [hc-voices](skills/hc-voices/SKILL.md) 按字段选型，指出能力冲突。 |
| “用 maestro 让更便宜的执行者在当前仓库调查、出方案并改代码，由主 Agent 独立验收。” | [hc-maestro](skills/hc-maestro/SKILL.md) 由一名执行者包揽调查、方案、实现与自测，主 Agent 设定边界、裁决检查点并独立验收。 |
| “在同一基线上赛马两份实现，或召集只读会诊，比较证据。” | [hc-audition](skills/hc-audition/SKILL.md) 运行同基线候选或只读会诊，执行干净检出校验与诚实评分，并给出 Tier 1/2 落地建议。 |
| “前后端共用接口，按我指定的两个分支开发，我自己合并。” | [hc-chorus](skills/hc-chorus/SKILL.md) 通过 baton 协调，交付独立分支、工作树和验证证据。 |
| “实现并集成前后端。” | **hc-chorus** 协调依赖、串行集成、按风险审查和联合测试。 |

## 仓库全景

[![herdr-ensemble 仓库全景概览](assets/herdr-ensemble-overview-hero.svg)](assets/herdr-ensemble-overview-hero.svg)

*点击图片查看高清原图；完整分层、运行边界与状态约定见[架构说明](docs/architecture.zh.md)。*

## 安装

| 用途 | 安装的技能 |
| --- | --- |
| 独立只读检查（含同会话范围内追问与续发） | `hc-baton` |
| 查看任务记录、整理交接材料 | `hc-score` |
| 核对个人策略或选择执行配置 | `hc-voices` |
| 委派写入、同一任务续发或换人接手 | `hc-baton`、`hc-score` |
| 协调多个相互依赖的任务 | `hc-chorus`、`hc-baton`、`hc-score` |
| 单个执行者调查、方案、实现与自测，主 Agent 独立验收 | `hc-maestro`、`hc-baton`、`hc-score`、`hc-voices` |
| 同基线代码赛马或只读多视角会诊 | `hc-audition`、`hc-baton`、`hc-score`、`hc-voices` |

需要选型或启用[个人派工规则](#个人派工规则)时，加装 `hc-voices`。固定指派同样要核对适用的授权。

使用当前检出版本时，将 `skills/` 下所需技能的完整目录复制或链接到宿主技能目录（例如 `~/.agents/skills/`），包括参考资料和模板。若已有同名技能，核对实际加载路径。

以下命令从远端仓库安装技能。技能安装器不会自动拉取技能间依赖，默认推荐整包安装（未触发的技能仅占极短索引）。要使用本地尚未发布的改动，请按上面的方式复制或链接当前工作区中的技能目录。

```bash
# 推荐：全局整包安装（去掉 -g 则安装到当前项目）
npx skills add guotree/herdr-ensemble -g
```

如需按场景分项全局安装，请通过重复 `--skill` 一次性带齐整行依赖（不要单独只装 `hc-audition`、`hc-chorus` 或 `hc-maestro`）：

```bash
# 独立只读检查
npx skills add guotree/herdr-ensemble --skill hc-baton -g

# 核对个人策略或选择执行配置
npx skills add guotree/herdr-ensemble --skill hc-voices -g

# 委派写入、续发或恢复（启用个人策略请再加 --skill hc-voices）
npx skills add guotree/herdr-ensemble --skill hc-baton --skill hc-score -g

# 多任务依赖协调（启用个人策略或选型请再加 --skill hc-voices）
npx skills add guotree/herdr-ensemble --skill hc-chorus --skill hc-baton --skill hc-score -g

# 单执行者 Maestro 闭环
npx skills add guotree/herdr-ensemble --skill hc-maestro --skill hc-baton --skill hc-score --skill hc-voices -g

# 候选赛马与只读会诊（Tier 3、写冲突仲裁或高风险合入前双审请再加 --skill hc-chorus）
npx skills add guotree/herdr-ensemble --skill hc-audition --skill hc-baton --skill hc-score --skill hc-voices -g
```

## 使用

实际委派需要安装 [herdr-core](https://herdr.dev/core/)（实测 `hc 0.1.23`），并登录需要使用的[子 CLI](skills/hc-baton/references/cli-specs.md)。Windows 环境使用 PowerShell 5.1+ 或 pwsh，并行写任务用 Git worktree 隔离。

- **选择委派范围**。约 1–3 步即可闭环的轻量本地任务默认由当前 Agent 完成，除非用户要求委派、需要独立能力/成本档位、沙箱隔离或独立审查。连续的同类轻量小任务合并为单份编号清单一次下发，或复用已核实的热会话连续执行，不为微步频繁冷启新终端。仅在真正并行、独立审查/赛马、换人或隔离时新开会话；新开前确认任务就绪、授权有效，并核对并发与总预算。
- **先派工**。派工前只核对目标范围、路径存在、写前机械基线和所需授权，不提前诊断内部细节、不预制成品、不抢写验收脚本。条件齐全就一次委派调查、实现与自测到底（用户要求先审方案时，仍由执行者先调查并提出方案）。空终端启动与任务送达分别取证，回交后由主 Agent 独立验收；发现范围内的缺口时，复核授权与重新开写规则后退回同一热会话定点修正，不私自代改执行者负责的文件（不同于计划内归主控的共享胶水、沙箱 Git 回收或明确接管）。
- **记录时机**。可重复的只读检查（含独立批次与同会话范围内的追问/续发）可直接在终端完成。升级为持续或多方跟踪的任务时，先把要求、回复和证据写入任务记录。写入、存在依赖、跨会话交接或需要恢复的任务在首次派发前建档。目标目录只读时，把记录放在可写的外部目录。仅在故障或中断、换人、`fenced` 路径、拆分/重聚或明确要求清理 `.hc/` 时加载恢复参考；正常派发与交回直接按任务模板执行。
- **任务交接**。用宿主原生文件工具在 `.hc/<id>/task.md` 建立最小初始[任务书](skills/hc-score/templates/task.md)，并以 Git（`rev-parse`、`status`、`diff`）记录写前基线；裁决、状态和验收随执行渐进追加。执行者在同目录的 `report.md` 追加[报告](skills/hc-score/templates/report.md)，只读执行者由主 Agent 代记。共享决定放在根目录的 `decisions.md`，子任务使用 `tasks/<slot>/task.md`，切换协作方式时沿用原任务目录。`.hc/<id>/` 默认在本地保留（由 `.hc/.gitignore` 忽略）；严禁递归删除共享 `.hc/`，仅在用户明确要求清理时按非递归、不跟随链接的规则逐项移除自有临时文件。[拆分与收尾示例](skills/hc-score/references/recovery.md#split-and-rejoin)
- **写入权与验收**。按序处理已核实的报告，同号同文只处理一次。同号异文保留双方，缺号、冲突或尾条不完整时暂停核查。核对当前有效 ID、A/R、输入、裁决、送达与实际成果。只读须 `readonly` 和匹配终端证据。写入须 `released`，并由本次写入权交回时的 `done` 支持验收。独立核查停写，包括后台进程。存疑路径保持 `fenced`，已替换或撤销的轮次永久退出当前验收。
- **恢复写入**。重新核对分配、输入、授权与独占范围，重开受影响验收和联合检查。即使 A/R 未变，也要在重新授权写入前记录 `active` 与此前报告末号。崩溃时缺少本次交回报告，先保存部分成果，核实异常终止并独立证实停写后才可复用路径。一次性风险动作结果不明时继续冻结该次授权。
- **临时接管**。随父进程退出的子终端即使已连接也会同时关闭。可以保持父进程运行并立即接管，或将任务[交接到新会话](skills/hc-baton/references/task-delegation.md#hand-a-terminal-to-the-user)。
- **后台命令**需要退出码时，保留终端，用 `hc wait --json <t>` 和 `hc get --json <t>` 核对进程结束及子进程的数字 `exit_code`，保存日志后再移除。快速退出时 `--rm` 可能提前清除结果。
- **Windows 沙箱与前缀放行**。常规编排不依赖任何运行时 `.ps1` 脚本。所有 `hc` 调用保持为单条裸命令（不含管道 `|`、重定向 `>`、变量展开或命令链 `;`、`&&`、`||`），以便 `agy` 与 `codex` 的前缀放行规则一次覆盖派发、续发与释放。个人策略文件在 `agy` 下可通过原生文件读取工具直读，在 `codex` 下沙箱内直读；两类沙箱均会拦截 `hc` 命名管道（`os error 5`），Codex `workspace-write` 即使在普通仓库中也会拦截 `.git/index.lock` 写入（主代理侧 Git 写操作需提权，或仅让执行者改文件）。
- **协作交付**。主 Agent 区分已交付、已验收和已集成，按风险及用户指定要求确定审查深度。要求自行合并时，交付保留的分支、工作树、BASE、HEAD、验证结果和待办项。

[Windows 工作树实测](docs/roadmap.md#windows-工作树实测)中，pi 和 opencode mini 能直接提交。codex 和 agy 写出了本地文件，但 Git 访问受限，后续由主 Agent 组织回收。实际权限取决于当前沙箱。

## 个人派工规则

需要个人策略时，安装 `hc-voices`，将[模板](skills/hc-voices/templates/voices.local.example.md)中所需章节复制到 `~/.config/herdr-ensemble/voices.local.md`（放在技能目录外可避免升级覆盖），替换或移除示例行。读取时优先使用宿主原生文件读取工具并传入展开后的绝对路径；也可在宿主私有用户指令中可选内联精简版硬性 `Policies`，让固定指派免读盘核验。四个章节均可选。

- `Policies` 写硬性限制和审批范围，`Inventory` 列可用资源（可附软偏好），`Presets` 直接将角色或别名映射到已验证配置或 `hc templates` 原生模板，`Knowledge` 记本地实测经验与派工提示。
- 预设与团队的选择、补齐字段和按已知能力需求推荐见[选型指南](skills/hc-voices/references/selection.md)。
- 已完整解析的固定配置走简短路径，核对 `Policies`、命中的 `Presets` 备注及其引用的 `Knowledge` 条目，并在发送前核实档位、工具与隔离约束，返回约束和授权状态。

**要让个人策略也覆盖指定模型的任务，请在每个担任主 Agent 的宿主用户指令中加入以下内容。**

> 通过 hc 派工前，先用 hc-voices 核对本地策略，包括固定指派、模板和复用会话。若技能不可用，直接读取 `~/.config/herdr-ensemble/voices.local.md` 中的 Policies 和适用的 Presets 备注。核实实际 CLI、供应商、模型、档位、工具与全部匹配限制。绑定、审批和计数保留在宿主私有位置，只向其他技能传递适用约束。每位执行者每次发送前复核授权，包括重试、续发、备用配置和升档。单次批准仅覆盖一位执行者的一次发送。替换单独核对授权，明确覆盖该替换的预授权有效。发送前预留，`confirmed` 后核销一次，仅证明该次 `not_delivered` 时释放，`unconfirmed` 在恢复期间保持挂起。变更或中断后核对私有历史。存疑时暂停受限调用。补按 Enter 的意图尚未核清时禁止重交。按 hc-baton 的草稿规则核实后才可沿用原预留补按一次。

这些指令由主 Agent 执行，工作流之外的直接调用遵循客户端自身的控制规则。

## 维护者回归检查

```powershell
powershell -NoProfile -File .\tests\smoke.ps1
powershell -NoProfile -File .\tests\smoke.ps1 -StaticOnly
powershell -NoProfile -File .\tests\smoke.ps1 -LiveHcTest
powershell -NoProfile -File .\tests\smoke.ps1 -CheckIndex
powershell -NoProfile -File .\tests\smoke.ps1 -CheckInstalled
powershell -NoProfile -File .\tests\smoke.selftest.ps1
powershell -NoProfile -File .\tests\smoke.selftest.ps1 -StaticOnly
```

静态检查、体积上限与退出码均以 Windows PowerShell 5.1+ [冒烟脚本](tests/smoke.ps1)为准（依赖 Windows `where.exe` 与 `%USERPROFILE%`；可选 CLI 缺失报 `WARN`，任一 `FAIL` 退出码为 `1`）。开关可组合使用：

- `-LiveHcTest` 实测临时终端的输出、退出码、终止与清理。
- `-StaticOnly` 跳过 `hc` 与子 CLI 探测及活体终端测试，缺少 `hc` 时静态检查可通过；与 `-LiveHcTest` 同传立即失败。静态 CI 工作流在拉取请求和主干推送时以只读仓库权限对两套脚本运行 `-StaticOnly`，本地默认命令仍探测环境。
- `-CheckIndex` 核对发布文档、技能、`assets/` 与测试脚本是否与 Git 索引一致。
- `-CheckInstalled` 按 SHA-256 比对仓库 `skills/` 与已安装副本（默认 `~/.agents/skills`，可用 `-InstalledSkillsDir` 指定）；分项安装可加 `-Skills hc-baton,hc-score` 仅校验所选子集。
- [负向自测](tests/smoke.selftest.ps1)在隔离临时副本中验证 CRLF、锚点边界、双语链接/安装表一致性、frontmatter YAML 结构检查（键白名单、大小写敏感、重复键、非法 `: `、缩进行与未闭合流式集合）、`hc-audition` 策略边界规则、`-StaticOnly` 参数冲突与缺 `hc` 路径行为（并透传到隔离副本）及 `-CheckInstalled` / `-Skills` 漂移（含隐藏文件）遇违规必报失败。

真实派工、多轮恢复和集成需按[验收场景](docs/refactoring-plan.md#验收场景)另行验证。已测环境、结果和待测项见[验证记录](docs/roadmap.md#5-验证记录)。
