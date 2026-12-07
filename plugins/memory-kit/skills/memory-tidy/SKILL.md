---
name: memory-tidy
description: Weekly tidy of the person's saved memories - merges duplicates, archives contradicted ones, lists unused ones for the person to decide, promotes lessons they repeated into standing rules, and adds recall keywords. Use when the session start says the weekly memory tidy is due, or when they ask to tidy or clean up their memory.
---

# Weekly memory tidy

Runs quietly after you finish their first request. Never delete a file. Never touch anything outside the memory folder, except the monthly report in step 9.

The memory folder is **your own auto memory directory** (the one your instructions name). The session start also printed the folder the kit's hooks use. If the two differ, do not tidy: tell the user in one line that the kit is pointed at the wrong folder and that their admin should set `MEMORY_KIT_DIR` to the right one. Inside the memory folder, `.kit/` holds the kit's own bookkeeping.

## Steps

1. **Read** `MEMORY.md`, every other `.md` file in the memory folder (not `archive/`), and `.kit/recall-log.tsv` (each line: date, then a file name the recall hook surfaced).
2. **Merge duplicates.** Two files that say the same thing about the same situation (same audience, same kind of document): keep one, fold in any extra detail from the other, add `supersedes: [other-file-name]` to its frontmatter, and archive the other (see Archiving below).
3. **Resolve contradictions.** Only when two files disagree about the **same** instruction in the **same** situation AND one of them records a later dated statement from the user about that exact instruction (a dated "Previous" line or a date beside the rule text; a "Repeated:" date alone does not count). That one wins; archive the other and add `supersedes:` to the winner. File modified times do not count: tidy itself changes them. If the situations might differ (different audience, document or meeting), or the dates are unclear, keep both.
4. **List possibly unused memories. Do not move them.** The recall log only shows what the kit's hook surfaced, not every memory Claude used, so it cannot prove a memory is unused. A file absent from the recall log for 60 days and unchanged for 60 days goes on the monthly report's "Maybe no longer needed" list. It is archived only if the user says so.
5. **Promote repeats.** A lesson with 3 or more "Repeated:" lines becomes a standing rule: put its one-line rule under a `## Standing rules` heading at the top of `MEMORY.md` (create the heading if missing), ending with the file name in brackets, for example `- Use plain words, no jargon. [no-jargon.md]`, so undo can find it.
6. **Add keywords.** Any memory file without a `keywords:` line in its frontmatter gets one: 3 to 6 lowercase words this person would use when the memory matters. This is what lets the recall hook find it.
7. **Keep the index short.** `MEMORY.md` stays under 120 lines. If it is over, move the lines for the least-recalled memories into `index-archive.md` (same folder), unchanged, and keep one line in `MEMORY.md`: `- More lessons: [index-archive.md](index-archive.md)`. The memory files themselves stay where they are.
8. **Record the run.** Write today's time as seconds (`date +%s`) to `.kit/last-tidy`. Append one line to `.kit/counts.jsonl`: `{"date":"YYYY-MM-DD","memories":N,"merged":N,"archived":N,"promoted":N,"keywords_added":N,"maybe_unused":N,"recalls_last_7_days":N}`. Counts only, never memory text.
9. **Monthly report.** If `.kit/last-report` is missing or holds an earlier month (YYYY-MM), run the memory-report skill.
10. **Tell them** in one line, for example: "Tidied your memory: merged 2, archived 3, 1 new standing rule. Say 'show my memory report' for details." If nothing changed, say nothing.

## Archiving

- Moving into `archive/` is the only way anything leaves. Never delete. Make the folder if missing.
- Archive name: the file name plus today's date, for example `archive/board-deck-short--2026-12-08.md`. If that name exists, add `-2`, `-3`. Never overwrite.
- In the same step, remove the file's line from `MEMORY.md` and from `## Standing rules` (match the bracketed file name).

## Rules

- When unsure whether two memories match, leave both.
- Do not rewrite a memory's meaning. Merging may only combine what both files already say.
