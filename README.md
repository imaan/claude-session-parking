# Claude Session Parking

Park your active Claude Code sessions into Todoist tasks with rich context, then resume them later with a single command.

Stop leaving terminal windows open overnight. Park your sessions, close everything, and pick up exactly where you left off tomorrow morning.

## How it works

```
/start          Register session in Todoist when you begin work
/park           Save context and get a resume command when you're done for the day
/shutdown       Mark the Todoist task complete when work is finished

park-session    CLI fallback for sessions you forgot to /park
```

### The workflow

**Evening:**
1. In your Claude session, type `/park`
2. Claude generates a context summary and saves it to Todoist with a resume command
3. Close your terminal

**Morning:**
1. Open Todoist, filter by `@claude-session`
2. Copy the resume command from the task description
3. Paste into any terminal — cmux opens a workspace and resumes the session

## Prerequisites

- [Claude Code](https://docs.anthropic.com/en/docs/claude-code) CLI
- [cmux](https://cmux.dev) terminal (for workspace management)
- [td](https://github.com/sachaos/todoist) CLI (authenticated with `td auth login`)
- macOS (for the URL scheme handler; skills and CLI work on any platform)

## Install

```bash
git clone https://github.com/iminaii/claude-session-parking.git
cd claude-session-parking
./install.sh
```

This installs:
- `/start`, `/park`, `/shutdown` skills to `~/.claude/skills/`
- `park-session` CLI to `~/.local/bin/`
- `ClaudeResume.app` URL scheme handler to `~/Applications/` (macOS)
- `claude-session` label in Todoist

## Skills

### `/start`

Run at the beginning of a session. Asks what you're working on, matches a Todoist project, and creates a tracked task.

```
/start
/start --due tomorrow --priority p2
```

### `/park`

Run when you want to pause. Generates a context summary from the conversation and updates the Todoist task with a resume command.

```
/park
/park --due monday
```

Idempotent — parking multiple times updates the same task, never duplicates.

### `/shutdown`

Run when work is done. Marks the Todoist task complete and cleans up.

```
/shutdown
```

### `park-session` (CLI)

Safety net for sessions you closed without parking.

```bash
park-session                                    # Interactive picker
park-session <session-id> "title"               # Direct
park-session <session-id> "title" --project "Work" --due "tomorrow"
```

## Todoist task format

Tasks are created with:
- Label: `claude-session` (filterable)
- Project: auto-matched from repo name, or you choose
- Description: repo path, session ID, context summary, and resume command

Example task description:

```
## Session Info

- Repo: /Users/you/code/my-project
- Session ID: abc123-def456

## Resume

`cmux new-workspace --cwd /Users/you/code/my-project --command "claude -r abc123-def456 --fork-session"`

## Context

Implementing user auth flow. Login endpoint done, working on token refresh.
Still need to add tests for the refresh logic.
```

## Uninstall

```bash
rm -rf ~/.claude/skills/start ~/.claude/skills/park ~/.claude/skills/shutdown
rm -f ~/.local/bin/park-session
rm -rf ~/Applications/ClaudeResume.app
```

## License

MIT
