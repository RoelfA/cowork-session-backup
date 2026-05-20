#!/bin/bash
# cowork-backup.sh — Make a portable backup of your Claude Cowork sessions.
#
# Captures: ~/Library/Application Support/Claude/local-agent-mode-sessions/
# Writes:   <destination>/cowork-backup-YYYY-MM-DD/
#
# Interactive: prompts for destination, shows preview, asks for confirmation.

set -e

CLAUDE_DIR="$HOME/Library/Application Support/Claude"
SESSIONS_DIR="$CLAUDE_DIR/local-agent-mode-sessions"
DEFAULT_DEST="$HOME/Desktop"
TIMESTAMP="$(date +%Y-%m-%d)"

color() { printf "\033[%sm%s\033[0m\n" "$1" "$2"; }
info()  { color "0;36" "$1"; }
ok()    { color "0;32" "$1"; }
warn()  { color "0;33" "$1"; }
err()   { color "0;31" "$1" >&2; }

confirm() {
    local prompt="${1:-Continue?}"
    local reply
    read -r -p "$prompt [y/N] " reply
    [[ "$reply" =~ ^[Yy]$ ]]
}

echo
info "=== Cowork Session Backup ==="
echo

# --- Step 1: verify source ---
if [ ! -d "$SESSIONS_DIR" ]; then
    err "Source folder not found:"
    err "  $SESSIONS_DIR"
    err
    err "Either Claude is not installed, or its data lives somewhere unusual."
    exit 1
fi

# Count UUID-named workspaces (ignores skills-plugin and other special dirs)
UUID_RE='^[a-f0-9]{8}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{12}$'
WORKSPACE_COUNT=$(find "$SESSIONS_DIR" -mindepth 1 -maxdepth 1 -type d 2>/dev/null \
    | while read -r d; do
        name=$(basename "$d")
        [[ "$name" =~ $UUID_RE ]] && echo "$d"
      done | wc -l | tr -d ' ')
SESSION_COUNT=$(find "$SESSIONS_DIR" -name "local_*.json" -not -path "*/cowork-backup/*" 2>/dev/null | wc -l | tr -d ' ')
SOURCE_SIZE=$(du -sh "$SESSIONS_DIR" 2>/dev/null | awk '{print $1}')

info "Source: $SESSIONS_DIR"
echo "  Workspaces: $WORKSPACE_COUNT"
echo "  Sessions:   $SESSION_COUNT"
echo "  Size:       $SOURCE_SIZE"
echo

if [ "$SESSION_COUNT" -eq 0 ]; then
    warn "No sessions found. There is nothing to back up."
    exit 0
fi

# --- Step 2: ask destination ---
read -r -p "Destination folder [$DEFAULT_DEST]: " DEST
DEST="${DEST:-$DEFAULT_DEST}"

# Expand ~ if present
DEST="${DEST/#\~/$HOME}"

if [ ! -d "$DEST" ]; then
    err "Destination does not exist: $DEST"
    if confirm "Create it?"; then
        mkdir -p "$DEST"
    else
        exit 1
    fi
fi

BACKUP_NAME="cowork-backup-$TIMESTAMP"
BACKUP_PATH="$DEST/$BACKUP_NAME"

# If a backup with today's date already exists, append a counter
COUNTER=2
while [ -e "$BACKUP_PATH" ]; do
    BACKUP_PATH="$DEST/$BACKUP_NAME-$COUNTER"
    COUNTER=$((COUNTER + 1))
done

echo
info "Backup will be written to:"
echo "  $BACKUP_PATH"
echo

if ! confirm "Proceed?"; then
    warn "Cancelled."
    exit 0
fi

# --- Step 3: copy ---
echo
info "Copying sessions..."
mkdir -p "$BACKUP_PATH"
cp -R "$SESSIONS_DIR"/. "$BACKUP_PATH/sessions/"

# Verify
COPIED=$(find "$BACKUP_PATH/sessions" -name "local_*.json" 2>/dev/null | wc -l | tr -d ' ')
ok "  Copied $COPIED session JSON files."

# --- Step 4: write manifest ---
MANIFEST="$BACKUP_PATH/manifest.txt"
{
    echo "cowork-session-backup manifest"
    echo "==============================="
    echo
    echo "Created:        $(date '+%Y-%m-%d %H:%M:%S %Z')"
    echo "On host:        $(hostname)"
    echo "macOS version:  $(sw_vers -productVersion 2>/dev/null || echo unknown)"
    echo "Claude version: $(defaults read /Applications/Claude.app/Contents/Info CFBundleShortVersionString 2>/dev/null || echo unknown)"
    echo
    echo "Source:         $SESSIONS_DIR"
    echo "Workspaces:     $WORKSPACE_COUNT"
    echo "Sessions:       $COPIED"
    echo "Backup size:    $(du -sh "$BACKUP_PATH" 2>/dev/null | awk '{print $1}')"
    echo
    echo "Workspaces in this backup:"
    find "$BACKUP_PATH/sessions" -mindepth 1 -maxdepth 1 -type d ! -name "skills-plugin" ! -name "cowork-backup" 2>/dev/null | while read -r ws; do
        ws_name=$(basename "$ws")
        ws_sessions=$(find "$ws" -name "local_*.json" 2>/dev/null | wc -l | tr -d ' ')
        echo "  - $ws_name  ($ws_sessions sessions)"
    done
} > "$MANIFEST"

echo
ok "=== Done ==="
echo
echo "Backup:    $BACKUP_PATH"
echo "Manifest:  $MANIFEST"
echo
echo "Tip: run './cowork-inspect.sh' on this folder to verify its contents."
