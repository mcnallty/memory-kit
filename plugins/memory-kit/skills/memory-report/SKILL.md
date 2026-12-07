---
name: memory-report
description: Writes a plain one-page report of what Claude has learned about the person - new memories this month, standing rules, what was retired - each with how to undo it, saved as a note in their notes folder. Use when they ask what Claude knows or remembers about them, for their memory report, or when the weekly tidy says the monthly report is due.
---

# Memory report

## Steps

1. Read the memory folder (your auto memory directory; the session start printed it), its `archive/` folder, `.kit/counts.jsonl` and `.kit/recall-log.tsv`.
2. Write the report as a markdown note at `Claude/Memory report YYYY-MM.md` inside the folder this session opened (their notes folder). Create the `Claude` folder if missing. If that note exists for this month, replace it.
3. Use this shape, in plain words, no file names in the headings:

```
# What Claude learned about how you work - <Month YYYY>

## New this month (<N>)
- <the lesson, one line> - say "undo <short name>" to drop it

## Standing rules (things you told me 3 or more times)
- <rule>

## Most used this month
- <lesson> (brought back <N> times)

## Retired this month
- <lesson> - <why: replaced / contradicted / unused 60 days> - say "restore <short name>" to bring it back

## Totals
<N> memories, <N> new, <N> retired, brought back <N> times in the last 30 days.
```

4. Write the current month (YYYY-MM) to `.kit/last-report`.
5. Tell them in one line where the note is, for example: "Your memory report is in Claude/Memory report 2026-12."

"Restore <name>" means move that file back from `archive/` and put its line back in `MEMORY.md`.
