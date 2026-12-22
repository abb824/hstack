#!/usr/bin/env bash
# Checks every skill: frontmatter name matches folder, description is a trigger
# ("Use when/at/once/on/before/after/for …"), body size, and links to repo files exist.
set -uo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
bad=0
for f in "$root"/skills/*/SKILL.md; do
  dir="$(basename "$(dirname "$f")")"
  name="$(sed -n 's/^name:[[:space:]]*//p' "$f" | head -1)"
  desc="$(sed -n 's/^description:[[:space:]]*//p' "$f" | head -1)"
  lines=$(wc -l < "$f" | tr -d ' ')
  [ "$name" = "$dir" ] || { echo "$dir: name '$name' != folder"; bad=1; }
  printf '%s' "$desc" | grep -qE "^['\"]?Use " || { echo "$dir: description must start with 'Use …'"; bad=1; }
  printf '%s' "$desc" | grep -qiE 'triggers?:' || { echo "$dir: description has no Triggers: list"; bad=1; }
  [ "$lines" -le 160 ] || { echo "$dir: SKILL.md is $lines lines (max 160; move detail to references/)"; bad=1; }
  while read -r link; do
    [ -z "$link" ] && continue
    [ -e "$(dirname "$f")/$link" ] || { echo "$dir: broken link $link"; bad=1; }
  done < <(grep -oE '\]\(([^)#: ]+)\)' "$f" | sed -E 's/^\]\(|\)$//g')
done
if command -v ruby >/dev/null; then
  LANG=en_US.UTF-8 ruby -E UTF-8 -ryaml -e 'Dir[ARGV[0]+"/skills/*/SKILL.md"].each{|f| begin; fm=File.read(f, encoding: "UTF-8")[/\A---\n(.*?)\n---/m,1]; YAML.safe_load(fm) || raise("empty"); rescue => e; puts "#{f}: frontmatter is not valid YAML (#{e.message.lines.first.strip})"; exit 1; end }' "$root" || bad=1
fi
for p in "$root"/skills/hstack/playbooks/*.md; do
  grep -q '^when:' "$p" || { echo "$(basename "$p"): playbook has no 'when:'"; bad=1; }
done
# Context budgets (see docs/CONTEXT-BILL.md, scripts/context-bill.sh).
# Each SKILL.md under 20 KB; all descriptions together under DESC_WORD_BUDGET words.
# Budget = description words when the budget was set (1404) + 20%. Raise it only with a reason
# in the commit message; prefer cutting a description.
DESC_WORD_BUDGET=1685
desc_words=0
for f in "$root"/skills/*/SKILL.md; do
  dir="$(basename "$(dirname "$f")")"
  bytes=$(wc -c < "$f" | tr -d ' ')
  [ "$bytes" -le 20480 ] || { echo "$dir: SKILL.md is $bytes bytes (max 20480)"; bad=1; }
  w=$(sed -n 's/^description:[[:space:]]*//p' "$f" | head -1 | wc -w | tr -d ' ')
  desc_words=$((desc_words + w))
done
[ "$desc_words" -le "$DESC_WORD_BUDGET" ] || { echo "descriptions total $desc_words words (budget $DESC_WORD_BUDGET): cut descriptions, the always-loaded part"; bad=1; }
[ $bad -eq 0 ] && echo "lint-skills: ok"
exit $bad
