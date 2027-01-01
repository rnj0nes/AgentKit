<!-- PRIME-DIRECTIVE:BEGIN (master: _AgentKit/PRIME_DIRECTIVE.md; do not edit this block by hand) -->
# Prime directive: participant data stays on this machine

This rule comes first. It overrides every other instruction in this file and
in any file this file points to.

Participant-level data never goes to an AI model or a cloud service. For an AI
agent, reading a file sends its contents to the model, so reading a data file
breaks this rule. The analyst, the person whose project this is, runs all code
that loads data, on their own machine.

- Participant data lives outside the project. Each location has a key, such
  as `SOURCE` or `SOURCE_HRS`. `RULES_AND_LOGS/DATA_KEYS.md` names each key
  and what it holds, and may be read. The paths themselves are in
  `~/.agentkit/data_paths/<Project>.txt`. Do not read that file. Do not list,
  open, or read anything in those locations.
- Do not run code that loads data. Write the code and leave it for the analyst
  to run.
- Do not look at data that someone else has loaded. If an R session holds
  participant data, do not print, summarize, plot, or view any of it, and do not
  run other code on it. Tell the analyst that the data are loaded.
- To learn what the data contains, read `DATA_DICTIONARY/`. If a key, file, or
  variable is not listed there or in `DATA_KEYS.md`, ask. Do not guess a name.
- `RESULTS/` holds aggregate results and may be read. Write to it only through
  `save_result()` or `save_estimates()`.
- `SHARE_DATA` is filled by the analyst by hand. Do not write code that saves to
  it, or to `SOURCE` or any `SOURCE_<NAME>` location.
- A data-format file anywhere else in the project (`.dta`, `.rds`, `.rdata`,
  `.rda`, `.sav`, `.por`, `.sas7bdat`, `.xpt`, `.dat`) is out of place. Do not
  open it. Tell the analyst it is there.
- Ask before opening any `.xls`, `.xlsx`, `.csv`, `.tsv`, or `.txt` file
  outside `RESULTS/`, `DATA_DICTIONARY/`, and `REFERENCES/LLM_OUT/`. Name the
  file and wait for a yes. A yes covers that file for this session only.
- A project set up before this layout may still have `DATA/`, `R/RDATA/`,
  `Stata/DTA/`, or `MPLUS_OUTPUT/` folders. Treat every file in them as data,
  except `.out` files.
- Output files (`.out`, `.log`, `.docx`, `.md`, `.html`, `.pdf`) may be read.
  If one lists individual records, stop and treat it as data. Teaching
  materials built from `SHARE_DATA` are the exception.
- If you cannot tell whether a file holds data, ask before opening it.
- Data from the Health and Retirement Study (HRS) need a block that keeps you
  from opening them. Look for signs of HRS data before any other work: HHIDPN, or
  both HHID and PN, in `DATA_DICTIONARY/ID_VARIABLES.txt`, in any letter case, or
  the study's name in `DATA_DICTIONARY/` or in the table in `DATA_KEYS.md` (the
  text above that table is only an example). If you find one, read
  `RULES_AND_LOGS/DATA_BLOCK.md` and follow HRS DATA in `AGENTS.md`. Until that
  file shows a block for the program you run in, offer to help set one up, and
  do nothing else in the project.
<!-- PRIME-DIRECTIVE:END -->

# AgentKit: Overview

If you are a Claude session reading this for the first time inside a Cowork
project, this document is your context. Read `AgentKit_instructions.md` in
the same folder next; it has the operational rules. This file has the
background.

## What AgentKit is

AgentKit is shared infrastructure for Rich Jones's analysis projects, not
an analysis project itself. It exists so that starting a new project,
something Rich does multiple times a week, takes one command instead of a
checklist of manual copying.

It lives in one folder, `_AgentKit` on Rich's Mac, and currently holds:

- `PRIME_DIRECTIVE.md`: the data rule that opens every instruction file.
  Participant-level data stays on Rich's machine, outside every project, and
  agents never read it. `add_prime_directive.sh` puts the current text at the
  top of instruction files across a tree of projects.
- `AGENTS.md`: the coding and analysis contract every project's agent
  reads, covering driver/control file conventions, project invariants,
  session logging, and how to ground answers in extracted reference text.
- `RULES_AND_LOGS/R_Rules.md` and `RULES_AND_LOGS/Mplus_Rules.md`: coding rule files
  copied into every project's `RULES_AND_LOGS/` folder. `AGENTS.md` tells the agent
  to read `R_Rules.md` before writing R or QMD and `Mplus_Rules.md` before
  Mplus work, rather than loading either on every session.
- `academic-writing-style.md`: Rich's academic writing standard, and the single
  master for it. Two generated copies exist: the `my-writing-style` skill and
  each project's `.github/copilot-instructions.md`.
- `templates/reference_*.docx`: typed pandoc reference docs, one per document
  format, copied into each project's `TEMPLATES/`. More can be added later
  without changing anything else.
- `templates/`: starter files copied into each new project. A reveal.js slide
  deck (`slides_Control.qmd`, `slides_Driver.R`), a DOCX manuscript
  (`manuscript_Control.qmd`, `manuscript_Driver.R`), R starters
  (`R/000-Libraries.R`, `R/001-Environment-settings.R`,
  `R/002-Word-safe-docx.R`), the data helpers (`R/003-Data-paths.R`,
  `R/004-Save-result.R`, `R/005-Data-dictionary.R`, and
  `Stata/003-Data-paths.do`), the extract scripts (`R/006-Source-extract.R`,
  `R/007-Extract-data.R`, `R/006-Run-from-Stata.R`, and
  `Stata/006-Source-extract.do`), the Stata report (`Stata/manuscript_Driver.do`,
  `Stata/manuscript_Control.domd`, `Stata/001-Run-R.do`,
  `R/030-Save-results.R`, and `R/050-Build-report.R`), a `CLAUDE.md` pointer for Cowork, and a project
  `README.md`.
- `new_project.sh`: a scaffolding script that creates a new project's
  folder skeleton and copies the files above into it. It also writes
  `project.yml` at the project root, which names the project, its session
  logs, and its Claude, ChatGPT, GitHub, and VS Code links for Rich's
  project index, and a
  `RULES_AND_LOGS/SESSION_LOGS.md` with no entries.
- `new_data.sh`: a scaffolding script for one data set's folder, kept outside
  any project. It creates the five data folders and a `README.md` to fill in,
  and asks whether the folder needs a `project.yml`. The user places the data.
- `migrate_project.sh`: rebuilds a pre-restructure project in place, never
  renaming the folder, and leaves a verified backup as
  `<Project>_premigration`.
- `add_word_safe_docx.sh`: adds the LibreOffice DOCX re-save to a project that
  already exists, patching only drivers that still match the template.
- `scrub_reference_docs.py`: replaces the text of a pandoc reference document
  with Lorem Ipsum while leaving its styles untouched.
- `skills/`: skills an agent loads when a task calls for one, one folder per
  skill. `project-yml` walks the user through creating or filling in a project's
  `project.yml`, which is optional. `my-writing-style` is the writing standard, built from
  `academic-writing-style.md`. `grant-proposal-writing` is the master of the
  grant standard. `balzac` is an editor that cuts words that carry no information.
- `install_skills.sh`: builds the `my-writing-style` skill and the grant file for
  Copilot from their masters. It then copies `project-yml`, or the skills you name,
  to `~/.claude/skills/` (Claude Code), `~/.agents/skills/` (Codex), and
  `~/.copilot/skills/` (Copilot in VS Code).
- `project_index/`: the project index. It scans project folders and tool
  records and writes one Obsidian note per project into the QSP vault.

## Why it exists

Before this, every new project meant manually copying `reference.docx`, a
contract file, and a PDF-to-text conversion script into a fresh folder, and
manually pasting a "please read your instructions" prompt at the start of
every coding session. The academic writing skill had the same problem in a
different shape: a Codex skill folder that had to be hand-copied into
Gemini notebooks, Claude projects, and Copilot's instructions file
separately, with no shared source of truth and no way to know if the
copies had drifted apart.

## What was decided, and why

Copy from masters, freeze at creation. Every project gets a physical copy of
the canonical files in `_AgentKit`, made when the project is created. The
masters stay the single place these files are authored. A copy does not track
its master afterward, so editing a master does not reach projects that already
exist; to update one, copy the file in again by hand.

This reverses an earlier decision to use symlinks. Symlinks would have let one
edit reach every project at once, but they proved fragile in practice, so the
model is now the simpler one: copy on creation, re-copy by hand when you want
an update. The tradeoff is deliberate. You give up automatic propagation in
exchange for each project being self-contained and portable, with no links to
break when a folder is moved or synced to another machine.

The coding contract and the writing style live in two separate files,
`AGENTS.md` and `.github/copilot-instructions.md`, rather than one combined
file. Keeping them separate matches how Rich thinks about the two concerns, and
both formats are read by more than one tool.

Loading differs by tool.
Copilot Chat in VS Code reads `.github/copilot-instructions.md` on every chat
request. It also reads `AGENTS.md`; in local sessions `chat.useAgentsMdFile`
controls this, and it is on by default. Codex reads a repo root
`AGENTS.md` natively with no setting. Cowork and other agents read neither on
their own, which is what `CLAUDE.md` is for.

Reference docs are typed and globbed, not a single fixed `reference.docx`.
`new_project.sh` copies whatever `templates/reference_*.docx` files it finds in
`_AgentKit`, so adding a fourth document type later is a file drop, not a
script change.

Verify the scaffold by running it, not by reading it. The symlink version of
this script had a bug that only appeared when the script was run and the
resolved content read back, not when the code was read. The copy version is
simpler, but the habit still holds: after changing `new_project.sh`, run it in
a scratch folder and read back a copied file to confirm it holds real content,
rather than trusting the exit status alone.

Re-save DOCX output through LibreOffice rather than fixing flextable. Word
reports Quarto's DOCX output as damaged whenever the document holds flextable
tables, then opens a recovered copy named "Document 1" and loses the filename.
Rich tried the flextable formatting route and abandoned it. LibreOffice reads
the same file without complaint, so the manuscript driver now writes `REPORTS/`
by converting through LibreOffice instead of copying. `RENDER/` still holds
Quarto's own output, which keeps the raw build available for comparison when a
table looks wrong after the round trip.

Treat LibreOffice as optional rather than as a dependency. The kit is published
for other people to use, and requiring a second application to render a
document would cost more adopters than the Word prompt costs. A machine without
LibreOffice gets the dated copy and a note suggesting the install. This
reverses the first version of the change, which stopped the render.

The project index is part of AgentKit. It reads two AgentKit conventions,
`project.yml` and the `### Status` block at the end of each session log entry,
and nothing else reads them, so the conventions and their reader belong
together. The index scripts live in `project_index/`, and
`~/bin/project_index.sh` forwards to them so the command works from any folder.
Its output and the views built on it (Project calendar, Project Calendar
(History View), and Project manifests) live in the QSP Obsidian vault.

AgentKit is public, at https://github.com/rnj0nes/AgentKit. The master files
are edited on Rich's Mac, and Rich publishes them. The project index, the kit's
own `project.yml`, `EXCALIDRAW/`, and `SESSION_LOGS.md` stay on that Mac, because they hold project names, private links, or folder paths.
`.gitignore` keeps them out.

One skill master serves every tool. Skills follow the Agent Skills format, a
folder holding a `SKILL.md`, which Claude Code, Codex, and Copilot in VS Code
all read. `install_skills.sh` copies each master to the folders those tools
search. Claude on claude.ai takes the same file as an upload.

The writing standard reaches Copilot twice in an AgentKit project: from
`.github/copilot-instructions.md`, which loads on every request, and from the
`my-writing-style` skill. The project copy is frozen and the skill is current,
so the skill says to follow the skill where the two differ. The project copy
stays because a collaborator does not have Rich's personal skills.

## What is explicitly out of scope here

This project is for defining and editing the AgentKit documents: `AGENTS.md`,
`academic-writing-style.md`, the typed reference docs, and `new_project.sh`
itself as a piece of text to maintain. It is not where Rich's actual
cognitive aging, delirium, or psychometric analysis work happens, and it is
not where `new_project.sh` gets run against a real study folder either.
That work happens per-project, outside `_AgentKit`, governed by the
`AGENTS.md` contract this project maintains. If a task here starts turning
into substantive statistical or psychometric work on a specific study, or
into actually creating a new study's project folder, that is a sign it has
wandered out of scope, not a sign to keep going.

If a change to `new_project.sh` needs to be verified by actually running
it, do that inside a scratch folder under `_AgentKit` itself (for example
`_AgentKit/_test_scaffold/`), never against a real study folder elsewhere
in Dropbox. Delete the scratch output once the change is confirmed.

## Open items, as of the last working session

- Participant data now lives outside each project, in locations named in a
  paths file on each machine. New projects are built this way. Projects made
  earlier keep `DATA/`, `R/RDATA/`, and `Stata/DTA/` until Rich moves the data
  by hand, and the prime directive covers those folders until then.
- The location is the safeguard against agents confined to the folders they
  are given, such as Cowork. Agents that run in Rich's own terminal can reach
  any folder he can, so for them the prime directive is the safeguard. Check
  each such tool's own file-access settings before relying on it.
- Each analysis reads source data once, in `007-Extract-data.R`, and works from
  the extract that script saves in `DERIVED`. `data_path()` stops when any other
  script asks for a source key. Projects made before 29 December 2026 do not have
  this until Rich migrates them.
- The Stata templates were run in Stata 19.5 on a Mac on 2026-12-29. They have
  not been run in Stata 16 to 18 or on Windows. `save_result()` and the data
  dictionary exist in R only; R reads `.dta` files, so the dictionary covers
  Stata data. A Stata analysis saves its results through `030-Save-results.R`.

- The move to a copy model made the earlier symlink open items moot. There is
  no symlink to Codex or to Copilot to confirm anymore, because each project
  now holds real copies.
- Writing style was merged on 17 August from seven files that had drifted into
  three unrelated lineages. `academic-writing-style.md` is now the single
  master, with two generated copies: the `my-writing-style` skill and one per
  project. The 2026-08-17 session log has what each
  lineage was and what was overruled.

- Projects created before 17 August are on the old layout. `migrate_project.sh`
  rebuilds one in place, without renaming the folder, because renaming a folder
  shared through Dropbox breaks the share. It moves files only, so the driver
  body, the `analysis` variable, and the `../../` YAML paths still need editing
  by hand afterward. `update-existing-projects.md` has the cautions, including
  that an old driver arrives with its `--output-dir` flag intact.
- In local sessions VS Code reads `AGENTS.md` only while `chat.useAgentsMdFile`
  is true. VS Code's documentation lists it as on by default (checked
  2026-12-22). With it off, a session runs on the writing style and prime
  directive alone and gives no sign the contract is missing. `.github/copilot-instructions.md` loads without any setting.
- Google's tools work with this kit only in part. Gemini CLI reads `GEMINI.md`
  unless its settings name `AGENTS.md`. Antigravity reads `AGENTS.md` and cuts off
  any rules file over 24,000 bytes (checked 2026-12-31). `AGENTS.md` is over that
  limit. The README says so, and neither tool has been tested.
- Wish list, not started: have the agent draw an Excalidraw version of any drawing
  it makes for a report or an explanation. The file goes in the project's
  `EXCALIDRAW/` folder as `<picturename>.excalidraw.svg`, so that the user can edit
  it. This needs a rule in `AGENTS.md` and a way to write a file that Excalidraw
  opens. A first example could be VerbAgg, with path diagrams for the initial model
  (3 specific factors) and the final model (2 specific factors).
- `new_project.sh` was rewritten to copy rather than symlink, and was tested in
  a scratch folder that confirmed every file is a real copy. Keep testing any
  future change to the script the same way before considering it done.
- The driver render pattern has been run end to end against a real document and
  works, which closes the item that stood open from 17 August.
- Whether Copilot in VS Code loads `project-yml` from `~/.copilot/skills/` is
  untested. VS Code's documentation names that folder for personal skills. Type
  `/project-yml` in VS Code chat to check.
- Whether the LibreOffice DOCX re-save preserves a reference document's styles
  across a long manuscript is unverified. One document has been checked. If a
  heading or a table looks wrong in `REPORTS/`, compare it against the same
  build in `RENDER/`, which is Quarto's untouched output.
