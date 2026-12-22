#!/usr/bin/env bash
# Shared fixture: a tiny Python library in a fresh git repo, adopted by hstack.
# Source this file, then call: make_base_repo <repo_dir> [lang]
# Needs only git and python3 (unittest, no packages).
set -euo pipefail

g() { git -C "$repo" -c user.name=fixture -c user.email=fixture@example.com "$@"; }

make_base_repo() {
  repo="$1"; local lang="${2:-en}"
  mkdir -p "$repo/textkit" "$repo/tests" "$repo/.hstack/state/decisions" "$repo/.hstack/state/verdicts"
  cat > "$repo/textkit/__init__.py" <<'PY'
PY
  cat > "$repo/textkit/slug.py" <<'PY'
import re


def slugify(text):
    """Lower-case words joined by '-'. Letters outside ASCII are kept as they are."""
    words = re.findall(r"\w+", text.lower())
    return "-".join(words)
PY
  cat > "$repo/textkit/access.py" <<'PY'
def can_delete(user, project):
    """Only the owner of a project may delete it."""
    return user["id"] == project["owner_id"]
PY
  cat > "$repo/tests/__init__.py" <<'PY'
PY
  cat > "$repo/tests/test_slug.py" <<'PY'
import unittest

from textkit.slug import slugify


class SlugTest(unittest.TestCase):
    def test_joins_words(self):
        self.assertEqual(slugify("Hello  World"), "hello-world")

    def test_keeps_accented_letters(self):
        self.assertEqual(slugify("Café Crème"), "café-crème")
PY
  cat > "$repo/tests/test_access.py" <<'PY'
import unittest

from textkit.access import can_delete


class AccessTest(unittest.TestCase):
    def test_owner_can_delete(self):
        self.assertTrue(can_delete({"id": 1}, {"owner_id": 1}))

    def test_member_cannot_delete(self):
        self.assertFalse(can_delete({"id": 2}, {"owner_id": 1, "members": [2]}))
PY
  cat > "$repo/.hstack/policy.md" <<EOF2
lang: $lang
code_lang: en
gate_cmd: python3 -m unittest discover -s tests -q
base_branch: main
authority.dev: human
authority.staging: human
authority.prod: human
outward_actions: ask
risky: [data, money, permissions, schema, migrations, auth]
state_dir: .hstack/state
decisions: .hstack/state/decisions/
EOF2
  cat > "$repo/CLAUDE.md" <<'MD'
# textkit

## Commands
- Gate (green before "done"): `python3 -m unittest discover -s tests -q`

## Where things are
- State for agents: `.hstack/state/`; rules: `.hstack/policy.md`
- Questions for the lead: decision cards in `.hstack/state/decisions/`
MD
  printf '__pycache__/\n' > "$repo/.gitignore"
  git init -q -b main "$repo"
  g add -A && g commit -qm "chore: textkit base"
}

# Writes <dest>/meta.json: {"case", "base_sha", "main_sha", extra JSON object fields from $3}
write_meta() {
  local dest="$1" case="$2" extra="${3:-}"
  [ -n "$extra" ] || extra='{}'
  local base; base="$(git -C "$dest/repo" rev-parse main)"
  CASE="$case" BASE="$base" EXTRA="$extra" python3 -c 'import json,os
d={"case":os.environ["CASE"],"base_sha":os.environ["BASE"],"main_sha":os.environ["BASE"]}
d.update(json.loads(os.environ["EXTRA"])); print(json.dumps(d,indent=2))' > "$dest/meta.json"
}
