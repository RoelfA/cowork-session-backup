# cowork-session-backup

Backup, inspect, and restore Claude Cowork sessions on macOS.

## The problem this solves

Claude Cowork (the desktop app's local agent mode) stores all your conversations
in a folder under `~/Library/Application Support/Claude/`. If you reinstall the
app, switch Macs, or accidentally wipe the data folder, **the sidebar resets to
empty and there is no built-in way to restore your old sessions** — even when
the underlying files still exist.

Simply copying the data folder back is not enough: Cowork groups conversations
by *workspace UUID*, and the sidebar only shows sessions for the currently
active workspace. Restoring the wrong subfolder leaves your sidebar stubbornly
empty.

This repo gives you three small scripts that do the right thing:

- **`cowork-backup.sh`** — make a portable snapshot of your sessions.
- **`cowork-inspect.sh`** — see exactly what is in a backup folder (workspaces,
  session counts, titles, date ranges) before you touch anything.
- **`cowork-restore.sh`** — put a backup back in the right place, without
  clobbering your current session.

All three are interactive Bash scripts. No dependencies beyond what's already
on macOS.

## Quick start

```bash
git clone https://github.com/RoelfA/cowork-session-backup.git
cd cowork-session-backup
chmod +x *.sh
```

### Make a backup

```bash
./cowork-backup.sh
```

Choose a destination folder. The script creates a timestamped snapshot like
`cowork-backup-2026-05-21/` containing your `local-agent-mode-sessions/` tree
plus a small `manifest.txt` recording what was captured.

### See what's in a backup

```bash
./cowork-inspect.sh
```

Point it at any backup folder. It lists every workspace it finds, how many
sessions are inside, the date range, and a few sample titles — without
modifying anything.

### Restore from a backup

```bash
./cowork-restore.sh
```

It will check that Claude is fully closed, preview what would be restored, and
ask for confirmation before copying. Existing files (like the session you are
currently running) are never overwritten.

## Moving Cowork to another Mac

1. On the old Mac, run `./cowork-backup.sh`. Save the resulting folder somewhere
   you can carry it (USB drive, Dropbox, AirDrop, `scp`).
2. On the new Mac, install Claude Desktop, sign in once so it creates its data
   directory, then quit it (Cmd+Q).
3. Clone this repo on the new Mac, copy the backup folder somewhere local, and
   run `./cowork-restore.sh`, pointing it at the backup.
4. Open Claude — your sessions are in the sidebar.

## How Cowork stores sessions (for the curious)

```
~/Library/Application Support/Claude/local-agent-mode-sessions/
├── <workspace-uuid>/
│   └── <conversation-uuid>/
│       ├── local_<run-uuid>.json     ← session metadata (title, timestamps, model)
│       ├── local_<run-uuid>/          ← session working files
│       │   └── outputs/
│       ├── cowork_settings.json
│       └── spaces.json
└── <another-workspace-uuid>/
    └── ...
```

The sidebar reads `local_*.json` files in the active workspace + conversation
folder. Each JSON contains the human-readable title that shows up in the UI,
plus timestamps and model info.

When the app starts fresh after a reinstall, it generates a new workspace
folder structure. Your old workspace folders may still be on disk but become
"orphaned" — the sidebar won't show them because they belong to UUIDs the app
no longer considers active.

This tool restores the **complete** `local-agent-mode-sessions/` tree, so all
of your workspaces line up with what Cowork expects.

## What this tool does NOT do

- It does **not** touch `IndexedDB/`, `Local Storage/`, OAuth tokens, or any
  authentication state. You will stay signed in as you are.
- It does **not** sync to the cloud. Sessions stored locally stay local.
- It does **not** modify any session content. It only copies files.

## Safety

- All operations require an explicit confirmation prompt.
- The restore step refuses to run while Claude is open (it would corrupt the
  data being copied).
- `cp -Rn` (no-clobber) is used for restore, so your current active session is
  preserved.
- A `manifest.txt` is written alongside each backup, so you always know what
  the backup contained.

## Troubleshooting

**"Claude is still running" error during restore**
Quit Claude completely with Cmd+Q (not just closing the window), then retry.
Confirm with `pgrep -lf Claude.app`.

**Sidebar still empty after restore**
Run `./cowork-inspect.sh` on the backup to confirm sessions exist in it. If
they do but the sidebar is empty, the workspace UUID in the backup may not
match the one Cowork is currently using. Open an issue with the output of
`cowork-inspect.sh` and we'll figure it out.

**Restore added sessions but the titles look wrong**
The titles are read from the `local_*.json` files. If a JSON is corrupted, the
sidebar entry will show as untitled. Open the JSON in a text editor and check
for a `"title"` field.

## Contributing

Found a Cowork version where these scripts don't fit? Open an issue describing
the folder layout you see under `~/Library/Application Support/Claude/` (use
`cowork-inspect.sh` to capture it) and we'll adapt.

## License

MIT — see `LICENSE`.
