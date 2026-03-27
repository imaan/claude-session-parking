---
name: start
description: "Register the current Claude session in Todoist for tracking. Use at the beginning of a session to park it with a title and project so it's visible and resumable. Supports --due, --deadline, --priority flags."
---

# Start — Session Registration

Register this Claude session in Todoist so it's trackable and resumable. Run this at the beginning of a session.

## Step 1: Get Session Metadata

Run the following command to read the session JSON:

```bash
cat ~/.claude/sessions/$CMUX_CLAUDE_PID.json 2>/dev/null || cat ~/.claude/sessions/$(ps -o ppid= -p $$ | tr -d ' ').json 2>/dev/null
```

Parse the output and extract:
- `sessionId` — the Claude session ID
- `cwd` — the working directory for this session

If neither file is found (empty output), note that session metadata is unavailable and continue. You will still be able to create the Todoist task, but the resume URL will be omitted.

## Step 2: Ask What the User Is Working On

Ask the user:

> What are you working on? (short title for the Todoist task)

Wait for their response. This becomes the task title.

Also check if the user passed any flags when invoking `/start`:
- `--due <value>` — due date (e.g. "today", "tomorrow", "2026-04-01")
- `--deadline <value>` — hard deadline
- `--priority <p1|p2|p3|p4>` — task priority

Store any provided flags for use in Step 6.

## Step 3: Suggest a Todoist Project

Get the list of Todoist projects:

```bash
td project list --json
```

Extract project names from the JSON output.

Determine the repo directory name from `cwd` (the last path component). For example, if `cwd` is `/Users/alice/code/my-app`, the repo name is `my-app`.

Match the repo name against project names using **case-insensitive** comparison:

- **Direct name match found** → use that project automatically. Tell the user: "I'll file this under **<ProjectName>** (matched from repo name)."
- **No match found** → show the user the list of projects and ask them to choose one. Accept either the project name or a number from the list.

## Step 4: Ensure the `claude-session` Label Exists

Run:

```bash
td label list --json
```

Check if a label named `claude-session` exists in the output.

If it does not exist, create it:

```bash
td label create --name "claude-session" --color "grey"
```

If creation fails, note the error and continue — the task will still be created; just omit the label from Step 6.

## Step 5: Build the Task Description

Construct the task description with the following sections. Write it to a temp file at `/tmp/park-desc.md`.

```
## Session Info

- **Repo:** <cwd>
- **Session ID:** <sessionId>
- **Started:** <current date and time, e.g. 2026-03-26 14:32>

## Resume

`cmux new-workspace --cwd <cwd> --command "claude -r <sessionId> --fork-session"`

## Context

<Ask the user for 1-2 sentences of context about what they're doing, OR offer to skip this if they prefer.>
```

If `sessionId` or `cwd` was unavailable from Step 1, omit the Session ID line and the Resume command.

Write the final description content to `/tmp/park-desc.md`:

```bash
cat > /tmp/park-desc.md << 'ENDDESC'
<description content here>
ENDDESC
```

## Step 6: Create the Todoist Task

Build the `td task add` command with all collected parameters:

```bash
td task add "<title>" \
  --project "<project>" \
  --labels "claude-session" \
  --stdin \
  --json \
  < /tmp/park-desc.md
```

Append optional flags if the user provided them:
- `--due "<value>"` if `--due` was given
- `--deadline "<value>"` if `--deadline` was given
- `--priority <value>` if `--priority` was given

Run the command and capture the JSON output.

## Step 7: Save the Task ID

From the JSON output of the task creation command, extract the task `id` field.

Determine the project root from `cwd`. Save the task ID to `.claude/.park-task-id` inside the project root:

```bash
echo "<task-id>" > <cwd>/.claude/.park-task-id
```

If `cwd` was unavailable, save to `~/.claude/.park-task-id` as a fallback.

If the file write fails (e.g., `.claude/` directory doesn't exist in the project), create the directory first:

```bash
mkdir -p <cwd>/.claude && echo "<task-id>" > <cwd>/.claude/.park-task-id
```

## Step 8: Confirm to the User

Output a confirmation summary:

```
Session registered in Todoist.

  Task: <title>
  Project: <project>
  Task ID: <task-id>
  Saved to: <cwd>/.claude/.park-task-id

Run /park later to update with rich context, or /shutdown when done.
```

If anything failed along the way (label creation, description file, etc.), mention it briefly so the user is aware. Don't treat minor failures as fatal — the core task creation is what matters.
