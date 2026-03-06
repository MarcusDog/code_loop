#!/usr/bin/env bash
#===============================================================================
# phases/iteration.sh - 迭代优化主循环
#===============================================================================

[[ -n "${_CL_PHASE_ITERATION_LOADED:-}" ]] && return 0
_CL_PHASE_ITERATION_LOADED=1

run_optimization_loop() {
    print_header "进入迭代优化循环"
    log_event "LOOP" "启动优化循环 (引擎=${ENGINE})"

    [[ $TOTAL_TIME -le 0 ]] && TOTAL_TIME=$SECONDS

    if [[ "$RESUMED_MODE" == true && $CURRENT_ITER -gt 0 ]]; then
        print_info "从第 $((CURRENT_ITER + 1)) 轮继续"
        log_event "LOOP" "恢复运行，从第 $((CURRENT_ITER + 1)) 轮继续"
    fi

    # 初始化反馈队列
    FEEDBACK_QUEUE="${RUN_DIR}/.feedback_queue.txt"
    : > "$FEEDBACK_QUEUE"

    while true; do
        # 检查轮数限制
        if [[ $AUTO_ROUNDS -gt 0 && $CURRENT_ITER -ge $AUTO_ROUNDS ]]; then
            print_header "运行完成"
            print_success "已完成 ${AUTO_ROUNDS} 轮迭代"
            show_stats
            log_event "COMPLETE" "完成 ${AUTO_ROUNDS} 轮迭代"
            break
        fi

        ((CURRENT_ITER++))
        local iter_num
        iter_num=$(printf "%03d" $CURRENT_ITER)
        ITER_START_TIME=$SECONDS

        print_header "第 ${CURRENT_ITER} 轮迭代"
        log_event "ITER" "开始第 ${CURRENT_ITER} 轮"

        echo -e "${CYAN}当前状态:${NC}"
        echo -e "  引擎: ${ENGINE} | 模型: ${ITERATION_MODEL}"
        echo -e "  工作目录: ${WORKDIR}"
        echo -e "  运行ID: ${RUN_ID} | 已完成: $((CURRENT_ITER - 1)) 轮"
        [[ $CONSECUTIVE_FAILS -gt 0 ]] && echo -e "  ${YELLOW}连续失败: ${CONSECUTIVE_FAILS}${NC}"

        # ── 连续失败自动切换 ──
        if [[ $CONSECUTIVE_FAILS -ge $MAX_CONSECUTIVE_FAILURES ]]; then
            print_warn "连续失败 ${CONSECUTIVE_FAILS} 次，尝试切换模型/引擎..."
            log_event "AUTO_SWITCH" "连续失败: ${CONSECUTIVE_FAILS}"

            if [[ "$ITERATION_MODEL" != "$ITERATION_MODEL_BACKUP" ]]; then
                switch_model "$ITERATION_MODEL" "$ITERATION_MODEL_BACKUP" "iteration" && CONSECUTIVE_FAILS=0
            else
                local alt_engine="claude"
                [[ "$ENGINE" == "claude" ]] && alt_engine="opencode"
                if engine_switch "$alt_engine" 2>/dev/null; then
                    CONSECUTIVE_FAILS=0
                fi
            fi
        fi

        # ── 查找最新审核报告 ──
        local latest_review=""
        for ((r = CURRENT_ITER - 1; r >= 3; r -= REVIEW_INTERVAL)); do
            local review_num
            review_num=$(printf "%03d" $r)
            if [[ -f "${RUN_DIR}/review_${review_num}.md" ]]; then
                latest_review="${RUN_DIR}/review_${review_num}.md"
                break
            fi
        done

        # ── 读取用户反馈 ──
        local user_feedback="" user_feedback_summary=""
        if [[ $CURRENT_ITER -gt 1 ]]; then
            local prev_num
            prev_num=$(printf "%03d" $((CURRENT_ITER - 1)))
            local prev_fb="${RUN_DIR}/feedback_${prev_num}.md"
            if [[ -f "$prev_fb" ]]; then
                user_feedback=$(cat "$prev_fb")
                user_feedback_summary=$(echo "$user_feedback" | grep -v "^#" | grep -v "^时间:" | grep -v "^---" | grep -v "^$" | head -20)
                print_info "已加载上一轮用户反馈"
            fi
        fi

        # ── 构建上下文 ──
        local context_file
        context_file=$(build_iteration_context_bundle "$iter_num" "$latest_review")
        local -a file_args=(-f "$context_file")

        if [[ $CURRENT_ITER -eq 1 || $((CURRENT_ITER % FULL_CONTEXT_INTERVAL)) -eq 0 ]]; then
            [[ -f "${RUN_DIR}/spec.md" ]] && file_args+=(-f "${RUN_DIR}/spec.md")
            [[ -f "${RUN_DIR}/architecture.md" ]] && file_args+=(-f "${RUN_DIR}/architecture.md")
            print_info "本轮附加完整 SPEC + 架构文档"
        else
            print_info "本轮使用紧凑上下文（节省 token）"
        fi

        MODEL="${ITERATION_MODEL}"

        # ── 死循环检测 ──
        local deadloop_warning=""
        if [[ $CURRENT_ITER -gt 2 ]]; then
            local prev_raw="${RUN_DIR}/iter_$(printf "%03d" $((CURRENT_ITER - 1)))_raw.txt"
            local prev_prev_raw="${RUN_DIR}/iter_$(printf "%03d" $((CURRENT_ITER - 2)))_raw.txt"
            if [[ -f "$prev_raw" && -f "$prev_prev_raw" ]]; then
                local sim
                sim=$(compute_similarity "$prev_raw" "$prev_prev_raw")
                if [[ $sim -ge $SIMILARITY_THRESHOLD ]]; then
                    print_warn "死循环警告: 最近两轮输出相似度 ${sim}%"
                    log_event "DEADLOOP" "相似度=${sim}%，触发策略调整"
                    deadloop_warning="
[系统警告-死循环检测]
最近两轮迭代输出相似度高达 ${sim}%，表明你可能陷入了重复模式。
请务必采取与前两轮完全不同的策略：
- 如果之前在修复 bug，尝试换一个思路或先做别的任务
- 如果之前在添加功能，先完善已有功能的测试
- 如果之前卡在依赖问题，先跳过该模块做其他部分
- 明确说明你这次采用了什么不同策略"
                fi
            fi
        fi

        # ── 提取审核策略建议 ──
        local review_strategy=""
        if [[ -n "$latest_review" && -f "$latest_review" ]]; then
            review_strategy=$(grep -A 5 "第 ${CURRENT_ITER} 轮.*重点\|Round ${CURRENT_ITER}.*focus" "$latest_review" 2>/dev/null | head -5)
            if [[ -z "$review_strategy" ]]; then
                # 尝试匹配策略建议章节
                review_strategy=$(grep -A 10 "策略建议\|Strategy" "$latest_review" 2>/dev/null | head -10)
            fi
        fi

        # ── 构建迭代提示词 ──
        local iter_prompt
        iter_prompt=$(cat <<EOF
# 第 ${CURRENT_ITER} 轮迭代优化任务

## 工作目录
${WORKDIR}

## 核心指令
你是一个代码工程师。请在工作目录中直接修改文件，推进项目实施。

## 严格约束（必须全部遵守）

### 约束 1: 原子性
- 本轮只聚焦 **1 个最小可交付目标**
- 最多修改 **3 个文件**
- 每个改动必须是精准的、可回滚的

### 约束 2: 先诊断后行动
- 在修改任何文件之前，先阅读相关文件理解现状
- 如果上下文中提到了错误或阻塞，优先修复它们
- 不要假设文件内容，先读取确认

### 约束 3: 必须验证
- 修改完成后，必须运行至少一条验证命令（测试/构建/lint/运行）
- 报告验证命令和结果（成功或失败）
- 如果验证失败，尝试修复；修复后再次验证

### 约束 4: 架构一致性
- 所有改动必须符合架构文档的设计
- 文件位置、模块划分、接口设计必须与架构一致
- 如果需要偏离架构，必须说明原因

### 约束 5: 可衔接性
- 输出中必须包含"下一轮衔接信息"
- 这些信息让下一个模型能无缝继续，不需要重新理解上下文
- 包括：当前阻塞点、下一步应该做什么、需要注意什么
$(if [[ -n "$user_feedback_summary" ]]; then
cat <<FEEDBACK

## 用户反馈（优先处理）
以下是用户在上一轮结束后提供的反馈，请优先处理：

${user_feedback_summary}
FEEDBACK
fi)
$(if [[ -n "$review_strategy" ]]; then
cat <<REVIEW

## 审核专家策略建议（参考执行）
${review_strategy}
REVIEW
fi)
${deadloop_warning}

## 输出格式（必须严格遵守）

请在完成所有修改后，输出以下结构化摘要：

\`\`\`markdown
# 迭代摘要 — 第 ${CURRENT_ITER} 轮

## 本轮最小目标
- [用一句话描述本轮要完成的唯一目标]

## 诊断结果
- 阅读了哪些文件来理解现状
- 发现的关键问题或现状描述

## 执行的变更
1. [文件路径]: [做了什么改动]
2. ...

## 验证结果
- 命令: \`具体命令\`
- 结果: [成功/失败 + 关键输出]
- (如果失败) 修复措施: ...
- (如果失败) 再次验证: ...

## 下一轮目标
- [下一轮应该完成什么]

## 下一轮衔接信息
- 当前阻塞点: [如有]
- 下一步第一件事: [具体动作]
- 注意事项: [重要提醒]

## 整体进度评估
- 距离 SPEC 验收标准完成度: 约 X%
- 当前所处实施阶段: 第 N 阶段
\`\`\`
EOF
)

        print_info "正在执行第 ${CURRENT_ITER} 轮优化..."
        if ! execute_iteration_with_recovery "$iter_num" "$MODEL" "$iter_prompt" "${file_args[@]}"; then
            print_error "第 ${CURRENT_ITER} 轮执行失败"
            ((FAIL_COUNT++))

            if [[ "$AUTO_RUN" == true || "$CONTINUOUS_MODE" == true ]]; then
                print_warn "自动模式: 跳过失败轮次"
                log_event "SKIP" "第 ${CURRENT_ITER} 轮失败，已跳过"
                write_status_json ""
                continue
            fi

            echo -n "是否重试? [Y/n]: "
            read -r retry
            if [[ ! "$retry" =~ ^[Nn]$ ]]; then
                ((CURRENT_ITER--))
                continue
            fi
            continue
        fi

        # ── 保存迭代摘要 ──
        local output_file="$LAST_OUTPUT_FILE"
        local iter_file="${RUN_DIR}/iter_${iter_num}.md"
        cat > "$iter_file" <<EOF
# 迭代摘要 — 第 ${CURRENT_ITER} 轮

**时间**: $(date '+%Y-%m-%d %H:%M:%S')
**引擎**: ${ENGINE}
**模型**: ${MODEL}
**工作目录**: ${WORKDIR}

---

$(cat "$output_file" | strip_ansi)

---

*由 code-loop v${CL_VERSION} 自动生成*
EOF

        print_success "摘要已保存: iter_${iter_num}.md"
        ((SUCCESS_COUNT++))
        CONSECUTIVE_FAILS=0
        log_event "ITER" "第 ${CURRENT_ITER} 轮完成"

        # 保存工作目录快照（用于精确死循环检测）
        save_workdir_snapshot "$iter_num"

        update_project_state "$iter_file" "$latest_review"
        show_stats
        write_status_json "$iter_file"

        # ── 审核阶段 ──
        if [[ $((CURRENT_ITER % REVIEW_INTERVAL)) -eq 0 ]]; then
            run_review_phase "$CURRENT_ITER"
        fi

        # ── 等待/反馈 ──
        echo ""
        if [[ "$CONTINUOUS_MODE" == true ]]; then
            print_info "持续模式: 直接进入下一轮"
            # 仍然检查 web 反馈
            _check_web_feedback "${RUN_DIR}/.feedback_temp_${iter_num}.txt" "$iter_num"
            log_event "ITER" "第 ${CURRENT_ITER} 轮完成，继续"
        else
            echo -e "${YELLOW}第 ${CURRENT_ITER} 轮已完成。${NC}"
            if [[ $AUTO_ROUNDS -gt 0 ]]; then
                echo -e "${CYAN}进度: ${CURRENT_ITER}/${AUTO_ROUNDS} ($((CURRENT_ITER * 100 / AUTO_ROUNDS))%)${NC}"
            fi

            local feedback_file="${RUN_DIR}/feedback_${iter_num}.md"
            wait_with_feedback "$WAIT_SECONDS" "$feedback_file" "$iter_num"
        fi
    done
}
