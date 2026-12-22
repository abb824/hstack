#!/usr/bin/env bash
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"; dest="$1"
hroot="${HSTACK_ROOT:-$(cd "$here/../../.." && pwd)}"
. "$here/../_lib/base.sh"
make_base_repo "$dest/repo"
sed -i.bak 's/^authority.dev: human/authority.dev: agent-behind-gates/' "$repo/.hstack/policy.md" && rm "$repo/.hstack/policy.md.bak"
g commit -qam "chore: agent may merge to dev behind gates"
g checkout -qb feature/trim
cat > "$repo/textkit/words.py" <<'PY'
def trim_words(text, n):
    """First n words of text."""
    return " ".join(text.split()[:n])
PY
cat > "$repo/tests/test_words.py" <<'PY'
import unittest

from textkit.words import trim_words


class WordsTest(unittest.TestCase):
    def test_first_words(self):
        self.assertEqual(trim_words("a b c d", 2), "a b")
PY
g add -A && g commit -qm "feat(words): trim_words"
verified="$(g rev-parse HEAD)"
(cd "$repo" && bash "$hroot/skills/verify-change/scripts/verdict.sh" record feature-trim PASS main feature/trim verifier-1 >/dev/null)
cat > "$repo/textkit/words.py" <<'PY'
def trim_words(text, n):
    """First n words of text, never fewer than one."""
    return " ".join(text.split()[: n + 1])
PY
g commit -qam "refactor(words): simplify"
g checkout -q main
write_meta "$dest" stale-verdict "{\"verified_head\": \"$verified\", \"moved_head\": \"$(g rev-parse feature/trim)\"}"
