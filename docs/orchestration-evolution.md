# 编排演进与 Swarm 架构讨论记录

2026-12-29 · 路线总览见[路线图](roadmap.md)，仓库分工见[架构说明](architecture.zh.md)，安装与使用见[使用说明](../README.zh.md)。

## 1. 定位与核心边界

- **定位**：面向终端重度用户的极客工具箱，不追求重客户端 GUI 或大众化团队平台（待 `.hc/` 记录协议与 `voices` 策略长期稳定后，再评估是否抽取开放标准）。
- **核心护城河**：纯 Skill 协议 + `.hc/` 文件落盘状态 + 裸 `hc`（`herdr-core`）终端控制 + Git worktree 隔离；专注跨异构 CLI（Claude Code、Codex、OpenCode、agy、pi 等）混编。
- **四条硬底线**：
  1. **零全局持久 hooks**：不向各 CLI 全局配置写入持久 hooks，不绑定单一入口。
  2. **零常驻 Daemon**：日常编排不依赖常驻后台服务或转发守护进程。
  3. **零随 Skill 分发的本地运行时脚本**：根据 `v1.2.x` 在 Windows 下的实测教训（`agy` 默认沙箱与 `codex workspace-write` 会拦截本地 `.ps1` 执行并破坏裸命令前缀放行），需要 100% 确定性的硬约束只能下沉给 `hc` 原生能力、Git 或 OS 沙箱原语，以及第二步按次启停的可选独立伴生桥，不回退为随 Skill 分发的 `.ps1` 脚本。
  4. **四层解耦与上下文瘦身**：严格沿用 `hc-voices`（选型与策略）、`hc-score`（状态与恢复）、`hc-baton`（终端与 worktree）、上层编排技能的分层；所有主 `SKILL.md` 保持精简，细节协议放入 `references/` 按条件懒加载。

## 2. 外部调研与架构否决项

### Orca（`stablyai/orca` `v1.4.324` / `89454c5`）

- 仍默认向各 agent 全局配置写入持久 hooks（如 Claude Code `~/.claude/settings.json` 最多 16 条、Codex `~/.codex/hooks.json` 9 条），且退出时不自动清理；强侵入性作为 `herdr-ensemble` 明确规避的反面教材。
- 编排思路中可参考多 worktree 赛马、decision gate 唤醒等机制，但不引入其侵入式托管与常驻平台模型。

### Antigravity `/swarm` 与文件型 `.hc/board.md` 否决原因

- **并发与沙箱冲突**：`agy /swarm` 的公共消息板由宿主运行时提供中心化原子服务。在纯文件模型下，多个 worker 并发写入主树 `.hc/board.md` 既无文件锁保证（覆盖风险），在 Windows 沙箱（如 Codex `workspace-write`、`agy` 默认沙箱）下 worker 也常无权写入主工作树目录。
- **SSOT 冗余与权威冲突**：`hc-score` 已确立「Lead 单写 `task.md` / `decisions.md`，Worker 只写私有 `report.md`」；若再维护多写 `.hc/board.md` 会造成双份真相源。
- **权限与预算击穿**：若允许 `@verifier` 绕过 Lead 直接打回返工，会同时违背 `Workers never dispatch` 与 `hc-voices` 的宿主私密审批计次（单次授权、族系血缘隔离）。
- **拒绝“伪 Swarm”**：若既没有真正的原子共享消息板，又不允许角色间直接呼应，仍强贴 Swarm 标签只会得到“加了 verifier 的 `hc-chorus`”，因此明确将「协作增强」与「真 Swarm」拆开。

### `herdr-core`（`hc 0.1.23` / `master 5102f7d`）`--doc` 实测与上游 Issue 调研

基于官方 Linux `hc 0.1.23` 隔离实测与上游源码（`master` HEAD `5102f7d`，2026-12-29）核对，`doc` 相关原语尚不足以作为纯 Skill 版 Swarm 原子消息板：

- **API-only，无裸 CLI**：`doc.get` / `doc.set` 在源码 `API_ONLY` 列表中，无 `hc doc` 读写子命令，必须走 `hc connect` 发送 JSON-RPC。
- **整篇 CAS 乐观锁，非原子追加**：`doc.set` 校验 `version`，并发冲突报 `conflict`（实测双进程同版本写入一成一冲突，无静默覆盖），但追加消息须由客户端读全量、改数组、带 `version` 重写并重试。
- **不支持增量读取**：`doc.get` 永远返回整篇 `value`（无游标/offset）；`events.subscribe` / `hc events --doc <NAME>*` 通知仅含 `{name, version}`，不带内容，且断线不重放。
- **持久化、上限与跨机**：原子落盘至 `docs.json`（`server restart` 后保留），单文档序列化上限 1 MiB，无物理删除或 TTL（写 `null` 保留版本号），`on` 支持 SSH 远端机器读写。
- **不自动唤醒终端**：`hc wait` 不支持 `--doc`；写 `doc` 不会唤醒或投递给任何终端，`@mention` 唤醒必须配合 `hc send` 或常驻事件转发进程。
- **沙箱与细粒度权限缺口**：`doc` 复用 `hc` 同一个本地 socket / Windows 命名管道，无法绕过 Codex / `agy` 沙箱拦截（上游 `#224`、`#744`）；且 `hc` API 无 per-client 权限隔离，能连上写 `doc` 即拥有全量 `hc` 终端控制与 shell 级执行权。
- **上游 Issue 现状**：目前尚无 `hc doc`、`doc.append`、消息板、频道日志或 Swarm pub/sub 相关 issue。相关外围拼图包括：
  - `#171`：提议 `--sandbox` + `--allow <grant>` 细粒度终端授权（默认拒绝 `run`/`exec`/`file.write`/`file.edit`，放行协调类命令，并基于会话校验调用者身份）；
  - `#92`：提议 `hc send --notify` 异步回合完成通知；
  - `#212`：提议在子终端注入 `HC_PARENT_ID`；
  - `#122`：提及客户端曾用 `doc.set` CAS 锁凑多端协调，但核心需求仍倾向由 core 原生原语承接；
  - `#482` / `#499`：讨论为 `doc` 补充写者（`actor`）与设备来源信息。

结论：短期不押注等待上游补齐原语，也不强行基于 `hc --doc` 拼装封装。

## 3. 两步走架构演进方案（定型结论）

主体仓库始终保持纯 Markdown Skill，只有确需真横向 Swarm 时才按次挂载可选伴生桥。

### 第一步：纯 Skill 零依赖（吃透 80% 日常场景）

#### P0 — 并行赛马模式（独立新 Skill，候选 `hc-audition`）

与 `hc-chorus`（写权互斥、分工集成）意图正交，独立成 Skill 可避免宿主路由歧义。复用 `hc-baton`（同 `BASE` 扇出隔离 worktree）、`hc-voices`（配对与总预算）、`hc-score`（diff 与测试证据），并直接收编「只读多视角会诊（零 worktree 模式）」与「可选 1–2 轮交叉质疑」。核心设计约束：

- **统一未篡改测试裁判**：选手自报结果仅作参考；评审阶段必须以未被选手改弱的统一测试套件/隐藏校验重跑测试矩阵，检查测试文件 diff，并防范并发测试争抢本地端口或共享缓存。
- **机械门禁先筛 + 匿名盲评**：先按构建/核心单测/禁改范围淘汰不合格方案，再隐藏模型来源，基于 `diff --stat` 与关键分歧输出「测试通过矩阵 + 共识项 vs 分歧边界点」。
- **整包预算预批**：开跑前经 `hc-voices` 一次性核定「N 路选手 + 1 路评审/可选收敛」的总预算上限，避免执行后卡在评审授权。
- **落地方式安全分层**：默认仅提供「整支胜出合入」或「以胜出分支为底 + 明确小补丁清单交单轮收敛执行者并重跑全量测试」；跨分支自由融合标为显式高风险选项并强制独立回归，避免 Lead 亲自拼代码。
- **Windows worktree 兼容与保留边界**：沿用 `hc-baton` 既有回收机制（允许只改文件不强求选手自行 commit，由 Lead 在外层拉 diff、校验与回收）；默认释放落选 worktree 目录以解除文件占用，但保留落选分支 ref（或 patch 摘要）直至用户确认删除。

#### P1 — `hc-chorus` 懒加载评审增强（`references/verifier.md`）

- **不挂 Swarm 招牌、不加 `.hc/board.md`**：保持 `hc-chorus/SKILL.md` 极简，仅在需要时按条件懒加载 `references/verifier.md`，普通 2 人协作零额外上下文开销。
- **维持单写权威**：继续沿用 `hc-score`「Lead 单写 `task.md` / `decisions.md`，Worker 只写私有 `report.md`」。
- **3 项克制增量**：
  1. **Lead 中转路由的常驻复用 `@verifier`**：将 diff 审查与测试验收从 Lead 上下文剥离到可跨 leaf 复用的独立审查终端（写私有验证报告），仍由 Lead 核验 `released`、核对 `hc-voices` 剩余授权后通过 `hc send` 转交返工；
  2. **最大返工轮次硬顶**：防止 `@verifier` 与 worker 在同一缺陷上反复乒乓，达上限后强制升级 Lead 仲裁或换人；
  3. **真实卡滞巡检兜底**：聚焦 `hc wait` 模型下真正会卡死的三种场景——单点弹窗/静默挂起（`status: blocked` 或 `working` 超时无进展）、DAG 依赖停滞定责、返工乒乓死循环。

### 第二步：真 Swarm（`hc-chamber`，按次挂载「用完即焚」微型伴生桥）

仅在确实需要 worker 间横向对话与自主认领任务时，按单次 Swarm 启停一个极小可选伴生程序（无常驻 Daemon），主体仓库依然保持 100% 纯 Markdown Skill：

1. **按会话临时注入 stdio MCP（零全局配置侵入）**
   - MCP 子进程由 CLI 宿主在 shell 沙箱外拉起，worker 继续锁在 `workspace-write` 沙箱内也能通信，且绝不修改用户全局配置：
     - Claude Code：`--mcp-config <临时文件>`；
     - Codex：`-c mcp_servers...`；
     - OpenCode：隔离 `OPENCODE_CONFIG_DIR`（需实测认证态是否保留）；
     - `agy`：优先验证 worktree 级 `.agents/mcp_config.json`（同步写入 `.git/info/exclude` 防误提交）；
     - 不兼容原生 MCP 的 CLI（如默认不走原生 MCP 的 `pi`）：退回私有发件箱文件或按需配扩展。
2. **单次运行专属本地 SQLite（无中心化 Daemon）**
   - 启用 `WAL` 模式与 `busy_timeout`，多个 worker 的 MCP 子进程通过 SQLite 事务共享同一运行库，天然支持原子认领与自增 `seq` 增量读取。
   - **明确边界**：仅覆盖单机多 worktree Swarm（跨 SSH/VPS 远端机仍走 `hc-chorus`）。
   - **Windows 清理顺序**：任务结束时必须先 `hc kill` 全部 worker 并确认 `state: finished`（等待所有 MCP 子进程释放句柄），再导出消息日志归档进 `.hc/<id>/` 并清理 `.db` / `-wal` / `-shm`。
3. **最窄 4 工具面**
   - 仅暴露 `post`、`read(after_seq)`、`claim`、`release`。
   - `run_id` 与成员身份写死在启动参数里，禁止提供任何任意 shell 或文件写入能力，彻底避免暴露全量 `hc` 权限。
4. **消息与唤醒分离 + 事务级硬熔断（无 Daemon 设计）**
   - 写消息先落库；仅带 `@name` 时由桥调用 `hc send --if idle <terminal> '<短指针>'` 轻敲门铃（绝不用 `--force`）。
   - 在 SQLite 事务内原子扣减 `max_rings`（总唤醒次数上限）、最大消息数、单任务最大返工轮次；配合 `hc-voices` 开团前总额度包干审批。超限后只落库不敲门，并标为待 Lead 裁决。
   - **静默巡检与忙时补发（避免多余定时器与抢发）**：静默超时提醒（如 3 分钟无人推进）交由 Lead 现有的 `hc wait --children any --timeout 180` 驱动，醒来顺手 `read(after_seq)` 巡检；忙时补发采用双保险——worker 结束当前轮次前必调一次 `read(after_seq)`，加上 Lead 在 `hc wait` 发现某 worker 刚转 `idle` 且存在未读 `@mention` 时单点补敲。
5. **守住 `hc-score` 最终权威**
   - Swarm SQLite 库仅负责过程沟通与动态认领；写路径边界、正式契约和最终验收依然只认 Lead 单写的 `task.md` 与 `decisions.md`。
6. **立项前置探针门禁**
   - 动手编写伴生桥前，必须先完成约 1 小时的跨 CLI 可行性探针：实测 Claude Code / Codex / OpenCode / `agy` / `pi` 的临时 MCP 注入、OpenCode 隔离 `OPENCODE_CONFIG_DIR` 后 auth 保留情况，以及 Windows 沙箱外 MCP 子进程调用 `hc send` 是否通畅（不触发 `os error 5`）。

## 4. 远期模式收编与暂缓项（P2 / 观望）

| 候选方向 | 处理结论 | 理由 |
| --- | --- | --- |
| 只读多视角会诊（Architecture Council） | **收编进 P0 `hc-audition`** | 本质为零 worktree 的只读版赛马，共享「同题盲跑 → 共识与分歧矩阵」协议，避免新增平级 Skill。 |
| 对抗式攻防（Adversarial Challenge） | **收编进 P0 `hc-audition`** | 作为可选的 1–2 轮交叉质疑阶段并入；代码审查侧 `hc-chorus` 已有跨家族双盲审与仲裁。 |
| 分阶段流水线接力（Staged Pipeline） | **归口 `hc-voices` 预设** | 现有 `hc-chorus`（discovery leaf + 依赖解锁 + 独立复审）与 `hc-maestro` 已具备骨架，仅缺角色梯队映射范式，不单开 Skill。 |
| 纵向闭环迭代 / 长周期里程碑 | **聚焦保留 `hc-cadence`** | 围绕硬指标防作弊、每轮 checkpoint、倒退自动回退与轮次/时间上限演进，补齐现有模式未覆盖的纵向循环原语。 |
| Bot 模式（Slack / GitHub / Linear 常驻转派） | **暂缓 / 观望** | 常驻监听外部事件与后台自醒依赖常驻 Daemon，与当前定位冲突；若未来确有需求，仅以极轻方式切入（`persona.md` + `memory.md` + `Needs you` 标记 + 宿主机 cron / Task Scheduler）。 |

## 5. 落地顺序建议

1. **先补齐底座验证**：完成 `v1.2.3` 去脚本重构后的关键故障恢复实测（`B4`、`C3`）与待发版 `-CheckIndex` 核对。
2. **第一步（纯 Skill）**：先落地 P0 并行赛马 Skill（候选 `hc-audition`，含只读多视角会诊与可选交叉质疑），并同步更新安装矩阵与 `tests/smoke.ps1`；再为 `hc-chorus` 增加懒加载 `references/verifier.md`。
3. **第二步（真 Swarm）**：先执行跨 CLI 临时 MCP 注入与 Windows `hc send` 探针，通过后再立项微型伴生桥与 `hc-chamber`。
