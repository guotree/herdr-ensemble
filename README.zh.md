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

**baton** 可单装。**voices** 可独立核对资源策略或推荐配置，实际派工使用 baton。**chorus 依赖 baton**。已有明确分工时可以直接沿用，启用个人策略的宿主仍需在派工前核对授权。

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
- **后台命令**需要退出码时，保留终端，用 `hc wait --json <t>` 和 `hc get --json <t>` 核对进程结束及子进程的数字 `exit_code`，保存日志后再移除。快速退出时 `--rm` 可能提前清除结果。
- **协作记录**默认放在 `.hc-chorus/<run-id>/`，旧任务沿用原路径。主 Agent 在[任务树](skills/hc-chorus/templates/tree.md)和 `decisions.md` 中跟踪任务状态和契约变更，区分已交付、已验收和已集成。要求自行合并时，交付保留的分支、工作树、BASE、HEAD、验证结果和待办项。

[Windows 工作树实测](skills/hc-baton/references/ops-and-recovery.md)中，pi 和 opencode mini 能直接提交。codex 和 agy 写出了本地文件，但 Git 访问受限，后续由主 Agent 组织回收。实际权限取决于当前沙箱，覆盖范围见[路线图](docs/roadmap.md)。

### Windows agy 主会话的短任务

仅当主 Agent 在 Windows 上使用 agy，每项任务都指定了供应商、模型和思考档位，且使用全新、一次性的本地 pi 或 opencode mini 会话做独立只读短答时，才适用[短任务流程](skills/hc-baton/SKILL.md#3-wait-and-steer)。

- 核实策略、工具权限、隔离和路由后，省去例行 `hc ls` 和重复路径探测。宿主支持并发时，分阶段并行启动、读取状态与屏幕，各条命令独立执行。命名管道拒绝访问时，按[宿主权限流程](skills/hc-baton/references/cli-specs.md#windows-hosts)处理受影响的调用。
- 逐个核对返回地址。只有首轮已完成、实际回复匹配且提示符已稳定时，才能省去该地址的 `hc wait`。排除提示词回显和启动时的 `idle + turn 0`。其余任务按地址等待，只有挂接的子终端集合与目标批次一致时才用 `--children`。
- opencode mini 的 `argv` 可确认传入的 `#档位`。状态栏省略档位，确认实际生效需要额外证据。仅对本次创建且已验收的一次性终端并行清理，仍在运行的先 `kill`，确认结束后再 `rm`。

## 个人派工规则

需要个人策略时，安装 `hc-voices`，将[模板](skills/hc-voices/templates/voices.local.example.md)中所需章节复制到 `~/.config/herdr-ensemble/voices.local.md`，替换或移除示例行。六个章节均可选。

- Inventory 列可用资源，Policies 写硬性限制和审批范围，Preferences 排序，Knowledge 记使用经验。旧偏好与角色备注中的明确限制继续生效。
- Voices 保存命名配置，Teams 绑定角色。优先采用指定团队，其次是 `default`，再其次是旧 R1–R4 表（`legacy`），最后直接选型。即使 `default` 只填了一部分，也仅在明确引用时复用旧绑定，例如 `legacy/R3`。

在每个担任主 Agent 的宿主用户指令中另行加入以下内容，让规则也覆盖指定模型的任务。

> 通过 hc 派工前，先用 hc-voices 核对本地策略，包括指定模型、团队、模板或复用会话的任务。若技能不可用，直接读取 `~/.config/herdr-ensemble/voices.local.md` 中的策略。无法核实时暂停受影响的派工。解析实际 CLI、供应商、模型与档位，取得必要批准，只向 hc-chorus 和 hc-baton 传递适用约束。同一次协作可复用全局规则，逐个执行者核对剩余授权。重试、切换备用配置和续发前复核范围，配置变化或任务恢复后重新核实。私人绑定和批准记录仅留在本地。

单次批准仅覆盖一位执行者的一次调用。更大范围以用户明确授权为准。这些指令由主 Agent 执行，工作流之外的直接调用遵循客户端自身的控制规则。

## 维护者回归检查

```powershell
powershell -NoProfile -File .\tests\smoke.ps1
powershell -NoProfile -File .\tests\smoke.ps1 -LiveHcTest
powershell -NoProfile -File .\tests\smoke.ps1 -CheckIndex
```

默认检查 hc 和可选子 CLI 的帮助与选项、opencode 启动脚本、技能名称与描述、双语 README、文档和技能包的相对文件链接，以及体积限制（入口 5200 字节，每个参考或模板 7500 字节）。还检查公开模板的六个章节和 baton、chorus 对个人配置路径的隔离。可选 CLI 缺失会产生 WARN，FAIL 会使脚本退出码为 1。

- `-LiveHcTest` 使用三个临时终端验证实际输出、退出码 0 和 17、运行中终止及清理。
- 发布文件暂存后运行 `-CheckIndex`。双语 README、`docs/` 和 `skills/` 下的 Markdown 或冒烟脚本若遗漏暂存或与暂存内容不一致，检查会失败。两个开关可组合使用。

真实派工、多轮恢复和集成需按[验收场景](docs/refactoring-plan.md#7-验收场景)另行验证。已测环境、结果和待测项见[验证记录](docs/roadmap.md#5-验证记录)。
