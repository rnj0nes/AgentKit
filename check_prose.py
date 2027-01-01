#!/usr/bin/env python3
"""
check_prose.py

List sentences that may break the writing standard, with line numbers.

Usage:
    check_prose.py FILE [FILE ...]          manuscripts, grants, and other prose
    check_prose.py --docs FILE [FILE ...]   READMEs, handbooks, and instructions

Every run looks for:
    contrast    a sentence that denies one thing and then asserts another
                (Part 5.10 of academic-writing-style.md)
    word        a word from the list in Part 5.8
    em dash     an em dash
    announce    a statement that something matters or is important, where the
                sentence could say what it does (Part 5.19)

--docs also looks for:
    length      a sentence over 25 words (Part 16)

The script reads .md, .qmd, and other plain text. It skips code, tables, YAML
headers, HTML comments, and headings. It changes nothing.

A listed sentence is a suspect. A person or an agent decides whether to change
it. An empty list does not show that the prose is good.
"""

import re
import sys

MAX_WORDS = 25

# Words from Part 5.8 that are rarely correct in this work. Words with common
# technical meanings, such as "key" and "highlight", are left out.
WORDS = (
    r"additionally|align(?:s|ed|ing)? with|bolster(?:s|ed|ing)?|crucial(?:ly)?|"
    r"delv(?:e|es|ed|ing)|garner(?:s|ed|ing)?|interplay|intrica(?:te|cy|cies)|"
    r"meticulous(?:ly)?|pivotal|robust(?:ly)?|showcas(?:e|es|ed|ing)|tapestry|"
    r"testament|underscor(?:e|es|ed|ing)|vibrant"
)

NEG = r"(?:(?:is|are|was|were|do|does|did|has|have|can|will) not|(?:is|are|was|were|do|does|did)n't)"

CONTRAST = [
    re.compile(r"\bnot (?:only|just|simply|merely)\b", re.I),
    re.compile(NEG + r"\b.*?,? but (?!not\b)", re.I),
    re.compile(r"\bnot (?:because|that|about|from|in|by|to|a|an|the)\b[^.;]*, but\b", re.I),
]
# A denial, then a new sentence that asserts the replacement.
DENIAL = re.compile(r"^(?:it|this|that|these|those|they|the [\w' -]{1,40}?) " + NEG + r"\b", re.I)
REPLY = re.compile(r"^(?:(?:it|this|that|these|those|they) (?:is|are|was|were)\b(?! not)|rather,|instead,)", re.I)

ANNOUNCE = re.compile(
    r"(?<!these )(?<!those )(?<!it )\bmatters\b(?! of\b)|"
    r"\bmatter (?:most|more|little|because|here|in|for|when|if)\b|"
    r"\b(?:is|are) (?:important|essential|critical|vital|key) (?:because|to note|to remember|that)\b|"
    r"\b(?:is|are) (?:important|essential|critical|vital|key), (?:because|since)\b", re.I)


def blocks(text):
    """Yield (first line number, joined text) for each run of prose."""
    lines = text.split("\n")
    buf, start = [], 0
    fence = comment = False
    yaml = bool(lines) and lines[0].strip() == "---"
    for n, line in enumerate(lines, 1):
        s = line.strip()
        skip = False
        if yaml:
            skip = True
            if n > 1 and s in ("---", "..."):
                yaml = False
        elif fence:
            skip = True
            if s.startswith(("```", "~~~")):
                fence = False
        elif s.startswith(("```", "~~~")):
            fence = skip = True
        elif comment or s.startswith("<!--"):
            skip = True
            comment = "-->" not in s
        elif not s or s.startswith(("#", "|", ":::")):
            skip = True
        item = re.match(r"(?:[-*+]|\d+[.)])\s+", s)
        if (skip or item) and buf:
            yield start, buf
            buf = []
        if skip:
            continue
        if not buf:
            start = n
        buf.append((n, s[item.end():] if item else s))
    if buf:
        yield start, buf


def clean(s):
    s = re.sub(r"`[^`]*`", "CODE", s)
    s = re.sub(r"!?\[([^\]]*)\]\([^)]*\)", r"\1", s)
    return s.replace("**", "")


def sentences(buf):
    """Return (line number, sentence) pairs for one block."""
    joined, starts = "", []
    for n, s in buf:
        starts.append((len(joined), n))
        joined += s + " "
    out, pos = [], 0
    ends = [m.end() for m in re.finditer(r"[.?!][\"')*]*\s+(?=[\"'(*`\[]*[A-Z`])", joined)]
    for end in ends + [len(joined)]:
        raw = joined[pos:end]
        if raw.strip():
            line = [n for p, n in starts if p <= pos][-1]
            out.append((line, clean(raw).strip()))
        pos = end
    return out


def check(path, docs):
    with open(path, encoding="utf-8") as f:
        text = f.read()
    found = []
    for _, buf in blocks(text):
        prev = None
        for line, s in sentences(buf):
            if any(p.search(s) for p in CONTRAST):
                found.append((line, "contrast", s))
            elif prev and DENIAL.match(prev[1]) and REPLY.match(s):
                found.append((prev[0], "contrast", prev[1] + " " + s))
            if ANNOUNCE.search(s):
                found.append((line, "announce", s))
            for w in re.findall(r"\b(?:" + WORDS + r")\b", s, re.I):
                found.append((line, "word: " + w, s))
            if "\u2014" in s:
                found.append((line, "em dash", s))
            count = len(s.split())
            if docs and count > MAX_WORDS:
                found.append((line, "length: %d words" % count, s))
            prev = (line, s)
    for line, kind, s in found:
        print("%s:%d  [%s]\n    %s" % (path, line, kind, s))
    print("%s: %d to review\n" % (path, len(found)))


def main():
    args = sys.argv[1:]
    docs = "--docs" in args
    files = [a for a in args if a != "--docs"]
    unknown = [a for a in files if a.startswith("-")]
    if not files or unknown:
        print(__doc__.strip())
        sys.exit(0 if args in (["-h"], ["--help"]) else 2)
    for path in files:
        check(path, docs)


if __name__ == "__main__":
    main()
