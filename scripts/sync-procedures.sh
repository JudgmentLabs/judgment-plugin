#!/usr/bin/env bash
# Copies Judgment's procedures into this plugin, so the skills carry their own
# instructions and Claude never has to fetch them from a server.
#
# The procedures are written in judgment-mono (the ones the MCP server returns
# from get_skill) and on the docs site (the setup pages). Run this before a
# release, then commit what changed:
#
#   scripts/sync-procedures.sh /path/to/judgment-mono
set -euo pipefail

mono="${1:?usage: sync-procedures.sh /path/to/judgment-mono}"
definitions="$mono/packages/agent-definitions/src/guidance/skills/definitions"
docs="https://docs.judgmentlabs.ai/documentation"
cd "$(dirname "$0")/.."

# The setup pages, bundled in skills/judgment-setup/.
setup_pages=(
  start/full-setup start/agent-setup start/test-and-eval
  start/improve-and-ship tests/run-a-test-suite
)

body() { awk 'f>=2; /^---$/ {f++}' "$1"; } # a markdown file without its frontmatter

# Points every reference at the bundled copy: another skill instead of a
# get_skill call, a bundled file instead of a docs URL to follow.
bundle_references() {
  local in_setup_folder="$1" page name target
  local -a rules=(
    -e 's/load `\([a-z-]*\)` with `get_skill`/load the `\1` skill/g'
    -e 's/with `get_skill \([a-z-]*\)`/with the `\1` skill/g'
    -e 's/ skill with the Judgment MCP tool `get_skill`/ skill/g'
  )
  for page in "${setup_pages[@]}"; do
    name="${page##*/}.md"
    target="\`$name\`"
    [ "$in_setup_folder" = yes ] || target="$target in the judgment-setup skill's folder"
    rules+=(-e "s#\`$docs/$page.md\`#$target#g" -e "s#$docs/$page.md#$name#g")
  done
  sed "${rules[@]}" -e 's#, or fetch `https://docs.judgmentlabs.ai/[^`]*`##' -e "s#](/documentation/#]($docs/#g"
}

for name in build-test-suite configure-judge production-issues run-evaluations align-judge; do
  mkdir -p "skills/$name"
  bundle_references no <"$definitions/$name.skill.md" >"skills/$name/SKILL.md"
done

# Organizations without alignment sessions get a different alignment procedure.
body "$definitions/align-judge-without-alignment-sessions.skill.md" |
  bundle_references no >skills/align-judge/without-alignment-sessions.md
printf '\n## Without alignment sessions\n\nIf the alignment session tools, such as `create_alignment_session`, are not available, follow `without-alignment-sessions.md` in this skill'"'"'s folder instead of the steps above.\n' \
  >>skills/align-judge/SKILL.md

# The development loop keeps this plugin's own name and trigger description.
loop=skills/judgment-development-loop/SKILL.md
header="$(awk '{print} /^---$/ && ++f == 2 {exit}' "$loop")"
{ echo "$header"; body "$definitions/development-loop.skill.md" | bundle_references no; } >"$loop.new"
mv "$loop.new" "$loop"

for page in "${setup_pages[@]}"; do
  curl -fsS "$docs/$page.md" | body /dev/stdin | bundle_references yes \
    >"skills/judgment-setup/${page##*/}.md"
done
