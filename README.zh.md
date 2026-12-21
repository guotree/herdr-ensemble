# herdr-ensemble

[English](README.md) | 简体中文

基于 [`herdr-core`](https://github.com/herdrdev/herdr-core)（`hc`）的轻量多 CLI Agent 技能合集。**Windows 优先、零重型包装壳、直调原生 `hc`。**

> **为什么不套 Python / Unix 调度器外壳？**
> 社区不少编排脚本强依赖 Unix `fcntl` 或用 `sleep` 轮询。本套技能坚持直调原生 `hc` 命令：
> - 原生兼容 Windows PowerShell 与 Windows 宿主沙箱（例如匹配 Codex `~/.codex/rules/default.rules` 中的裸 `hc` 放行规则）；
> - 直接利用 `hc wait --children any|all` 的事件阻塞与子 Agent `hc send <parent>` 主动汇报，零轮询；
> - 完整保留 `--on <machine>` / WSL `--via` 跨机编排与 `--rm --no-notify` 慢命令非阻塞托管能力。

## 包含的 Skills

| Skill | 层级 | 状态 | 职责 |
| --- | --- | --- | --- |
| [**`hc-baton`**](skills/hc-baton/SKILL.md) | 原语层 | 可用 | 通过 `hc` 启动、等待、纠偏、恢复与清理 5 个交互式子 CLI（`pi`、`opencode mini`、`codex`、`agy`、`hermes`）。采用渐进式揭露，按需加载 [cli-specs.md](skills/hc-baton/references/cli-specs.md) 与 [ops-and-recovery.md](skills/hc-baton/references/ops-and-recovery.md)。 |
| [**`hc-chorus`**](skills/hc-chorus/SKILL.md) | 协作层 | 可用 | 严格建在 `hc-baton` 之上的 3–8 叶子并行协作协议：不重叠所有权树、冻结契约、`.hc-chorus/decisions.md`、串行合并队列、跨模型/堆叠 Review、中立冲突仲裁与 `.field-guide/` 只追加避坑记忆。 |
| **`hc-voices`** | 选型层 | 规划中 | 声部与角色选型层（`CLI × 模型 × 思考/推理档位 → 角色`映射与性价比分层）。 |

完整的后续拓展规划与 `git worktree` 验证前置门禁见 [docs/roadmap.md](docs/roadmap.md)。

## 环境要求

- [`herdr-core`](https://herdr.dev/core/)（已验证基线 `hc 0.1.23`）
- Windows PowerShell 5.1+ 或 `pwsh`（核心规范同样适用于 Unix / WSL）
- Git（并行写任务隔离依赖 `git worktree`）
- 按需安装并完成登录的任意子 CLI：`pi`、`opencode`、`codex`、`agy`、`hermes`

## 安装

### 方式一：使用 Vercel skills CLI

```bash
# 安装全部 skills
npx skills add guotree/herdr-ensemble

# 仅安装单个 skill（加 -g 为全局安装）
npx skills add guotree/herdr-ensemble --skill hc-baton -g
npx skills add guotree/herdr-ensemble --skill hc-chorus -g
```

### 方式二：手动复制或软链接

将 `skills/hc-baton` 与 `skills/hc-chorus` 复制或链接到对应 Agent 的 skills 目录（例如 `~/.agents/skills/`）。

## 仓库结构

```text
herdr-ensemble/
├── README.md
├── README.zh.md
├── docs/
│   └── roadmap.md                         # 技能体系规划与拓展路线图
├── skills/
│   ├── hc-baton/                          # 底层 hc 调度原语（指挥棒）
│   │   ├── SKILL.md
│   │   └── references/
│   │       ├── cli-specs.md               # 5 CLI 启动模板、模型/思考语法矩阵与验证规则
│   │       └── ops-and-recovery.md        # worktree、跨机/WSL、慢命令托管、退出码与恢复矩阵
│   └── hc-chorus/                         # 3-8 叶子并行协作协议（合唱团）
│       ├── SKILL.md
│       ├── references/
│       │   └── merge-and-review.md        # 串行合并队列、中立仲裁、Review 与 .field-guide/
│       └── templates/
│           └── leaf-brief.md              # 叶子任务书模板
└── tests/
    └── smoke.ps1                          # 维护者回归冒烟检查（PS 5.1+）
```

## 回归检查

升级 `hc`、子 CLI 或修改技能文档后，可运行仓库根目录的只读冒烟检查（无需修改任何现有终端）：

```powershell
# 只读静态 + 参数检查
powershell -NoProfile -File .\tests\smoke.ps1

# 额外执行一次临时终端 spawn / get / kill / rm 活体校验
powershell -NoProfile -File .\tests\smoke.ps1 -LiveHcTest
```

`tests/smoke.ps1` 自动校验：
- `hc` 及 5 个子 CLI 的关键参数存在性与 `opencode.cmd` → `opencode.exe` shim 解析；
- `skills/*` 下每个 `SKILL.md` 的体积上限（`<= 5200 B`）与 YAML frontmatter（`name` / `description`）；
- 所有 `references/*.md` 与 `templates/*.md` 的体积上限（`<= 7500 B`）；
- 全部相对 Markdown 链接有效；
- `-LiveHcTest` 下 `hc get --json` 关键字段（`address` / `state` / `argv`）完整。
