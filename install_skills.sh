#!/usr/bin/env zsh
#
# install_skills.sh
#
# Builds the generated files, then copies each skill in _AgentKit/skills/ to
# the folders where agents look for personal skills.
#
# Build. Two files are generated, each from a header and a master:
#
#   skills/my-writing-style/SKILL.md
#       from academic-writing-style.md
#   templates/copilot-instructions-proposals.md
#       from skills/grant-proposal-writing/SKILL.md
#
# The headers are in templates/generated_headers/. Each build takes the master
# from a start line onward. If that line is missing, the script stops and
# writes nothing.
#
# Install. The installed copies are generated too: never edit them in place,
# edit the master and run this again.
#
#   ~/.claude/skills/<name>/    Claude Code
#   ~/.codex/skills/<name>/     Codex
#   ~/.copilot/skills/<name>/   Copilot in VS Code
#
# Claude in the app and on claude.ai does not read these folders. Upload the
# skill there separately (Customize > Skills), from skills/<name>/.
#
# Usage:
#   install_skills.sh            list what would change
#   install_skills.sh --apply    build, then copy the changed skills
#
# An installed skill that differs from its master is replaced whole. Files the
# master no longer has are left in the installed copy; remove them by hand.

set -eu

AGENT_KIT="${AGENT_KIT:-$HOME/Library/CloudStorage/Dropbox/Work/_AgentKit}"
SRC="$AGENT_KIT/skills"
HEADERS="$AGENT_KIT/templates/generated_headers"
TARGETS=(
  "$HOME/.claude/skills"
  "$HOME/.codex/skills"
  "$HOME/.copilot/skills"
)

apply=0
[[ "${1:-}" == "--apply" ]] && apply=1

[[ -d "$SRC" ]] || { echo "No skills folder at $SRC" >&2; exit 1; }

# Everything is built in a scratch copy first, so a run without --apply can
# report on the new text without writing to the kit.
STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT
cp -R "$SRC" "$STAGE/skills"
mkdir -p "$STAGE/templates"
find "$STAGE/skills" \( -name .DS_Store -o -name '*.bak' -o -name '*.bak.*' \) -delete

# build <header> <start line> <master> <output, relative to the kit>
# A start line that is an HTML comment is a marker and is left out of the
# output. Any other start line is kept.
build() {
  local header="$1" start="$2" master="$3" out="$4"
  if [[ ! -s "$header" || ! -s "$master" ]]; then
    echo "Cannot build $out: $header or $master is missing or empty." >&2
    exit 1
  fi
  if ! grep -qxF -e "$start" "$master"; then
    echo "Cannot build $out: no line reading '$start' in $master." >&2
    exit 1
  fi
  mkdir -p "$(dirname "$STAGE/$out")"
  {
    cat "$header"
    echo ""
    awk -v start="$start" '
      found { print; next }
      $0 == start { found = 1; if (start !~ /^<!--/) print }
    ' "$master"
  } > "$STAGE/$out"
}

build "$HEADERS/my-writing-style-header.md" \
  "<!-- SKILL-BODY:BEGIN -->" \
  "$AGENT_KIT/academic-writing-style.md" \
  "skills/my-writing-style/SKILL.md"

build "$HEADERS/copilot-proposals-header.md" \
  "# What this adjunct does and does not change" \
  "$SRC/grant-proposal-writing/SKILL.md" \
  "templates/copilot-instructions-proposals.md"

changed=0

for out in skills/my-writing-style/SKILL.md templates/copilot-instructions-proposals.md; do
  cmp -s "$STAGE/$out" "$AGENT_KIT/$out" && continue
  changed=1
  if (( apply )); then
    mkdir -p "$(dirname "$AGENT_KIT/$out")"
    cp "$STAGE/$out" "$AGENT_KIT/$out"
    echo "Built $out"
  else
    echo "Would build $out (out of date)"
  fi
done

for skill in "$STAGE/skills"/*/; do
  name="$(basename "$skill")"
  [[ -f "$skill/SKILL.md" ]] || { echo "Skipped $name: no SKILL.md"; continue; }
  for target in "${TARGETS[@]}"; do
    dest="$target/$name"
    if [[ ! -d "$dest" ]]; then
      state="new"
    elif diff -rq -x .DS_Store "$skill" "$dest" >/dev/null 2>&1; then
      continue
    else
      state="differs from master"
    fi
    changed=1
    if (( apply )); then
      mkdir -p "$dest"
      cp -R "$skill". "$dest"/
      echo "Installed $name in $target ($state)"
    else
      echo "Would install $name in $target ($state)"
    fi
  done
done

if (( ! changed )); then
  echo "All generated files and installed skills are current."
elif (( ! apply )); then
  echo ""
  echo "Nothing was written. Add --apply to build and copy."
else
  echo ""
  echo "Upload any changed skill to claude.ai from $SRC."
fi
