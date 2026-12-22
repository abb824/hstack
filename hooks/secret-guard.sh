#!/usr/bin/env bash
# PreToolUse hook (Edit|Write|MultiEdit|Bash): stops an agent from writing a
# secret-shaped value into a file or a command. Secrets are the human's job.
set -u
payload="$(cat)"
if printf '%s' "$payload" | grep -qE 'sk-(ant|proj|live)-[A-Za-z0-9_-]{10,}|gh[pousr]_[A-Za-z0-9]{20,}|xox[abpr]-[A-Za-z0-9-]{10,}|AKIA[0-9A-Z]{16}|-----BEGIN [A-Z ]*PRIVATE KEY-----'; then
  echo "Blocked: this would write a secret. Ask the human to set it (env var, secret store); reference it by name only." >&2
  exit 2
fi
exit 0
