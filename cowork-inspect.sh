#!/bin/bash
# cowork-inspect.sh — Show what is in a Cowork backup folder.
#
# Read-only. Lists workspaces, session counts, date ranges and sample titles.
# Works on:
#   - a folder produced by cowork-backup.sh
#   - a raw ~/Library/Application Support/Claude/local-agent-mode-sessions/ folder
#   - any folder that contains a local-agent-mode-sessions/ tree

set -e

color() { printf "\033[%sm%s\033[0m\n" "$1" "$2"; }
info()  { color "0;36" "$1"; }
ok()    { color "0;32" "$1"; }
warn()  { color "0;33" "$1"; }
err()   { color "0;31" "$1" >&2; }

echo
info "=== Cowork Backup Inspector ==="
echo

# --- Step 1: pick a folder to inspect ---
DEFAULT="${1:-$HOME/Desktop}"
read -r -p "Folder to inspect [$DEFAULT]: " TARGET
TARGET="${TARGET:-$DEFAULT}"
TARGET="${TARGET/#\~/$HOME}"

if [ ! -d "$TARGET" ]; then
    err "Folder not found: $TARGET"
    exit 1
fi

# --- Step 2: locate the sessions tree inside it ---
# A folder produced by cowork-backup.sh has a "sessions/" subfolder.
# A raw library folder has the UUIDs directly inside.
if [ -d "$TARGET/sessions" ]; then
    SESSIONS_ROOT="$TARGET/sessions"
elif [ -d "$TARGET/local-agent-mode-sessions" ]; then
    SESSIONS_ROOT="$TARGET/local-agent-mode-sessions"
else
    # Maybe TARGET is already the sessions folder.
    if [ -n "$(find "$TARGET" -maxdepth 4 -name "local_*.json" -print -quit 2>/dev/null)" ]; then
        SESSIONS_ROOT="$TARGET"
    else
        err "Could not find a sessions tree inside: $TARGET"
        err "Expected one of:"
        err "  $TARGET/sessions/<workspace-uuid>/..."
        err "  $TARGET/local-agent-mode-sessions/<workspace-uuid>/..."
        err "  $TARGET/<workspace-uuid>/..."
        exit 1
    fi
fi

info "Sessions root: $SESSIONS_ROOT"
echo

# --- Step 3: show manifest if present ---
if [ -f "$TARGET/manifest.txt" ]; then
    info "Manifest:"
    sed 's/^/  /' "$TARGET/manifest.txt"
    echo
fi

# --- Step 4: enumerate workspaces ---
info "Workspaces:"
# Match UUID-style directory names only (avoids picking up unrelated subfolders
# like skills-plugin, cowork-backup, or whatever else may sit next to them).
UUID_RE='^[a-f0-9]{8}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{12}$'
WORKSPACES=$(find "$SESSIONS_ROOT" -mindepth 1 -maxdepth 1 -type d 2>/dev/null \
    | while read -r d; do
        name=$(basename "$d")
        [[ "$name" =~ $UUID_RE ]] && echo "$d"
      done | sort)

if [ -z "$WORKSPACES" ]; then
    warn "  (none found)"
    exit 0
fi

TOTAL=0
echo "$WORKSPACES" | while read -r ws; do
    WS_NAME=$(basename "$ws")
    WS_SESSIONS=$(find "$ws" -name "local_*.json" 2>/dev/null | wc -l | tr -d ' ')
    WS_SIZE=$(du -sh "$ws" 2>/dev/null | awk '{print $1}')

    # Get earliest and latest session timestamps for this workspace
    DATES=$(find "$ws" -name "local_*.json" 2>/dev/null | while read -r f; do
        python3 -c "
import json, sys
try:
    d = json.load(open('$f'))
    ts = d.get('lastActivityAt') or d.get('createdAt')
    if ts:
        # ms to seconds
        print(ts // 1000)
except Exception:
    pass
" 2>/dev/null
    done | sort -n)

    if [ -n "$DATES" ]; then
        FIRST_TS=$(echo "$DATES" | head -1)
        LAST_TS=$(echo "$DATES" | tail -1)
        FIRST_DATE=$(date -r "$FIRST_TS" '+%Y-%m-%d' 2>/dev/null || echo "?")
        LAST_DATE=$(date -r "$LAST_TS" '+%Y-%m-%d' 2>/dev/null || echo "?")
        DATE_RANGE="$FIRST_DATE → $LAST_DATE"
    else
        DATE_RANGE="(no dates)"
    fi

    echo
    echo "  $WS_NAME"
    echo "    Sessions: $WS_SESSIONS"
    echo "    Size:     $WS_SIZE"
    echo "    Range:    $DATE_RANGE"

    if [ "$WS_SESSIONS" -gt 0 ]; then
        echo "    Sample titles:"
        find "$ws" -name "local_*.json" 2>/dev/null | head -5 | while read -r f; do
            TITLE=$(python3 -c "
import json
try:
    d = json.load(open('$f'))
    print(d.get('title', '(no title)'))
except Exception:
    print('(unreadable)')
" 2>/dev/null)
            echo "      • $TITLE"
        done
        [ "$WS_SESSIONS" -gt 5 ] && echo "      … and $((WS_SESSIONS - 5)) more"
    fi
done

echo
TOTAL_SESSIONS=$(find "$SESSIONS_ROOT" -name "local_*.json" -not -path "*/cowork-backup/*" 2>/dev/null | wc -l | tr -d ' ')
TOTAL_SIZE=$(du -sh "$SESSIONS_ROOT" 2>/dev/null | awk '{print $1}')
ok "Total: $TOTAL_SESSIONS sessions, $TOTAL_SIZE on disk."
