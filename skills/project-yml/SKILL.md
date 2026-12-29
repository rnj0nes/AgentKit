---
name: project-yml
description: Walk Rich through creating or filling in a project's project.yml for his AgentKit project index. Use when he asks to make, write, check, update, or fill in a project.yml, or to add a project to the project index.
---

# project-yml

A `project.yml` file sits at the root of each project. It tells the project
index (`project_index.sh`) what the project is called, what else it is called,
where its session logs are, which project encloses it, and where AI work on it
lives. Rich forgets which fields exist and how to format them. Your job is to
ask him for each field, explain each one as you go, and hand him a file that
the index reads correctly.

## What you may read

Read only these:

- the names of folders and files in the project folder and the folders above it
- `project.yml` files
- the lines that start with `## ` in session log files

Do not open any other file. Project folders can hold participant data, and the
AgentKit prime directive forbids sending it to a model. Folder and file names
tell you enough for this task.

## Steps

### 1. Find the project folder

Start from the folder this session is working in. Ask Rich to confirm it: "Is
`<path>` the project folder?" A project folder is the one that holds
`AGENTS.md`, `RULES_AND_LOGS/`, or the main session log. If the session is in
`RULES_AND_LOGS/` or `REFERENCES/`, the project folder is the one above it.

If you have no access to his files, as in a claude.ai chat with no folder
connected, ask him for the folder path. Tell him you will give him the file as
text to paste, and skip the steps that need a folder listing.

### 2. Choose the mode

If the folder has no `project.yml`, you are creating one. If it has one, read
it. You are filling it in. Tell Rich which fields are blank, ask about those
first, and then ask whether he wants to change any field that has a value.

### 3. Prepare proposed values

Work these out before you ask, so each question comes with a proposal:

- `name`: the folder name.
- `session_logs`: files named `SESSION_LOGS.md`, `session_logs.md`,
  `session_log.md`, `sessions_log.md`, `session.log`, or
  `SESSION_LOGS_<TOOL>.md`, in the project folder, `RULES_AND_LOGS/`, or
  `REFERENCES/`. Skip names with `pre` set off by dashes or underscores, such
  as `SESSION_LOGS_pre-migration.md`, which are old copies. Put
  `RULES_AND_LOGS/SESSION_LOGS.md` first when it exists.
- `parent`: walk up from the folder above the project, stopping at
  `~/Library/CloudStorage/Dropbox` or `~/DWork`. The first folder that holds a
  `project.yml` is the enclosing project. Propose the relative path to it, such
  as `../..`. If none is found, propose blank.
- `links.vscode`: if this session runs in VS Code, propose `.` when the open
  folder is the project folder, or the path from the project folder to the open
  folder when it is a subfolder. If a `.code-workspace` file sits in the project
  folder, mention it as an option. Outside VS Code, propose blank.

### 4. Ask one field at a time

Ask in this order: name, aliases, summary, parent, session_logs, claude,
chatgpt, github, vscode. For each one, give the proposed value, one sentence on
what the field is for, and the rule that applies. Rich can accept the proposal,
type a new value, or say "blank". Do not move on until he answers.

- `name`: the name the index shows for the project. Written in double quotes.
  It cannot hold a double quote or a backslash.
- `aliases`: other names Rich uses for the project, such as nicknames, grant
  numbers, or the name of the Claude or Codex project. Obsidian Copilot finds a
  project only by its name or an alias, so every nickname helps. Written as one
  list on one line: `["PARC", "IMPACT trial"]`. Put each alias in double
  quotes. An empty list is `[]`.
- `summary`: one line saying what the project is. Written in double quotes, on
  one line. Use single quotes inside it, never double quotes.
- `parent`: the path from this project's folder to an enclosing project's
  folder, such as `../..`, or blank. It is a path, not a label.
- `session_logs`: the session log files, as paths relative to the project
  folder, one per line, each line starting with two spaces, a dash, and a
  space. The main log comes first, because the index reads the project's
  status from it.
- `links.claude`: the address of the Claude project, in the form
  `https://claude.ai/project/<id>`. Blank if there is none.
- `links.chatgpt`: the address of the ChatGPT project, in the form
  `https://chatgpt.com/g/g-p-<id>/project`. Blank if there is none.
- `links.github`: the address of the GitHub repository. Blank if there is none.
- `links.vscode`: `.` to open the project folder in VS Code, a subfolder path
  such as `R/Analysis1`, or the name of a `.code-workspace` file. Blank means
  the project is not a VS Code project.

Links come from Rich. Do not guess one. If he does not have a link at hand,
leave it blank and tell him he can fill it in later by running this skill
again.

### 5. Build the file

Use this layout and key order. Keep every key, even when its value is blank.

```yaml
name: "IMPACT"
aliases: ["PARC", "IMPACT trial"]
summary: "Analyses for the IMPACT trial of a delirium prevention program."
parent:
session_logs:
  - RULES_AND_LOGS/SESSION_LOGS.md
links:
  claude: https://claude.ai/project/<id>
  chatgpt:
  github:
  vscode: .
```

The index reads this file with a small reader, not a full YAML parser. These
rules keep the file readable to it:

- One `key: value` per line. Top-level keys start at the left margin.
- Only `links` has keys nested under it, each indented two spaces.
- A blank value is nothing after the colon. Do not write `null`, `""`, or `~`
  for a blank link or parent.
- `aliases` uses the one-line list form. `session_logs` uses the `  - item`
  form. Never mix the two forms within one key.
- A `#` after a space starts a comment. A value that holds ` #` must be in
  double quotes.
- Double-quoted values follow JSON rules: write a backslash as `\\`.
- If a project has no session logs, write `session_logs:` with nothing under
  it.
- When a file Rich already has holds extra keys or comments, keep them
  unchanged.

### 6. Show the file, then write it

Show Rich the whole file in a code block and ask: "Write this to
`<path>/project.yml`?" Write nothing before he says yes.

On yes:

- If `project.yml` already exists, copy it first to `project.yml.bak`, or to
  `project.yml.bak.<YYYYMMDD-HHMMSS>` if a `.bak` exists.
- Write the new file.
- Read it back and confirm it matches what he approved.
- If you can run a shell on his Mac, check the file with the index's own
  reader, and show him the result:

  ```
  /usr/bin/python3 -B -c 'import sys,os; sys.path.insert(0, os.path.expanduser("~/Library/CloudStorage/Dropbox/Work/_AgentKit/project_index")); import project_index as p; print(p.read_simple_yaml(open("project.yml").read()))'
  ```

  Run it in the project folder. Every key should appear with the value he
  approved, blank values as `None`, and `links` as a dictionary. If the output
  differs, fix the file and check again.

If you cannot write files, give him the text and the path to save it to.

### 7. Finish

Tell Rich to run `project_index.sh`. After that, the project appears in the
first table of the Project manifests note in Obsidian, with the fields he
filled in.
