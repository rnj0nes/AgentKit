# Updating existing projects

A project keeps the files it was created with, so a change to the kit reaches it
only when you copy the change in. How you do that depends on the project's age.

- **It has a `RULES_AND_LOGS/` folder.** It has the current layout. Follow the next
  section.
- **It does not.** It was created before 17 August 2026. Go to "Projects created
  before 17 August 2026", which uses `migrate_project.sh`.

## Copying an improvement into a project with the current layout

No script does this, and `migrate_project.sh` refuses a project that has the current
layout. First commit the project to Git, or make a copy of it.

**1. Make an empty project to copy from.** It has every file as a new project gets
it, including the 2 files in `.github/`, which `new_project.sh` builds from several
others.

```zsh
new_project.sh KitCompare ~/Desktop
```

**2. Copy these files over the old ones.** If you have edited one of them, compare
the 2 versions and keep your changes.

| From `KitCompare` | To |
| --- | --- |
| `AGENTS.md`, `CLAUDE.md` | project root |
| `.github/copilot-instructions.md`, `.github/copilot-instructions-proposals.md` | `.github/` |
| `RULES_AND_LOGS/R_Rules.md`, `Mplus_Rules.md`, `check_data_block.R` | `RULES_AND_LOGS/` |
| `R/Analysis1/002-Word-safe-docx.R` | each `R/<Analysis>/` |
| `R/Analysis1/003-Data-paths.R`, `004-Save-result.R`, `005-Data-dictionary.R`, `006-Source-extract.R` | each `R/<Analysis>/`, all 4 together, because they depend on each other |
| `Stata/Analysis1/003-Data-paths.do`, `006-Source-extract.do` | each `Stata/<Analysis>/` that you use |
| `R/Analysis1/006-Run-from-Stata.R` | the matching `R/<Analysis>/`, if you use Stata |

**3. Edit these by hand.** They hold your own work, so do not copy over them.

- `001-Environment-settings.R`: add the lines that source 003 to 006, and the block
  that runs `check_data_block.R`, if they are missing.
- `manuscript_Driver.R` and `slides_Driver.R`: take the current version, then set
  `analysis` and the other settings at the top as they were.
- `RULES_AND_LOGS/DATA_KEYS.md`: add the `LINK` row and the section "Data in the
  console" if they are missing.
- `007-Extract-data.R`: if the analysis has none, copy it and list the variables the
  analysis needs. Without it, any script that calls `data_path("SOURCE")` now stops.
  Change those scripts to use `read_extract()`.
- `<Project>.Rproj`, if you use RStudio: set `RestoreWorkspace` and `SaveWorkspace` to
  `No`. If the project has no such file, create the RStudio Project in the project's top
  folder, beside `.here` and `AGENTS.md`, and not in `R/`. The paths then agree with the
  `here::here()` calls in the scripts.

Leave `project.yml`, the logs, the other files in `DATA_DICTIONARY/`, and the paths
file as they are.

**4. Run each driver and check the result.** The data dictionary may be rebuilt. Read
its entries before an agent does.

**5. Delete** `~/Desktop/KitCompare` and
`~/.agentkit/data_paths/KitCompare.txt`.

## Projects created before 17 August 2026

A project made before that date has the old layout: drivers and control files at
the project root, reference documents loose beside them, no `RULES_AND_LOGS/`,
no `TEMPLATES/`, no `RENDER/`, no `ADMIN/`, and no `.here`. Its `AGENTS.md` and
writing style are older masters.

`migrate_project.sh` rebuilds such a project without ever renaming or replacing
the folder. That matters because a project folder shared through Dropbox loses
its share the moment it is renamed, and everyone it is shared with loses access.

It runs once per project and then refuses to run again. It is not a way to keep a
project up to date with the kit, and no script does that.

## Read this before running it

**Make the project available offline first.** In Finder, right-click the project
and choose Make Available Offline, then wait for it to finish. Dropbox
online-only files copy as placeholders rather than content, and a backup of
placeholders is not a backup. The script compares file count and byte total
between the project and its backup and refuses to erase anything if they differ,
so this failure is caught rather than silent, but it is better prevented.

**Run it when nobody else is working in the folder.** Every file is deleted and
recreated at a new path. Collaborators will see the whole project disappear and
come back, which is alarming mid-edit and can collide with their own changes.

**The backup is not disposable yet.** `<Project>_premigration` appears beside the
project and holds everything the original contained, including the old contracts
that the current masters replace. Delete it only after a successful render.

**Check your drivers for `--output-dir` first.** See the section below. It is the
one thing in this process that can destroy finished work rather than merely
inconvenience you.

## Running it

```zsh
cd ~/Projects
migrate_project.sh MyOldProject
```

Use the folder that holds the project in place of `~/Projects`. If the terminal
cannot find the command, set `AGENT_KIT` and `PATH` first, as Step 4 of the
[Quick start](https://rnj0nes.github.io/AgentKit/Handbook_01-quick-start.html) describes.

It lists the control files it finds, proposes an analysis name from the first,
and waits. Then it copies the project to a backup, reports the file count and
byte total it matched, and asks before doing anything irreversible. Answering
anything other than yes cancels and removes the partial backup.

What happens after you confirm:

1. The folder's contents are erased. The folder itself stays, so the share holds.
2. The current structure is built inside it.
3. Your content is copied back from the backup into its new places.
4. Anything unrecognized returns to its old relative path and is listed by name.
   Your file replaces a blank one from the scaffold, such as `project.yml`.
   This includes `.Rmd` notebooks. Move each one to `R/<analysis>/`, save it as
   `.qmd`, and give it a driver by hand.
5. The backup is named `<Project>_premigration`, which only happens on success.

If any step after the erase fails, the contents are restored from the backup in
place, the folder is still never removed, and the script exits non-zero.

## What moves where

| From the old project | To |
| --- | --- |
| root `*_Control.qmd`, `*_Driver.R` | `R/<analysis>/` |
| `R/*.R`, `R/*.qmd` | `R/<analysis>/` |
| anything deeper under `R/`, apart from `RDATA/` and `MPLUS_OUTPUT/` | its old relative path, and listed in the summary |
| root `*_Control.domd`, `*_Driver.do`, `Stata/*.do` | `Stata/<analysis>/` |
| root `reference_*.docx` | `TEMPLATES/`, overwriting the fresh copies |
| `REFERENCES/SESSION_LOGS.md`, `DECISIONS.md` | `RULES_AND_LOGS/` |
| `REFERENCES/` PDFs and `LLM_OUT/` | `REFERENCES/`, unchanged |
| `FIGURES/`, `MD/`, `EXCALIDRAW/`, `REPORTS/`, `ADMIN/`, `DATA/` (with its subfolders) | same names, unchanged |
| `R/RDATA/`, `R/MPLUS_OUTPUT/`, `Stata/DTA/` | same names, unchanged |
| `bibliography.bib`, `*.rproj` | project root |
| anything else | its old relative path, and listed in the summary |

Seven files are deliberately not carried back, because the current masters
replace them: `AGENTS.md`, `CLAUDE.md`, `README.md`,
`.github/copilot-instructions.md`, `.github/copilot-instructions-proposals.md`,
`R_Rules.md`, and `Mplus_Rules.md`. The two rules files are dropped from either
of their possible homes, `REFERENCES/` or `RULES_AND_LOGS/`. The backup still has
them if you want to compare.

## Data are still inside the project

The old layout kept data in the project, in `DATA/`, `R/RDATA/`, and
`Stata/DTA/`. The script copies those folders back and lists them when it
finishes, because it cannot choose a safe place for them. Move any participant
data to a location outside the project before you open the project with an agent.
The backup, `<Project>_premigration`, holds the same files, so keep agents out of
it too.

The analysis folder receives every current starter, including the data helpers
(003 to 007). If your project has its own `000-Libraries.R` or
`001-Environment-settings.R`, the script keeps yours and says so. An older
`001-Environment-settings.R` does not load the data helpers. Compare it with the
one in `_AgentKit/templates/R/`, and add the lines that source 003 to 006.

## What it does not do

It changes no file contents. Moving files is safe to automate and rewriting your
manuscript sources is not, so the script prints a checklist instead:

1. Set `analysis` and `stem` in your driver, and adopt the current driver body
   from `_AgentKit/templates/manuscript_Driver.R` or `slides_Driver.R`.
2. Set `analysis` in the control file's setup chunk, and source the starters
   through `here::here("R", analysis, ...)`.
3. Prefix root-level YAML paths with `../../`, covering `reference-doc` and
   `bibliography`. YAML cannot call `here::here()`, so these stay literal.
4. Fix `{{< include >}}` paths, since child `.qmd` files are siblings now.
5. Fill in the paths file, `~/.agentkit/data_paths/<Project>.txt`, and
   `DATA_DICTIONARY/ID_VARIABLES.txt`.
6. List the variables the analysis needs in `007-Extract-data.R`, and change
   scripts that read from `DATA/` to use `read_extract()`.

## The `--output-dir` hazard

Quarto deletes everything in its output directory before it writes. This is
default behaviour, it produces no warning, and the render that triggers it looks
like it succeeded.

Old drivers passed `quarto_args = c("--output-dir", "REPORTS")`. Running one of
those now empties `REPORTS/`, which under the current layout is a dated archive
of every version you have built. One run destroys the lot.

Find them before running anything:

```zsh
grep -rln -- '--output-dir' ~/Projects --include='*Driver.R'
```

Migration does not fix this, because the script does not edit file contents. Your
old driver comes across exactly as it was, flag included. Replace the driver body
before you render.

The current pattern passes no such flag at all. It renders beside the control
file, moves the result into `RENDER/`, and copies a dated version into `REPORTS/`.
`RENDER/` is the only folder anything is allowed to clear, and nothing clears it
wholesale.

Reports already lost to an old driver are not recoverable here. Check Dropbox
version history if one is missing.

## Finishing

Render once. Confirm output appears in `RENDER/` and a dated copy in `REPORTS/`.
Then delete `<Project>_premigration` yourself. Until you do, two copies of the
project exist, which is the point.

## Projects made before project.yml (12 December 2026)

Projects made before this date have no `project.yml`. Their `AGENTS.md` still
carries the old SESSION LOGGING rule, with no `### Status` block at the end of
each entry, and keeps it until you copy the current `AGENTS.md` in by hand.
There is no migration script for this change. The project index setup writes a
first `project.yml` for each existing project for you to check. A project run
through `migrate_project.sh` keeps any `project.yml` it already has.
