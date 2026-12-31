# CLAUDE.md

This folder is AgentKit itself. It is not a research project. Before you work
here, read these files in order:

1. `AgentKit_overview.md` (why the kit has this form)
2. `AgentKit_instructions.md` (the limits on changing it)
3. `academic-writing-style.md` (the writing standard)

The README, the handbook, and the instruction files are documentation. Part 16
of the writing standard governs them.

After you write or edit any of them, run this command on each file you changed:

```zsh
python3 check_prose.py --docs <file>
```

Fix each sentence it lists, or say why the sentence should stay. Show Rich the
final output.

`templates/CLAUDE.md` is a different file. `new_project.sh` copies that one into
each new project.
