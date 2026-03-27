---
name: shutdown
description: "Mark the current session's Todoist task as complete and clean up. Use when ending a work session, shutting down, or closing out a parked session."
---

# Shutdown

Close out the current session by completing the tracked Todoist task and removing the session marker.

## Steps

### 1. Check for a tracked session

Run:
```bash
cat .claude/.park-task-id 2>/dev/null
```

If the file does not exist (empty output or error), tell the user:

> No tracked session found — nothing to shut down.

Then stop. Do not proceed further.

### 2. Read the task ID

The output of the command above is the task ID. Store it for use in the next step.

### 3. Complete the Todoist task

Run:
```bash
td task complete id:<task-id>
```

Replace `<task-id>` with the value read from the file.

### 4. Remove the marker file

Run:
```bash
rm .claude/.park-task-id
```

### 5. Confirm

Tell the user:

> Session complete. Todoist task marked done.
