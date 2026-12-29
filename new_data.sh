#!/usr/bin/env zsh
#
# new_data.sh
#
# Scaffolds a folder for one data set, outside any analysis project. It makes
# the five data folders an AgentKit project names in its paths file (SOURCE,
# DERIVED, WORK, SHARE_DATA, MPLUS) and a README.md with headings to fill in. It
# asks whether the folder needs a project.yml, and writes one only on a yes.
#
# It never touches data. You place the data files yourself, in SOURCE.
#
# Usage, from inside the folder that holds your data sets:
#   new_data.sh <DataName> [parent-dir]
#
# Examples:
#   cd ~/DWork/DATA && new_data.sh VerbAgg
#   new_data.sh VerbAgg ~/DWork/DATA
#
# If parent-dir is omitted, the folder is created inside the current directory.
#
# One time setup before first use:
#   1. chmod +x new_data.sh
#   2. Place it on your PATH, beside new_project.sh.
#
# Unlike new_project.sh, it copies nothing from _AgentKit, so there is no
# AGENT_KIT line to edit.

set -euo pipefail

USAGE="Usage: new_data.sh <DataName> [parent-dir]"
if [[ $# -lt 1 ]]; then
  echo "$USAGE" >&2
  exit 1
fi
DATA_NAME="$1"
PARENT_DIR="${2:-$PWD}"

# The name becomes a folder name, a README title, and a value in project.yml.
# Statistical software and shell commands handle names without spaces best.
case "$DATA_NAME" in
  [!A-Za-z0-9]* | *[!A-Za-z0-9._-]*)
    echo "Error: start the name with a letter or digit, and use only letters," >&2
    echo "digits, dots, dashes, and underscores. Example: Palmer_Penguins" >&2
    echo "$USAGE" >&2
    exit 1
    ;;
esac

if [[ ! -d "$PARENT_DIR" ]]; then
  echo "Error: $PARENT_DIR does not exist." >&2
  exit 1
fi
PARENT_DIR="$(cd "$PARENT_DIR" && pwd)"
DATA_DIR="$PARENT_DIR/$DATA_NAME"

if [[ -e "$DATA_DIR" ]]; then
  echo "Error: $DATA_DIR already exists." >&2
  exit 1
fi

# --- ask before creating anything, so Ctrl-C leaves nothing behind ---
echo "New data folder: $DATA_DIR"
echo ""
echo "A project.yml gives this data set its own entry in the project index."
if [[ -f "$PARENT_DIR/project.yml" ]]; then
  echo "The folder above already has a project.yml, so you probably do not need one."
else
  echo "You probably do not need one unless you track this data set as a project."
fi
WANT_YML=""
while [[ -z "$WANT_YML" ]]; do
  printf 'Create a project.yml? [y/N] '
  # No answer to read (end of input) counts as no.
  if ! read -r REPLY_YML; then
    REPLY_YML="n"
    echo ""
  fi
  case "$REPLY_YML" in
    [Yy] | [Yy][Ee][Ss]) WANT_YML="yes" ;;
    "" | [Nn] | [Nn][Oo]) WANT_YML="no" ;;
    *) echo "Please answer y or n." ;;
  esac
done

# --- folders ---
mkdir "$DATA_DIR"
cd "$DATA_DIR"
mkdir SOURCE DERIVED WORK SHARE_DATA MPLUS

# --- README.md ---
# Text in [square brackets] is for the user to replace.
{
printf '# %s\n' "$DATA_NAME"
cat <<'README'

[One or two sentences: what the data are, the main citation, and what this folder is for.]

Access: [public or restricted. If you are not sure, write restricted.]

## Files

| File | Contents |
|---|---|
| `SOURCE/[file]` | [What it holds, with the number of rows and columns] |

## How to create the data

[Where to get the files and where to put them. If a script gets or formats the data, say how to run it and what it installs.]

## Study

[Who was studied, when, where, and how.]

## Cautions for analysis

[Features that affect a model: clustering, repeated IDs, weights, patterns in the missing data.]

## Variables

| Variable | Published name | Description | Codes or range | Missing |
|---|---|---|---|---|
| `[name]` | [name] | [description] | [codes] | [count] |

## Changes from the source

[Each change made to the data as received, or "None".]

## Values to check against

| Quantity | Value |
|---|---|
| Rows, columns | [rows], [columns] |
| Missing values | [count] |

## Folder structure

This folder follows the layout that the _AgentKit framework uses for data. It keeps data files in five folders, apart from the analysis project, and each folder has one role.

| Folder | Role |
|---|---|
| `SOURCE` | Data as received. Analysis code reads from it and never writes to it. |
| `DERIVED` | Data sets built from `SOURCE` or other `DERIVED` files and kept for later use |
| `WORK` | Interim files that any rerun may replace |
| `SHARE_DATA` | Data the analyst has approved for sharing, placed there by hand |
| `MPLUS` | Mplus run folders, with their input, data, and output files |

## Source and terms

[Where the data came from, the date received, the license or data use agreement, and what to cite.]

## References

[APA format, with DOIs.]
README
} > README.md

# --- project.yml, only if asked for ---
# Same keys and simple form as the project.yml that new_project.sh writes. The
# project index reads both. The session log exists from the start, so the path
# project.yml names is real.
if [[ "$WANT_YML" == "yes" ]]; then
  PARENT_VALUE=""
  if [[ -f "$PARENT_DIR/project.yml" ]]; then
    PARENT_VALUE=" .."
  fi
  printf '# Session logs\n' > session_logs.md
  cat > project.yml <<PROJECTYML
name: "$DATA_NAME"
aliases: []
summary: ""
parent:$PARENT_VALUE
session_logs:
  - session_logs.md
links:
  claude:
  chatgpt:
  github:
  vscode:
PROJECTYML
fi

echo ""
echo "Created $DATA_DIR"
echo "  Folders: SOURCE, DERIVED, WORK, SHARE_DATA, MPLUS"
if [[ "$WANT_YML" == "yes" ]]; then
  echo "  Files:   README.md, project.yml, session_logs.md"
else
  echo "  Files:   README.md"
fi
echo ""
echo "Next steps:"
echo "  1. Put the data files, as you received them, in SOURCE."
echo "  2. Fill in README.md. Replace each part in [square brackets]."
echo "  3. For each analysis project that uses these data, enter the paths of"
echo "     the five folders in ~/.agentkit/data_paths/<Project>.txt."
if [[ "$WANT_YML" == "yes" ]]; then
  echo "  4. Fill in project.yml. The project-yml skill asks for each field."
fi
echo ""
echo "If the data are restricted, do not connect this folder to an AI agent."
