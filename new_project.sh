#!/usr/bin/env zsh
#
# new_project.sh
#
# Scaffolds a new AI-agent-supported analysis project by COPYING the canonical
# files kept in _AgentKit into the new project folder.
#
# Copies, not symlinks. Each project owns its own files, and they freeze at
# creation. An earlier version of this script used symlinks so that editing a
# master updated every project at once. That turned out to be fragile in
# practice, so the model is now simpler: copy on creation, and if a master
# later changes and you want the update in an existing project, copy it in by
# hand.
#
# Usage:
#   new_project.sh <ProjectName> [parent-dir]
#
# Examples:
#   new_project.sh MyProject
#   new_project.sh MyProject ~/Projects
#
# If parent-dir is omitted, the project is created inside the current directory.
#
# One time setup before first use:
#   Add the kit folder to your PATH. If the kit is at ~/AgentKit, put these
#   lines in ~/.zshrc and open a new terminal:
#     export AGENT_KIT="$HOME/AgentKit"
#     export PATH="$AGENT_KIT:$PATH"
#   Without AGENT_KIT, the script uses the folder that it is in.
#
# Optional:
#   Each project gets the writing standard in writing-style.md. To use a file
#   kept somewhere else, name it in ~/.zshrc:
#     export AGENTKIT_WRITING_STYLE="$HOME/path/to/my-style.md"
#   If copilot-instructions-proposals.md is in the same folder as the standard,
#   the project gets that file too. It can hold extra rules for grant proposals.

set -euo pipefail
setopt null_glob 2>/dev/null || true   # zsh; harmless no-op under bash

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

PROJECT_NAME="${1:?Usage: new_project.sh <ProjectName> [parent-dir]}"
PARENT_DIR="${2:-$PWD}"
PROJECT_DIR="$PARENT_DIR/$PROJECT_NAME"

# The name goes into project.yml inside double quotes. A double quote would end
# the string early, and a backslash starts an escape, so either one would leave
# a file the project index cannot read.
if [[ "$PROJECT_NAME" == *'"'* || "$PROJECT_NAME" == *'\'* ]]; then
  echo "Error: the project name may not contain a double quote or a backslash." >&2
  exit 1
fi

# Participant data lives outside the project. Each machine keeps one paths file
# per project here, read by 003-Data-paths.R and 003-Data-paths.do. Override
# with AGENTKIT_DATA_PATHS, which the helpers honour too.
DATA_PATHS_DIR="${AGENTKIT_DATA_PATHS:-$HOME/.agentkit/data_paths}"
PATHS_FILE="$DATA_PATHS_DIR/$PROJECT_NAME.txt"

if [[ ! -d "$AGENT_KIT/templates" ]]; then
  echo "Error: _AgentKit not found at $AGENT_KIT" >&2
  echo "Set AGENT_KIT in ~/.zshrc to the folder that holds the kit, for example" >&2
  echo '  export AGENT_KIT="$HOME/AgentKit"' >&2
  echo "Then open a new terminal and try again." >&2
  exit 1
fi

# A wrong setting stops the script here. Without this check, the project would
# get an empty standard, or one the user did not choose.
WRITING_STYLE="${AGENTKIT_WRITING_STYLE:-$AGENT_KIT/writing-style.md}"
if [[ ! -s "$WRITING_STYLE" ]]; then
  echo "Error: no writing standard at $WRITING_STYLE" >&2
  if [[ -n "${AGENTKIT_WRITING_STYLE:-}" ]]; then
    echo "Correct AGENTKIT_WRITING_STYLE in ~/.zshrc, or remove it to use the" >&2
    echo "standard in the kit. Then open a new terminal and try again." >&2
  fi
  exit 1
fi
PROPOSAL_STYLE="$(dirname "$WRITING_STYLE")/copilot-instructions-proposals.md"

if [[ -e "$PROJECT_DIR" ]]; then
  echo "Error: $PROJECT_DIR already exists." >&2
  exit 1
fi

mkdir -p "$PROJECT_DIR"
cd "$PROJECT_DIR"

# --- folder skeleton ---
# No DATA/, R/RDATA/, or Stata/DTA/: data lives outside the project, in the
# locations named in the paths file. RESULTS/ holds aggregate results only, and
# DATA_DICTIONARY/ describes the data without holding any.
for d in RENDER REPORTS EXCALIDRAW FIGURES REFERENCES RULES_AND_LOGS ADMIN MD RESULTS DATA_DICTIONARY R Stata TEMPLATES .github; do
  mkdir -p "$d"
done
mkdir -p REFERENCES/LLM_OUT R/MPLUS_OUTPUT Stata/MPLUS_OUTPUT
touch EXCALIDRAW/figure-1.excalidraw.svg bibliography.bib

# Manifest for the DERIVED location. AGENTS.md requires an entry for every kept
# dataset. It lives in the project and names files, never their location.
cat > RULES_AND_LOGS/DATA_MANIFEST.md <<'MANIFEST'
# DERIVED data manifest

Datasets this project builds and keeps for reuse or sharing, in the DERIVED
location named in the paths file. Each is built only from source (SOURCE or
SOURCE_<NAME>) or DERIVED files. Add a row whenever a file is added, and update its row whenever the file
is rebuilt.

| File | Written by (driver) | Inputs | Last built |
| --- | --- | --- | --- |
MANIFEST

# Data keys. The paths file outside the project says where each key points on
# this machine, and agents never read it. This file, in the project, says what
# each key holds, and agents read it. 003-Data-paths.R stops when the paths
# file fills in a key that is not declared here.
cat > RULES_AND_LOGS/DATA_KEYS.md <<'KEYS'
# Data keys

Each data location this project uses has a key. This file declares every key
and says what it holds. It never holds a path. The paths are in
`~/.agentkit/data_paths/<Project>.txt` on each machine, which agents never
read.

Role is one of source, derived, work, share, mplus, or link. Kind is folder or
file; only a `SOURCE_<NAME>` key may be a file. Add a row for each further
source, such as `SOURCE_HRS`, before filling in its line in the paths file.
Delete a row only when its line is gone from every machine's paths file.

| Key | Role | Kind | Holds |
| --- | --- | --- | --- |
| SOURCE | source | folder | Data as received. Read only. |
| DERIVED | derived | folder | Datasets this project builds and keeps. See DATA_MANIFEST.md. |
| WORK | work | folder | Interim files any rerun may replace. |
| SHARE_DATA | share | folder | Data the analyst has approved for sharing, placed by hand. May be empty. |
| MPLUS | mplus | folder | Mplus run folders (.inp, .dat, .h5). |
| LINK | link | folder | Optional. The link between original IDs and study IDs. Only extract_source() uses it. |

## Data in the console

If you have an AI assistant in Positron or RStudio, it can read what is loaded in the
R console. AgentKit cannot tell whether you have one, so it does not load data there.
It does load data in RStudio opened with Posit Assistant turned off. Open RStudio this
way even if you never set up the assistant. On a Mac, quit RStudio first, and then run
this in Terminal:

    open --env RSTUDIO_DISABLE_POSIT_ASSISTANT=1 -a RStudio

The analyst changes `no` to `yes` below only when every data file in the project is
public. Agents do not change it, and do not set that variable.

Allow data in the Positron or RStudio console: no
KEYS

# The main session log exists from the start, so the path project.yml names is
# real. DECISIONS.md is still created on first use.
printf '# Session logs\n' > RULES_AND_LOGS/SESSION_LOGS.md

# project.yml describes the project for the project index: its name, other
# names, session logs, and links to its Claude, ChatGPT, GitHub, and VS Code
# work. A blank vscode link means the project is not a VS Code project. It uses a
# simple form of YAML that a small reader can parse, and paths relative to the
# project root. It never holds dates, status, or data locations.
cat > project.yml <<PROJECTYML
name: "$PROJECT_NAME"
aliases: []
summary: ""
parent:
session_logs:
  - RULES_AND_LOGS/SESSION_LOGS.md
links:
  claude:
  chatgpt:
  github:
  vscode:
PROJECTYML

# Hand-written files in DATA_DICTIONARY/. 005-Data-dictionary.R writes the
# other files there and never touches these three.
cat > DATA_DICTIONARY/ID_VARIABLES.txt <<'IDS'
# Participant ID variables, one name per line. save_result() refuses any table
# holding one of these, and the data dictionary reports how each identifies
# rows. Lines starting with # are comments. If the data hold no ID variable,
# write NONE on its own line. While this list is empty, save_result() warns
# that it cannot check for participant IDs, and still saves.
IDS

cat > DATA_DICTIONARY/SHOW_LEVELS.txt <<'LEVELS'
# Variables whose category names the data dictionary may show, one per line.
# Text stored as an R factor or a labelled string is hidden unless its
# variable is listed here. Agents read the dictionary, so list a variable only
# after checking that no category name identifies a person (treatment arm is
# usually safe; names, places, and free text are not). Lines starting with #
# are comments. The analyst fills in this file, not an agent.
LEVELS

cat > DATA_DICTIONARY/STUDY_NOTES.md <<'NOTES'
# Study notes

Written by hand. The generated files in this folder describe each data file's
structure and distributions. This file holds what they cannot: study design,
which variables are outcomes and exposures, how waves map to dates, sample
restrictions, and known data problems.
NOTES

# Root marker for the here package. Drivers and control files live in
# R/<Analysis>/ and reach the project root with here::here(), which needs a
# sentinel at the top. Without this, here() falls back to the working directory
# and every path in every driver resolves to the wrong place.
touch .here

# Each analysis gets its own subfolder under R/ (or Stata/), holding its driver,
# its control file, and its own copies of the R starters. RENDER/ and REPORTS/
# stay flat at the project root and are shared by every analysis.
ANALYSIS="Analysis1"
mkdir -p "R/$ANALYSIS" "Stata/$ANALYSIS"

# --- copy the contract and writing style (physical copies, not symlinks) ---
# AGENTS.md already opens with the prime directive. The two Copilot files are
# generated from masters that do not carry it, so it is prepended here. Copilot
# loads copilot-instructions.md on every request, but a user can turn off the
# setting that loads AGENTS.md, so the Copilot file must carry the rule itself.
cp "$AGENT_KIT/AGENTS.md" "AGENTS.md"
{ cat "$AGENT_KIT/PRIME_DIRECTIVE.md"; echo; cat "$WRITING_STYLE"; } \
  > ".github/copilot-instructions.md"

# An RStudio project file, so RStudio opens at the project root. The "No" lines stop
# RStudio from saving loaded data to .RData here and loading it again next time.
printf 'Version: 1.0\n\nRestoreWorkspace: No\nSaveWorkspace: No\nAlwaysSaveHistory: No\n' \
  > "$PROJECT_NAME.Rproj"

# --- copy the coding rule files AGENTS.md points at ---
cp "$AGENT_KIT/RULES_AND_LOGS/R_Rules.md"     "RULES_AND_LOGS/R_Rules.md"
cp "$AGENT_KIT/RULES_AND_LOGS/Mplus_Rules.md" "RULES_AND_LOGS/Mplus_Rules.md"

# Checks, in a project with data from the Health and Retirement Study, that Claude
# Code is blocked from the data. The analyst runs it; one copy serves every analysis.
cp "$AGENT_KIT/templates/R/check_data_block.R" "RULES_AND_LOGS/check_data_block.R"

# --- copy every typed reference doc into the project's TEMPLATES/ ---
# These are working files, not shared constants. Each project restyles its own
# copies, often more than once, which is why every project gets its own set.
LINKED_REFS=()
for ref in "$AGENT_KIT"/templates/reference_*.docx; do
  # An unmatched glob stays literal under bash, and the null_glob setopt above
  # only applies under zsh. Skip anything that is not a real file.
  [[ -e "$ref" ]] || continue
  name="$(basename "$ref")"
  cp "$ref" "TEMPLATES/$name"
  LINKED_REFS+=("TEMPLATES/$name")
done

# --- copy project templates ---
cp "$AGENT_KIT/templates/CLAUDE.md" "CLAUDE.md"
cp "$AGENT_KIT/templates/README.md" "README.md"

# Optional rules for grant proposals, kept beside the writing standard. Copilot
# loads only copilot-instructions.md and AGENTS.md by itself, so the user names
# this file in chat when it is needed.
if [[ -s "$PROPOSAL_STYLE" ]]; then
  { cat "$AGENT_KIT/PRIME_DIRECTIVE.md"; echo; cat "$PROPOSAL_STYLE"; } \
    > ".github/copilot-instructions-proposals.md"
fi

# Drivers, control files, and the R starters go inside the analysis subfolder,
# not the project root.
cp "$AGENT_KIT/templates/slides_Control.qmd"           "R/$ANALYSIS/slides_Control.qmd"
cp "$AGENT_KIT/templates/slides_Driver.R"              "R/$ANALYSIS/slides_Driver.R"
cp "$AGENT_KIT/templates/manuscript_Control.qmd"       "R/$ANALYSIS/manuscript_Control.qmd"
cp "$AGENT_KIT/templates/manuscript_Driver.R"          "R/$ANALYSIS/manuscript_Driver.R"
cp "$AGENT_KIT/templates/R/000-Libraries.R"            "R/$ANALYSIS/000-Libraries.R"
cp "$AGENT_KIT/templates/R/001-Environment-settings.R" "R/$ANALYSIS/001-Environment-settings.R"

# The manuscript driver sources this one to re-save its DOCX through
# LibreOffice, which is what stops Word reporting flextable output as damaged.
cp "$AGENT_KIT/templates/R/002-Word-safe-docx.R"       "R/$ANALYSIS/002-Word-safe-docx.R"

# Data helpers. 001-Environment-settings.R sources 003 to 006. The control file
# sources 007, which names the variables the analysis extracts from source.
cp "$AGENT_KIT/templates/R/003-Data-paths.R"           "R/$ANALYSIS/003-Data-paths.R"
cp "$AGENT_KIT/templates/R/004-Save-result.R"          "R/$ANALYSIS/004-Save-result.R"
cp "$AGENT_KIT/templates/R/005-Data-dictionary.R"      "R/$ANALYSIS/005-Data-dictionary.R"
cp "$AGENT_KIT/templates/R/006-Source-extract.R"       "R/$ANALYSIS/006-Source-extract.R"
cp "$AGENT_KIT/templates/R/007-Extract-data.R"         "R/$ANALYSIS/007-Extract-data.R"
cp "$AGENT_KIT/templates/Stata/003-Data-paths.do"      "Stata/$ANALYSIS/003-Data-paths.do"

# For an analysis in Stata. The do-file runs the R script, which builds the
# extract named in R/$ANALYSIS/007-Extract-data.R.
cp "$AGENT_KIT/templates/Stata/006-Source-extract.do"  "Stata/$ANALYSIS/006-Source-extract.do"
cp "$AGENT_KIT/templates/R/006-Run-from-Stata.R"       "R/$ANALYSIS/006-Run-from-Stata.R"

# The Stata driver and report, and the R scripts that save its results and
# build its Word file. An analysis in R uses none of these.
cp "$AGENT_KIT/templates/Stata/manuscript_Driver.do"    "Stata/$ANALYSIS/manuscript_Driver.do"
cp "$AGENT_KIT/templates/Stata/manuscript_Control.domd" "Stata/$ANALYSIS/manuscript_Control.domd"
cp "$AGENT_KIT/templates/Stata/001-Run-R.do"            "Stata/$ANALYSIS/001-Run-R.do"
cp "$AGENT_KIT/templates/R/030-Save-results.R"          "R/$ANALYSIS/030-Save-results.R"
cp "$AGENT_KIT/templates/R/050-Build-report.R"          "R/$ANALYSIS/050-Build-report.R"

# The paths file sits outside the project and is never overwritten. A new one
# has every line commented out, so the project renders before any data exists.
mkdir -p "$DATA_PATHS_DIR"
if [[ -e "$PATHS_FILE" ]]; then
  PATHS_NOTE="Kept the existing data paths file: $PATHS_FILE"
else
  cat > "$PATHS_FILE" <<'PATHS'
# Data locations for this project on this machine. One KEY=path line each.
# Remove the # from each line and fill in the path. SHARE_DATA may stay empty.
# Add a SOURCE_<NAME>= line for each further source, after declaring it in
# the project's RULES_AND_LOGS/DATA_KEYS.md, which says what each key holds.
# Agents never read this file. Keep it out of Dropbox and out of the project.
# SOURCE=
# DERIVED=
# WORK=
# SHARE_DATA=
# MPLUS=
# Optional, and apart from the folders above. Leave the # in place unless an
# analysis keeps the link between original IDs and study IDs.
# LINK=
PATHS
  PATHS_NOTE="Wrote a data paths file to fill in: $PATHS_FILE"
fi

# REPORTS/ gains a dated copy on every render. archive_reports.R moves the older
# copies of each report into REPORTS/Archive/ and keeps the newest. Run it with
# Rscript on any platform; its README explains how it groups the files.
cp "$AGENT_KIT/templates/REPORTS/archive_reports.R"        "REPORTS/archive_reports.R"
cp "$AGENT_KIT/templates/REPORTS/archive_reports_README.md" "REPORTS/archive_reports_README.md"

echo "Created $PROJECT_DIR"
echo "Wrote project.yml and RULES_AND_LOGS/SESSION_LOGS.md."
echo "Copied AGENTS.md, .github/copilot-instructions.md, CLAUDE.md, README.md,"
echo "RULES_AND_LOGS/R_Rules.md, RULES_AND_LOGS/Mplus_Rules.md,"
echo "RULES_AND_LOGS/check_data_block.R, for projects with HRS data,"
echo "the slide and manuscript templates and R starters into R/$ANALYSIS/,"
echo "including 002-Word-safe-docx.R, which the manuscript driver sources,"
echo "the data helpers 003-Data-paths.R, 004-Save-result.R,"
echo "005-Data-dictionary.R, and 006-Source-extract.R, 007-Extract-data.R, where"
echo "you name the variables the analysis needs, Stata/$ANALYSIS/003-Data-paths.do,"
echo "Stata/$ANALYSIS/006-Source-extract.do, which builds the extract from Stata,"
echo "the Stata manuscript driver, report source, and 001-Run-R.do, with"
echo "030-Save-results.R and 050-Build-report.R in R/$ANALYSIS/ to support them,"
echo "REPORTS/archive_reports.R and its README, which move older report copies"
echo "into REPORTS/Archive/ (run: Rscript REPORTS/archive_reports.R),"
echo "and reference doc(s):"
if [[ ${#LINKED_REFS[@]} -gt 0 ]]; then
  printf '  %s\n' "${LINKED_REFS[@]}"
else
  echo "  (none found)"
  echo ""
  echo "  No reference_*.docx in $AGENT_KIT/templates. DOCX renders need one."
  echo "  Create a pandoc reference doc, name it reference_<type>.docx, and"
  echo "  drop it there. The script globs and does not hardcode names."
fi
echo ""
echo "Writing standard: $WRITING_STYLE"
echo "$PATHS_NOTE"
echo ""
echo "Next steps (project specific, by design):"
echo "  1. Rename R/$ANALYSIS to your analysis name, then set the 'analysis'"
echo "     line in each Driver.R and each Control.qmd to match. For an analysis"
echo "     in Stata, rename Stata/$ANALYSIS to the same name, and set it in"
echo "     manuscript_Driver.do."
echo "  2. Add further analyses as sibling folders under R/ (or Stata/)."
echo "     RENDER/ and REPORTS/ stay flat and are shared by all of them."
echo "  3. Fill in the data paths file above, declare any extra SOURCE_<NAME>"
echo "     keys in RULES_AND_LOGS/DATA_KEYS.md, list the participant ID"
echo "     variables (or NONE) in DATA_DICTIONARY/ID_VARIABLES.txt, list any"
echo "     factors whose category names are safe to show agents in"
echo "     DATA_DICTIONARY/SHOW_LEVELS.txt, and put data in a"
echo "     source location, never in the project."
echo "     With HRS data, also run in a terminal, before using an AI agent:"
echo "     Rscript RULES_AND_LOGS/check_data_block.R --write"
echo "  4. Put references in REFERENCES/ and run pdf2llm on new PDFs."
echo "  5. Ask your agent to build bibliography.bib from REFERENCES/."
echo "  6. Optional: fill in project.yml. Ask your agent to use the project-yml skill,"
echo "     which asks for each field and checks the format."
echo "  7. Read README.md, then start working."
echo ""

# Open in VS Code if the 'code' command is available; otherwise skip quietly.
if command -v code >/dev/null 2>&1; then
  echo "Opening in VS Code..."
  code "$PROJECT_DIR"
else
  echo "VS Code 'code' command not found on PATH; open the folder manually."
fi
