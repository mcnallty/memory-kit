# Memory kit for Claude

Claude remembers how you work, and gets better every week, with nothing to set up after install.

- **It remembers your corrections.** Say "too long" or "lead with ARR" once. Claude saves it and tells you in one line: *"Noted: renewal briefs are one page. Say undo to drop it."*
- **It brings them back when they matter.** When you ask for something, it finds the saved lessons that match and uses them, even ones you saved months ago.
- **It tidies itself every week.** It merges duplicates, retires lessons that were replaced or never used, and turns anything you corrected three times into a standing rule.
- **It shows you what it learned.** Once a month it writes a one-page report into your notes, with an undo next to every item.
- **Everything stays on your computer.** It uses Claude's own memory folder. Nothing is sent anywhere.

Works in the **Claude desktop app** (Code tab) and in Claude Code in a terminal.

## Install

### Desktop app (no typing)

1. Open the Claude desktop app and go to the **Code** tab. Open your notes folder (for example your Obsidian vault).
2. Click **+** next to the message box, then **Plugins**, then **Browse plugins** (or **Plugins** in the sidebar).
3. Add a marketplace: `mcnallty/memory-kit`.
4. Install **memory-kit**.
5. Start a new session. Claude's first reply ends with: *"Memory is on..."*. That's it.

### Terminal

```
/plugin marketplace add mcnallty/memory-kit
/plugin install memory-kit@memory-kit
```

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

Claude also saves what it writes for you (briefs, drafts) in a `Claude` folder inside your notes folder, with dated names. It never edits your own notes unless you ask.

## How it works

| Piece | When | What |
|---|---|---|
| House rules | Each session start | Short standing rules: how to save memories, use your notes folder, report a connector that needs sign-in, write plainly ([house-rules.md](plugins/memory-kit/house-rules.md)) |
| Recall | Each message you send | Matches your words against every saved lesson's name, description and keywords; adds the top 3 to Claude's context ([recall.sh](plugins/memory-kit/scripts/recall.sh)) |
| Weekly tidy | First session after 7 days | Merge, retire, promote repeats, add keywords, count ([memory-tidy](plugins/memory-kit/skills/memory-tidy/SKILL.md)) |
| Monthly report | First tidy of each month | One page in your notes, with undo ([memory-report](plugins/memory-kit/skills/memory-report/SKILL.md)) |

Built on Claude Code's own auto memory (`MEMORY.md` plus one file per lesson in `~/.claude/projects/<folder>/memory/`), so you can also see and edit everything in the desktop app's memory view. The scripts use only `bash`, `sed` and `awk`: no Node, Python or other installs. The kit's own bookkeeping lives in a `.kit` folder inside the memory folder (last tidy time, which lessons were brought back, counts).

If you set `autoMemoryDirectory` in managed (policy) settings, also set the same path in the `MEMORY_KIT_DIR` environment variable there, so the hooks find it.

## Test

```
bash tests/run.sh
```

Runs every check and lists every failure in one pass.

## License

MIT
