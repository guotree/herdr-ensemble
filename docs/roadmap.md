# `herdr-ensemble` 技能体系规划与拓展路线图

> 基于 `herdr-core` (`hc 0.1.23`) + Windows PowerShell 的多 CLI 技能体系规划。更新日期：2026-12-21。

## 1. 核心三件套（已确立架构）

| 层级 | Skill | 状态 | 定位与职责 |
|---|---|---|---|
| **Layer 1 原语层** | `hc-baton` | 已有（`skills/hc-baton/`） | 底层 `hc` 调度原语：5 个 CLI（`pi` / `opencode mini` / `codex` / `agy` / `hermes`）启动参数与模型校验、Windows 与宿主沙箱护栏、地址绑定、`--if idle` 防竞态、worktree/跨机/恢复手册，以及 `tests/smoke.ps1` 回归门禁。 |
| **Layer 2 选型层** | `hc-voices` | 待建（**P0**） | 声部与角色选型层：维护 `CLI × 模型 × 思考/推理档位 × 角色` 映射与性价比分层（规划 / 实现 / 审查 / 仲裁 / 调研）。 |
| **Layer 3 协作层** | `hc-chorus` | 已有（`skills/hc-chorus/`） | 3–8 叶子并行协作层：不重叠所有权树、冻结契约、`.hc-chorus/decisions.md`、串行合并队列、跨模型 Review、中立冲突仲裁、`.field-guide/` 只追加避坑记忆。 |

## 2. 未来按需拓展（正交候选）

只补真正正交的高频场景，不为凑齐命名拆碎功能：

| Skill | 优先级 | 适用场景 | 核心协议要点 |
|---|---|---|---|
| **`hc-duet`**（二重唱） | **P1** | 双模型盲出方案互搏、发 PR 前背靠背交叉 Review、双实现 A/B 对比 | 两路独立盲出（互相不可见）→ 交叉点对点挑刺 → 主 Agent 收敛定稿并显式列出分歧；最多 2 轮封顶。写代码对比强依赖 `git worktree` 验证跑通。 |
| **`hc-cadence`**（节拍循环） | P2 | 纵向多轮闭环迭代（修测试至全绿、性能优化、过夜任务） | 硬验收指标与防作弊规则（隐藏测试集、禁改弱断言）；每轮 checkpoint 与倒退/无进展自动回退；结合 `--max-turns` / 预算上限防空转。 |
| **`hc-coda`**（尾声交接） | P2 | 跨会话 / 跨 CLI 无损接力与重启后续接 | 生成固定交接单：已验证事实 + 精确文件/行号 + 未决决策 + **已证伪死路** + 下一步验收命令，喂给新终端或 `hc keep` 恢复的会话。 |
| **`hc-tour`**（巡演） | 远期可选 | Windows + WSL + Linux VPS 多机 `--on` 成为高频常态时 | 仅在多机协作高频后再从 `hc-baton` 抽出远端代码同步、结果回拉、算力调度与 SSH/linger 维护。 |

## 3. 设计克制（明确不单拆）

- **不单独拆 `hc-review`**：单模型审查直接用 `hc-baton` + `hc-voices` 选异构声部；高风险双模型盲审归 `hc-duet`；蜂群合并审查归 `hc-chorus`。
- **不单独拆 `hc-worktree`**：它只是隔离手段，统一留在 `hc-baton/references/ops-and-recovery.md`。
- **不单独拆定时任务 / Cron**：直接复用宿主原生调度（如 `agy` `/schedule`、`hermes cron` 或系统计划任务）。

## 4. 推进顺序与前置门禁

### 前置门禁：Windows + 多 CLI 端到端跑通 `git worktree`
在临时测试 Git 仓库用常用 CLI 实测以下 4 个高风险点，并把结论回填至 `hc-baton/references/ops-and-recovery.md`：

1. **Trust 弹窗**：验证将 worktree 统一放在固定父目录（如 `E:\worktrees\<repo>\<branch>`）后，`codex` / `agy` 对子 worktree 是否仍逐路径弹 trust。
2. **`.git` 跨目录指向与沙箱**：worktree 的 `.git` 是指向 `<主仓>\.git\worktrees\<name>` 的文件，实测沙箱下 `git status` / `git diff` / `git commit` 是否被拦截或需 `--add-dir`。
3. **Windows 句柄释放**：实测 `hc kill` → `hc rm` 后，`git worktree remove` 是否会被残余 LSP / Node 进程锁住报 `Permission denied`。
4. **未跟踪文件策略**：约定新 worktree 中 `.env`、`node_modules` 等未跟踪文件的补齐方式（初始化脚本 / junction / 显式说明）。

### 推荐推进节奏
1. **完成 `git worktree` 实测验证**并回填 `hc-baton`（底座彻底稳固，同时让 `hc-chorus` 真正可用）。
2. **构建 `hc-voices`**（基于已核实的 5 CLI 本地模型目录与推理档位）。
3. **推进 `hc-duet`**（先服务方案互搏/盲审，双实现 A/B 依托已验证的 worktree）。
4. **视真实高频痛点**决定是否建设 `hc-cadence`、`hc-coda`（及远期 `hc-tour`）。
