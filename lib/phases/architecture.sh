#!/usr/bin/env bash
#===============================================================================
# phases/architecture.sh - 架构分析阶段
#===============================================================================

[[ -n "${_CL_PHASE_ARCH_LOADED:-}" ]] && return 0
_CL_PHASE_ARCH_LOADED=1

run_architecture_phase() {
    print_header "架构分析阶段 — 项目框架规划"
    log_event "ARCH" "进入架构分析阶段"

    local arch_confirmed=false
    local iteration=0
    local architecture_draft=""

    print_info "基于 SPEC 进行系统架构分析..."

    # ── 收集工作目录结构信息 ──
    local dir_tree=""
    if [[ -d "$WORKDIR" ]]; then
        dir_tree=$(find "$WORKDIR" -maxdepth 3 -type f \
            \( -name "*.py" -o -name "*.js" -o -name "*.ts" -o -name "*.tsx" \
            -o -name "*.go" -o -name "*.rs" -o -name "*.java" -o -name "*.sh" \
            -o -name "*.md" -o -name "*.json" -o -name "*.yaml" -o -name "*.yml" \
            -o -name "*.toml" -o -name "Makefile" -o -name "Dockerfile" \
            -o -name "*.sql" -o -name "*.html" -o -name "*.css" \) \
            -not -path '*/node_modules/*' -not -path '*/.git/*' \
            -not -path '*/venv/*' -not -path '*/__pycache__/*' \
            2>/dev/null | sort | head -50 || echo "（空目录或无代码文件）")
    fi

    # ── 读取现有配置文件摘要 ──
    local config_summary=""
    for cfg in "$WORKDIR/package.json" "$WORKDIR/go.mod" "$WORKDIR/Cargo.toml" \
               "$WORKDIR/requirements.txt" "$WORKDIR/pyproject.toml" "$WORKDIR/Makefile"; do
        if [[ -f "$cfg" ]]; then
            config_summary+="### $(basename "$cfg")"$'\n'
            config_summary+=$(head -30 "$cfg" 2>/dev/null)$'\n\n'
        fi
    done

    local initial_arch_prompt
    initial_arch_prompt=$(cat <<EOF
你是一位资深系统架构师。请基于 SPEC 和工作目录的现有结构，生成一份详细的系统架构文档。

## 项目 SPEC
$(cat "${RUN_DIR}/spec.md" 2>/dev/null)

## 工作目录现有文件结构
\`\`\`
${dir_tree}
\`\`\`

## 现有配置文件摘要
${config_summary:-（无配置文件）}

## 输出要求

请严格按以下结构输出架构文档（使用中文）：

---

# 系统架构文档

## 1. 架构概览

### 1.1 架构模式
- 采用的架构模式及选择理由（MVC / 分层 / 微服务 / 事件驱动 等）
- 核心组件关系图（用文字描述）

### 1.2 技术栈
| 层次 | 技术选择 | 理由 |
|------|----------|------|
| 语言 | ... | ... |
| 框架 | ... | ... |
| 数据库 | ... | ... |
| 工具链 | ... | ... |

## 2. 核心模块设计

对于每个核心模块，提供：

### 模块: [名称]
- **职责**: 一句话描述
- **输入**: 接收什么数据/事件
- **输出**: 产生什么结果
- **依赖**: 依赖哪些模块
- **关键接口**: 主要 API / 函数签名
- **文件位置**: 建议的文件路径

## 3. 数据流设计
- 核心数据处理流程（输入 → 处理 → 输出）
- 状态管理策略
- 持久化方案

## 4. 文件组织结构
\`\`\`
项目根目录/
├── 目录/          # 用途说明
│   ├── 文件.ext   # 说明
│   └── ...
└── ...
\`\`\`

## 5. 分阶段实施计划

### 第一阶段: 基础搭建（预计 1-3 轮迭代）
- **目标**: ...
- **具体任务**:
  1. [任务描述] → [对应文件]
  2. ...
- **验收**: 能通过什么命令/测试验证

### 第二阶段: 核心功能（预计 4-8 轮迭代）
- **目标**: ...
- **具体任务**: ...
- **验收**: ...

### 第三阶段: 完善优化（预计 9+ 轮迭代）
- **目标**: ...
- **具体任务**: ...
- **验收**: ...

## 6. SPEC 验收标准对照
| SPEC 验收标准 | 实现方案 | 预计完成阶段 |
|--------------|----------|-------------|
| ... | ... | 第 N 阶段 |

## 7. 风险与约束
| 风险 | 缓解策略 |
|------|----------|
| ... | ... |

---

**重要约束**:
1. 这是设计文档，**不要编写实际代码**
2. 如果工作目录中已有代码，**必须基于现有结构规划**，不要推倒重来
3. 实施计划要足够详细，让后续迭代的 AI 模型能据此逐步执行
4. 每个阶段的验收标准必须是可执行命令可验证的
5. 文件组织结构要考虑现有文件，标注哪些是新建、哪些是修改
EOF
)

    local output_file="${RUN_DIR}/architecture_draft_0.txt"
    local prompt_file="${RUN_DIR}/.arch_prompt_temp.md"
    echo "$initial_arch_prompt" > "$prompt_file"

    if ! run_model_with_retries "$MODEL" "$ITERATION_MODEL_BACKUP" "arch" "$output_file" \
        "请阅读附件中的 SPEC，生成详细的系统架构文档" -f "$prompt_file"; then
        print_error "架构分析调用失败"
        log_event "ERROR" "架构阶段引擎调用失败"

        if [[ "$AUTO_RUN" != true ]]; then
            echo -n "是否继续? [Y/n]: "
            read -r cont
            [[ "$cont" =~ ^[Nn]$ ]] && exit 1
        fi

        # 降级处理
        print_warn "降级处理：生成最小架构文档"
        architecture_draft="（架构分析失败，使用最小文档）\n\n基于 SPEC 直接进入迭代实施。"
    else
        architecture_draft=$(cat "$output_file")
    fi

    # 自动模式跳过确认
    if [[ "$AUTO_RUN" == true ]]; then
        arch_confirmed=true
        print_info "自动模式: 架构文档已自动确认"
        log_event "ARCH" "架构已自动确认（自动模式）"
    fi

    while [[ "$arch_confirmed" == false ]]; do
        ((iteration++))
        echo ""
        echo -e "${YELLOW}╭─ 架构确认 ─────────────────────────────────────────────╮${NC}"
        echo -e "${YELLOW}│${NC} 输入 ${BOLD}OK${NC}${YELLOW} / ${BOLD}确认${NC}${YELLOW} → 确认架构${NC}"
        echo -e "${YELLOW}│${NC} 输入修改意见 → 继续调整（END 结束）"
        echo -e "${YELLOW}╰──────────────────────────────────────────────────────────╯${NC}"
        echo -n "> "

        local user_response=""
        local first_line=true
        while IFS= read -r line; do
            [[ "$line" == "END" ]] && break
            if [[ "$first_line" == true ]]; then
                first_line=false
                if [[ "$line" =~ ^(OK|ok|确认|没问题|确定|可以|开始|yes|Yes|y|Y)$ ]]; then
                    user_response="$line"
                    break
                fi
            fi
            user_response+="${line}"$'\n'
            echo -n "> "
        done
        user_response="${user_response%$'\n'}"

        if [[ "$user_response" =~ ^(OK|ok|确认|没问题|确定|可以|开始|yes|Yes|y|Y)$ ]]; then
            arch_confirmed=true
            print_success "架构文档已确认"
            log_event "ARCH" "用户确认架构，共 ${iteration} 轮调整"
        else
            print_info "正在调整架构..."
            local followup
            followup=$(cat <<EOF
## 之前的架构文档
${architecture_draft}

## 用户修改意见
${user_response}

## 任务
请根据用户意见调整架构文档。
- 输出完整的更新版本（不要只输出修改部分）
- 保留未被提出异议的内容
- 确保实施计划与修改后的架构一致
- 如果有新的不确定性，在风险部分补充
EOF
)

            output_file="${RUN_DIR}/architecture_draft_${iteration}.txt"
            echo "$followup" > "$prompt_file"
            if run_model_with_retries "$MODEL" "$ITERATION_MODEL_BACKUP" "arch" "$output_file" \
                "请根据用户反馈调整架构文档" -f "$prompt_file"; then
                architecture_draft=$(cat "$output_file")
            fi
        fi
    done

    # 保存最终架构文档
    cat > "${RUN_DIR}/architecture.md" <<EOF
# 系统架构文档

**生成时间**: $(date '+%Y-%m-%d %H:%M:%S')
**工作目录**: ${WORKDIR}
**引擎**: ${ENGINE}
**模型**: ${MODEL}
**调整轮次**: ${iteration}

---

## 原始需求

$(cat "${RUN_DIR}/req.txt")

---

## 架构设计

$(echo "$architecture_draft" | strip_ansi)

---

*此文档在架构分析阶段冻结。后续迭代将按"分阶段实施计划"逐步推进。*
EOF

    print_success "架构文档已保存: ${RUN_DIR}/architecture.md"
    log_event "ARCH" "架构文档已冻结并保存"

    # 显示实施计划摘要
    echo ""
    echo -e "${CYAN}=== 实施阶段摘要 ===${NC}"
    grep -E "^### 第.*阶段" "${RUN_DIR}/architecture.md" 2>/dev/null | head -5 || echo "  （请查看完整架构文档）"
    echo ""
}
