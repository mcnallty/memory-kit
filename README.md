# Memory kit for Claude

Claude remembers how you work, and gets better every week, with nothing to set up after install.

- **It remembers your corrections.** Say "too long" or "lead with ARR" once. Claude saves it and tells you in one line: *"Noted: renewal briefs are one page. Say undo to drop it."*
- **It brings them back when they matter.** When you ask for something, it finds the saved lessons that match and uses them, even ones you saved months ago.
- **It tidies itself every week.** It merges duplicates, retires lessons that were replaced or never used, and turns anything you corrected three times into a standing rule.
- **It shows you what it learned.** Once a month it writes a one-page report into your notes, with an undo next to every item.
- **Everything stays on your computer.** It uses Claude's own memory folder. Nothing is sent anywhere. The memory lives in the folder Claude Code uses; if you point `autoMemoryDirectory` at a network share, the kit reads and writes there.

Works in the **Claude desktop app** (Code tab) and in Claude Code in a terminal.

## Install

### Desktop app (one message)

In the desktop app, typing `/plugin marketplace add` opens the plugins screen, and that screen has no way to add a marketplace. So ask Claude to add the kit to your settings instead.

1. Open the Claude desktop app and go to the **Code** tab. Open your notes folder (for example your Obsidian vault).
2. Paste this message and send it. If Claude asks to edit the file, say yes.

   ```
   Add the memory kit to my Claude settings file, ~/.claude/settings.json. Create the file if it does not exist. Merge, never overwrite: keep every setting already in the file. Add this entry inside "extraKnownMarketplaces" (create that key if missing):
   "memory-kit": { "source": { "source": "github", "repo": "mcnallty/memory-kit" } }
   Add this entry inside "enabledPlugins" (create that key if missing):
   "memory-kit@memory-kit": true
   Then check the file is still valid JSON and show me only the lines you added.
   ```

3. Quit the app fully, not just its window (on a Mac, press Cmd+Q). Then reopen it.
4. Open a new session in your notes folder. It shows nothing until you type. Type any message. Claude's reply ends with: *"Memory is on..."*.
5. Type `check my kit`. The last line should say **Kit working**.

Not confirmed yet: whether the first restart always installs the kit, or only turns it on. Claude Code fetches the kit in the background after it starts, so it may need one more restart. The check settles it. If it says the kit is turned on but not installed, or Claude does not run a check at all, quit fully and reopen once more.

Do not ask Claude "is memory on" to test the kit. Claude Code has its own memory, so it says yes without the kit. Use `check my kit`.

### Terminal

```
/plugin marketplace add mcnallty/memory-kit
/plugin install memory-kit@memory-kit
```

Then start a new session and type `check my kit`.

### Company-wide (admins)

Push it to a group with zero laptop steps, through server-managed settings in the Claude admin console (or a `managed-settings.json` file):

```json
{
  "extraKnownMarketplaces": {
    "memory-kit": { "source": { "source": "github", "repo": "mcnallty/memory-kit" } }
  },
  "enabledPlugins": { "memory-kit@memory-kit": true }
}
```

Roll out to one person first, then the group. To switch it off for everyone, set it to `false`.

## Using it

| You say | What happens |
|---|---|
| Any correction or preference ("keep it to 5 bullets") | Saved at once; one "Noted" line |
| A lasting fact about you ("I run the PMO team") | Saved at once; one "Noted" line |
| Figures that change ("$120K at risk, renews Jan 31") | Used in the note it writes, never saved as a memory |
| "undo" or "forget that" | The last saved lesson moves to an archive. Nothing is ever deleted |
| "undo board deck length" | That named lesson is archived |
| "restore board deck length" | It comes back |
| "what do you know about me" / "show my memory report" | A one-page report in `Claude/` in your notes |
| "tidy my memory" | Runs the weekly tidy now |
| "check my kit" | Checks the kit is installed and its start hook has run. check.sh itself changes nothing. check.sh makes no network requests of its own (no curl, no downloads, no git fetch). It reads files wherever your Claude folders live, including a network share if you put them there. It prints the kit version and your memory folder path; it never prints other settings or registry contents and sends nothing anywhere. Typing the message also runs the normal recall hook, which uses a temporary file and may add a line to the recall log |

Claude also saves what it writes for you (briefs, drafts) in a `Claude` folder inside your notes folder, with dated names. It never edits your own notes unless you ask.

## How it works

| Piece | When | What |
|---|---|---|
| House rules | Each session start | Short standing rules: how to save memories, use your notes folder, report a connector that needs sign-in, write plainly ([house-rules.md](plugins/memory-kit/house-rules.md)) |
| Recall | Each message you send | Matches your words against every saved lesson's name, description and keywords; adds the top 3 to Claude's context ([recall.sh](plugins/memory-kit/scripts/recall.sh)) |
| Weekly tidy | First session after 7 days | Merge, retire, promote repeats, add keywords, count ([memory-tidy](plugins/memory-kit/skills/memory-tidy/SKILL.md)) |
| Monthly report | First tidy of each month | One page in your notes, with undo ([memory-report](plugins/memory-kit/skills/memory-report/SKILL.md)) |
| Kit check | When you say "check my kit" | check.sh itself changes nothing (the recall hook that runs on your message still uses a temp file and may append to the recall log). Installed and which version, start hook has run (proven by the mark only that hook writes), memories with keywords, last tidy, lesson count; then "Kit working", "Kit installed; startup hook not yet proven" or "Kit not working". ([memory-check](plugins/memory-kit/skills/memory-check/SKILL.md), [check.sh](plugins/memory-kit/scripts/check.sh)) |

Built on Claude Code's own auto memory (`MEMORY.md` plus one file per lesson in `~/.claude/projects/<folder>/memory/`), so you can also see and edit everything in the desktop app's memory view. The scripts use only `bash`, `sed`, `awk`, `tr`, `grep`, `head` and `date`: no Node, Python or other installs. The kit's own bookkeeping lives in a `.kit` folder inside the memory folder (last tidy time, which lessons were brought back, counts).

If you set `autoMemoryDirectory` in managed (policy) settings, also set the same path in the `MEMORY_KIT_DIR` environment variable there, so the hooks find it.

## Test

```
bash tests/run.sh
```

Runs every check and lists every failure in one pass.

## License

MIT
