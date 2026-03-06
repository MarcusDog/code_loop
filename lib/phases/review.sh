#!/usr/bin/env bash
#===============================================================================
# phases/review.sh - 审核专家阶段（每 N 轮触发）
#===============================================================================

[[ -n "${_CL_PHASE_REVIEW_LOADED:-}" ]] && return 0
_CL_PHASE_REVIEW_LOADED=1

run_review_phase() {
    local current_round=$1
    local review_num
    review_num=$(printf "%03d" "$current_round")

    print_header "审核专家阶段 — 第 ${current_round} 轮审核"
    log_event "REVIEW" "触发审核，当前轮次: ${current_round}"

    # ── 收集迭代文件 ──
    local -a iter_file_args=()
    local iter_file_list=""
    local iter_summaries=""
    for ((i = current_round - REVIEW_INTERVAL + 1; i <= current_round; i++)); do
        [[ $i -lt 1 ]] && continue
        local num
        num=$(printf "%03d" $i)
        local iter_file="${RUN_DIR}/iter_${num}.md"
        if [[ -f "$iter_file" ]]; then
            iter_file_args+=(-f "$iter_file")
            iter_file_list+="- iter_${num}.md ($(stat -c%s "$iter_file" 2>/dev/null || echo '?') bytes)"$'\n'
        fi
    done

    # ── 读取 SPEC 验收标准 ──
    local acceptance_criteria=""
    if [[ -f "${RUN_DIR}/spec.md" ]]; then
        acceptance_criteria=$(grep -E "^\- \[" "${RUN_DIR}/spec.md" 2>/dev/null | head -15)
    fi

    # ── 读取上一次审核报告（如果有） ──
    local prev_review_summary=""
    local prev_review_round=$((current_round - REVIEW_INTERVAL))
    if [[ $prev_review_round -ge 3 ]]; then
        local prev_review_file="${RUN_DIR}/review_$(printf "%03d" $prev_review_round).md"
        if [[ -f "$prev_review_file" ]]; then
            prev_review_summary=$(sed -n '1,80p' "$prev_review_file" 2>/dev/null)
        fi
    fi

    local review_prompt
    review_prompt=$(cat <<EOF
# 审核专家任务 — 第 ${current_round} 轮审核

你是一位资深的代码审核专家和项目管理顾问。请分析最近 ${REVIEW_INTERVAL} 轮迭代的工作成果，提供战略性指导。

## 待审核的迭代文件
${iter_file_list}
（以上文件已作为附件提供，请仔细分析，不要大段引用原文。）

## SPEC 验收标准
${acceptance_criteria:-（未找到验收标准）}

## 上一次审核结论
${prev_review_summary:-（无历史审核记录）}

## 审核任务

请严格按以下格式输出审核报告（使用中文）：

---

# 审核报告 — 第 ${current_round} 轮

## 1. 进度评估

### 1.1 SPEC 验收标准完成度
对照每条验收标准，逐一评估：
| 验收标准 | 状态 | 说明 |
|----------|------|------|
| ... | 已完成/进行中/未开始/受阻 | ... |

### 1.2 总体完成率估算
- 整体进度: 约 X%
- 当前实施阶段: 第 N 阶段

## 2. 问题诊断

### 2.1 重复犯的错误
分析是否有跨轮次重复出现的问题模式：
- 模式 1: [描述] — 出现在第 X、Y 轮
- ...

### 2.2 效率瓶颈
- 是否有轮次在做无效工作（改了又改回来）?
- 是否有轮次偏离了架构文档的规划?
- 是否有过多时间花在非核心功能上?

### 2.3 技术债务
- 当前累积的技术债务清单
- 哪些需要尽快偿还，哪些可以延后

## 3. 质量评估

### 3.1 代码质量
- 代码可读性、一致性
- 错误处理完整性
- 是否有安全隐患

### 3.2 架构符合度
- 实际实现与架构文档的一致程度
- 是否有偏离需要修正

## 4. 战略建议

### 4.1 下 ${REVIEW_INTERVAL} 轮具体策略
$(for ((j = current_round + 1; j <= current_round + REVIEW_INTERVAL; j++)); do
echo "- **第 ${j} 轮**: [应该做什么 + 为什么]"
done)

### 4.2 优先级调整
- 当前最紧急需要解决的问题（阻塞型）
- 可以延后的低优先级项
- 建议跳过或简化的部分

### 4.3 风险预警
- 当前面临的系统性风险
- 建议的缓解措施

## 5. 给迭代模型的具体指令
（以下内容将直接传递给下一轮的迭代模型，请用命令式语气）

> 第 $((current_round + 1)) 轮你需要：
> 1. ...
> 2. ...
> 3. ...
>
> 不要做：
> - ...

---

**审核原则**:
1. 聚焦在可操作的建议上，不要泛泛而谈
2. 如果发现严重的方向偏差，明确指出并给出纠正方案
3. 每条建议都要有"为什么"的理由
4. 如果进度良好，也要说明，避免不必要的方向改变
EOF
)

    local previous_model="$MODEL"
    MODEL="${REVIEW_MODEL}"
    print_info "切换至审核模型: ${REVIEW_MODEL}"

    local review_output="${RUN_DIR}/review_${review_num}_raw.txt"
    local review_prompt_file="${RUN_DIR}/.review_prompt_temp.md"
    echo "$review_prompt" > "$review_prompt_file"
    iter_file_args+=(-f "$review_prompt_file")

    # 附加架构文档
    [[ -f "${RUN_DIR}/architecture.md" ]] && iter_file_args+=(-f "${RUN_DIR}/architecture.md")

    local review_exit_code=0
    if ! run_model_with_retries "${REVIEW_MODEL}" "${REVIEW_MODEL_BACKUP}" "review" "$review_output" \
        "请执行第 ${current_round} 轮审核任务，详见附件" -f "${RUN_DIR}/spec.md" "${iter_file_args[@]}"; then
        review_exit_code=$?
    fi

    MODEL="${previous_model}"

    if [[ $review_exit_code -ne 0 || ! -s "$review_output" ]]; then
        print_error "审核失败"
        log_event "ERROR" "审核阶段失败"
        return 1
    fi

    local review_file="${RUN_DIR}/review_${review_num}.md"
    cat > "$review_file" <<EOF
# 审核报告 — 第 ${current_round} 轮

**审核时间**: $(date '+%Y-%m-%d %H:%M:%S')
**覆盖轮次**: $((current_round - REVIEW_INTERVAL + 1)) — ${current_round}
**引擎**: ${ENGINE}
**审核模型**: ${REVIEW_MODEL}

---

$(cat "$review_output" | strip_ansi)

---

*由 code-loop v${CL_VERSION} 审核专家自动生成*
EOF

    print_success "审核报告已保存: review_${review_num}.md"
    log_event "REVIEW" "审核完成并保存"

    # 显示关键建议摘要
    echo ""
    echo -e "${CYAN}=== 审核要点 ===${NC}"
    grep -E "^- \*\*第|^> " "$review_file" 2>/dev/null | head -8 || echo "  （请查看完整审核报告）"
    echo ""
}
