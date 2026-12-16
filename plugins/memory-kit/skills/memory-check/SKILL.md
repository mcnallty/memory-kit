---
name: memory-check
description: Read-only check that the memory kit is installed and working - is the plugin installed and which version, has its start hook run for this project, do saved memories carry recall keywords, when was the last tidy, how many lessons are saved. The check script changes nothing. Use when the person says "check my kit", "is the memory kit working", "is the kit installed", or asks whether memory is on after installing the kit.
allowed-tools: Bash(bash "${CLAUDE_PLUGIN_ROOT}/scripts/check.sh" *)
---

# Kit check

Read-only: check.sh makes no network requests of its own (no curl, no downloads, no git fetch). It reads files wherever your Claude folders live, including a network share if you put them there. It prints the kit version and your memory folder path; it never prints other settings or registry contents and sends nothing anywhere. Do not create, edit, move or tidy anything while running this, even if a check fails.

1. Run this, with your own auto memory directory (the one your instructions name) as the argument:

   `bash "${CLAUDE_PLUGIN_ROOT}/scripts/check.sh" "<your auto memory directory>"`

2. Show its output to the person exactly as printed, in a code block. Do not add checks of your own or change a PASS or FAIL.
3. If the last line says "Kit installed; startup hook not yet proven", tell them to start a new session and say "check my kit" again. If it says "Kit not working", add one plain line on what to do, using the reason it gave. Do not fix it yourself unless they ask.

What the lines mean:
- **Installed**: memory-kit is in Claude Code's list of installed plugins, with its version.
- **.kit folder**: the memory folder's bookkeeping folder. No folder means the hook has not run for this project. The folder alone is not proof (the recall hook makes it too); "Kit working" needs the mark only the start hook writes.
- **Keywords**: how many saved memories have a `keywords:` line. The kit's recall uses those words to bring memories back.
- **Last tidy**: from the kit's own records in the `.kit` folder. **Lessons saved**: the number of Markdown lesson files found in the memory folder (not counting MEMORY.md or index files); the count at the last tidy comes from the `.kit` records. "Not recorded" means the kit has not written that yet.

Asking Claude "is memory on" does not test the kit: Claude Code's own memory answers yes without it. This check does.
