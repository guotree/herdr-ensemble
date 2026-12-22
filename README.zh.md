# herdr-ensemble

[English](README.md) | 简体中文

基于 [herdr-core](https://github.com/herdrdev/herdr-core) 的跨 CLI Agent 技能合集，优先支持 Windows。主 Agent 遵循你指定的分工、顺序和交付范围，补齐其余决策并验收成果。终端管理、事件等待和通信直接使用原生 `hc` 命令。

## 按任务选用

| 你可以这样说 | 使用的技能和交付方式 |
| --- | --- |
| “并行做五项独立的只读检查，汇总结果。” | [hc-baton](skills/hc-baton/SKILL.md) 直接派工并核对回复。 |
| “启动一位审查者，连续审两轮，主 Agent 退出后我还要接管终端。” | **hc-baton** 启动时加上 `--outlive-parent`，核实后交付 `hc attach` 命令。 |
| “推荐一位低成本检索者。沿用我的团队，这次只换实现模型。” | [hc-voices](skills/hc-voices/SKILL.md) 按字段选型，指出能力冲突。 |
| “前后端共用接口，按我指定的两个分支开发，我自己合并。” | [hc-chorus](skills/hc-chorus/SKILL.md) 通过 baton 协调，交付独立分支、工作树和验证证据。 |
| “实现并集成前后端。” | **hc-chorus** 协调依赖、串行合并、独立审查和联合测试。 |

## 安装

**baton** 可单装。**voices** 可单独提供建议，实际派工使用 baton。**chorus 依赖 baton**，可按需搭配 voices 选型。

使用当前检出版本时，将 `skills/` 下所需的完整目录复制或链接到宿主的技能目录（例如 `~/.agents/skills/`），包括参考资料和模板。使用 chorus 时同时安装 `skills/hc-baton` 和 `skills/hc-chorus`。若已有同名技能，核对实际加载路径。

使用已发布的仓库版本时，可通过 skills CLI 安装整套技能。

```bash
npx skills add guotree/herdr-ensemble
```

全局单独安装时按需执行以下命令，选择 chorus 时也要安装 baton。

```bash
npx skills add guotree/herdr-ensemble --skill hc-baton -g
npx skills add guotree/herdr-ensemble --skill hc-voices -g
npx skills add guotree/herdr-ensemble --skill hc-chorus -g
```

## 使用

实际委派需要安装 [herdr-core](https://herdr.dev/core/)（实测 `hc 0.1.23`），并登录需要使用的[子 CLI](skills/hc-baton/references/cli-specs.md)。Windows 环境使用 PowerShell 5.1+ 或 pwsh，并行写任务用 Git worktree 隔离。

- **任务交接**。优先引用已有文档。多轮协作可在 `.hc/<task-id>/` 或约定位置使用[任务书和报告](skills/hc-baton/references/task-delegation.md)。中断后，主 Agent 先核实现有工作再决定是否重新委派。
- **临时接管**。随父进程退出的子终端即使已连接也会同时关闭。可以保持父进程运行并立即接管，或将任务[交接到新会话](skills/hc-baton/references/task-delegation.md#hand-a-terminal-to-the-user)。
- **个人选型**。可将[配置模板](skills/hc-voices/templates/voices.local.example.md)复制到 `~/.config/herdr-ensemble/voices.local.md`。只填 Inventory 即可开始，也可以沿用旧版 R1–R4 表格。硬性限制与授权范围写入 Policies，排序偏好写入 Preferences。旧配置中的明确限制继续生效。
- **协作记录**。每次协作可在 `.hc-chorus/<run-id>/` 下用[任务树](skills/hc-chorus/templates/tree.md)记录依赖。旧任务沿用原路径。逐个确认执行者能读取输入、写回结果和访问 Git 元数据。

[Windows 工作树实测](skills/hc-baton/references/ops-and-recovery.md)中，pi 和 opencode mini 能直接提交。codex 和 agy 写出了本地文件，但 Git 访问受限，后续由主 Agent 组织回收。实际权限取决于当前沙箱，覆盖范围见[路线图](docs/roadmap.md)。

## 个人派工规则

要让已指定模型的任务也遵守个人策略，安装 `hc-voices`，并在每个担任主 Agent 的宿主用户指令中加入以下内容。

> 通过 hc 委派 Agent 前，先用 hc-voices 核对适用策略，包括已指定模型、团队或模板的任务。把限制和授权范围传给 hc-chorus 与 hc-baton。派工前取得必要同意，重试、切换备用模型或追加任务时核对剩余授权。配置变化或恢复任务后重新核实。

同一次协作可以复用策略核对结果，每次派工都要确认实际模型和剩余授权。这些指令由主 Agent 执行。工作流之外的直接调用遵循客户端自身的控制规则。

## 维护者回归检查

```powershell
powershell -NoProfile -File .\tests\smoke.ps1
powershell -NoProfile -File .\tests\smoke.ps1 -LiveHcTest
powershell -NoProfile -File .\tests\smoke.ps1 -CheckIndex
```

默认检查 CLI 帮助与选项、opencode 启动脚本、技能名称与描述、双语 README、文档和技能包的本地文件链接，以及体积限制（入口 5200 字节，每个参考或模板 7500 字节）。
脚本还检查公开模板的六个章节，以及 baton 和 chorus 是否直接引用个人配置路径。

- `-LiveHcTest` 使用三个临时终端验证实际输出、退出码 0 和 17、运行中终止及清理。
- 发布文件暂存后运行 `-CheckIndex`。双语 README、`docs/` 和 `skills/` 下的 Markdown 或冒烟脚本若遗漏暂存或与暂存内容不一致，检查会失败。两个开关可组合使用。

多轮恢复和集成的覆盖范围见[验证记录](docs/roadmap.md)与[验收场景](docs/refactoring-plan.md)。
