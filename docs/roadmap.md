# herdr-ensemble 技能体系与路线图

2026-12-24 · 当前技能见[使用说明](../README.zh.md)，仓库分工见[架构说明](architecture.zh.md)，验收编号见[验收场景](refactoring-plan.md)。

## 1. 当前技能的职责与依赖

五个技能的组合见[安装依赖表](../README.zh.md#安装)，各自维护的资料见[技能包](architecture.zh.md#3-技能包)。Voices 当前采用 L1，由用户维护静态资料，主 Agent 按任务选型。宿主通过[个人派工规则](../README.zh.md#个人派工规则)启用策略核对。

`hc-score` 统一维护任务记录。`hc-baton` 在委派写入、续发或恢复时使用 Score。`hc-chorus` 依赖 Baton 和 Score，`hc-maestro` 同时使用 `hc-voices` 核对策略与选型。切换模式时沿用根任务和已有报告。

## 2. 后续候选

以下技能名称均为候选，延续乐团/音乐隐喻，均作为 `hc-chorus` 与 `hc-maestro` 的平级协作技能或扩展能力演进。优先观察重复出现的操作，再决定是否独立发布。voices 的用户发起刷新（L2）和持续积累经验（L3）也处于候选阶段。

| Skill | 优先级 | 适用场景 | 核心协议要点 |
|---|---|---|---|
| **`hc-audition`**（盲听试音，备选 `hc-takes`，收编原 `hc-duet`） | P1 | 赛马模式 / 竞争择优（同题多路盲跑、独立方案对比、双实现 A/B 或多实现择优融合） | 相同 BASE SHA、独立 worktree 盲跑防互污染；按统一硬基准（测试/指标）或盲审 rubric 选出胜出者，或择优融合并清理其余工作树；2 路独立作答加限轮交叉质疑作为特例并入。 |
| **`hc-chamber`**（室内乐，备选 `hc-jam`） | P2 | 蜂群协作（类 Swarm / Agent Teams：高不确定性探索、多角色动态认领与互相呼应） | 无死板预设总谱，围绕共享公告板/任务板动态分片与协作，配防卡死巡检（monitor）；优先采用受控公告板路由以守住 `hc-voices` 预算与审批边界，视底座能力再评估 peer 直连。 |
| **`hc-cadence`**（节拍循环） | P2 | 纵向多轮闭环迭代（修测试至全绿、性能优化、过夜任务） | 硬验收指标与防作弊规则（隐藏测试集、禁改弱断言）；每轮 checkpoint 与倒退/无进展自动回退；结合轮次与时间预算上限防空转。 |
| **`hc-coda`**（尾声交接） | P2 | 跨 CLI 交接工具 | 观察是否需要从 Score 的任务和报告中自动提取交接摘要。 |
| **`hc-tour`**（巡演） | 远期可选 | Windows + WSL + Linux VPS 多机 `--on` 成为高频常态时 | 仅在多机协作高频后再从 `hc-baton` 抽出远端代码同步、结果回拉、算力调度与 SSH/linger 维护。 |

## 3. 现有能力的复用

- 单次审查由 Baton 派发，可用 Voices 选择模型。Chorus 的[集成审查](../skills/hc-chorus/references/merge-and-review.md)涵盖跨家族复审、高风险第二位盲审者及限轮仲裁。
- 写入前由 Score [记录工作区状态](../skills/hc-score/references/recovery.md#before-writes)。工作树创建、路径核验、成果回收和释放见 Baton 的[操作与恢复](../skills/hc-baton/references/ops-and-recovery.md)。
- 定时触发交给宿主或系统计划任务。
- Score 的[任务书](../skills/hc-score/templates/task.md)首次派工仅保存最小核心，裁决、状态与独立验收随执行追加；[报告](../skills/hc-score/templates/report.md)按次追加。变更影响范围见[决策与依赖](../skills/hc-score/references/decisions.md)。

## 4. 待验证事项

1. 按 [B1a](refactoring-plan.md#验收场景) 在 Windows agy 主会话复测真实 pi 和 opencode mini 短答，分别记录准备、启动、等待、验证和清理耗时，以及宿主实际弹出的审批次数。按[短任务流程](../skills/hc-baton/references/cli-specs.md#windows-agy-short-checks)核对适用条件。
2. 用虚构策略在各宿主验证固定指派、模板和复用会话的授权范围，以及并行、重试、续发和恢复时的处理。补充各宿主的单装发现和双语触发记录。
3. 补充丢失聊天历史后恢复、各 CLI 换终端续接、不同 Windows 信任与沙箱配置、远端和 WSL 的路径映射。协作演练保留逐次集成、复审与最终测试证据。
4. 对比精简前后的固定配置策略核对、短答委派与小规模集成。记录实际读取内容、工具调用、审批次数、审查调用、耗时和 token 消耗（宿主可提供时），同时核对原有授权、验收和恢复行为。
5. 按 [M1–M3 和 H1–H10](refactoring-plan.md#验收场景)补齐跨 CLI 与跨宿主实测，覆盖执行者替换、跨模式交接、报告缺号、已合并成果重新验收和非 Git 记录清理。
6. 按 [D1 和 D14](refactoring-plan.md#验收场景)在相同 SVG 副本、用户输入和配置下对新旧版本各跑至少三轮真实模型对照。逐宿主比较冒烟基线时使用同一脚本版本、相同开关与同一 CLI 环境，并逐项比对 PASS/WARN 标签；`-CheckIndex` 仅在发布快照与索引一致后运行。对照前分别固定旧版与新版完整技能快照（完整包字节摘要）并核实宿主实际加载路径，确认加载副本与快照一致。记录请求、命令发起、有效送达、完成与最终交付五个时间点，单列宿主审批等待，逐轮核对派工前零实质诊断、零预制成品、派工后零平行重复调查、回交后独立验收及 `.hc/` 清理边界。
7. 协议细化（`active / fenced / released / readonly`、`confirmed / not_delivered / unconfirmed`、三类权限域、清理删除前复核与结果留存）尚待真实模型场景实测（B4/D5/M2/M3/D9/D11/D12/D13/C3/W2；`H4` 与 `H5–H10` 在 `v1.1.0` 曾由当时内置、后续版本移除的 `tests/hc-score.scripts.test.ps1` 覆盖，现行原生工具流程待在隔离副本复验），并在与 D1/D14 新旧对照前用 `-CheckInstalled` 完成各宿主已安装技能副本的同步与摘要核对。

## 5. 验证记录

### 2026-12-25 去运行时脚本与 Windows 双宿主 hc 零额外弹窗实测

- **架构精简**：移除运行时脚本 `skills/hc-score/scripts/`（`New-HcTask.ps1`、`Test-HcTaskState.ps1`、`Remove-HcTaskRecord.ps1`）与 `tests/hc-score.scripts.test.ps1`（相关脚本存在于 `v1.1.0` tag，并于后续版本移除），保留 `v1.1.0+` 协议改进；日常编排统一为裸 `hc` 命令 + 宿主原生文件工具 + Git 原生基线，`.hc/` 默认保留不自动删除并加入仓库 `.gitignore`。
- **Windows `agy` 两轮只读实测**（`t18y`，`pi` + DeepSeek Flash `low`、`--tools read,grep,find,ls --no-session --no-skills`，派发 → 子代理追问范围 → 主代理 `hc send` 续发 → `hc kill`/`get`/`rm`）：宿主原生 `read_file` 直读 `~/.config/herdr-ensemble/voices.local.md`（0 Shell 调用、0 拒绝）；全程 0 次 `.ps1`、0 个 `.hc/` 文件、0 仓库改动、0 次追问期用户介入；11 条裸 `hc` 命令（`run`×1、`wait`×2、`get`×3、`read`×2、`send`×1、`kill`×1、`rm`×1）在前缀放行后无额外审批弹窗。
- **Windows `codex v0.180.0`（`workspace-write`）实测**（`t18z`，显式 `-m syncwhale/codex/gpt-6.2-sol -c model_reasoning_effort="low"`）：`~/.config/herdr-ensemble/voices.local.md` 沙箱内可直接读取（`readable=true`）；`hc --version` 退出码 `0`；`hc ls` 退出码 `5`（`拒绝访问。 (os error 5)`，与 `agy` 同属 Windows 命名管道单一边界）；`git status --short` 退出码 `0`。
- **Windows `codex v0.180.0`（`workspace-write`）全链路并行实测**（主会话预配 `["hc"]` 前缀规则，加载已更新本机技能）：沙箱内直读 `voices.local.md` 与 5 个技能；并行派发 `t191` 与 `t192`（均为 `codex -s read-only -m syncwhale/codex/gpt-6.2-sol`）；子代理 B 提出范围内澄清问题后由主代理直接 `hc send` 答复（0 次用户介入）；全程 0 次运行时 `.ps1` 调用、0 个新建 `.hc/` 文件（前后均为 137 个）、`hc kill` → `hc get` 确认 `finished` → `hc rm` 回收并复查 `not_found`、`git status --short` 保持原样 20 项；复核发现的 5 处现行文档措辞微瑕已同步补齐。
- **Windows `codex v0.180.0`（`workspace-write`）`hc-maestro` 单执行者写入闭环实测**（独立 worktree `exp/maestro-compat-check`，`t195` `pi` DeepSeek Flash `high`）：严格遵守先派工不预诊；执行者经 `A1 R0 #1 checkpoint` 回交修改方案后，主代理直接裁决 `D1` 并通过 `hc send` 同会话续发（0 次用户转达）；`#2 done` 后主代理核验 `released`、复跑两套测试并 `kill`/`rm` 回收终端，保留未暂存改动与 `.hc/`，`main` 主干零改动；全程 0 次运行时 `.ps1` 调用（仅仓外 `git worktree add` 触发 1 次提权，`hc` 命令零弹窗）。
- **Windows `agy` `hc-chorus` 双 worktree 并行写入与分支交付验证**（`exp/chorus-compat-smoke` + `exp/chorus-compat-doc`，`t196`/`t197` 均为 `pi` DeepSeek Flash `high`）：原生文件工具建根任务与两子任务书、并行派发并各自提交、主代理独立验收 diff 范围/`released`/LF/链接与两套测试后回收终端，`main` 主干零改动；全程 0 次运行时 `.ps1` 调用、0 次人工介入。实测同时暴露 `v1.2.1` 中 `hc-baton`/`hc-chorus` 的 `compatibility` 字段未加引号含 `: ` 导致 `pi` 报 YAML 告警并跳过加载；随后核实 Codex 内置 `quick_validate.py` 的白名单（`name`/`description`/`license`/`allowed-tools`/`metadata`）不接受 `compatibility` 且 Codex/agy 运行时均不消费该字段，故在 `v1.2.3` 移除顶层 `compatibility`，改由 `tests/smoke.ps1` 与 `tests/smoke.selftest.ps1` 做基础 YAML 结构检查（便携键白名单、无重复键、无未加引号非法冒号或未闭合流式集合）。
- **Windows `agy` + `codex` `v1.2.3` 只读调研与边界复核实测**：`agy` 经 `hc-baton` 并行派发 3 路 `pi` DeepSeek Flash `low`（`t19j`/`t19m`/`t19k`），派工前 0 源码预读、0 `.hc/`、0 `.ps1`、0 人工介入，遇终端回滚截断自主补取；`codex` 经 `hc-maestro` + `hc-score` 单执行者两阶段调研（`t19h`，`codex -s read-only`），`A1 R0 #1 checkpoint` 后续发实测遇到粘贴草稿但 `started: false`，主控核对完整原草稿后以 `hc keys t19h enter` 单次补提交恢复（0 重复粘贴、0 人工介入）。据此补齐 5 项一致性改进：`started: false` 补按 Enter 恢复规则、终端直出回复 ~80 行防截断提示、`smoke.ps1` 异常清理先 `kill` 确认 `finished` 再 `rm`、`smoke.ps1` 流式集合闭合检查与文档/台账口径对齐、`released` 停写核查依据记录粒度；相关改动及盲审修复待发版前补跑 `-CheckIndex` 与 `pi` 重新加载核对。
- **静态回归（`v1.2.3` 基线）**：`tests/smoke.ps1 -CheckInstalled`（沙箱外）实测 `63 PASS, 0 WARN, 0 FAIL`（5 个已安装技能 SHA-256 一致、零体积告警）；`tests/smoke.selftest.ps1` 为 `18 PASS, 0 FAIL`。
- **本轮优先待办**：单执行者（Maestro）与双 worktree 并行（Chorus）写入闭环均已实测通过；本轮优先待补多轮故障恢复（B4/C3）与新旧对照基准（D1/D14）实测，其余待验明细见第 4 节。

### 2026-12-25 Windows 双宿主沙箱与 `-SpecJson` 实测（历史记录，相关脚本已移除）

- `New-HcTask.ps1`、`Test-HcTaskState.ps1`、`Remove-HcTaskRecord.ps1` 均已支持 `-SpecJson`（`Direct`/`Spec` 参数集、PascalCase/snake_case 别名、原始 JSON 重复键预扫与显式 `null` 布尔拒绝、`Ordinal` 白名单校验、独占备份目录与 `files/<scope>/` 命名空间隔离、叶节点 reparse 检查、原子父 `manifest.json` 更新与完整回滚）；`tests/hc-score.scripts.test.ps1` 实测 `52 PASS, 2 SKIP, 0 FAIL`（`T1–T23` 通过，仅 `T6 H7` 与 `T18` 两个 NTFS junction 用例按预期在沙箱内跳过），`tests/smoke.selftest.ps1` 为 `13 PASS, 0 FAIL`，`tests/smoke.ps1` 为 `52 PASS, 4 WARN, 0 FAIL`（4 项 WARN 为沙箱访问限制导致的 CLI 帮助读取受限，零体积告警）。
- **Windows `agy` 默认沙箱**：读取或执行 `~/.agents/skills/hc-score/scripts/New-HcTask.ps1` 被拒（`&` 报 `Access is denied`，`powershell -File` 报 `An error occurred while creating the pipeline.`）；在 `herdr-ensemble` 本仓库内部工作时其工作区内副本可执行（仅限本仓库自身观察，不建议将脚本复制到业务仓库），普通仓库 `git` 可用。
- **Windows `codex v0.180.0` `workspace-write` 实测**（`--no-daemon -s workspace-write`，独立临时 Git 仓库，用户批准目录信任后运行；结束后已释放临时终端并清理临时目录）：读取 `~/.agents/skills/hc-score/scripts/New-HcTask.ps1` 成功（`Test-Path`=`True`，`Get-Content` 可读），创建 `.hc\` 并写入 `*.spec.json` 成功；但所有 `powershell -NoProfile -File` 调用（已安装副本与仓库副本，`P1–P4`）均以退出码 `1` 失败，报错 `AuthorizationManager check failed.`（`UnauthorizedAccess`），且普通（非 worktree）仓库下 `git add` 以退出码 `128` 失败（`Unable to create '.../.git/index.lock': Permission denied`）。`P5` 因未生成任务目录未运行。
- **待补**：因 `P1–P4` 在 `AuthorizationManager` 阶段即退出，Codex `workspace-write` 下不经 `.ps1` 的工作区外写入边界（`$env:TEMP` 与非 `$env:TEMP` 的 `-BackupDir`/`-RecordOutputPath`）尚待单独验证。

### 2026-12-24 协议细化与分层体积上限冒烟验证（历史脚本基线）

- `tests/smoke.ps1` 改用按加载频率分层的体积上限（具体阈值以[冒烟脚本](../tests/smoke.ps1)为准）。
- 当时脚本版本在 Windows 实测：沙箱内默认检查 `50 PASS, 4 WARN, 0 FAIL`；沙箱外 `-LiveHcTest` 为 `61 PASS, 0 WARN, 0 FAIL`（临时终端 `t17g`、`t17h`、`t17j` 均正常释放）。后续新增 LF、双语一致性、文内锚点与 `-CheckInstalled` 后，检查项总数已增加，最新数据以实跑为准。
- 待补：真实模型场景实测（`B4/D5/M2/M3/D9/D11/D12/D13/C3/W2`）、各宿主已安装副本同步（`~/.agents/skills/`）以及 D1/D14 新旧对照。

### 2026-12-24 委派优先与清理边界重构

- **旧版基准与对比口径**：见[委派优先与对比基准](refactoring-plan.md#委派优先与对比基准)。
- **静态与临时目录实测（非真实模型对比证据）**：
  - `H5–H10` 在独立 `$env:TEMP` 沙盒中实测按归属清单非递归清理：多任务兄弟目录保留（H5）、未知文件与 `.hc/.gitignore` 保留（H6）、Windows NTFS junction 不跟随且外部目标 `canary.txt` 与未拥有链接完好（H7，沙箱外独立运行，因沙箱禁止创建 junction）、活跃写入权/依赖跳过（H8）、中断/未验收/`--outlive-parent` 待接管跳过（H9）、无归属历史格式保留（H10），6 例全部 PASS。
  - 文档与冒烟脚本：`tests/smoke.ps1` 的 `Test-DocumentLinks` 新增 GFM 标题 `#anchor` 校验（临时副本注入失效锚点返回退出码 1）；全仓 0 个 CRLF 文件。
  - Windows `tests/smoke.ps1` 实测：沙箱内默认静态检查 48 PASS、4 WARN、0 FAIL（4 个 `PATH:*` 与 `agy flags` 已 PASS；4 个 WARN 分别为 `opencode.cmd shim`、`codex flags`、`codex debug flags`、`pi flags`）。沙箱外 `-LiveHcTest` 为 59 PASS、0 WARN、0 FAIL（`48` + 沙箱外通过的 5 项子 CLI/shim 检查 + 6 项实时终端生命周期检查 = `59`，释放临时终端 `t16n`、`t16p`、`t16q`）。独立临时 Git 仓库 `-CheckIndex` 为 49 PASS、4 WARN、0 FAIL。
  - 待补：新旧版本相同 SVG 副本各三轮真实模型对照（D1 / D14）。

### 2026-12-24 任务记录重构

重构时在 Windows 上用 pwsh 运行[冒烟脚本](../tests/smoke.ps1)，结果为 53 PASS、0 WARN、0 FAIL。五个技能均通过格式检查。脚本检查 `task.md` 和 `report.md` 的模板归属，临时副本中加入重复任务书后，脚本按预期返回 1。模拟交接与临时 Git 仓库实验见下方 H1–H4。

### 2026-12-22 终端和发布检查

当时使用 Windows 和 hc 0.1.23。通过项数随可用 CLI、脚本版本和开关变化。

| 检查 | 操作 | 观察结果 |
|---|---|---|
| 后台任务 | [冒烟脚本](../tests/smoke.ps1) 加 `-LiveHcTest` | 成功任务输出唯一标记，失败任务的 wait 和 get 均返回退出码 17。第三个终端从 live 转为 finished，三个地址均清理成功 |
| 快速退出 | 分别用退出码 0 和 17 启动带 `--rm --no-notify` 的后台程序，退出后再 wait | 两次均返回 not_found。按[操作指南](../skills/hc-baton/references/ops-and-recovery.md)保留终端后可取回退出码 |
| 工作树基线 | 在临时仓库让当前分支比目标分支多一个无关提交，按[工作树示例](../skills/hc-baton/references/ops-and-recovery.md)新建分支并检出已有分支 | 新分支从指定 SHA 起步，合并只带入任务文件。已有分支携带的无关文件可在合并前通过三点差异发现 |
| 参数判断 | 向脚本的帮助检查函数传入非零退出、仅含 `--only`、仅含 `--interactive`、缺少 idle 的样例 | 分别识别帮助失败、缺少 `--on`、缺少 `-i`、缺少必要状态。保留 idle 并增加 done 时提示复核 |
| 异常返回 | 模拟 wait 与 get 退出码冲突、字符串退出码、空退出码、等待超时、输出不符、启动响应丢失 | 6 例均判失败并执行清理。启动响应丢失时通过唯一名称找回地址 |
| 发布快照 | 在独立临时 Git 仓库暂存发布文件，Windows PowerShell 5.1 使用 `-CheckIndex -LiveHcTest`，pwsh 使用 `-CheckIndex` | 分别通过 48 项和 42 项，均为 0 WARN、0 FAIL。临时终端运行 PowerShell 命令 |
| 策略边界 | 在临时副本移除公开模板的 Policies 标题，并在 baton、chorus 入口加入个人配置路径 | 三项对应检查均报错，脚本退出码为 1 |
| 暂存遗漏 | 分别修改已暂存的模板、增加未跟踪的文档 | 两种遗漏均使 `-CheckIndex` 返回 1 并列出对应文件 |

### 场景证据索引

| 验收编号 | 现有记录与覆盖范围 |
|---|---|
| B1–B3 | 已演练五项独立只读任务、同会话两轮复审、独立上下文、长报告追问和 D2 替代 D1。PowerShell 临时终端验证了回调地址和父终端退出后的接管。按 Score 格式追加报告、核对版本的跨 CLI 复测待补 |
| B1a | 优化前的 Windows agy 实测中，两个子任务均回复，整轮约 3 分钟，遇到管道拒绝访问和多轮宿主审批。优化后仅用两个 PowerShell 终端模拟首轮完成，分别报告 done 和 idle。并行启动、并行 get 与 read、并行 kill、确认后并行 rm 共 4 轮 10 条命令。真实耗时及审批次数待复测 |
| B1b | 同一临时父终端下模拟三种状态。全组等待在 2 秒时超时，按地址等待已完成项立即返回。启动中的 idle 终端报告 ended 为 true、turn 为 0，屏幕只有提示符。带 `--outlive-parent` 的长任务在父终端退出后仍为 live。测试终端已清理 |
| B4 | [恢复步骤](../skills/hc-score/references/recovery.md)覆盖运行中、已交付和意外退出。三种丢失历史场景均待单独留证 |
| V1–V2 | 已演练仅清单、缺少资料、字段覆盖和权限冲突。四章节 Presets 的团队选择、部分 default、个人资料一致性及实际启动配置待补脱敏记录 |
| V3–V4 | [个人派工规则](../README.zh.md#个人派工规则)覆盖指定模型及单次与多轮授权。多条策略同时命中、缺少技能时的直接核对及多宿主真实派工仍待逐项验收 |
| W1–W2 | [Windows 工作树实测](#windows-工作树实测)按 CLI 记录读写、提交、回收与清理结果 |
| C1–C2 | 临时项目演练过独立分支交付、按依赖集成、契约变更和跨模型复审。2026-12-25 已完成 Windows `agy` `hc-chorus` 双 worktree 并行写入与分支交付验证（`exp/chorus-compat-smoke` + `exp/chorus-compat-doc`，零运行时 `.ps1`、零人工介入）。逐次合并、审查和联合测试结果待补充 |
| C3 | 早期演练验证过任务树恢复。待从 `.hc/<id>/task.md` 恢复包含已合并、阻塞和可继续子任务的协作，核对实际目标与待办 |
| M1–M3 | 早期版本曾演练一次非 Git 单文件视觉任务（不含现行 M1 中断恢复留证）。2026-12-25 已完成 Windows `codex` `hc-maestro` worktree 写入闭环实测（先派工不预诊、`checkpoint` 同会话续发与独立验收，零运行时 `.ps1`）。现行 M1 非 Git 中断恢复、M2 多轮改判和 M3 升档流程待实测 |
| H1–H3 | 2026-12-24，两个独立会话用模拟记录推演单人拆分再收尾、迟到和重复通知、API → SDK → Web 依赖变化。跨工作树真实派工、缺号报告和故障恢复仍待实测 |
| H1、H4 | 2026-12-24，Windows 临时 Git 仓库。两个工作树分别复制并核验未跟踪样例。目标有暂存修改，直接合并被拒绝。独立工作树集成后快进目标，原有暂存和未暂存差异及受保护内容核对一致。另行覆盖未跟踪与被忽略文件，Git 清单和差异相同，SHA-256 均检出变化，备份还原成功（H4 为旧版脚本/临时仓库实测；现行原生工具流程待在隔离副本复验） |
| H5–H10 | 2026-12-24，Windows 临时目录沙盒完成 6 项非递归自有清理实测（H7 NTFS junction 在沙箱外独立验证），兄弟任务、未知文件、`.hc/.gitignore`、外部链接目标与未拥有链接、活跃/依赖、中断/待接管及历史格式均保留（旧版脚本实现；现行原生工具流程待复验） |
| D1–D14 | 2026-12-24 已固化场景与旧版基准，技能协议已按“委派优先、最小初始任务书、启动与送达分离、独立验收”修订；相同 SVG 副本新旧各三轮真实模型对照（D1 / D14）待授权实测 |
| S1 | 已检查五个技能的目录、相对路径、模板归属、frontmatter 基础 YAML 结构检查（便携键白名单 `name`/`description`/`license`/`allowed-tools`/`metadata`、无重复键、无未加引号非法冒号或未闭合流式集合）；`v1.2.3` 已核实临时发布副本索引一致性及 Windows `pi` 启动时 5 个技能零告警加载，当前未发布改动待发版前重跑 `-CheckIndex` 与 `pi` 加载复核。各宿主独立安装、组合安装和双语请求触发待验收 |

### Windows 工作树实测

2026-12-22，Windows、hc 0.1.23。临时仓库与同级工作树的路径含空格。执行者通过绝对路径读取主工作树的任务说明，在各自工作树内写报告，并使用单独复制的 Git 忽略文件作为测试输入。结果反映当时的宿主权限。

| CLI | 实际观察 |
|---|---|
| pi | 读取任务说明、写入工件并提交。另一个会话核对并提交了已有未跟踪文件 |
| opencode mini | 读取、报告并提交。中途出现交互式问题，需要核对最终契约行为 |
| codex, workspace-write | 信任提示指向主仓库，读取任务说明并写入文件。status 和 diff 成功，暂存因主树 `.git/worktrees/.../index.lock` 权限失败。主 Agent 根据现场回收文件，执行者未提交报告 |
| agy | 读取任务说明、写入文件和报告。在子会话内 status 和 diff 报 `invalid gitfile`，主 Agent 可以访问同一工作树 |

主 Agent 核对并提交 agy 的成果，另一只读 codex 会话直接回复审查证据。回收本地报告并释放临时终端后，四个 linked worktree 均正常移除。其他信任配置、远端和 WSL 待单独验证。
