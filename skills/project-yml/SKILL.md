---
name: project-yml
description: Walk the user through creating or filling in an AgentKit project's project.yml. Use when the user asks to make, write, check, update, or fill in a project.yml, or to describe a project for a project index.
---

# project-yml

A `project.yml` file sits at the root of a project. It gives the project's name,
its other names, and the project that encloses it. It also says where the session
logs are and where AI work on the project lives. The file is optional. It helps a
person, an agent, or a program that lists projects. AgentKit does not include
such a program. Your job is to ask the user for each field, explain each one as
you go, and write a file in the correct form.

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

Start from the folder this session is working in. Ask the user to confirm it: "Is
`<path>` the project folder?" A project folder is the one that holds
`AGENTS.md`, `RULES_AND_LOGS/`, or the main session log. If the session is in
`RULES_AND_LOGS/` or `REFERENCES/`, the project folder is the one above it.

If you have no access to the user's files, as in a claude.ai chat with no folder
connected, ask for the folder path. Say that you will give the file as text to
paste, and skip the steps that need a folder listing.

### 2. Choose the mode

If the folder has no `project.yml`, you are creating one. If it has one, read
it. You are filling it in. Tell the user which fields are blank, and ask about
those first. Then ask whether to change any field that has a value.

### 3. Prepare proposed values

Work these out before you ask, so each question comes with a proposal:

- `name`: the folder name.
- `session_logs`: files named `SESSION_LOGS.md`, `session_logs.md`,
  `session_log.md`, `sessions_log.md`, `session.log`, or
  `SESSION_LOGS_<TOOL>.md`, in the project folder, `RULES_AND_LOGS/`, or
  `REFERENCES/`. Skip names with `pre` set off by dashes or underscores, such
  as `SESSION_LOGS_pre-migration.md`, which are old copies. Put
  `RULES_AND_LOGS/SESSION_LOGS.md` first when it exists.
- `parent`: walk up from the folder above the project, and stop at the user's
  home folder. If you cannot read a folder on the way, stop there. The first folder that holds a
  `project.yml` is the enclosing project. Propose the relative path to it, such
  as `../..`. If none is found, propose blank.
- `links.vscode`: if this session runs in VS Code, propose `.` when the open
  folder is the project folder, or the path from the project folder to the open
  folder when it is a subfolder. If a `.code-workspace` file sits in the project
  folder, mention it as an option. Outside VS Code, propose blank.

### 4. Ask one field at a time

Ask in this order: name, aliases, summary, parent, session_logs, claude,
chatgpt, github, vscode. For each one, give the proposed value, one sentence on
what the field is for, and the rule that applies. The user can accept the
proposal, type a new value, or say "blank". Do not move on without an answer.

- `name`: the name of the project. Written in double quotes.
  It cannot hold a double quote or a backslash.
- `aliases`: other names for the project, such as nicknames, grant numbers, or
  the name of the Claude or Codex project. A search can then find the project by
  any of them. Written as one list on one line:
  `["verbal aggression", "bifactor example"]`. Put each alias in double
  quotes. An empty list is `[]`.
- `summary`: one line saying what the project is. Written in double quotes, on
  one line. Use single quotes inside it, never double quotes.
- `parent`: the path from this project's folder to an enclosing project's
  folder, such as `../..`, or blank. It is a path, not a label.
- `session_logs`: the session log files, as paths relative to the project
  folder, one per line, each line starting with two spaces, a dash, and a
  space. The main log comes first, because it is the one agents write to.
- `links.claude`: the address of the Claude project, in the form
  `https://claude.ai/project/<id>`. Blank if there is none.
- `links.chatgpt`: the address of the ChatGPT project, in the form
  `https://chatgpt.com/g/g-p-<id>/project`. Blank if there is none.
- `links.github`: the address of the GitHub repository. Blank if there is none.
- `links.vscode`: `.` to open the project folder in VS Code, a subfolder path
  such as `R/Analysis1`, or the name of a `.code-workspace` file. Blank means
  the project is not a VS Code project.

Links come from the user. Do not guess one. If the user does not have a link at
hand, leave it blank. Say that running this skill again can fill it in later.

### 5. Build the file

Use this layout and key order. Keep every key, even when its value is blank.

```yaml
name: "VerbAgg"
aliases: ["verbal aggression", "bifactor example"]
summary: "A bifactor model of 24 verbal aggression items."
parent:
session_logs:
  - RULES_AND_LOGS/SESSION_LOGS.md
links:
  claude: https://claude.ai/project/<id>
  chatgpt:
  github:
  vscode: .
```

These rules keep the file in a simple form of YAML, so that even a small program
can read it:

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
- When the existing file holds extra keys or comments, keep them
  unchanged.

### 6. Show the file, then write it

Show the user the whole file in a code block and ask: "Write this to
`<path>/project.yml`?" Write nothing before the user says yes.

On yes:

- If `project.yml` already exists, copy it first to `project.yml.bak`, or to
  `project.yml.bak.<YYYYMMDD-HHMMSS>` if a `.bak` exists.
- Write the new file.
- Read it back and confirm that it matches what the user approved. Check it
  against each rule in step 5.

If you cannot write files, give the user the text and the path to save it to.

### 7. Finish

Tell the user where the file is and which fields are still blank.
