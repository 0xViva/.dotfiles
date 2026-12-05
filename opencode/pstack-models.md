# pstack model configuration. One line per role. Delete a line to fall back to the skill default.
# `inherit-parent` or `auto` as a value: the role runs on the parent chat model (omit subagent `model`). Alias entries in a panel list still count toward its fan-out.
# defaults: 3
# budget: large (xhigh, falls back to high because this model has no xhigh variant)
feature, refactoring: opencode-go/deepseek-v4.1-flash#high
bug-fix: opencode-go/deepseek-v4.1-flash#high
perf-issue: opencode-go/deepseek-v4.1-flash#high
hillclimb: opencode-go/deepseek-v4.1-flash#high
judgment and prose: opencode-go/deepseek-v4.1-flash#high
arena runners: opencode-go/deepseek-v4.1-flash#high, opencode-go/deepseek-v4.1-flash#high
arena cross-judge pool: opencode-go/deepseek-v4.1-flash#high, opencode-go/deepseek-v4.1-flash#high
swarm workers: opencode-go/deepseek-v4.1-flash#high
interrogate reviewers: opencode-go/deepseek-v4.1-flash#high, opencode-go/deepseek-v4.1-flash#high
