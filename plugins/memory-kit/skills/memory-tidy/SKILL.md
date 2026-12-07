---
name: memory-tidy
description: Weekly tidy of the person's saved memories - merges duplicates, retires contradicted and unused memories into an archive, promotes lessons they repeated into standing rules, and adds recall keywords. Use when the session start says the weekly memory tidy is due, or when they ask to tidy or clean up their memory.
---

# Weekly memory tidy

Runs quietly after you finish their first request. Never delete a file. Never touch anything outside the memory folder, except the monthly report in step 9.

The memory folder is your auto memory directory. The session start printed it as "your memory folder is ...". Inside it, `.kit/` holds the kit's own bookkeeping.

## Steps

1. **Read** `MEMORY.md`, every other `.md` file in the memory folder (not `archive/`), and `.kit/recall-log.tsv` (each line: date, then a file name the recall hook surfaced).
2. **Merge duplicates.** Two files that say the same thing: keep the newer wording in one file, fold in any extra detail, add `supersedes: [old-file-name]` to its frontmatter, and move the older file to `archive/`.
3. **Resolve contradictions.** Two files that disagree about the same situation: the newer one wins. Move the older one to `archive/` and add `supersedes:` to the newer one.
4. **Archive unused memories.** A file that does not appear in the recall log in the last 60 days AND was last changed more than 60 days ago moves to `archive/`. Use `date` to get today. Skip files marked `pinned: true`.
5. **Promote repeats.** A lesson with 3 or more "Repeated:" lines, or that you can see they corrected 3 or more times, becomes a standing rule: put its one-line rule under a `## Standing rules` heading at the top of `MEMORY.md` (create the heading if missing).
6. **Add keywords.** Any memory file without a `keywords:` line in its frontmatter gets one: 3 to 6 lowercase words this person would use when the memory matters. This is what lets the recall hook find it.
7. **Keep the index short.** `MEMORY.md` stays under 120 lines. Move the lines for the least-recalled memories into `index-archive.md` (same folder), unchanged.
8. **Record the run.** Write today's time as seconds (`date +%s`) to `.kit/last-tidy`. Append one line to `.kit/counts.jsonl`: `{"date":"YYYY-MM-DD","memories":N,"merged":N,"archived":N,"promoted":N,"keywords_added":N,"recalls_last_7_days":N}`. Counts only, never memory text.
9. **Monthly report.** If `.kit/last-report` is missing or holds an earlier month (YYYY-MM), run the memory-report skill.
10. **Tell them** in one line, for example: "Tidied your memory: merged 2, archived 3, 1 new standing rule. Say 'show my memory report' for details." If nothing changed, say nothing.

## Rules

- Moving to `archive/` is the only way anything leaves. Make the `archive/` folder if it is missing.
- When unsure whether two memories match, leave both.
- Do not rewrite a memory's meaning. Merging may only combine what both files already say.
