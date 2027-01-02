#!/usr/bin/env zsh
#
# install_skills.sh
#
# Copies skills from the kit's skills/ folder to the folders where agents look
# for personal skills.
#
#   ~/.claude/skills/<name>/    Claude Code
#   ~/.agents/skills/<name>/    Codex
#   ~/.copilot/skills/<name>/   Copilot in VS Code
#
# Never edit an installed copy. Edit the master in skills/<name>/ and run this
# again.
#
# Claude in the app and on claude.ai does not read these folders. Upload the
# skill there separately (Customize > Skills), from skills/<name>/.
#
# Usage:
#   install_skills.sh [--apply] [skill ...]
#
#   install_skills.sh             list what would change
#   install_skills.sh --apply     copy project-yml
#
# To add a skill of your own, put it in skills/<name>/ and name it in the
# command. With no name, the script copies project-yml only.
#
# An installed skill that differs from its master is replaced whole. Files the
# master no longer has are left in the installed copy; remove them by hand.
#
# Earlier versions copied Codex skills to ~/.codex/skills/. The script names any
# copy it finds there and leaves it, because Codex may then list a skill twice.

set -eu

# The kit is the folder that holds this script. A symbolic link to the script is
# followed. AGENT_KIT, if set, names the kit instead.
SELF="$0"
while [ -h "$SELF" ]; do
  LINK="$(readlink "$SELF")"
  case "$LINK" in
    /*) SELF="$LINK" ;;
    *)  SELF="$(dirname "$SELF")/$LINK" ;;
  esac
done
AGENT_KIT="${AGENT_KIT:-$(CDPATH= cd "$(dirname "$SELF")" && pwd)}"
SRC="$AGENT_KIT/skills"
TARGETS=(
  "$HOME/.claude/skills"
  "$HOME/.agents/skills"
  "$HOME/.copilot/skills"
)

[[ -d "$SRC" ]] || { echo "No skills folder at $SRC" >&2; exit 1; }

apply=0
WANTED=()
for arg in "$@"; do
  case "$arg" in
    --apply) apply=1 ;;
    -*) echo "Unknown option: $arg" >&2; exit 2 ;;
    *)
      if [[ "$arg" == */* || ! -f "$SRC/$arg/SKILL.md" ]]; then
        echo "No skill named $arg. The skills are:" >&2
        ls "$SRC" >&2
        exit 2
      fi
      WANTED+=("$arg") ;;
  esac
done
(( ${#WANTED[@]} )) || WANTED=(project-yml)

# Backups and macOS files are left out, so the comparison uses a clean copy.
STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT
cp -R "$SRC" "$STAGE/skills"
find "$STAGE/skills" \( -name .DS_Store -o -name '*.bak' -o -name '*.bak.*' \) -delete

changed=0

for name in "${WANTED[@]}"; do
  skill="$STAGE/skills/$name/"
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
  echo "Each skill checked is current: ${WANTED[*]}."
elif (( ! apply )); then
  echo ""
  echo "Nothing was written. Add --apply to copy."
else
  echo ""
  echo "Upload any changed skill to claude.ai from $SRC."
fi

# Say what was left out, and what an earlier version left behind.
for dir in "$SRC"/*/; do
  name="$(basename "$dir")"
  case " ${WANTED[*]} " in
    *" $name "*) ;;
    *) echo "Not checked: $name. Name it to install it." ;;
  esac
  if [[ -d "$HOME/.codex/skills/$name" ]]; then
    echo "Old copy: ~/.codex/skills/$name. Codex now uses ~/.agents/skills. Delete the old copy by hand."
  fi
done
