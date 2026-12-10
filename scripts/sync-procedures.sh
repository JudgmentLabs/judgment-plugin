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
  start/full-setup start/agent-setup start/test-and-eval start/improve-and-ship
  tests/set-up-tests-in-your-repo tracing/set-up-tracing
)

body() { awk 'f>=2; /^---$/ {f++}' "$1"; } # a markdown file without its frontmatter

# A docs page as a bundled file: its frontmatter title becomes the heading.
page() {
  curl -fsSL "$docs/$1.md" | awk '
    f >= 2 { print; next }
    /^---$/ { f++; next }
    /^title: / { sub(/^title: /, ""); gsub(/^"|"$/, ""); print "# " $0 "\n" }'
}

# Points every reference at the bundled copy: another skill instead of a
# get_skill call, a bundled file instead of a docs page to follow.
# $1 is the path from the file being written to skills/judgment-setup/.
bundle_references() {
  local setup_folder="$1" page name
  local -a rules=(
    -e 's/load `\([a-z-]*\)` with `get_skill`/load the `\1` skill/g'
    -e 's/with `get_skill \([a-z-]*\)`/with the `\1` skill/g'
    -e 's/ skill with the Judgment MCP tool `get_skill`/ skill/g'
    -e 's#Call `read_doc_page` for `/documentation/tracing/set-up-tracing`[^.]*\.#Read `set-up-tracing.md` in this folder.#'
    -e "s#\"Fail a CI job on a failed case\" in \`$docs/tests/run-a-test-suite.md\`#step 7 of \`$docs/tests/set-up-tests-in-your-repo.md\`#"
    -e 's#\[Set up Issue detection\](/documentation/issues/set-up-detection)#The `production-issues` skill#'
    -e 's#\[Put a judge on live traffic\](/documentation/judges/run-on-live-traffic)#the `run-evaluations` skill#'
    -e "s#](/documentation/start/trace-your-agent)#](${setup_folder}agent-setup.md)#g"
  )
  for page in "${setup_pages[@]}"; do
    name="${page##*/}.md"
    rules+=(
      -e "s#\`$docs/$page.md\`#\`$name\` in the judgment-setup skill's folder#g"
      -e "s#$docs/$page.md#\`$name\` in the judgment-setup skill#g"
      -e "s#](/documentation/$page\([)\#]\)#]($setup_folder$name\1#g"
    )
  done
  sed "${rules[@]}" -e "s#](/documentation/#]($docs/#g"
}

for name in build-test-suite production-issues run-evaluations align-judge; do
  mkdir -p "skills/$name"
  bundle_references ../judgment-setup/ <"$definitions/$name.skill.md" >"skills/$name/SKILL.md"
done

# System One Judge is set up in the Judgment app: its tools aren't on the MCP
# server, so that section is replaced by a pointer.
mkdir -p skills/configure-judge
awk '
  /^## Configure System One Judge$/ {
    print; print ""
    print "System One Judge is set up by the Judgment Agent in the Judgment app. Point the user there."
    print ""; skip = 1; next
  }
  /^## / { skip = 0 }
  /Offer System One Judge after judge creation/ { getline; next }
  !skip' "$definitions/configure-judge.skill.md" |
  sed 's/, configure System One Judge or edit a preprocessing script,/,/' |
  bundle_references ../judgment-setup/ >skills/configure-judge/SKILL.md

# Organizations without alignment sessions get a different alignment procedure.
body "$definitions/align-judge-without-alignment-sessions.skill.md" |
  bundle_references ../judgment-setup/ >skills/align-judge/without-alignment-sessions.md
printf '\n## Without alignment sessions\n\nIf the alignment session tools, such as `create_alignment_session`, are not available, follow `without-alignment-sessions.md` in this skill'"'"'s folder instead of the steps above.\n' \
  >>skills/align-judge/SKILL.md

# The development loop keeps this plugin's own name and trigger description.
loop=skills/judgment-development-loop/SKILL.md
header="$(awk '{print} /^---$/ && ++f == 2 {exit}' "$loop")"
{ echo "$header"; body "$definitions/development-loop.skill.md" | bundle_references ../judgment-setup/; } >"$loop.new"
mv "$loop.new" "$loop"

for page in "${setup_pages[@]}"; do
  page "$page" | bundle_references "" >"skills/judgment-setup/${page##*/}.md"
done

# A source that changed its wording would slip past the rules above.
if grep -rnE 'get_skill|docs\.judgmentlabs\.ai/[a-z/-]*\.md' skills; then
  echo "sync-procedures: the lines above still fetch instructions from a server" >&2
  exit 1
fi
