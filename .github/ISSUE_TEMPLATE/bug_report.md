---
name: Bug report
about: Something doesn't work the way the README claims
title: "[BUG] "
labels: bug
assignees: ''
---

## What happened

A clear, concise description of the problem.

## What you expected

What you thought would happen.

## Steps to reproduce

1.
2.
3.

## Environment

- macOS version: `sw_vers -productVersion` → ...
- Claude Desktop version: `defaults read /Applications/Claude.app/Contents/Info CFBundleShortVersionString` → ...
- Script and version: e.g. `cowork-restore.sh` from commit `abc1234`

## Output of `cowork-inspect.sh`

Run `./cowork-inspect.sh` against the relevant folder (your live Cowork data
folder or the backup you tried to restore from) and paste the full output
below.

```
<paste here>
```

## Anything else

Logs, screenshots of the sidebar before/after, sample `local_*.json` content
with personal data redacted, etc.
