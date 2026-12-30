# AgentKit

Shared configuration for the AI agents I use in research. This repository holds the contracts those agents read, the scaffolding that installs them into a new project (one command, run from anywhere), and the record of what each piece does and why it is shaped that way.

An agent that does not know a researcher's conventions will invent them (plausibly, and differently in every session). Writing the conventions down once, in files the agent loads before it does anything else, is the whole idea. Everything below is a consequence of taking that seriously.

## Start with the handbook

The [AgentKit handbook](https://rnj0nes.github.io/AgentKit/) teaches the kit from the beginning, with a worked example that uses public data. This README is shorter. It says what is in the repository, why it is arranged this way, and what to change before you use it as your own.

| Chapter | What it covers |
|---|---|
| [Quick start](https://rnj0nes.github.io/AgentKit/Handbook_01-quick-start.html) | Installing the kit on a Mac and producing one report |
| [Overview](https://rnj0nes.github.io/AgentKit/Handbook_02-overview.html) | What an agent does, and how the parts fit together |
| [Folders and files](https://rnj0nes.github.io/AgentKit/Handbook_03-folders-and-files.html) | Everything in a new project and a new data folder |
| [Protecting data](https://rnj0nes.github.io/AgentKit/Handbook_04-protecting-data.html) | How participant data is kept from AI servers, and where that can fail |
| [Keeping organized](https://rnj0nes.github.io/AgentKit/Handbook_05-keeping-organized.html) | Session logs, decisions, and `project.yml` |
| [Other programs](https://rnj0nes.github.io/AgentKit/Handbook_06-other-programs.html) | `pdf2llm`, LibreOffice, and a second example in Stata |
| [Positron and RStudio](https://rnj0nes.github.io/AgentKit/Handbook_07-positron-rstudio.html) | Keeping loaded data away from the AI assistant in these editors |
| [Windows](https://rnj0nes.github.io/AgentKit/Handbook_08-windows.html) | Setting up under Windows (not yet tested) |
| [Postscript: HRS data](https://rnj0nes.github.io/AgentKit/Handbook_09-hrs-data.html) | The Health and Retirement Study's policy on AI, and the extra steps it needs |
| [Appendix: Programs and functions](https://rnj0nes.github.io/AgentKit/Handbook_A1-programs-and-functions.html) | What each program and R function does, where it is, and what it moves |

## Protecting participant data

In a project, the instruction files open with the same prime directive, kept in `PRIME_DIRECTIVE.md`: participant-level data stays on my machine. For an agent, reading a file sends its contents to a model, so the rule forbids reading data, not only uploading it.

I do not rely on the rule alone, because no agent follows every instruction every time. The data sits outside the project, so an agent does not come across it in the course of its work. Code in the project asks for data by a short name, called a key, and a paths file at `~/.agentkit/data_paths/<Project>.txt` supplies the location. Each analysis copies only the variables it needs from `SOURCE` into an extract, with random study IDs in place of the participant IDs, and any later analysis script that asks for `SOURCE` stops with an error. Agents work from a generated description of the data (`DATA_DICTIONARY/`) and from summary results (`RESULTS/`). I run the code that loads data.

None of this is a technical block. An agent with access to the whole computer can still open the data folder, and the lock on `SOURCE` prevents mistakes, not deliberate workarounds. Before you use the kit with participant data, block the data folder and `~/.agentkit/data_paths/` in the settings of your agent program, and test the block. [Chapter 4](https://rnj0nes.github.io/AgentKit/Handbook_04-protecting-data.html) has the steps and a checklist.

Three details are for projects with less common needs. A project that draws on several studies can name each one's data separately, with keys such as `SOURCE_HCAP` and `SOURCE_HRS`, and such a key may point at a single file. `DERIVED` files that a project keeps are listed in `RULES_AND_LOGS/DATA_MANIFEST.md`, with the driver that rebuilds each one. And `save_estimates()`, which saves a model's results without the copy of the data that a fitted model carries, supports `lm`, `glm`, negative binomial, `lme4`, Cox, and `lavaan` models and stops on any other type.

## Repository layout

```text
AgentKit/
├── README.md                        this file
├── LICENSE                          MIT
├── docs/                            the handbook website; generated, so do not edit it by hand
├── AGENTS.md                        contract: driver/control conventions, data rules, logging, grounding
├── academic-writing-style.md        contract: writing standard (becomes .github/copilot-instructions.md)
├── PRIME_DIRECTIVE.md               the data rule placed at the top of the instruction files
├── AgentKit_overview.md             background, for an agent maintaining the kit itself
├── AgentKit_instructions.md         operating rules, for an agent maintaining the kit itself
├── VS-Code-workflow.md              day-to-day workflow, long form
├── update-existing-projects.md      how to update a project, or migrate one from before August 2026
├── new_project.sh                   creates a project
├── new_data.sh                      creates a folder for one data set, outside any project
├── migrate_project.sh               rebuilds a pre-August-2026 project onto the current layout
├── add_word_safe_docx.sh            adds the LibreOffice DOCX re-save to an existing project
├── add_prime_directive.sh           adds or refreshes the data rule in existing instruction files
├── install_skills.sh                builds and installs the skills
├── scrub_reference_docs.py          replaces a reference .docx's text with Lorem Ipsum
├── examples/VerbAgg/                the handbook's finished example, without its data
├── skills/
│   ├── project-yml/                 fills in a project.yml
│   ├── my-writing-style/            the writing standard as a skill; generated
│   └── grant-proposal-writing/      the grant writing standard (master)
├── RULES_AND_LOGS/
│   ├── R_Rules.md                   R and Quarto conventions, copied into every project
│   ├── Mplus_Rules.md               Mplus conventions, copied into every project
│   └── DECISIONS.md                 one-line record of decisions about this kit
└── templates/                       the files that become a new project
    ├── CLAUDE.md, README.md         copied to the project root
    ├── copilot-instructions-proposals.md    grant adjunct; generated from the grant skill
    ├── generated_headers/           opening text of the generated files
    ├── manuscript_*, slides_*       driver and control file pairs, for DOCX and reveal.js
    ├── reference_*.docx             pandoc style documents: manuscript, proposal, report
    ├── R/                           numbered starter scripts (000 to 007, 030, 050), and check_data_block.R for HRS data
    ├── Stata/                       Stata starters, with a driver and report source
    └── REPORTS/                     archive_reports.R, which files away older report copies
```

[Chapter 3](https://rnj0nes.github.io/AgentKit/Handbook_03-folders-and-files.html) describes the project that `new_project.sh` builds and what each starter script does. A project's own `README.md` covers the same ground for the people working in it.

Some of what the files mention stays on my computer, because it holds project names, private links, or folder paths: `project_index/` (a program for my own Mac that lists my projects), this repository's `project.yml` and session log, and `EXCALIDRAW/`. The documents that the writing standard was measured from are also absent. Several are under publisher copyright, and others are unpublished grant text, so they are not all mine to post. `new_project.sh` works without any of these.

## Contracts, rules, and logs

The kit separates the rules an agent should know at the beginning of every task from the rules it needs only when a particular method or document type is involved. Loading every rule file at once makes the standing instructions hard to locate, while leaving them implicit asks the agent to invent a convention that should have been decided in advance.

`AGENTS.md` is the coding and analysis contract. It establishes that each analysis has one driver and one control file in the same folder; that drivers render first to `RENDER/` and then make dated copies in `REPORTS/`; that R code reaches the project root through `here::here()`; and that requests to "log this session" create a dated account of consequential work. It also requires that claims about a reference document be grounded in extracted text from that document, rather than in what the model may happen to know about the source.

`academic-writing-style.md` is the writing contract. It asks the agent, in that order, to be right, to be understood, and to sound like me. Its account of voice is measured from approximately 85,000 words of my published work over 24 years. The measures are deliberately concrete: sentence-length distribution, use of parenthetical qualification, citation placement, and related features that a writer can inspect, rather than general descriptions that every writer could plausibly claim to meet.

**I do not think it is wise to use an AI tool to do academic writing.** I believe writing is learning and thinking, so I want to keep that activity for myself. Also practically: in my experience text output produced by an AI Agent, regardless of which Agent, is consistently identified as AI-generated by [pangram.com](https://www.pangram.com). Quillbot humanize text gets flagged as AI-generated text that has attempted to be humanized by Pangram. By now generated text likely contains a watermark (a signal encoded into word choice that identifies text as AI-generated, see [Anthropic's description](https://www.anthropic.com/news/claude-text-watermark)). For serious academic work, ask the AI Agent to output an outline only instead of full paragraphs for prose output. Write the prose yourself. Ask your Agent to critique what you have written without offering rewrite suggestions.

`R_Rules.md` and `Mplus_Rules.md` are read when their methods are in use. The first covers file roles, source order, figure production, and the Quarto rendering pattern. The second describes the R-to-Mplus-to-H5 workflow through MplusAutomation, including the parts where Mplus's naming and saved-score behavior can otherwise create quiet errors.

`SESSION_LOGS.md` and `DECISIONS.md` preserve the reasoning that the contracts themselves cannot carry without becoming historical narratives. [Chapter 5](https://rnj0nes.github.io/AgentKit/Handbook_05-keeping-organized.html) explains how a project uses them, along with `project.yml`.

`AgentKit_overview.md` and `AgentKit_instructions.md` are different. They are for an agent maintaining this repository, not for an agent working inside a scaffolded project. The first explains why the kit has this form; the second sets the operational limits for changing it.

## Which tools load these files

The kit is built for the first three tools below. The last two rows come from each tool's documentation, checked in December 2026, and I have not tested them.

| Tool | What it loads by itself |
|---|---|
| GitHub Copilot in VS Code | `.github/copilot-instructions.md` and `AGENTS.md`. The setting `chat.useAgentsMdFile` controls the second, and it is on by default. |
| OpenAI Codex | `AGENTS.md` |
| Claude Code and Cowork | `CLAUDE.md`, which names the other files and the order to read them |
| Posit Assistant, in Positron and RStudio | `AGENTS.md`, when you trust the folder. [Chapter 7](https://rnj0nes.github.io/AgentKit/Handbook_07-positron-rstudio.html) describes how the assistant behaved when we tested it in both editors. |
| Gemini CLI | `GEMINI.md`, unless `context.fileName` in its `settings.json` is changed to `AGENTS.md` |
| Google Antigravity | `AGENTS.md`, but it cuts off any rules file over 24,000 bytes, and this one is slightly longer |

A file that loads and silently truncates is worse than one that fails to load, because the missing part gives no sign that it is missing. Whichever tool you use, begin by asking it which project instruction files it read. In VS Code, you can also right-click in the Chat view and choose Diagnostics. Tools that do not load the writing standard need it named in the conversation, and proposal work needs `.github/copilot-instructions-proposals.md` named as well.

If you work in RStudio, open the `.Rproj` file in the root of the scaffolded folder. It is set never to save the R session, which could otherwise put data in the project. For an older project without one, create the RStudio Project in the root, beside `.here` and `AGENTS.md`, and not in `R/`. The paths then agree with the `here::here()` calls used throughout the kit. In both RStudio and Positron, `data_path()` and `read_extract()` stop in the console, because an assistant there can read what is loaded. Run the driver instead. [Chapter 7](https://rnj0nes.github.io/AgentKit/Handbook_07-positron-rstudio.html) explains how to work this way. The folders, templates, and drivers also work with no agent at all.

## How it is put together

**Each project owns its files.** A project holds physical copies of the masters, frozen when it is created, and does not track them afterward. That makes it self-contained and portable (nothing to resolve when a folder moves, syncs to another machine, or is handed to someone else). Updating an existing project means copying the changed master in by hand. A script that would propagate changes to every project was considered and rejected, and the hand copying is the cost of that choice.

**One master per concern.** The writing standard has exactly one authoring location, and every other copy (the `my-writing-style` skill, each project's `.github/copilot-instructions.md`) is generated from it. The failure this prevents is subtle. It is not two files diverging (which is visible the moment anyone compares them), but a person resolving a difference between two files by copying one over the other, without first checking which of them holds content the other lacks.

**Voice is measured, not described.** The structural targets are numeric because vague ones are unusable: median sentence length 22 to 26 words; standard deviation above 14; about 20% of sentences past 35 words and about 15% under 10; parentheses near 20 per thousand words, most of them carrying qualifications rather than citations. The ban list can only subtract (a draft satisfying every prohibition may still be flat prose belonging to nobody), so those targets, and the self-check that tests for them, carry the positive requirements.

**Some tasks suspend the standard.** When I ask for an outline I intend to write the prose myself, and any phrasing the agent supplies is phrasing I will absorb without noticing, so the outlining mode turns off the phrase banks and the sentence targets and requires fragments (noun phrases, verb stems) that cannot be pasted into a document. Reasoning discipline stays on, as does the requirement to carry citations, verbatim numbers, and marked gaps (the facts I would otherwise have to look up again).

**Behavior is confirmed by running.** Reading a script confirms what it intends. Running it and reading the result back confirms what it does, which is a different question, and the gap between them is where a scaffold copies files with correct names and empty contents, or a path scheme resolves everywhere except where it should (silently, because a fallback is not an error).

## What you need installed

You install two programs by hand: R and the Quarto CLI, which includes pandoc. Then install two R packages that a driver needs before it can start, once per computer:

```zsh
Rscript -e 'install.packages(c("here", "quarto"), repos = "https://cloud.r-project.org")'
```

The first render installs the other packages that `R/<Analysis>/000-Libraries.R` lists (`haven`, `tidyverse`, `knitr`, and `kableExtra`). The `here` package matters most, since every path in every driver resolves through it, and a project without its `.here` marker will silently resolve them all somewhere else.

LibreOffice is optional, and worth having if you render DOCX documents that contain tables. Word reports Quarto's output as damaged when the document holds a flextable table, and re-saving the file through LibreOffice, which the driver does when it finds the program, prevents that. No render fails for want of it.

`pdf2llm` is optional and lives in [its own repository](https://github.com/rnj0nes/pdf2llm). It converts a PDF into page-marked text, so that an agent can cite a source by page. It needs Poppler and Python 3, with `ocrmypdf` for scanned documents and Tesseract as a fallback. It writes to `LLM_OUT/` in the folder where you run it, so run it from `REFERENCES/`.

Stata and Mplus are needed only by the workflows that use them.

## Using the scripts

Tell the scripts where your copy of the kit is, and add it to your `PATH`. If it is at `~/AgentKit`, put these lines in `~/.zshrc`:

```zsh
export AGENT_KIT="$HOME/AgentKit"
export PATH="$AGENT_KIT:$PATH"
```

Without `AGENT_KIT`, the scripts look in my Dropbox folder and stop with an error.

**Create a project** in the current folder, or in the folder you name. The script never overwrites an existing folder.

```zsh
new_project.sh MyProject
new_project.sh MyProject ~/Projects
```

Four things remain before an analysis can run. Rename `Analysis1` and set `analysis` in the drivers and control files. Replace `AUTHOR HERE` with your name. Fill in the paths file and `DATA_DICTIONARY/ID_VARIABLES.txt`. Then list the variables the analysis needs, with a reason for each, in `007-Extract-data.R`.

**Create a data folder**, outside every project. It makes `SOURCE`, `DERIVED`, `WORK`, `SHARE_DATA`, and `MPLUS`, with a `README.md` to fill in. You put the data in `SOURCE` yourself.

```zsh
cd ~/AgentKit_Data
new_data.sh MyData
```

**Bring an old project onto the current layout.** This is for AgentKit projects made before the August 2026 restructure. Read `update-existing-projects.md` first, because it describes one old driver setting that can destroy finished work.

```zsh
migrate_project.sh MyOldProject
```

The script makes a backup, verifies it, and asks for confirmation before it empties the original folder and rebuilds it. It never renames the folder, which would break a Dropbox share. It copies `DATA/` and the other old data folders back into the project and lists them at the end. Move any participant data out before you open the project with an agent.

**Add the Word fix to an existing project.** The argument is a path, and the default is the current folder. Each driver it changes is backed up first, and a driver it does not recognize is reported and left alone.

```zsh
add_word_safe_docx.sh ~/Projects/MyProject
```

**Add the data rule to existing instruction files.** Without `--apply`, the script only lists what it would change. Name a folder, because the default is my Dropbox `Work` folder.

```zsh
add_prime_directive.sh ~/Projects
add_prime_directive.sh --apply ~/Projects
```

**File away older report copies.** This one ships inside each project. It keeps the newest copy of each report, moves the rest to `REPORTS/Archive/`, and deletes nothing.

```zsh
Rscript REPORTS/archive_reports.R
```

**Clean a reference document before you share it.** A reference `.docx` made from a real manuscript carries that manuscript's text, citation keys, and cited DOIs, even when you cannot see them. This script replaces them and leaves the styles alone. It does not change footers, and it cannot blank a picture that is not a PNG file, though it names each one it leaves. Check both in the new file before you share it.

```zsh
python3 scrub_reference_docs.py reference_manuscript.docx reference_manuscript_scrubbed.docx
```

The shell scripts do not run under PowerShell or `cmd`. On Windows, use WSL, as [Chapter 8](https://rnj0nes.github.io/AgentKit/Handbook_08-windows.html) describes.

## Using the skills

A skill is a folder that holds a `SKILL.md` file of instructions for one task. The agent loads it when the task comes up, or when you call it by name, as in `/project-yml`. You install a skill once per computer, not once per project.

```zsh
install_skills.sh            # lists what would change, writes nothing
install_skills.sh --apply    # builds the generated files, then copies the changed skills
```

The copies go to `~/.copilot/skills/`, `~/.claude/skills/`, and `~/.codex/skills/`. For the Claude app and claude.ai, upload the skill in Customize > Skills. VS Code skips a skill, with no error message, when the folder name differs from the `name` field at the top of `SKILL.md`, so keep both as they are.

Two of the three skills describe how I write. If you do not want them, delete `my-writing-style` and `grant-proposal-writing` from those three folders after you run the script.

Edit only the master, then run the script again. An edit made to a generated file or an installed copy is overwritten.

| To change | Edit |
|---|---|
| `my-writing-style` | `academic-writing-style.md` |
| `grant-proposal-writing` | `skills/grant-proposal-writing/SKILL.md` |
| `project-yml` | `skills/project-yml/SKILL.md` |

## The worked example

`examples/VerbAgg/` holds two finished analyses of public data, without the data. The [Quick start](https://rnj0nes.github.io/AgentKit/Handbook_01-quick-start.html) gets the data and runs the first one, `Bifactor`, from beginning to end. If Mplus is not installed, the report leaves out the Mplus results. The second, `ItemModel`, is optional and needs Stata. An agent may read these data only because they are public.

## Making this your own

The starting point for an adopter is simple: retain the separation of standing contracts, task-specific rules, templates, and a record of decisions; replace the content that belongs to me. The kit is released under the MIT license, so you may copy it and change it.

Begin with `AGENTS.md`. Change the driver and control-file conventions if your work needs a different arrangement, revise the folder names if you have a better reason than familiarity to use different ones, and replace the Stata executable path near the end of the file. That path is specific to one Mac installation. Then edit `RULES_AND_LOGS/R_Rules.md` and `Mplus_Rules.md` to reflect the R, Quarto, and Mplus conventions your own work requires. A researcher who uses Python rather than R should replace the R rule file with a corresponding Python contract rather than preserving a rule set that nobody will follow. If you do not use Mplus, you can leave its rule file in place, since agents read it only for Mplus work.

Replace `academic-writing-style.md` wholesale. Mine is based on a measured sample of my own work. Yours may be measured from your writing, or it may state preferences directly; either is more useful than inheriting my sentence lengths, parentheticals, and prohibitions. The next project scaffolded from your copy will receive that file as `.github/copilot-instructions.md`, so this is the one change that determines how ordinary prose sounds across the projects you create. `install_skills.sh` builds a skill from the same file, starting at the line `<!-- SKILL-BODY:BEGIN -->`, so keep that line above your text.

Restyle the `reference_*.docx` files to match the journals, funders, or internal formats you actually use. To add a type, put a new `reference_<type>.docx` in `templates/`, and new projects will receive it. These are masters rather than shared live files: existing projects do not update when you edit the kit.

## Status

Working infrastructure, in active use, not a finished product. Still untested: the Windows steps, the Stata files in versions other than StataNow 19.5, and whether the LibreOffice re-save preserves a reference document's styles across a long manuscript.
