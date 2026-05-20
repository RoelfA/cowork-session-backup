# Contributing

Thanks for taking the time to improve this tool. The Cowork data layout keeps
shifting between Claude Desktop versions, so real-world reports are valuable.

## Reporting a bug

Open an issue using the **Bug report** template. The most useful information
you can include is:

- macOS version (`sw_vers -productVersion`)
- Claude Desktop version (`defaults read /Applications/Claude.app/Contents/Info CFBundleShortVersionString`)
- Output of `./cowork-inspect.sh` against your `~/Library/Application Support/Claude/local-agent-mode-sessions/` folder (or against your backup, if the problem is on restore)
- The exact command you ran and the full output

If a session is missing or appears wrong, the JSON metadata under the
relevant workspace UUID is what these scripts read. Including a small
sanitized excerpt of a `local_*.json` file (with personal content redacted)
often makes the issue diagnosable in minutes.

## Proposing a change

1. Fork the repo and create a feature branch.
2. Keep the scripts Bash-only and dependency-free — that's the main reason
   they're easy to recommend to non-technical users.
3. Run `bash -n cowork-*.sh` before opening a PR to catch syntax errors.
4. If you change behavior, update `README.md` to match.

## Style

- Two-space indentation in Bash.
- Functions for anything reused more than twice.
- Color helpers (`info`, `ok`, `warn`, `err`) for user-facing output, plain
  text for plumbing.
- Every destructive operation needs a confirmation prompt.

## Testing without nuking your real data

The safest way to test changes is against a copy of a backup:

```bash
cp -R ~/Desktop/cowork-backup-YYYY-MM-DD ./test-backup
./cowork-inspect.sh   # point it at ./test-backup
```

`./test-backup/` is already in `.gitignore`.

For restore testing, use a throwaway macOS user account or a fresh VM. Do not
run `cowork-restore.sh` against a Cowork installation you can't afford to lose.

## Versioning

This project uses simple semantic versioning. New script flags or behavior
changes go in a minor release. Anything that changes how the on-disk backup
folder is laid out is a major release.
