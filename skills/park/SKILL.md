---
name: park
description: "Park the current session by saving rich context to Todoist. Use when you want to pause work, save progress, or safely close a terminal session. Idempotent — re-parking updates the existing task rather than creating a duplicate."
---

# Park Session

Save the current session context to Todoist so you can safely close this terminal and resume later.

## Step 1: Get Session Metadata

Run the following to find the session file:

```bash
cat ~/.claude/sessions/$CMUX_CLAUDE_PID.json 2>/dev/null || cat ~/.claude/sessions/$(ps -o ppid= -p $$ | tr -d ' ').json 2>/dev/null
```

Extract from the JSON:
- `sessionId` — the Claude session identifier
- `cwd` — the working directory

If neither file is found, note that session metadata is unavailable and continue with cwd from `$PWD` and sessionId as "unknown".

## Step 2: Generate Context Summary

Reflect on the current conversation and produce a context summary with these components:

1. **What was being worked on** — 1-2 sentences describing the task or goal
2. **Open tasks / plan status** — if there's an active plan, checklist, or multi-step task, list what's done and what remains
3. **Key decisions or blockers** — any important choices made, open questions, or things that need resolution before resuming

Keep the summary concise but complete enough that you could pick up exactly where you left off.

## Step 3: Check for Existing Parked Task

```bash
cat .claude/.park-task-id 2>/dev/null
```

- If the file **exists**: you are re-parking. Go to **Step 4 (Update)**.
- If the file **does not exist**: you are parking for the first time. Go to **Step 5 (Create)**.

## Step 4: Update Existing Task

Write the task description to a temp file:

```bash
cat > /tmp/park-desc.md << 'EOF'
Repo: <cwd>
Session: <session-id>

<context summary>

Resume: `cmux new-workspace --cwd <cwd> --command "claude -r <session-id> --fork-session"`
EOF
```

Where:
- `<cwd>` is the working directory from Step 1
- `<session-id>` is the session ID from Step 1
- `<context summary>` is the summary from Step 2
- `<url-encoded-cwd>` is the cwd with spaces replaced by `%20` and other URL-unsafe characters encoded

Then update the existing task:

```bash
TASK_ID=$(cat .claude/.park-task-id)
td task update "id:$TASK_ID" --stdin < /tmp/park-desc.md
```

Apply any optional flags the user passed:
- `--due <value>` → `td task update "id:$TASK_ID" --due "<value>"`
- `--deadline <value>` → `td task update "id:$TASK_ID" --deadline "<value>"`
- `--priority <value>` → `td task update "id:$TASK_ID" --priority <value>`

Skip to **Step 6**.

## Step 5: Create New Task

### 5a. Ask for Title

Ask the user: **"What should this task be called in Todoist?"**

Suggest a default based on the repo name and what was being worked on, e.g.:
> "Work: Implement feature X in `<repo-name>`" — or just press Enter to use this.

### 5b. Suggest Project

Run:

```bash
td project list --json
```

Look for a project whose name fuzzy-matches the repo name (basename of cwd). Present the best match as a suggestion:

> "Should I add this to **<matched project>**? (or specify another)"

Wait for the user to confirm or provide a different project name.

### 5c. Write Description File

```bash
cat > /tmp/park-desc.md << 'EOF'
Repo: <cwd>
Session: <session-id>

<context summary>

Resume: `cmux new-workspace --cwd <cwd> --command "claude -r <session-id> --fork-session"`
EOF
```

### 5d. Create the Task

```bash
td task add "<title>" --project "<project>" --labels "claude-session" --stdin --json < /tmp/park-desc.md
```

Capture the returned JSON and extract the task `id`.

Apply any optional flags the user passed (--due, --deadline, --priority) as additional arguments to `td task add`.

### 5e. Save Task ID

```bash
mkdir -p .claude
echo "<task-id>" > .claude/.park-task-id
```

This ensures future `/park` invocations update rather than duplicate.

## Step 6: Confirm

Output this confirmation message:

> Session parked. Todoist task updated with latest context. Safe to close this terminal.

Also show:
- The task title
- The Todoist project it was saved to
- The resume command: `cmux new-workspace --cwd <cwd> --command "claude -r <session-id> --fork-session"`

## Optional Flags

The skill accepts these flags (pass them after `/park`):

| Flag | Effect |
|------|--------|
| `--due <date>` | Set a due date on the task (e.g. `--due "tomorrow"`, `--due "2026-03-27"`) |
| `--deadline <date>` | Set a hard deadline on the task |
| `--priority <p1-p4>` | Set task priority (p1 = highest) |

Example: `/park --due tomorrow --priority p2`

## Notes

- The `.claude/.park-task-id` file is project-local. Each repo/project tracks its own parked task.
- Re-parking (running `/park` again in the same session) overwrites the description but does not create a new task — this is intentional idempotency.
- If the task was manually deleted in Todoist but `.park-task-id` still exists, the update command will fail. In that case, delete `.claude/.park-task-id` and run `/park` again to create a fresh task.
- The `claude-session` label must exist in Todoist. If the add command fails due to a missing label, run `td label create --name "claude-session"` first.
