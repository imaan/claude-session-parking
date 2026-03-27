#!/bin/bash
# Install claude-session-parking
# Installs skills, URL handler, and CLI tool for parking Claude Code sessions to Todoist
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

echo "Installing claude-session-parking..."

# 1. Install skills
echo "  Installing skills to ~/.claude/skills/..."
mkdir -p ~/.claude/skills/start ~/.claude/skills/park ~/.claude/skills/shutdown
cp "$SCRIPT_DIR/skills/start/SKILL.md" ~/.claude/skills/start/SKILL.md
cp "$SCRIPT_DIR/skills/park/SKILL.md" ~/.claude/skills/park/SKILL.md
cp "$SCRIPT_DIR/skills/shutdown/SKILL.md" ~/.claude/skills/shutdown/SKILL.md

# 2. Install park-session CLI
echo "  Installing park-session to ~/.local/bin/..."
mkdir -p ~/.local/bin
cp "$SCRIPT_DIR/bin/park-session" ~/.local/bin/park-session
chmod +x ~/.local/bin/park-session

# Check PATH
if ! echo "$PATH" | tr ':' '\n' | grep -q "$HOME/.local/bin"; then
    echo "  WARNING: ~/.local/bin is not in your PATH."
    echo "  Add this to your shell profile: export PATH=\"\$HOME/.local/bin:\$PATH\""
fi

# 3. Build and install URL scheme handler (macOS only)
if [[ "$(uname)" == "Darwin" ]]; then
    echo "  Building ClaudeResume.app..."
    APP_DIR="$HOME/Applications/ClaudeResume.app/Contents"
    mkdir -p "$APP_DIR/MacOS"
    cp "$SCRIPT_DIR/app/Info.plist" "$APP_DIR/Info.plist"
    swiftc -o "$APP_DIR/MacOS/claude-resume" "$SCRIPT_DIR/app/ClaudeResume.swift" -framework Cocoa
    chmod +x "$APP_DIR/MacOS/claude-resume"

    echo "  Registering claude-resume:// URL scheme..."
    open "$HOME/Applications/ClaudeResume.app"
else
    echo "  Skipping URL scheme handler (macOS only)."
fi

# 4. Create claude-session label in Todoist (if td is available)
if command -v td &>/dev/null; then
    if td label list 2>/dev/null | grep -q claude-session; then
        echo "  Todoist label 'claude-session' already exists."
    else
        echo "  Creating 'claude-session' label in Todoist..."
        td label create --name "claude-session" --color "grey" 2>/dev/null || echo "  WARNING: Could not create label. Run: td label create --name claude-session --color grey"
    fi
else
    echo "  WARNING: 'td' CLI not found. Install it and run: td label create --name claude-session --color grey"
fi

echo ""
echo "Done! Available commands:"
echo "  /start    — register a session in Todoist (inside Claude Code)"
echo "  /park     — park a session with context (inside Claude Code)"
echo "  /shutdown — mark session complete (inside Claude Code)"
echo "  park-session — CLI safety net for forgotten sessions"
