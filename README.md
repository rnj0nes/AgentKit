# AgentKit

This repo contains configuration for AI agents I use in research. The contents include instruction files and scripts for installation and use. The objective is efficient, reproducible work: lessons are written down once, so agents do not repeat the same mistakes. The overarching goal is to keep data off of AI agent servers.

## Start with the handbook

Please see the [AgentKit handbook](https://rnj0nes.github.io/AgentKit/) for a longer narrative description of the AgentKit framework. The contents of the handbook include:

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

Using an AI agent (including Positron Assistant, VS Code Copilot, Claude Projects, and OpenAI Codex) to assist with a data analysis project can send your data to the AI company's servers unless special precautions are in place. Any data file the agent reads is sent. The AgentKit's first precaution is the rule in `PRIME_DIRECTIVE.md`: agents may not read or upload participant-level data. Used with thoughtful system configuration and responsible analyst behavior, the AgentKit lowers the risk of disclosing individual participant-level data.

No agent follows every instruction every time, so the AgentKit does not rely on the rule alone. The data sits outside the project. Each analysis works from an extract, which has only the variables it needs and random study IDs in place of participant IDs. Agents see a generated description of the data and summary results. The analyst runs the code that loads data.

None of this is a technical block. An agent with access to the whole computer can still open the data folder. Before you use the kit with participant data, block the data folder and `~/.agentkit/data_paths/` in the settings of your agent program, and test the block. [Chapter 4](https://rnj0nes.github.io/AgentKit/Handbook_04-protecting-data.html) has the steps and a checklist.

## Repository layout

```text
AgentKit/
├── README.md                        this file
├── LICENSE                          MIT
├── docs/                            the handbook website; generated, so do not edit it by hand
├── AGENTS.md                        contract: driver/control conventions, data rules, logging, grounding
├── academic-writing-style.md        writing standard (becomes .github/copilot-instructions.md)
├── PRIME_DIRECTIVE.md               the prime directive, placed at the top of the instruction files
├── CLAUDE.md                        tells Claude Code what to read when it maintains the kit
├── AgentKit_overview.md             background, for an agent maintaining the kit itself
├── AgentKit_instructions.md         operating rules, for an agent maintaining the kit itself
├── update-existing-projects.md      how to update a project, or migrate one from before August 2026
├── new_project.sh                   creates a project
├── new_data.sh                      creates a folder for one data set, outside any project
├── migrate_project.sh               rebuilds a pre-August-2026 project onto the current layout
├── add_word_safe_docx.sh            adds the LibreOffice DOCX re-save to an existing project
├── add_prime_directive.sh           adds or refreshes the prime directive in existing instruction files
├── install_skills.sh                builds and installs the skills
├── check_prose.py                   lists sentences that may break the writing standard
├── scrub_reference_docs.py          replaces a reference .docx's text with Lorem Ipsum
├── examples/VerbAgg/                the handbook's finished example, without its data
├── skills/
│   ├── project-yml/                 fills in a project.yml, which is optional
│   ├── my-writing-style/            the writing standard as a skill; generated
│   ├── grant-proposal-writing/      the grant writing standard (master)
│   └── balzac/                      an editor that cuts words that carry no information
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

[Chapter 3](https://rnj0nes.github.io/AgentKit/Handbook_03-folders-and-files.html) describes the project that `new_project.sh` builds.

Some files mention `project_index/`, `EXCALIDRAW/`, `project.yml`, and a session log. These stay on my computer, because they hold project names, private links, or folder paths. The writing samples behind the writing standard are also absent, because some are under copyright and others are unpublished grant text. `new_project.sh` works without any of these.

## Instruction files and logs

- **`AGENTS.md`** is the contract for coding and analysis. It covers data protection, drivers and control files, session logs, and claims about reference documents.
- **`academic-writing-style.md`** is the writing standard. It gives the agent three goals, in this order: be right, be understood, and sound like me. The description of my voice comes from about 85,000 words that I wrote over 24 years.
- **`R_Rules.md`** and **`Mplus_Rules.md`** hold conventions for R, Quarto, and Mplus. An agent reads them only when it uses those methods. They include lessons about errors that give no warning, such as how Mplus names variables and saves scores.
- **`SESSION_LOGS.md`** and **`DECISIONS.md`** record the reasons for the work. [Chapter 5](https://rnj0nes.github.io/AgentKit/Handbook_05-keeping-organized.html) explains how to use them.

**I do not think it is wise to use an AI tool to do academic writing.** Writing is learning and thinking, so I want to keep that activity for myself. Also practically: in my experience, [pangram.com](https://www.pangram.com) consistently identifies text from any AI agent as AI-generated, and flags text that Quillbot has humanized. By now generated text likely contains a [watermark](https://www.anthropic.com/news/claude-text-watermark), a signal encoded into word choice. For serious academic work, ask the agent for an outline and write the prose yourself. Ask it to critique what you have written, and settle the final wording yourself.

## Which tools load these files

The kit is built for the first three tools below. The last two rows come from each tool's documentation, checked in December 2026, and I have not tested them.

| Tool | What it loads by itself |
|---|---|
| GitHub Copilot in VS Code | `.github/copilot-instructions.md`, and `AGENTS.md` unless the setting `chat.useAgentsMdFile` is off |
| OpenAI Codex | `AGENTS.md` |
| Claude Code and Cowork | `CLAUDE.md`, which names the other files and the order to read them |
| Posit Assistant, in Positron and RStudio | `AGENTS.md`, when you trust the folder |
| Gemini CLI | `GEMINI.md`, unless `context.fileName` in its `settings.json` is changed to `AGENTS.md` |
| Google Antigravity | `AGENTS.md`, without the end of it. The file is about 27,500 bytes, and Antigravity stops at 24,000 |

Begin by asking any tool which project instruction files it read, because nothing shows when part of a file is missing. In VS Code, you can also right-click in the Chat view and choose Diagnostics. If a tool does not load the writing standard, name it in the conversation. For proposal work, also name `.github/copilot-instructions-proposals.md`.

In Positron and RStudio, an assistant can read any data that is loaded. [Chapter 7](https://rnj0nes.github.io/AgentKit/Handbook_07-positron-rstudio.html) explains how to work safely in them. The folders, templates, and drivers also work with no agent at all.

## What you need installed

R and the Quarto CLI are required, with two R packages that you install once per computer:

```zsh
Rscript -e 'install.packages(c("here", "quarto"), repos = "https://cloud.r-project.org")'
```

The first render installs the other R packages. The [Quick start](https://rnj0nes.github.io/AgentKit/Handbook_01-quick-start.html) has the steps. [Chapter 6](https://rnj0nes.github.io/AgentKit/Handbook_06-other-programs.html) covers two optional programs. LibreOffice keeps Word from reporting a finished report as damaged, and `pdf2llm` lets an agent cite a PDF by page. Stata and Mplus are needed only by the workflows that use them.

## Using the scripts

Step 4 of the [Quick start](https://rnj0nes.github.io/AgentKit/Handbook_01-quick-start.html) tells your computer where the scripts are. The [appendix](https://rnj0nes.github.io/AgentKit/Handbook_A1-programs-and-functions.html) says what each one does and what it backs up.

```zsh
new_project.sh MyProject ~/Projects         # create a project; the default is the current folder
new_data.sh MyData                          # create a data folder here; keep it outside every project
migrate_project.sh MyOldProject             # rebuild a project made before August 2026
add_word_safe_docx.sh ~/Projects/MyProject  # add the LibreOffice step to an older project
add_prime_directive.sh ~/Projects           # list files to update; add --apply to update them
Rscript REPORTS/archive_reports.R           # inside a project, file away older reports
python3 scrub_reference_docs.py in.docx out.docx   # remove a manuscript's text from a template
python3 check_prose.py --docs README.md     # list sentences that may break the writing standard
```

- **After `new_project.sh`**, fill in the files that [Chapter 3](https://rnj0nes.github.io/AgentKit/Handbook_03-folders-and-files.html) lists. No analysis runs until you do.
- **Before `migrate_project.sh`**, read [update-existing-projects.md](update-existing-projects.md). One old driver setting can destroy finished work. Afterward, move any participant data out of the project before you open it with an agent.
- **After `scrub_reference_docs.py`**, check the footers and any picture that is not a PNG file before you share the template. The script does not change them.

The shell scripts do not run under PowerShell or `cmd`. On Windows, use WSL, as [Chapter 8](https://rnj0nes.github.io/AgentKit/Handbook_08-windows.html) describes.

## Using the skills

A skill is a file of instructions for one task. The agent loads it when the task comes up, or when you call it by name, as in `/project-yml`. Install skills once per computer:

```zsh
install_skills.sh            # lists what would change, writes nothing
install_skills.sh --apply    # installs project-yml, which fills in a project.yml
install_skills.sh --apply my-writing-style grant-proposal-writing balzac
```

`my-writing-style` describes how I write, and `grant-proposal-writing` builds on it. `balzac` is an editor. It cuts words that carry no information, at a light, standard, or deep level.

The script installs skills for Claude Code, Codex, and Copilot. For the Claude app and claude.ai, upload the skill in Customize > Skills.

To change a skill, edit its master and run the script again, because the script overwrites every other copy. The master is `skills/<name>/SKILL.md`, except that `my-writing-style` is built from `academic-writing-style.md`. Keep the folder name and the `name` field in `SKILL.md` the same. If they differ, VS Code skips the skill and gives no error.

## The worked example

`examples/VerbAgg/` holds two finished analyses of public data, without the data. The [Quick start](https://rnj0nes.github.io/AgentKit/Handbook_01-quick-start.html) runs the first, `Bifactor`. [Chapter 6](https://rnj0nes.github.io/AgentKit/Handbook_06-other-programs.html) runs the second, `ItemModel`, which needs Stata. An agent may read these data only because they are public.

## Making this your own

The kit is released under the MIT license, so you may copy it and change it. Keep the structure and replace the content that belongs to me:

- **`AGENTS.md`**: change the conventions that do not fit your work. If you use Stata, replace the example path near the end of the file.
- **`RULES_AND_LOGS/R_Rules.md` and `Mplus_Rules.md`**: edit them to match your own conventions. If you use Python, replace the R file. If you do not use Mplus, leave its file in place, because agents read it only for Mplus work.
- **`academic-writing-style.md`**: replace my standard with yours, either measured from your writing or stated as preferences. It sets how ordinary prose sounds in every new project. Keep the line `<!-- SKILL-BODY:BEGIN -->` above your text, because `install_skills.sh` starts there.
- **`templates/reference_*.docx`**: restyle these to match your journals and funders. To add a type, add a `reference_<type>.docx`.

Each project gets its own copies of these files, so it still works when you move, sync, or share it. The cost is that your changes reach only new projects. [update-existing-projects.md](update-existing-projects.md) explains how to update an older one by hand.

## Status

In active use, and not a finished product. Three things are still untested: the Windows steps, the Stata files in versions other than StataNow 19.5, and whether the LibreOffice re-save keeps a reference document's styles in a long manuscript.
