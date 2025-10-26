# Plans directory

Each task selected by the development progress loop gets a focused implementation plan.

How to generate a plan stub from the backlog entry in `../tasks.yaml`:

```powershell
# from repo root
pwsh ./scripts/select-next-task.ps1 -Top 5 -CreatePlan
```

This will:
- Parse `docs/tasks.yaml`
- Score candidates by impact/urgency/risk/effort (+bonus for security/perf)
- Print the top picks and create `docs/plans/{id}.md` for the highest score if it doesn't exist

Plans follow the `_template.md` structure and should be kept concise and actionable. Update the plan as you learn; it is a living document until merged.