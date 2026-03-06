#!/usr/bin/env bash
#===============================================================================
# phases/spec.sh - SPEC 门控阶段：需求结构化澄清
#===============================================================================

[[ -n "${_CL_PHASE_SPEC_LOADED:-}" ]] && return 0
_CL_PHASE_SPEC_LOADED=1

run_spec_phase() {
    print_header "SPEC 门控阶段 — 需求澄清"
    log_event "SPEC" "进入 SPEC 门控阶段"

    local spec_draft=""
    local iteration=0
    local confirmed=false

    # ── 扫描工作目录获取项目信息 ──
    local dir_summary=""
    if [[ -d "$WORKDIR" ]]; then
        dir_summary=$(cat <<DIRSCAN
### 工作目录扫描结果

**路径**: ${WORKDIR}

**文件统计**:
$(find "$WORKDIR" -type f -not -path '*/\.*' -not -path '*/node_modules/*' -not -path '*/__pycache__/*' -not -path '*/venv/*' 2>/dev/null | sed 's|.*/||' | sed 's|.*\.||' | sort | uniq -c | sort -rn | head -10 || echo "（空目录）")

**关键文件**:
$(find "$WORKDIR" -maxdepth 2 -type f \( -name "*.py" -o -name "*.js" -o -name "*.ts" -o -name "*.go" -o -name "*.rs" -o -name "*.java" -o -name "*.sh" -o -name "Makefile" -o -name "Dockerfile" -o -name "*.toml" -o -name "*.yaml" -o -name "*.yml" -o -name "package.json" -o -name "go.mod" -o -name "Cargo.toml" -o -name "requirements.txt" \) 2>/dev/null | head -25 || echo "（未检测到代码文件）")
DIRSCAN
)
    fi

    local initial_prompt
    initial_prompt=$(cat <<EOF
你是一位资深需求分析师和项目规划专家。请基于用户的需求描述，生成一份结构化的项目规格说明书（SPEC）。

## 用户原始需求

${REQ}

## 工作目录信息

${dir_summary}

## 输出要求

请严格按照以下结构输出 SPEC 文档（使用中文）：

---

### 1. 核心目标（Goals）
用 1-3 句话概括本次任务要达成的最终成果。必须具体、可衡量。
- 主要目标: ...
- 次要目标: ...

### 2. 范围界定（Scope）

#### 2.1 包含范围
- 需要新建的文件/模块: ...
- 需要修改的现有文件: ...
- 需要实现的功能列表: ...

#### 2.2 排除范围（Out of Scope）
- 本次任务明确不做的事情: ...

### 3. 验收标准（Acceptance Criteria）
列出 5-10 条可验证的完成标准，每条必须是 Yes/No 可判定的：
- [ ] 标准 1: ...
- [ ] 标准 2: ...
...

### 4. 技术约束与假设（Constraints & Assumptions）

#### 4.1 技术约束
- 编程语言/框架限制: ...
- 兼容性要求: ...
- 性能要求: ...

#### 4.2 假设前提
- 假设 1: ...
- 假设 2: ...

### 5. 风险评估（Risks）
| 风险 | 概率 | 影响 | 缓解措施 |
|------|------|------|----------|
| ... | 高/中/低 | 高/中/低 | ... |

### 6. 待澄清问题（Clarification Questions）
在开始实施前，需要用户确认以下 3-5 个关键问题：
1. ...
2. ...
3. ...

---

**重要**:
- 如果工作目录中已有代码，请基于现有代码结构来规划，不要忽视已有实现
- 验收标准必须具体到可以用命令或测试验证
- 如果需求模糊，在"待澄清问题"中列出，不要自行猜测
EOF
)

    print_info "正在生成 SPEC 草案..."

    local output_file="${RUN_DIR}/spec_draft_0.txt"
    local prompt_file="${RUN_DIR}/.prompt_temp.md"
    echo "$initial_prompt" > "$prompt_file"

    if ! run_model_with_retries "$MODEL" "$ITERATION_MODEL_BACKUP" "spec" "$output_file" \
        "请阅读附件中的需求分析任务并执行，输出完整的 SPEC 文档。" -f "$prompt_file"; then
        print_error "SPEC 阶段调用失败"
        log_event "ERROR" "SPEC 阶段引擎调用失败"

        # 降级：直接使用原始需求作为 SPEC
        print_warn "降级处理：直接使用原始需求作为 SPEC"
        spec_draft="（SPEC 自动生成失败，使用原始需求）\n\n${REQ}"
        confirmed=true
    fi

    [[ -z "$spec_draft" ]] && spec_draft=$(cat "$output_file" 2>/dev/null || echo "")

    # 自动模式：跳过澄清循环
    if [[ "$AUTO_RUN" == true && "$confirmed" == false ]]; then
        confirmed=true
        print_info "自动模式: SPEC 已自动确认"
        log_event "SPEC" "SPEC 已自动确认（自动模式）"
    fi

    # 交互澄清循环
    while [[ "$confirmed" == false ]]; do
        ((iteration++))
        echo ""
        echo -e "${YELLOW}╭─ SPEC 确认 ──────────────────────────────────────────────╮${NC}"
        echo -e "${YELLOW}│${NC} 请审阅上面的 SPEC 文档，然后选择操作:"
        echo -e "${YELLOW}│${NC}  • 输入 ${BOLD}OK${NC}${YELLOW} / ${BOLD}确认${NC}${YELLOW} → 确认 SPEC 并开始${NC}"
        echo -e "${YELLOW}│${NC}  • 输入修改意见 → 继续澄清（END 结束输入）"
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
            confirmed=true
            print_success "SPEC 已确认"
            log_event "SPEC" "用户确认 SPEC，共 ${iteration} 轮澄清"
        else
            print_info "正在更新 SPEC..."
            local followup
            followup=$(cat <<EOF
你之前生成了以下 SPEC 文档：

## 之前的 SPEC
${spec_draft}

## 用户反馈
${user_response}

## 任务
请根据用户反馈修改 SPEC 文档，输出完整的更新版本。
- 保留用户未提出异议的部分
- 修改用户明确指出的问题
- 如果用户的反馈引入了新的不确定性，在"待澄清问题"中补充
- 不要遗漏任何章节
EOF
)

            output_file="${RUN_DIR}/spec_draft_${iteration}.txt"
            echo "$followup" > "$prompt_file"
            if run_model_with_retries "$MODEL" "$ITERATION_MODEL_BACKUP" "spec" "$output_file" \
                "请根据用户反馈更新 SPEC 文档" -f "$prompt_file"; then
                spec_draft=$(cat "$output_file")
            else
                print_error "SPEC 更新失败，保留上一版本"
            fi
        fi
    done

    # 保存最终 SPEC
    cat > "${RUN_DIR}/spec.md" <<EOF
# 项目规格说明书 (SPEC)

**生成时间**: $(date '+%Y-%m-%d %H:%M:%S')
**工作目录**: ${WORKDIR}
**引擎**: ${ENGINE}
**模型**: ${MODEL}
**澄清轮次**: ${iteration}

---

## 原始需求

${REQ}

---

## 澄清后的 SPEC

$(echo "$spec_draft" | strip_ansi)

---

*此文档在 SPEC 门控阶段冻结，后续所有迭代均基于此文档进行。*
*验收标准将在审核阶段用于评估进度。*
EOF

    print_success "SPEC 已保存: ${RUN_DIR}/spec.md"
    log_event "SPEC" "SPEC 已冻结并保存"

    # 显示验收标准摘要
    echo ""
    echo -e "${CYAN}=== 验收标准摘要 ===${NC}"
    grep -E "^\- \[" "${RUN_DIR}/spec.md" 2>/dev/null | head -10 || echo "  （请查看完整 SPEC 文件）"
    echo ""
}
