# Updating existing projects

A project keeps the files it was created with, so a change to the kit reaches it
only when you copy the change in. How you do that depends on the project's age.

- **It has a `RULES_AND_LOGS/` folder.** It has the current layout. Follow the next
  section.
- **It does not.** It was created before 17 August 2026 and has an older layout.
  Create a new project, and move your own files into it.

## Copying an improvement into a project with the current layout

No script does this. First commit the project to Git, or make a copy of it.

**1. Make an empty project to copy from.** It has every file as a new project gets
it, including the files in `.github/`, which `new_project.sh` builds from others.

```zsh
new_project.sh KitCompare ~/Desktop
```

**2. Copy these files over the old ones.** If you have edited one of them, compare
the 2 versions and keep your changes.

| From `KitCompare` | To |
| --- | --- |
| `AGENTS.md`, `CLAUDE.md` | project root |
| `.github/copilot-instructions.md`, and `copilot-instructions-proposals.md` if it is there | `.github/` |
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

## Projects made before project.yml (12 December 2026)

Projects made before this date have no `project.yml`. Their `AGENTS.md` still
carries the old SESSION LOGGING rule, with no `### Status` block at the end of
each entry, and keeps it until you copy the current `AGENTS.md` in by hand.
`project.yml` is optional. To add one, ask your agent to use the `project-yml` skill.
