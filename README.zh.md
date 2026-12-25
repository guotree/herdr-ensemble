# herdr-ensemble

[English](README.md) | 简体中文

![herdr-ensemble — 跨 CLI Agent 编排](assets/hero.svg)

基于 [herdr-core](https://github.com/herdrdev/herdr-core) 的跨 CLI Agent 技能合集，优先支持 Windows。主 Agent 遵循你指定的分工、顺序和交付范围，补齐其余决策并验收成果。终端管理、事件等待和通信直接使用原生 `hc` 命令。

仓库分层、运行边界与状态约定见[架构说明](docs/architecture.zh.md)。

## 按任务选用

| 你可以这样说 | 使用的技能和交付方式 |
| --- | --- |
| “并行做五项独立的只读检查，汇总结果。” | [hc-baton](skills/hc-baton/SKILL.md) 直接派工并核对回复。 |
| “换一个执行者接着做。” | [hc-score](skills/hc-score/SKILL.md) 恢复任务要求、证据和剩余工作，**hc-baton** 核实原终端状态并派发给接手者。 |
| “启动一位审查者，连续审两轮，主 Agent 退出后我还要接管终端。” | **hc-baton** 配合 **hc-score** 记录任务，启动时加上 `--outlive-parent`，核实后交付 `hc attach` 命令。 |
| “推荐一位低成本检索者。沿用我的团队，这次只换实现模型。” | [hc-voices](skills/hc-voices/SKILL.md) 按字段选型，指出能力冲突。 |
| “用 maestro 让更便宜的执行者在当前仓库调查、出方案并改代码，由主 Agent 独立验收。” | [hc-maestro](skills/hc-maestro/SKILL.md) 由一名执行者包揽调查、方案、实现与自测，主 Agent 设定边界、裁决检查点并独立验收。 |
| “前后端共用接口，按我指定的两个分支开发，我自己合并。” | [hc-chorus](skills/hc-chorus/SKILL.md) 通过 baton 协调，交付独立分支、工作树和验证证据。 |
| “实现并集成前后端。” | **hc-chorus** 协调依赖、串行合并、按风险审查和联合测试。 |

## 仓库全景

[![herdr-ensemble 仓库全景概览](assets/herdr-ensemble-overview-hero.svg)](assets/herdr-ensemble-overview-hero.svg)

*点击图片查看高清原图；完整分层、运行边界与状态约定见[架构说明](docs/architecture.zh.md)。*

## 安装

| 用途 | 安装的技能 |
| --- | --- |
| 可重复的单轮只读检查 | `hc-baton` |
| 查看任务记录、整理交接材料 | `hc-score` |
| 核对个人策略或选择执行配置 | `hc-voices` |
| 委派写入、同一任务续发或换人接手 | `hc-baton`、`hc-score` |
| 协调多个相互依赖的任务 | `hc-chorus`、`hc-baton`、`hc-score` |
| 单个执行者调查、方案、实现与自测，主 Agent 独立验收 | `hc-maestro`、`hc-baton`、`hc-score`、`hc-voices` |

需要选型或启用[个人派工规则](#个人派工规则)时，加装 `hc-voices`。固定指派同样要核对适用的授权。

使用当前检出版本时，将 `skills/` 下所需技能的完整目录复制或链接到宿主技能目录（例如 `~/.agents/skills/`），包括参考资料和模板。若已有同名技能，核对实际加载路径。

以下命令从远端仓库安装技能。要使用本地尚未发布的改动，请按上面的方式复制或链接当前工作区中的技能目录。

```bash
npx skills add guotree/herdr-ensemble
```

全局单独安装时，按上面的依赖关系选择相应命令。

```bash
npx skills add guotree/herdr-ensemble --skill hc-baton -g
npx skills add guotree/herdr-ensemble --skill hc-score -g
npx skills add guotree/herdr-ensemble --skill hc-voices -g
npx skills add guotree/herdr-ensemble --skill hc-maestro -g
npx skills add guotree/herdr-ensemble --skill hc-chorus -g
```

## 使用

实际委派需要安装 [herdr-core](https://herdr.dev/core/)（实测 `hc 0.1.23`），并登录需要使用的[子 CLI](skills/hc-baton/references/cli-specs.md)。Windows 环境使用 PowerShell 5.1+ 或 pwsh，并行写任务用 Git worktree 隔离。

- **先派工**。派工前只核对目标范围、写前机械基线和所需授权，不提前诊断内部细节、不预制成品、不抢写验收脚本。条件齐全就一次委派调查、实现与自测到底（用户要求先审方案时，仍由执行者先调查并提出方案）。空终端启动与任务送达分别取证，回交后由主 Agent 独立验收。
- **记录时机**。单轮、可重复的只读检查可直接在终端答复。需要续发时，先把原始要求、首轮回复和证据写入任务记录。写入、存在依赖或需要恢复的任务在首次派发前建档。目标目录只读时，把记录放在可写的外部目录。
- **任务交接**。在 `.hc/<id>/task.md` 建立最小初始[任务书](skills/hc-score/templates/task.md)（只填目标边界、范围、写前基线与回报路由），裁决、状态和验收随执行渐进追加。执行者在同目录的 `report.md` 追加[报告](skills/hc-score/templates/report.md)，只读执行者由主 Agent 代记。共享决定放在根目录的 `decisions.md`，子任务使用 `tasks/<slot>/task.md`，切换协作方式时沿用原任务目录。严禁递归删除共享 `.hc/`，验收并回收后仅清理本次拥有的可释放非 Git 记录。[拆分与收尾示例](skills/hc-score/references/recovery.md#split-and-rejoin)
- **临时接管**。随父进程退出的子终端即使已连接也会同时关闭。可以保持父进程运行并立即接管，或将任务[交接到新会话](skills/hc-baton/references/task-delegation.md#hand-a-terminal-to-the-user)。
- **后台命令**需要退出码时，保留终端，用 `hc wait --json <t>` 和 `hc get --json <t>` 核对进程结束及子进程的数字 `exit_code`，保存日志后再移除。快速退出时 `--rm` 可能提前清除结果。
- **Windows 辅助脚本**。三个脚本（`New-HcTask.ps1`、`Test-HcTaskState.ps1`、`Remove-HcTaskRecord.ps1`）均支持 `-SpecJson <file>`（若把 spec 放在 `.hc/` 下需先创建该目录），可用无管道、无重定向、无命令链（`;`、`&&`、`||`）的单条裸 `powershell -NoProfile -File` 调用，便于前缀匹配并避开 PowerShell 5.1 数组与引号陷阱（直接传 `string[]` 参数时须在当前会话使用 `& '<script>'`，不要在 `-File` 后传 `@(...)`）。请将 `-SpecJson`、`-BackupDir`（须在 `.hc/` 外）、`-RecordOutputPath`（须在 `-TaskDir` 外）与外部 `-RecordRoot` 放在宿主可写根目录内。受限沙箱拦截已安装脚本、主目录配置/shim 或 Git 的表现因宿主而异：`agy` 可能拦截读取/执行工作区外文件（报 `Access is denied`，`-File` 下报 `An error occurred while creating the pipeline`）；Windows Codex `workspace-write` 可读取已安装脚本，但可能以 `AuthorizationManager check failed`（`UnauthorizedAccess`）拦截 `.ps1` 执行，且即使在普通仓库中也可能拦截 `.git/index.lock` 写入。遇到此类拦截时，将该单条命令走宿主授权/提权流程（或调整宿主沙箱配置），不要将脚本复制到业务仓库或手工拼写基线。
- **协作交付**。主 Agent 区分已交付、已验收和已集成，按风险及用户指定要求确定审查深度。要求自行合并时，交付保留的分支、工作树、BASE、HEAD、验证结果和待办项。

[Windows 工作树实测](docs/roadmap.md#windows-工作树实测)中，pi 和 opencode mini 能直接提交。codex 和 agy 写出了本地文件，但 Git 访问受限，后续由主 Agent 组织回收。实际权限取决于当前沙箱。

## 个人派工规则

需要个人策略时，安装 `hc-voices`，将[模板](skills/hc-voices/templates/voices.local.example.md)中所需章节复制到 `~/.config/herdr-ensemble/voices.local.md`，替换或移除示例行。四个章节均可选。

- `Policies` 写硬性限制和审批范围，`Inventory` 列可用资源（可附软偏好），`Presets` 直接将角色或别名映射到已验证配置或 `hc templates` 原生模板，`Knowledge` 记本地实测经验与派工提示。
- 预设与团队的选择、补齐字段和按已知能力需求推荐见[选型指南](skills/hc-voices/references/selection.md)。
- 已完整解析的固定配置走简短路径，核对 `Policies`、命中的 `Presets` 备注及其引用的 `Knowledge` 条目，并在发送前核实档位、工具与隔离约束，返回约束和授权状态。

**要让个人策略也覆盖指定模型的任务，请在每个担任主 Agent 的宿主用户指令中加入以下内容。**

> 通过 hc 派工前，先用 hc-voices 核对本地策略，包括指定模型、团队、模板或复用会话的任务。若技能不可用，直接读取 `~/.config/herdr-ensemble/voices.local.md` 中的 Policies 和适用的 Presets 备注。所有匹配的限制同时生效。无法核实时暂停受影响的派工。解析实际 CLI、供应商、模型、档位与工具，取得必要批准。单次批准仅覆盖一位执行者的一次调用，更大范围以用户明确授权为准。只向 hc-baton 及上层编排技能（如 hc-chorus、hc-maestro）传递适用约束。同一次协作可复用全局规则，逐个执行者核对剩余授权。重试、切换备用配置、升档和续发前复核范围，配置变化或任务恢复后，结合用户明确授权和宿主私有调用历史核实剩余次数。发送结果或剩余额度不明时暂停相应的受限调用。私人绑定和批准记录仅保存在宿主侧。

这些指令由主 Agent 执行，工作流之外的直接调用遵循客户端自身的控制规则。

## 维护者回归检查

```powershell
powershell -NoProfile -File .\tests\smoke.ps1
powershell -NoProfile -File .\tests\smoke.ps1 -LiveHcTest
powershell -NoProfile -File .\tests\smoke.ps1 -CheckIndex
powershell -NoProfile -File .\tests\smoke.ps1 -CheckInstalled
powershell -NoProfile -File .\tests\smoke.selftest.ps1
powershell -NoProfile -File .\tests\hc-score.scripts.test.ps1
```

静态检查、体积上限与退出码均以[冒烟脚本](tests/smoke.ps1)为准（可选 CLI 缺失报 `WARN`，任一 `FAIL` 退出码为 `1`）。开关可组合使用：

- `-LiveHcTest` 实测临时终端的输出、退出码、终止与清理。
- `-CheckIndex` 核对发布文档、技能、`assets/` 与测试脚本是否与 Git 索引一致。
- `-CheckInstalled` 按 SHA-256 比对仓库 `skills/` 与已安装副本（默认 `~/.agents/skills`，可用 `-InstalledSkillsDir` 指定）；分项安装可加 `-Skills hc-baton,hc-score` 仅校验所选子集。
- [负向自测](tests/smoke.selftest.ps1)在隔离临时副本中验证 CRLF、锚点边界、双语链接/安装表一致性与 `-CheckInstalled` 漂移（含隐藏文件）遇违规必报失败。
- [hc-score 脚本测试](tests/hc-score.scripts.test.ps1)覆盖基线采集、状态/验收闸门与非递归安全清理（`H4`、`H5–H10`）。

真实派工、多轮恢复和集成需按[验收场景](docs/refactoring-plan.md#验收场景)另行验证。已测环境、结果和待测项见[验证记录](docs/roadmap.md#5-验证记录)。
