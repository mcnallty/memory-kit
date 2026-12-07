---
name: memory-report
description: Writes a plain one-page report of what Claude has learned about the person - new memories this month, standing rules, what was retired - each with how to undo it, saved as a note in their notes folder. Use when they ask what Claude knows or remembers about them, for their memory report, or when the weekly tidy says the monthly report is due.
---

# Memory report

## Steps

1. Read your own auto memory directory, its `archive/` folder, `.kit/counts.jsonl` and `.kit/recall-log.tsv`.
2. Write the report as a markdown note at `Claude/Memory report YYYY-MM.md` inside the folder this session opened (their notes folder). Create the `Claude` folder if missing. Put the line `<!-- memory-kit report -->` at the very end of the note. If a note with that name already exists: replace it only if it ends with that line and has not been changed since the last report; otherwise write `Claude/Memory report YYYY-MM (2).md` (or the next free number). Never overwrite a note the person wrote or edited.
3. Use this shape, in plain words, no file names in the headings:

```
# What Claude learned about how you work - <Month YYYY>

## New this month (<N>)
- <the lesson, one line> - say "undo <short name>" to drop it

## Standing rules (things you told me 3 or more times)
- <rule>

## Most used this month
- <lesson> (brought back <N> times)

## Maybe no longer needed (not brought back in 60 days)
- <lesson> - say "retire <short name>" if you no longer need it

## Retired this month
- <lesson> - <why: replaced / contradicted / unused 60 days> - say "restore <short name>" to bring it back

## Totals
<N> memories, <N> new, <N> retired, brought back <N> times in the last 30 days.
```

4. Write the current month (YYYY-MM) to `.kit/last-report`.
5. Tell them in one line where the note is, for example: "Your memory report is in Claude/Memory report 2026-12."

- "Restore <name>": move the newest archived copy back, dropping the date suffix. If a memory with that name is already active, ask which to keep instead of overwriting. Put its line back in `MEMORY.md`.
- "Retire <name>": archive it the way the memory-tidy skill describes (dated name, never overwrite, remove its index and standing-rule lines).
