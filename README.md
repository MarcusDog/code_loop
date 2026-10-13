# code-loop v2.0 — 多引擎持续优化系统

基于 AI CLI 工具的自动化代码迭代优化系统。支持 opencode、Claude Code 等多引擎切换，内置审核周期、进度追踪、Web 仪表盘和反馈注入机制。

---

## 核心特性

| 特性 | 说明 |
|------|------|
| **多引擎支持** | opencode、Claude Code、自定义引擎插件式切换 |
| **持续自主运行** | `--continuous` 模式无暂停运行，死循环检测自动调整策略 |
| **智能容错** | 连续失败自动切换备用模型/引擎，超时卡死自动恢复 |
| **Web 仪表盘** | 实时进度、日志流、迭代历史、反馈注入（浏览器访问） |
| **阶段化工作流** | SPEC 门控 → 架构分析 → 迭代循环 → 定期审核 |
| **断点恢复** | 随时中断，完整保存状态，`--resume-latest` 无缝继续 |
| **反馈机制** | 终端命令行 + Web 表单双通道反馈注入下一轮迭代 |

---

## 快速开始

### 1. 安装

```bash
cd code_loop
./install.sh
```

安装脚本会自动：
- 检查 Bash 4+、jq 等依赖
- 检测可用引擎（opencode / claude）
- 可选安装 Web 仪表盘 Python 依赖
- 创建 `/usr/local/bin/code-loop` 符号链接

### 2. 测试连接

```bash
# 测试 Claude 引擎
./code-loop -e claude --test-connection

# 测试 opencode 引擎 + 指定模型
./code-loop -e opencode -m nvidia/moonshotai/kimi-k2.5 --test-connection
```

### 3. 交互式启动（推荐新手）

```bash
./code-loop
```

启动后会依次引导你选择：
1. **继续/新建** — 检测到历史运行时可选择继续
2. **引擎选择** — opencode / claude / 自定义
3. **工作目录** — 你的项目路径
4. **需求描述** — 多行输入，END 结束
5. **模型选择** — 迭代模型和审核模型
6. **连接测试** — 自动测试引擎和模型可达性
7. **高级选项** — 持续模式、Web 仪表盘、轮数限制等
8. **确认启动** — 显示完整配置摘要后开始

### 4. 命令行自动运行

```bash
# Claude 引擎 + 持续模式 + Web 仪表盘
./code-loop -w ./myproject -r "优化代码性能和可读性" -e claude --continuous --dashboard

# opencode 引擎 + 自动 10 轮
./code-loop -w ./myproject -r requirements.txt -e opencode -a -n 10

# 跳过 SPEC 和架构，直接迭代
./code-loop -w ./myproject -r "修复登录 bug" -e claude -a -s --skip-arch

# 使用配置文件
./code-loop -c configs/example.json

# 恢复最近一次运行
./code-loop --resume-latest
```

---

## 工作流程详解

```
┌──────────┐     ┌──────────────┐     ┌──────────────┐     ┌──────────────┐
│  输入收集  │ ──▶ │  SPEC 门控   │ ──▶ │  架构分析    │ ──▶ │  迭代优化循环 │
└──────────┘     └──────────────┘     └──────────────┘     └───────┬──────┘
                                                                    │
                                                         每 3 轮 ──▶ 审核专家
                                                                    │
                                                         死循环检测 ──▶ 策略调整
                                                                    │
                                                         连续失败 ──▶ 自动切换引擎/模型
```

### SPEC 门控阶段
- AI 分析你的需求，生成结构化 SPEC（目标、范围、验收标准、风险）
- 交互模式下可以多轮澄清直到满意
- 自动模式下自动确认

### 架构分析阶段
- 基于 SPEC 生成完整架构文档（模块设计、技术栈、实施计划）
- 扫描工作目录现有代码结构
- 分阶段制定实施优先级

### 迭代优化循环
- 每轮一个原子目标，最多修改 3 个文件
- 强制输出结构化摘要（变更、验证、下轮衔接）
- 紧凑上下文管理，避免 token 溢出
- 死循环检测：连续迭代相似度 >80% 时强制换策略

### 审核专家阶段（每 3 轮）
- 切换到审核模型（可配置更强的模型）
- 分析重复错误、未达标项、策略偏移
- 制定下 3 轮具体策略

---

## 目录结构

```
code_loop/
├── code-loop                    # 主入口（可直接执行）
├── lib/                         # Bash 模块库
│   ├── config.sh                # 配置管理（CLI 解析 + JSON 加载）
│   ├── logging.sh               # 日志、彩色输出、状态 JSON
│   ├── engine.sh                # 引擎适配器管理（加载/切换/验证）
│   ├── models.sh                # 模型管理（连接测试、重试、超时执行）
│   ├── timeout.sh               # 卡死检测、进程管理、诊断快照
│   ├── context.sh               # 上下文构建（紧凑/完整上下文包）
│   ├── feedback.sh              # 反馈收集（终端 + Web 双通道）
│   ├── progress.sh              # 进度条、状态栏
│   ├── resume.sh                # 运行恢复、初始化、优雅关闭
│   └── phases/                  # 各阶段逻辑
│       ├── spec.sh              # SPEC 门控
│       ├── architecture.sh      # 架构分析
│       ├── iteration.sh         # 迭代优化主循环
│       └── review.sh            # 审核专家
├── engines/                     # CLI 引擎适配器（插件式）
│   ├── opencode.sh              # opencode 适配器
│   ├── claude.sh                # Claude Code 适配器
│   └── template.sh              # 自定义引擎模板
├── dashboard/                   # Web 仪表盘（Python FastAPI）
│   ├── server.py                # API 服务 + WebSocket + 静态页面
│   ├── templates/index.html     # 单页面深色主题仪表盘
│   └── requirements.txt         # Python 依赖
├── configs/
│   └── example.json             # 配置文件示例
├── install.sh                   # 安装脚本
└── README.md                    # 本文档
```

---

## 引擎适配器

每个 `engines/*.sh` 文件实现以下接口：

| 函数 | 用途 |
|------|------|
| `engine_name()` | 返回引擎显示名称 |
| `engine_check()` | 检查 CLI 是否已安装 |
| `engine_test_model(model)` | 测试模型连接 |
| `engine_run(model, output_file, message, file_args...)` | 执行任务 |
| `engine_list_models()` | 列出可用模型（可选） |

### 添加自定义引擎

1. 复制 `engines/template.sh` 为 `engines/myengine.sh`
2. 实现所有必需函数
3. 使用: `code-loop -e myengine -w ./project -r "任务描述"`

---

## Web 仪表盘

启动时加 `--dashboard` 参数，默认在 `http://localhost:8765` 提供服务。

### 功能
- **实时状态**: 当前轮次、引擎、模型、成功率、运行时间
- **日志流**: WebSocket 推送实时事件日志
- **迭代浏览**: 查看每轮迭代摘要和审核报告
- **反馈输入**: 在浏览器中提交反馈，自动注入下一轮迭代

### API 端点

| 端点 | 方法 | 说明 |
|------|------|------|
| `/api/status` | GET | 当前运行状态 JSON |
| `/api/logs?lines=100` | GET | 最近 N 条事件日志 |
| `/api/iterations` | GET | 迭代文件列表 |
| `/api/iteration/{name}` | GET | 指定迭代内容 |
| `/api/feedback` | POST | 提交反馈 `{"message": "..."}` |
| `/ws/logs` | WebSocket | 实时日志 + 状态推送 |

---

## 命令行参数完整列表

| 参数 | 说明 | 默认值 |
|------|------|--------|
| `-w, --workdir PATH` | 工作目录（必需） | — |
| `-r, --req TEXT\|FILE` | 需求描述或文件路径（必需） | — |
| `-e, --engine NAME` | 引擎: opencode / claude / 自定义 | opencode |
| `-m, --model MODEL` | 迭代模型 | nvidia/moonshotai/kimi-k2.5 |
| `--iteration-model MODEL` | 迭代模型（同 -m） | — |
| `--review-model MODEL` | 审核模型 | 同迭代模型 |
| `--claude-model MODEL` | Claude 模型: sonnet / opus / haiku | sonnet |
| `--claude-max-turns N` | Claude 每次调用最大轮次 | 50 |
| `-a, --auto` | 自动模式（无需用户输入） | false |
| `-n, --rounds N` | 最大迭代轮数（0=无限） | 0 |
| `--continuous` | 持续模式（隐含 --auto） | false |
| `--dashboard` | 启动 Web 仪表盘 | false |
| `--dashboard-port PORT` | 仪表盘端口 | 8765 |
| `--test-connection` | 测试引擎/模型连接后退出 | — |
| `-s, --skip-spec` | 跳过 SPEC 门控阶段 | false |
| `--skip-arch` | 跳过架构分析阶段 | false |
| `-c, --config FILE` | 从 JSON 配置文件加载 | — |
| `-R, --resume ID` | 从指定运行 ID 恢复 | — |
| `--resume-latest` | 恢复最近一次运行 | — |
| `-t, --wait SECONDS` | 迭代间等待时间 | 60 |
| `--timeout SECONDS` | 命令超时 | 1200 |
| `--no-progress` | 禁用进度条 | false |
| `-V, --version` | 显示版本号 | — |
| `-h, --help` | 显示帮助 | — |

---

## JSON 配置文件格式

见 `configs/example.json`:

```json
{
  "workdir": "/path/to/project",
  "req": "优化目标描述",
  "engine": "claude",
  "iteration_model": "sonnet",
  "review_model": "opus",
  "auto": true,
  "rounds": 10,
  "continuous": true,
  "dashboard": true,
  "dashboard_port": 8765,
  "wait_seconds": 60,
  "skip_spec": false,
  "skip_arch": false,
  "timeout_seconds": 1200
}
```

---

## 运行输出

每次运行生成目录:

```
runs/<运行ID>/
├── config.json          # 运行配置快照
├── req.txt              # 原始需求
├── spec.md              # SPEC 文档（冻结）
├── architecture.md      # 架构文档（冻结）
├── iter_001.md          # 第 1 轮迭代摘要
├── iter_002.md          # 第 2 轮迭代摘要
├── review_003.md        # 第 3 轮审核报告
├── feedback_001.md      # 第 1 轮用户反馈
├── project_state.md     # 当前项目状态快照
├── status.json          # 机器可读状态（供仪表盘使用）
├── events.log           # 完整事件日志
├── context_001.md       # 上下文构建文件
└── dumps/               # 卡死诊断快照
    └── 20260301_*/      # 包含进程信息、输出尾部、系统快照
```

---

## 迭代间交互命令

在每轮迭代结束的等待期间，可以输入：

| 命令 | 说明 |
|------|------|
| `go` / `skip` / `继续` | 立即进入下一轮 |
| `last` / `摘要` | 查看当前轮迭代摘要 |
| `list` / `历史` | 显示最近 5 轮记录 |
| `engine` / `引擎` | 运行时切换引擎 |
| `model` / `模型` | 运行时切换模型 |
| `stats` / `统计` | 显示运行统计 |
| `<任意文本>` | 输入反馈（END 结束），注入下一轮 |
| `<留空>` | 自动倒计时后进入下一轮 |

---

## 环境要求

| 依赖 | 要求 | 说明 |
|------|------|------|
| **Bash** | 4.0+ | 必需 |
| **jq** | 任意版本 | JSON 解析，强烈建议安装 |
| **opencode** 或 **claude** | 至少一个 | CLI 引擎 |
| **Python 3.8+** | 可选 | Web 仪表盘 |
| **FastAPI + uvicorn** | 可选 | Web 仪表盘依赖 |

---

## 常见问题

**Q: 如何在两个引擎间切换？**
A: 启动时用 `-e claude` 或 `-e opencode`。运行中可在等待期输入 `engine` 命令切换。

**Q: 迭代卡住了怎么办？**
A: 系统自动检测卡死（300 秒无输出），会生成诊断快照并重试。连续失败 3 次后自动切换模型/引擎。

**Q: 如何只看进度不参与？**
A: 使用 `--continuous --dashboard` 模式，在浏览器中查看进度。需要干预时通过 Web 表单提交反馈。

**Q: 如何仅启动仪表盘查看历史运行？**
A: `cd dashboard && python server.py --run-dir ../runs/<运行ID>`

<!-- ai-positioning:start -->
## AI / Agent / 大模型定位

- **AI 应用**：这是 AI CLI 多引擎持续迭代应用，提供 SPEC 门控、架构分析、循环优化、审核与恢复。
- **Agent**：Agent 循环负责规划、执行、审查、吸收反馈和异常恢复，并通过轮数、状态与人工反馈约束自治范围。
- **大模型（LLM）**：可切换 Claude Code、OpenCode 及自定义大模型（LLM）引擎；连接状态、模型选择和失败降级均显式记录。

> 本节用于说明项目与 AI 的真实关系：已实现能力按现状描述，规划能力明确标注为“后续/尚未实现”。
<!-- ai-positioning:end -->
