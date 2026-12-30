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

# CLAUDE.md

This project follows the AgentKit conventions. Before working, read these
files in order:

1. `AGENTS.md` (the coding and analysis contract)
2. `.github/copilot-instructions.md` (academic writing style, always in force,
   including narrative text inside `.qmd` files)
3. The main session log and `RULES_AND_LOGS/DECISIONS.md` if they exist. The
   main log is the first entry under `session_logs` in `project.yml`, which is
   `RULES_AND_LOGS/SESSION_LOGS.md` unless someone has changed it

For grant and proposal work, also read
`.github/copilot-instructions-proposals.md`, which adds the grant-specific
task and overrides a few base rules for grant documents only.

Before writing code that uses data, read `DATA_DICTIONARY/`. Participant data
is not in this project, and the dictionary is the only description of it an
agent may read.

Two more files are read by task, not on every session. Read
`RULES_AND_LOGS/R_Rules.md` before writing R or QMD, and `RULES_AND_LOGS/Mplus_Rules.md`
before Mplus work. `AGENTS.md` says the same thing under CODING RULE FILES.

VS Code Copilot loads `AGENTS.md` and `.github/copilot-instructions.md`
automatically. Cowork and other agents do not, which is why this file names
them explicitly.

These files are physical copies taken from `_AgentKit` when the project was
created. They do not update automatically. If a shared master changes and you
want the update here, re-copy it by hand.

Outputs render to `REPORTS/`. See `README.md` for the day-to-day workflow.
