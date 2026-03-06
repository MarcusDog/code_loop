# 迭代摘要 — 第 1 轮

**时间**: 2026-03-01 16:33:21
**引擎**: opencode
**模型**: nvidia/minimaxai/minimax-m2�.5
**工作目录**: /home/tian/clawdbot/work/bigdata_env

---

Error: ProviderModelNotFoundError
Error: ProviderModelNotFoundError
Error: ProviderModelNotFoundError
Error: ProviderModelNotFoundError
1102 |     const info = provider.models[modelID]
1103 |     if (!info) {
1104 |       const availableModels = Object.keys(provider.models)
1105 |       const matches = fuzzysort.go(modelID, availableModels, { limit: 3, threshold: -10000 })
1106 |       const suggestions = matches.map((m) => m.target)
1107 |       throw new ModelNotFoundError({ providerID, modelID, suggestions })
                   ^
ProviderModelNotFoundError: ProviderModelNotFoundError
 data: {
  providerID: "nvidia",
  modelID: "minimaxai/minimax-m2�.5",
  suggestions: [],
},

      at getModel (src/provider/provider.ts:1107:13)

Error: Model not found: nvidia/minimaxai/minimax-m2�.5.

---

*由 code-loop v2.0.0 自动生成*
