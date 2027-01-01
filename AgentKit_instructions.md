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

# AgentKit: Instructions

Read `AgentKit_overview.md` in this same folder first if you have not
already. This file is the operational half; that one is the background.

## Scope

This project is for defining and editing the AgentKit documents: `AGENTS.md`,
`academic-writing-style.md`, the typed `templates/reference_*.docx` files, the
`templates/` starters, the skills in `skills/`, and the scripts. Treat all of
it as text to maintain, not as a tool to run against a real study. Do not
create or modify a study's project folder from here, and do not do statistical,
psychometric, or manuscript work on an actual dataset from here. If a task
drifts toward either of those, say so and ask whether it belongs in a different
workspace before continuing.

## Where things live

- `_AgentKit/PRIME_DIRECTIVE.md`: the single master for the data rule that
  opens every instruction file, between `PRIME-DIRECTIVE:BEGIN` and
  `PRIME-DIRECTIVE:END` markers. `AGENTS.md` and `templates/CLAUDE.md` carry it
  as written. `new_project.sh` prepends it to the two Copilot files when it
  generates them, so `academic-writing-style.md` and the grant skill stay free
  of it.
- `_AgentKit/add_prime_directive.sh`: finds instruction files under a folder
  and inserts the current directive at the top of each, or replaces the block
  between the markers if one is there. It lists what it would change unless
  given `--apply`, backs up each file it changes to `<name>.bak`, and places
  the block after YAML frontmatter when a file has one.
- `_AgentKit/AGENTS.md`: the coding and analysis contract.
- `_AgentKit/CLAUDE.md`: tells Claude Code which files to read when it maintains
  the kit. `templates/CLAUDE.md` is the one that goes into projects.
- `_AgentKit/check_prose.py`: lists sentences that may break the writing
  standard. Its word list repeats part of Part 5.8, so change both together.
- `_AgentKit/RULES_AND_LOGS/R_Rules.md` and `_AgentKit/RULES_AND_LOGS/Mplus_Rules.md`:
  coding rule files copied into every project's `RULES_AND_LOGS/`. `AGENTS.md`
  names them and says when to read each one.
- `_AgentKit/migrate_project.sh`: rebuilds a pre-restructure project in place.
  The folder is never renamed or replaced, because renaming a Dropbox-shared
  folder breaks the share. It backs the project up to a sibling, verifies the
  backup by file count and byte total, asks, empties the folder while keeping
  the folder, builds the current structure inside it, copies content back, and
  names the backup `<Project>_premigration` only on success. A failure after
  the erase restores the contents in place. Moves files and never edits their
  contents. It gives the analysis folder every starter `new_project.sh` supplies,
  lists old data folders that still hold files, and names any starter for which
  it kept the project's own older version. This is not the `update_project.sh` rejected on 2 July: that would
  have re-synced masters continuously, and this runs once per project and then
  refuses.
- `_AgentKit/update-existing-projects.md`: which files to copy into a project that
  has the current layout; for older projects, how to run the migration, what moves
  where, and what still needs a human afterward.
- `_AgentKit/add_word_safe_docx.sh`: adds the LibreOffice DOCX re-save to a
  project that already exists. It copies `002-Word-safe-docx.R` into every
  analysis folder and patches each DOCX driver. It matches the two statements
  it replaces, the `file.copy(flat, dated, overwrite = TRUE)` call and the
  closing `cat()`, rather than the whole block, because real drivers carry
  their own headers and comments. A driver holding that call zero times or more
  than once is reported and left alone with the replacement text printed. A
  driver whose closing message was rewritten still gets the call patched, and
  the script says the message may no longer read true. Every driver it touches is
  backed up to `<name>.bak` first. It changes no rule files, running it twice
  is safe, and it upgrades a driver still on the first version of the pattern,
  the one that stopped the render when LibreOffice was missing. It reports
  whether LibreOffice is installed but never requires it. This is a one-shot script for one change, so it does not
  reverse the freeze-at-creation model.
- `_AgentKit/README.md`: entry point for the public GitHub repo. Keep it
  short. Link to a handbook chapter instead of repeating it.
- `_AgentKit/.gitignore`: keeps `REFERENCES/Jones_Writing_Samples/` out of the
  repo. That folder holds published articles, unpublished grant text, and a
  study asset inventory, all of which stay local. Anything added there is
  private by default, so put new reference material elsewhere if it should be
  public.
- `_AgentKit/academic-writing-style.md`: the writing style standard, and the
  single master for it. Two generated copies exist and are never edited in
  place: the `my-writing-style` skill, built by `install_skills.sh`, and each
  project's `.github/copilot-instructions.md`, made by `new_project.sh` and
  frozen. Where they differ, the skill tells agents to follow the skill. Keep
  the line `<!-- SKILL-BODY:BEGIN -->`, because the build starts from it.

  Grant and proposal writing has its own standard, mastered in
  `skills/grant-proposal-writing/SKILL.md`, which cites part numbers from this file. Add
  parts at the end rather than renumbering existing ones.
- `_AgentKit/templates/reference_*.docx`: typed pandoc reference docs, copied
  into each project's `TEMPLATES/` folder.
- `_AgentKit/templates/copilot-instructions-proposals.md`: the grant adjunct,
  built from `skills/grant-proposal-writing/SKILL.md` by `install_skills.sh` and
  copied into each project's `.github/`. Never edit it in place. The build
  starts from the skill's heading "What this adjunct does and does not change".
- `_AgentKit/templates/generated_headers/`: the opening text of the two built
  files. `my-writing-style-header.md` holds the skill's name and description.
- `_AgentKit/templates/`: starter files copied into each new project (slide
  deck, manuscript, R starters, `CLAUDE.md`, project `README.md`).
- `_AgentKit/templates/R/003-Data-paths.R`, `004-Save-result.R`, and
  `005-Data-dictionary.R`, with `templates/Stata/003-Data-paths.do`: the data
  helpers. Participant data lives outside each project, in locations named in
  `~/.agentkit/data_paths/<Project>.txt`, which agents never read. Each
  project's `RULES_AND_LOGS/DATA_KEYS.md` declares the keys without paths.
  `003` reads the paths file, accepts the five core keys and any
  `SOURCE_<NAME>` key (read-only, and allowed to name a single file), checks
  the keys against `DATA_KEYS.md`, and provides `data_path()`. The Stata
  helper accepts the same keys but does not check `DATA_KEYS.md`. `004` provides the only
  two ways code writes to `RESULTS/`. `save_estimates()` saves the estimates, fit
  statistics, and covariance matrix from supported model types. `save_result()`
  saves other tables, and refuses model objects and tables holding a participant ID
  variable listed in `ID_VARIABLES.txt`; an empty list gives a warning, not a
  stop. `005` builds `DATA_DICTIONARY/` with structure and
  distributions, never text values. It shows every count, one variable at a time. Factor and labelled-string text appears only
  for variables listed in `SHOW_LEVELS.txt`. `001-Environment-settings.R` sources all three, and `006`.
  The R files were tested on synthetic data in a scratch folder. The Stata file
  was run in Stata 19.5 on a Mac on 2026-12-29.
- `_AgentKit/templates/R/006-Source-extract.R` and `007-Extract-data.R`: the
  extract. `007` lists the variables an analysis needs, by hand, with a reason
  for each. `extract_source()` in `006` reads only those, replaces participant
  IDs with study IDs (or keeps them, with `keep_source_id`), saves
  `<Analysis>_extract` in `DERIVED`, and writes
  `RULES_AND_LOGS/EXTRACT__<Analysis>.md`. `data_path()` stops when any other
  script asks for a source key. `LINK` is an optional key for the link between
  original and study IDs. For Stata, `templates/Stata/006-Source-extract.do`
  runs `templates/R/006-Run-from-Stata.R` through `Rscript`. The do-file was
  run in Stata 19.5 on the same date, including a failed build. Neither has been
  run in Stata 16 to 18 or on Windows.
- `_AgentKit/templates/Stata/manuscript_Driver.do` and `manuscript_Control.domd`:
  the Stata report. The driver fills in the `.domd` file with Stata's own
  `dyntext` command, then `001-Run-R.do` runs `templates/R/050-Build-report.R`,
  which makes the Word file with the pandoc inside Quarto. Stata writes summary
  tables to `WORK`, and `templates/R/030-Save-results.R` copies them to `RESULTS/`
  with `save_result()`. `examples/VerbAgg/Stata/ItemModel/` is a finished example.
  `001-Run-R.do` and `050-Build-report.R` are the same there apart from comments,
  so change both copies together.
- `_AgentKit/templates/R/002-Word-safe-docx.R`: re-saves a rendered DOCX
  through LibreOffice. Word reports Quarto's DOCX output as damaged whenever
  the document holds flextable tables, and opens the recovered copy under the
  name "Document 1", losing the filename. LibreOffice reads the same file and
  writes it back out in a form Word accepts. `manuscript_Driver.R` sources this
  file and calls `word_safe_docx()` in place of copying into `REPORTS/`, so
  `RENDER/` keeps Quarto's own output and `REPORTS/` gets the version Word
  opens. LibreOffice is optional. Without it the file is copied unchanged and
  the helper prints a note suggesting the install, so someone adopting the kit
  is never blocked by a dependency they have not heard of.
- `_AgentKit/templates/REPORTS/archive_reports.R` and
  `archive_reports_README.md`: copied into each new project's `REPORTS/`.
  The script keeps the newest copy of each report and moves older copies to
  `REPORTS/Archive/`. It groups files by the name before the date (stub), an
  optional tag such as `edited`, and the extension, so it needs no list of
  report names. It runs under `Rscript` on macOS, Windows, and Ubuntu with
  base R only. Existing projects get it by hand copy, not by a script.
- `_AgentKit/new_project.sh`: the scaffolding script, maintained here as
  source code, not run here against a real project. Besides copying the
  masters, it writes `project.yml` at the project root and an empty
  `RULES_AND_LOGS/SESSION_LOGS.md`. `project.yml` uses a simple form of YAML
  that the project index reads with Python's standard library: one
  `key: value` per line, lists inline or as `- item` lines indented two
  spaces, only `links` nested, and `name` and `summary` in double quotes. Keep
  that form if the template changes. The script refuses a project name holding
  a double quote or a backslash, because either would break the quoted `name`.
  The `links` keys are `claude`, `chatgpt`, `github`, and `vscode`. A blank
  `vscode` means the project is not a VS Code project.
- `_AgentKit/new_data.sh`: scaffolds a folder for one data set, outside any
  project. The user runs it from the folder that holds the data sets, such as
  `~/AgentKit_Data`. It makes `SOURCE`, `DERIVED`, `WORK`, `SHARE_DATA`, and
  `MPLUS`, and a `README.md` with headings to fill in. It asks whether the
  folder needs a `project.yml`. On a yes, it writes one in the same form as
  `new_project.sh`, with a `session_logs.md` beside it. It places no data and
  copies nothing from `_AgentKit`. `~/bin/new_data.sh` forwards to it.
- `_AgentKit/skills/<name>/SKILL.md`: the master of each skill, except
  `skills/my-writing-style/SKILL.md`, which is built from
  `academic-writing-style.md`. The copies in
  `~/.claude/skills/`, `~/.agents/skills/`, and `~/.copilot/skills/` are
  generated by `install_skills.sh` and never edited in place. The claude.ai copy
  is an upload of the same master. `skills/project-yml/` creates or fills in a
  project's `project.yml`. Its format rules must agree with the template in
  `new_project.sh` and the reader in `project_index/project_index.py`.
  `skills/balzac/` is an editor that shortens prose. It applies Balzac's rule, Part 2.5
  of the writing standard, so change the two together.
- The console stop, in `_AgentKit/templates/R/003-Data-paths.R`: `data_path()` and
  `read_extract()` stop in the R console of Positron and RStudio. They also stop in
  code that Posit Assistant starts. An assistant there can read what is loaded, so
  the user runs the driver instead. RStudio opened with
  `RSTUDIO_DISABLE_POSIT_ASSISTANT` set is allowed, because Posit Assistant is then
  off. A project whose data files are all public can
  allow the console with one line in `RULES_AND_LOGS/DATA_KEYS.md`. `new_project.sh`
  writes that line, set to `no`. If you change its wording, change the check in
  `003-Data-paths.R` too.
- `_AgentKit/docs/`: the published handbook, one HTML file per chapter. GitHub Pages
  serves this folder. Do not edit it by hand, because the next build overwrites it.
  The source is in Rich's private `_AgentKit_Governor` folder, and
  `handbook_Driver.R publish` there writes the pages here.
- `_AgentKit/project_index/`: the project index. `project_index.py` scans
  project folders and tool records and writes the `_ProjectIndex` notes in the
  QSP vault. `project_index.sh` runs it with Apple's Python, and
  `~/bin/project_index.sh` forwards to it so the command works from any folder.
  `update_session_logging.py` brings older projects' SESSION LOGGING section
  up to date. `README.md` there covers commands, sources, and settings.
- `_AgentKit/install_skills.sh`: builds `skills/my-writing-style/SKILL.md` and
  `templates/copilot-instructions-proposals.md` from their masters, then copies
  `project-yml` to the installed folders. It copies the other skills only when
  you name them. Without
  `--apply` it lists what is out of date and writes nothing. It stops if a master lacks the line its build starts
  from.

## Standing rules

Do not commit or push to GitHub. The repository is public, and only Rich
publishes changes. Do not put a private path, project name, or link in any file
that `.gitignore` does not keep out.

Edit the master files here directly. There is no separate draft copy to merge
back later. Note the change in model: projects now hold physical copies made at
creation, not symlinks, so editing a master does not reach projects that already
exist. When a change to a master should reach an existing project, copy the file
in again by hand.

Never invent or guess content for `AGENTS.md`, `academic-writing-style.md`,
or `SKILL.md`. These encode Rich's actual working preferences and prior
decisions. If something is missing or ambiguous, ask rather than filling
the gap with a plausible-sounding default.

If a change to `new_project.sh` needs to be checked by actually running it,
do that inside `_AgentKit/_test_scaffold/`, never against a real study
folder, and delete the scratch output once the change is confirmed. Read the
copied files back and confirm they hold real content, not just the exit status
of the command that created them. An empty or wrong copy can be created without
any error, so reading the result back is what actually confirms the change.

Before relying on any host-level tool from inside a task here (a CLI like
`code`, an application like Stata or Word, anything outside plain file
read/write), confirm it is actually reachable from wherever this task is
executing rather than assuming it behaves like a normal Terminal session
on Rich's Mac.

Part 16 of `academic-writing-style.md` governs the README, the handbook, and
the instruction files. Run `check_prose.py --docs` on each one you change, and
show Rich the output.

Keep changes to `AGENTS.md` and `academic-writing-style.md` consistent
with Rich's writing preferences: short to moderate sentences, active voice,
no em dashes, minimal formatting, one claim per paragraph. This applies to
edits made to these files themselves, not only to the prose they describe.

## Common tasks

Change the prime directive: edit `PRIME_DIRECTIVE.md`, then copy its block into
`AGENTS.md` and `templates/CLAUDE.md` by running `add_prime_directive.sh --apply`
on `_AgentKit`. Existing projects pick up the new text the same way, by running
the script on the folder that holds them.

Change a skill: edit `skills/<name>/SKILL.md`, run `install_skills.sh
--apply <name>`, and upload the changed skill to claude.ai. For `my-writing-style`,
edit `academic-writing-style.md` instead.

Change the `project.yml` format: change the templates in `new_project.sh` and
`new_data.sh`, the `project-yml` skill, and the reader in `project_index/project_index.py`
together, and check a sample file with the reader before treating the change as
done.

Add a new reference doc type: create `reference_<type>.docx` in
`_AgentKit/templates/`. No other file needs to change; `new_project.sh` globs for
`reference_*.docx` rather than naming them individually.

Update the coding contract: edit `AGENTS.md` in place. This changes the master
only. Projects created earlier keep their own copy, so mention the change out
loud and note that existing projects need a manual re-copy to pick it up.

Update the writing style: edit `academic-writing-style.md` in place, run
`install_skills.sh --apply my-writing-style`, and upload it to claude.ai. The
same copy note applies to existing projects. The upload is the step that is
easy to miss, and the `grant-proposal-writing` skill loads `my-writing-style` as
its base standard, so a stale copy degrades every grant drafting session.

Revise `new_project.sh`: edit the script, then verify the change using the
scratch-folder process above before treating the task as finished.

Revise `new_data.sh`: edit the script, then run it in a scratch folder, never in
a folder that holds data. Test both answers to the `project.yml` question.

Add the DOCX re-save to an existing project: run `add_word_safe_docx.sh` from
that project's own session, not from here. Its argument is a path and defaults
to the current folder, so run it inside the project with no argument, or pass a
path from anywhere. This is deliberately unlike `migrate_project.sh`, which
takes a project name plus a parent directory. This workspace does not modify a study's project folder. The script
reports which drivers it patched and which it left alone, and the project's
`R_Rules.md` stays behind the master until you copy it in by hand.

Audit AgentKit for problems: check that `_AgentKit` contains exactly the files
it should, that `new_project.sh` is executable, and that `templates/` holds the
current starter files. Since the model is copies rather than symlinks, there is
no link to resolve.

For skills and writing style, run `install_skills.sh project-yml my-writing-style
grant-proposal-writing balzac`. It lists every built file and installed skill that is
out of date. It cannot see
claude.ai, so compare the uploaded skills with `skills/` by hand.

Also check that the base part numbers the grant skill cites still resolve in `academic-writing-style.md`.
