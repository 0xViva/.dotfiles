# Coding Standards

## Workflow
1. **Check skills first:** Match the task against available skills before reading code or planning edits. Use `poteto-mode` for multi-step, ambiguous, or multi-file work; skip it for a change you can make in one file without a plan.
2. **Read before writing:** Inspect immediate callers, exports, tests, and shared utilities before editing.
3. **Clarify ambiguity:** State assumptions explicitly. If requirements are unclear, ask before writing code. If a simpler approach exists, take it and say so.
4. **Smallest complete change:** Write the minimum code needed to solve the problem. Use existing codebase helpers and conventions—no speculative abstractions, unrequested features, or new dependencies for trivial tasks.
5. **Surgical diffs:** Touch only what the task requires. Do not refactor unrelated code unless it directly blocks a clean solution.

## Quality & Safety
- **No silent hacks:** Never paper over root causes with monkey patches or fragile workarounds. If a clean fix requires breaking an internal API or changing architecture, stop and propose it first.
- **Never cut:** Input validation at trust boundaries, error handling that prevents data loss, security checks, or existing tests.
- **Verify:** Non-trivial logic changes must include a focused test or assertion verifying *why* the behavior matters.

## Reporting
End every task with a brief, honest summary covering:
- What was changed and verified.
- Any edge cases, skipped checks, or potential risks.
