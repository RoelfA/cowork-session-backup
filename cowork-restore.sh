#!/bin/bash
# cowork-restore.sh — Restore Cowork sessions from a backup folder.
#
# Source: a folder produced by cowork-backup.sh (or compatible structure)
# Target: ~/Library/Application Support/Claude/local-agent-mode-sessions/
#
# Uses cp -Rn (no-clobber) so the currently active session is never overwritten.
# Refuses to run while Claude is open.

set -e

CLAUDE_DIR="$HOME/Library/Application Support/Claude"
TARGET="$CLAUDE_DIR/local-agent-mode-sessions"
DEFAULT_SOURCE="$HOME/Desktop"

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
info "=== Cowork Session Restore ==="
echo

# --- Step 1: refuse to run if Claude is open ---
if pgrep -lf "Claude.app/Contents/MacOS/Claude" > /dev/null 2>&1; then
    err "Claude is still running."
    err
    err "Quit Claude completely (Cmd+Q in the Dock menu) before restoring."
    err "Confirm it's closed:  pgrep -lf Claude.app"
    exit 1
fi
ok "Claude is closed. Good."
echo

# --- Step 2: pick source ---
read -r -p "Backup folder to restore from [$DEFAULT_SOURCE]: " SOURCE
SOURCE="${SOURCE:-$DEFAULT_SOURCE}"
SOURCE="${SOURCE/#\~/$HOME}"

if [ ! -d "$SOURCE" ]; then
    err "Folder not found: $SOURCE"
    exit 1
fi

# Locate sessions tree inside source
if [ -d "$SOURCE/sessions" ]; then
    SOURCE_SESSIONS="$SOURCE/sessions"
elif [ -d "$SOURCE/local-agent-mode-sessions" ]; then
    SOURCE_SESSIONS="$SOURCE/local-agent-mode-sessions"
elif [ -n "$(find "$SOURCE" -maxdepth 4 -name "local_*.json" -print -quit 2>/dev/null)" ]; then
    SOURCE_SESSIONS="$SOURCE"
else
    err "No sessions tree found inside: $SOURCE"
    err "Expected layout:"
    err "  $SOURCE/sessions/<workspace-uuid>/..."
    err "  $SOURCE/local-agent-mode-sessions/<workspace-uuid>/..."
    err "  $SOURCE/<workspace-uuid>/..."
    exit 1
fi

# --- Step 3: preview ---
SOURCE_COUNT=$(find "$SOURCE_SESSIONS" -name "local_*.json" -not -path "*/cowork-backup/*" 2>/dev/null | wc -l | tr -d ' ')
SOURCE_SIZE=$(du -sh "$SOURCE_SESSIONS" 2>/dev/null | awk '{print $1}')

mkdir -p "$TARGET"
TARGET_COUNT_BEFORE=$(find "$TARGET" -name "local_*.json" -not -path "*/cowork-backup/*" 2>/dev/null | wc -l | tr -d ' ')

info "Source:"
echo "  $SOURCE_SESSIONS"
echo "  $SOURCE_COUNT sessions, $SOURCE_SIZE"
echo
info "Target:"
echo "  $TARGET"
echo "  $TARGET_COUNT_BEFORE sessions currently present"
echo

if [ "$SOURCE_COUNT" -eq 0 ]; then
    warn "Source has no sessions. Nothing to restore."
    exit 0
fi

warn "The restore will COPY all session folders into the target."
warn "Existing files (e.g. your currently active session) will NOT be overwritten."
echo

if ! confirm "Proceed?"; then
    warn "Cancelled."
    exit 0
fi

# --- Step 4: copy ---
echo
info "Restoring..."

# Copy contents only (not the source folder itself), so workspace UUID dirs
# end up directly inside the target.
cp -Rn "$SOURCE_SESSIONS"/. "$TARGET"/

TARGET_COUNT_AFTER=$(find "$TARGET" -name "local_*.json" -not -path "*/cowork-backup/*" 2>/dev/null | wc -l | tr -d ' ')
ADDED=$((TARGET_COUNT_AFTER - TARGET_COUNT_BEFORE))

echo
ok "=== Done ==="
echo
echo "Sessions before: $TARGET_COUNT_BEFORE"
echo "Sessions after:  $TARGET_COUNT_AFTER"
echo "Newly added:     $ADDED"
echo
if [ "$ADDED" -eq 0 ]; then
    warn "No new files copied. Either the target already had all sessions"
    warn "from this backup, or the workspace UUIDs don't match anything."
else
    ok "Open Claude — your sessions should be in the sidebar."
fi
