# claude-lake

**Claude Code silently deletes your chat transcripts after 30 days.** This backs them up first.

By default, Claude Code sets `cleanupPeriodDays: 30` and permanently deletes session
transcripts older than that from `~/.claude/projects/` — no trash, no warning. If you've
ever gone looking for an old thread and found it gone, that's why.

`claude-lake` is the opposite of that cleanup: a tiny, dependency-free archiver that pulls
your Claude Code history into a day-by-day folder and runs twice a day, so transcripts are
saved **before** the cleanup can delete them.

## What it saves

- **Transcripts** (`~/.claude/projects/*.jsonl`) — full conversations, append-only, copied
  per day. Compaction-safe (compaction never removes prior messages).
- **Prompts** (`~/.claude/history.jsonl`) — your typed queries. This file is **not** touched
  by Claude's cleanup, so claude-lake can recover **every prompt you ever sent**, including
  from threads whose transcripts are already deleted.
- **Multiple machines** — optionally pulls from remote hosts over SSH (e.g. a desktop + a
  server) into one archive.

Append-only by design: the archive only ever grows. A truncated or corrupt source can never
shrink a copy you already have.

## Install

```bash
git clone https://github.com/<you>/claude-lake
cd claude-lake
./install.sh        # links the CLI + schedules it (launchd on macOS, cron on Linux)
claude-lake sync    # run the first backup now
```

## Usage

```bash
claude-lake sync                    # pull + archive (what the schedule runs)
claude-lake status                  # days / sessions / size
claude-lake render <file.jsonl>          # session -> readable markdown
claude-lake render <file.jsonl> --tools  # include tool calls + results
```

## Config

`~/.config/claude-lake/config`:

```sh
CLAUDE_LAKE="$HOME/.claude-lake/data"   # where the archive lives
CLAUDE_LAKE_HOSTS="pc server"           # remote ssh aliases (optional)
```

Remote hosts use passwordless SSH (keys); unreachable hosts are skipped and retried next run.

## Stop the bleeding (recommended)

claude-lake saves transcripts before cleanup runs, but you can also just tell Claude Code to
stop deleting them — add to `~/.claude/settings.json`:

```json
{ "cleanupPeriodDays": 999999 }
```

## How it works

```
~/.claude/projects/*.jsonl   ─┐
~/.claude/history.jsonl       ├─►  <archive>/YYYY-MM-DD/
remote hosts (ssh, optional) ─┘        ├─ <host>-<session>.jsonl   (full transcript)
                                       └─ prompts-<host>.md        (recovered queries)
```

No daemons, no database, no dependencies beyond `bash`, `python3`, `rsync`, `ssh`.

## License

MIT
