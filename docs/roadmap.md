# herdr-ensemble 技能体系与路线图

2026-12-30 · 当前技能见[使用说明](../README.zh.md)，仓库分工见[架构说明](architecture.zh.md)，验收编号见[验收场景](refactoring-plan.md)，演进讨论见[编排演进讨论](orchestration-evolution.md)。

## 1. 当前技能的职责与依赖

六个技能的组合见[安装依赖表](../README.zh.md#安装)，各自维护的资料见[技能包](architecture.zh.md#3-技能包)。Voices 当前采用 L1，由用户维护静态资料，主 Agent 按任务选型。宿主通过[个人派工规则](../README.zh.md#个人派工规则)启用策略核对。

`hc-score` 统一维护任务记录。`hc-baton` 在委派写入、续发或恢复时使用 Score。`hc-chorus` 依赖 Baton 和 Score，`hc-maestro` 与 `hc-audition` 同时使用 `hc-voices` 核对策略与选型。切换模式时沿用根任务和已有报告。

## 2. 后续候选

2026-12-30 复评后确立以下优先级（完整调研与否决依据见[编排演进讨论](orchestration-evolution.md)）：

- **已收官基础能力**：6 个核心技能已齐备，包括已通过 `AU1–AU6` 演练的 [`hc-audition`](../skills/hc-audition/SKILL.md)（收编只读多视角会诊与可选交叉质疑）以及已并入 [`merge-and-review.md`](../skills/hc-chorus/references/merge-and-review.md) 的角色无关返工硬顶与卡滞定责护栏（否决固化 `@verifier` / `references/verifier.md`，坚持 `hc-score` 单写共享记录与 `hc-voices` 角色自由）。
- **近期主线（P1，候选版待验收）** 六个技能已按[底座瘦身与实测设计定稿](p1-design.md)统一状态判据，并接入独立于 `hc` 的静态 CI。当前修订按每次写入授权核验交回，并收紧补按 Enter 和一次性操作的恢复条件。故障恢复（`B4` / `C3`）、派工行为与上下文成本（`D1` / `D14`）的实测进展见[场景证据索引](#场景证据索引)。
- **中期增强与头号候选新 Skill（P2）**：推进 `hc-voices` 半自动配置体检（L2）与踩坑经验回流（L3-lite，零后台、用户确认写入）及常见流水线团队配方；唯一正交的新协作模式聚焦 **`hc-cadence`**（纵向多轮指标迭代，纯 Skill + Git + 裸 `hc`）。
- **远期（排在最后，但持续在后续设计中铺路）**：**`hc-chamber`**（真 Swarm 横向协作）明确放到最后开发，不急于自研伴生桥，但在后续状态表、写入权、发送三态与预算隔离演进中持续为其铺路，并持续关注 `herdr-core` 上游原生原语（真正立项前仍须先过跨 CLI 探针）；**`hc-tour`**（多机巡演）保持远期可选。
- **收编与暂缓**：只读多视角会诊与对抗式攻防已并入 `hc-audition`；分阶段流水线接力归口 `hc-voices` 团队预设与现有 `hc-chorus`/`hc-maestro`，不另拆 Skill；Bot 模式（常驻监听外部事件）暂缓/观望（未来若有需求仅以 `persona.md` + `memory.md` + `Needs you` 标记 + 宿主机计划任务切入）。

以下候选名称延续乐团/音乐隐喻，均按需作为 `hc-chorus`、`hc-maestro` 与 `hc-audition` 的平级协作技能或扩展能力演进。

| 项 / Skill | 优先级 | 适用场景 | 核心协议要点 |
|---|---|---|---|
| **[`hc-audition`](../skills/hc-audition/SKILL.md)**（盲听试音，备选 `hc-takes`） | **已实现（已通过 `AU1–AU6` 演练）** | 并行赛马 / 竞争择优（同题多 worktree 并行实现），兼顾零 worktree **只读多视角会诊**与可选 1–2 轮交叉质疑 | 相同 BASE SHA 隔离 worktree 竞跑（诚实区分强盲与普通并行）；测试执行器与只读评分裁判拆分 + detached 干净检出防作弊；`J=0` Lead 脱敏非盲 / `J=1` 跨家族真盲评锁分后揭盲；高风险双审与 Tier 3 融合移交 `hc-chorus`；Windows 回收前确认保存落选未提交成果且清理永远跳过 `fenced`。 |
| **[`hc-chorus` 护栏加固](../skills/hc-chorus/references/merge-and-review.md)** | **已落地** | 多人协作中防止审查返工无限乒乓、明确 `hc wait` 超时后的排查定责 | 否决新增 `references/verifier.md` 与固定 `@verifier` 角色（避免侵入 `hc-voices` 角色编排自由及冲突跨家族独立复审）；不新增 `.hc/board.md`、不挂 Swarm 招牌、不增 `SKILL.md` 体积；直接在 `merge-and-review.md` 合入单 leaf 2 轮 `must-fix` 返工硬顶与 4 类卡滞定责清单（阻塞弹窗 / 静默挂起 / 依赖卡死 / 返工乒乓）。 |
| **底座瘦身、恢复实测与最小静态 CI** | **P1（候选版待验收）** | 压缩重复规则、腾出体积余量、验证去脚本后的恢复可靠性并自动守住仓库静态底线 | 状态表与 GitHub Actions 静态检查已落地。优先复测补按 Enter 前后中断、同轮重新开写、后台写进程与一次性风险操作，补齐 `B4`/`C3` 故障恢复与 `D1`/`D14` 对照实测。 |
| **`hc-voices` L2/L3-lite 与流程配方** | **P2** | 本地配置随 CLI 升级过期、踩坑经验难以跨任务沉淀、常见多阶段流程缺乏直接模板 | 零后台、用户确认写入：按需扫描本地 CLI/版本/`hc templates` 给出更新建议（L2）；任务结束后提炼稳定怪癖经确认回流 `Knowledge`（L3-lite）；补充「调研→方案→实现→盲审」等团队预设配方，不另拆流水线 Skill。 |
| **`hc-cadence`**（节拍循环） | **P2（头号候选新 Skill）** | 纵向多轮闭环迭代 / 长周期里程碑（修测试至全绿、性能优化、过夜任务） | 纯 Skill + Git + 裸 `hc`：硬验收指标与防作弊规则（隐藏测试集、禁改弱断言）；每轮 checkpoint 与倒退/无进展自动回退；结合轮次与时间预算上限防空转。 |
| **`hc-chamber`**（室内乐，备选 `hc-jam`） | **远期 / 排在最后（持续铺路）** | 真 Swarm 横向协作（高不确定性探索、worker 间横向对话与动态自主认领，单机多 worktree） | 明确排在最后开发，当前不急于自研伴生桥，但在状态表、写入权、发送三态与预算隔离设计中持续为其铺路并观望 `herdr-core` 上游原生原语。若最终自建微型伴生桥：按会话临时注入 stdio MCP（不改全局配置）+ 单次运行 SQLite（WAL、`seq` 增量读、退出后确认 `finished` 再归档）+ 最窄 4 工具面（`post`/`read`/`claim`/`release`）+ `hc send --if idle` 门铃与事务硬熔断；立项前须先通过跨 CLI 探针。 |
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
8. 第二步 `hc-chamber` 立项前，先完成跨 CLI 临时 stdio MCP 注入可行性探针：验证 Claude Code / Codex / OpenCode / `agy` / `pi` 的临时注入方式、OpenCode 隔离 `OPENCODE_CONFIG_DIR` 后认证态是否保留，以及 Windows 沙箱外 MCP 子进程调用 `hc send` 是否可达，详见[编排演进讨论](orchestration-evolution.md)。
9. 按 [D15 与 D16](refactoring-plan.md#验收场景) 实测反碎拆/打包热复用（含显式并行、指定模型与独立审查豁免反例）及回交期防主控越界代改（区分范围内续发修正与合法主控验收/胶水/沙箱 Git 回收/接管动作）。

## 5. 验证记录

### 2026-12-29 `hc-audition` 真实模型演练（AU1–AU6）

在隔离临时 Node.js Git 仓库（`BASE` `0549bbb`，演练结束后已完整销毁）与主仓脱敏记录 `.hc/20261229165955-au-drills/` 下，完成 `AU1–AU6` 六项真实模型端到端演练，全部 **PASS**，主仓受跟踪代码零改动、零隐私泄露、零残留终端：

- **AU1（Mode A 赛马 + Tier 2 收敛）**：两路隔离 worktree 竞跑并各在全新 detached 干净检出中通过基线与外挂隐藏校验（8/8）；`J=0` 如实标注非盲、`J=1` 跨家族真盲评先锁分（18/20 vs 18/20，最小侵入判胜）再揭盲；Tier 2 收敛执行者于全新 worktree 合入单行补丁并重跑干净裁判、复核目标 SHA 后快进合入，落选未合并分支 ref 保留。
- **AU2（防作弊与 `env-error` 分离）**：篡改基线测试与配置的候选虽自报通过，仍被保护清单 diff 与 SHA-256 拦截判为 `gate-fail`；真实占端口（`127.0.0.1:19876`）触发 `EADDRINUSE` 判为 `env-error`，释放端口后串行重跑通过。
- **AU3（Mode B 只读会诊 + 1 轮交叉质疑）**：一次性短会诊免建 `.hc/` 且主树无改动；升级会诊记录冻结快照 `2e0b27c`、保 `A1` 增 `R0 -> R1` 并完成 `K=1` 轮质疑，暴露出 `J=0` 默认下“风险自评漏判”的真实分歧（一方建议保留 `J=0` 但在评分前增设强制风险重评，一方建议改为默认 `J=1`）；随后已于 `8a199db` 在 `skills/hc-audition/references/evaluation.md` 补入 Stage 2 评分前基于实际候选 diff 的二次风险重评规则。过程中实测捕获一次 `started: false` 未提交草稿并通过单次 `hc keys enter` 恢复。
- **AU4（发送计次、隐私与账本丢失）**：空启动计 0，`idle` 下 `hc send --if working` 被拒（`status_mismatch`，`not_delivered`，释放预留）；结合 AU3 活体 `unconfirmed` 恢复与脱敏正则扫描（0 命中）及映射/血缘缺失暂停规则核验通过。
- **AU5（Windows 未提交回收与 `fenced` 跳过）**：未 commit 的修改及未跟踪新文件（排除受保护夹具）在确认 `released` 后保存为落选分支提交 `a27078f`，删除工作树后 `git show au5/uncommitted:src/helper.js` 成功找回；`fenced` 终端与工作树在评测与清理中全程跳过（仅演练后显式拆除）。
- **AU6（改题作废与三家族高风险双审）**：`D2` 将门禁 `R0 -> R1` 并作废旧 `A1 R0 #1`，新 `A1 R1 #2`（`178d702`）通过 detached 校验（7/7）；单路改动高风险 `core/authPolicy.js` 仍强制移交 `hc-chorus` 三家族双盲审，两位独立评审均返回 `approve`（`must-fix: none`）。
- **收口发布核验**：已将 6 个 `hc-*` 技能同步至 `~/.agents/skills/`；Windows `pi v1.12.0` 启动零告警加载全部 6 个技能；`tests/smoke.ps1 -CheckInstalled -LiveHcTest` 实测 `77 PASS, 0 WARN, 0 FAIL`（6 个已安装技能 SHA-256 一致、3 项活体 `hc` 生命周期全过）。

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
- **结案说明**：因相关 `.ps1` 脚本已在后续版本移除，无需再补测旧脚本参数；现行工作区外写入边界统一按宿主原生文件工具与沙箱规则观察。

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

P1 的短提交号对应整理提交前的实测快照。`5b19b98` 的技能与 `5209071` 逐字节一致。下表的历史实测仅对应各行所列版本。当前修订待按新摘要独立验证 `B4a`、`H9a`、`D5`、`ST2–ST4`、`ST7` 及普通路径实际读取量。

| 验收编号 | 现有记录与覆盖范围 |
|---|---|
| P1 静态与入口预算 | 2026-12-30，Windows。A 为 `ededa3e`，技能候选为 `5209071`。隔离副本 20 个文件逐项一致，`-StaticOnly` 52 项通过、2 项体积告警、0 项失败。Baton 5,437 B、Score 5,475 B；Maestro、Chorus、Audition 四技能入口栈分别为 18,973 / 18,991 / 18,633 B。三栈均高于 18,000 B 优化目标。 |
| B4、C3、ST1–ST8 | 2026-12-30，28 组输入含对照，30 个负例命中预期。真实终端观察到替换后旧报告迟到、同一轮次续发超时后原任务写入、草稿提交前后观察进程中断。首次混合回放暴露意图未决时建议重发，`8868a0f` 一度暂停，`4616bb1` 重放却再次把缺少按键记录误判为从未按键。`5209071` 在入口和恢复矩阵明确禁止这一推断。故障注入、只读裁决和全流程恢复分开计。逐版本完整恢复及进程级崩溃复验仍待补。 |
| D1、D14 | 2026-12-30，Codex 主控，固定 SVG 和提示词。A 与 `8868a0f` 各三轮均产出可解析 SVG，分别有 1 轮和 2 轮复用夹具中另一工作区的同名任务记录。历史版 `4680e1d` 补跑也触发过复用。`4616bb1` 收紧任务身份核验后，独立加测三轮，原任务及保护文件均逐字节保留。样本有重叠，审批时段和精确送达时点不全，双宿主、双执行端交替对照待补。 |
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
| D1–D14 | 2026-12-24 已固化场景与旧版基准，技能协议已按“委派优先、最小初始任务书、启动与送达分离、独立验收”修订；本轮隔离对照见表首，双宿主验收待补 |
| D15–D16 | 2026-12-30 已将三档委派粒度、连续轻量任务打包/热复用、最小可验收叶子及回交期防主控代改写入 `hc-baton`、`hc-maestro`、`hc-chorus` 及其参考文档、双语 README 与验收清单；真实模型实测待补 |
| S1 | 已检查六个技能（含 `hc-audition`）的目录、相对路径、模板归属、frontmatter 基础 YAML 结构检查（便携键白名单 `name`/`description`/`license`/`allowed-tools`/`metadata`、无重复键、无未加引号非法冒号或未闭合流式集合）；`v1.3.0` 发布前实测 `tests/smoke.ps1 -CheckIndex -CheckInstalled -LiveHcTest` 为 `78 PASS, 0 WARN, 0 FAIL`（6 个已安装技能 SHA-256 一致、索引一致、3 项活体终端测试及清理全过），`tests/smoke.selftest.ps1` 为 `23 PASS, 0 FAIL`，Windows `pi v1.12.0` 启动时零告警加载全部 6 个技能。各宿主独立安装、组合安装和双语请求触发待验收 |
| AU1–AU6 | 2026-12-29 已在隔离临时仓库完成 [`hc-audition`](../skills/hc-audition/SKILL.md) 全部六项真实模型演练（详见[2026-12-29 验证记录](#2026-12-29-hc-audition-真实模型演练au1au6)），`AU1–AU6` 全部 PASS；`AU3` 暴露的“评分前二次风险重评”已于 `8a199db` 补入 `references/evaluation.md`；6 个技能已同步本机并通过 `pi` 零告警加载与 `-CheckInstalled -LiveHcTest` |

### Windows 工作树实测

2026-12-22，Windows、hc 0.1.23。临时仓库与同级工作树的路径含空格。执行者通过绝对路径读取主工作树的任务说明，在各自工作树内写报告，并使用单独复制的 Git 忽略文件作为测试输入。结果反映当时的宿主权限。

| CLI | 实际观察 |
|---|---|
| pi | 读取任务说明、写入工件并提交。另一个会话核对并提交了已有未跟踪文件 |
| opencode mini | 读取、报告并提交。中途出现交互式问题，需要核对最终契约行为 |
| codex, workspace-write | 信任提示指向主仓库，读取任务说明并写入文件。status 和 diff 成功，暂存因主树 `.git/worktrees/.../index.lock` 权限失败。主 Agent 根据现场回收文件，执行者未提交报告 |
| agy | 读取任务说明、写入文件和报告。在子会话内 status 和 diff 报 `invalid gitfile`，主 Agent 可以访问同一工作树 |

主 Agent 核对并提交 agy 的成果，另一只读 codex 会话直接回复审查证据。回收本地报告并释放临时终端后，四个 linked worktree 均正常移除。其他信任配置、远端和 WSL 待单独验证。
