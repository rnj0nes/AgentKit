#!/usr/bin/env python3
"""
scrub_reference_docs.py

Make a publishable copy of a pandoc reference document.

A reference .docx is used by pandoc for its style definitions only. The body
text is ignored at render time, but it is still in the file, and these were
built from real manuscripts. This replaces every run of visible text with
Lorem Ipsum and clears the document properties, while leaving styles.xml,
numbering.xml, settings.xml, and the theme byte-identical, because those are
the parts pandoc actually reads.

Usage:
    scrub_reference_docs.py <in.docx> <out.docx>

Paragraph and run structure is preserved, so every style still appears in the
output and still demonstrates its own formatting. Page numbers and
footers are left alone. Pictures become blank ones of the same size, equations
become "x", and picture names and descriptions are cleared. Only PNG pictures
can be blanked. The script names any other kind, so you can remove it by hand.

The script stops if a part it wrote cannot be read as XML.
"""

import re
import struct
import sys
import xml.dom.minidom
import zipfile
import zlib

LOREM = (
    "lorem ipsum dolor sit amet consectetur adipiscing elit sed do eiusmod "
    "tempor incididunt ut labore et dolore magna aliqua ut enim ad minim "
    "veniam quis nostrud exercitation ullamco laboris nisi ut aliquip ex ea "
    "commodo consequat duis aute irure dolor in reprehenderit in voluptate "
    "velit esse cillum dolore eu fugiat nulla pariatur excepteur sint "
    "occaecat cupidatat non proident sunt in culpa qui officia deserunt "
    "mollit anim id est laborum"
).split()

# Parts pandoc reads for formatting. Never modified.
PRESERVE = {
    "word/styles.xml",
    "word/numbering.xml",
    "word/settings.xml",
    "word/fontTable.xml",
    "word/webSettings.xml",
    "word/theme/theme1.xml",
}


class Lorem:
    """Emit lorem words continuously so repeated calls do not all start at 'lorem'."""

    def __init__(self):
        self.i = 0

    def words(self, n):
        out = []
        for _ in range(max(1, n)):
            out.append(LOREM[self.i % len(LOREM)])
            self.i += 1
        return " ".join(out)

    def like(self, original):
        """Lorem text roughly matching the shape of the original run."""
        s = original.strip()
        if not s:
            return original
        if s.isdigit() or len(s) <= 2:
            return original  # page numbers, single characters, list markers
        n = max(1, len(s.split()))
        text = self.words(n)
        if s[0].isupper():
            text = text[0].upper() + text[1:]
        if s.endswith("."):
            text += "."
        return text


def scrub_document_xml(xml, lorem):
    """Replace visible text and the identifiers that carry real names.

    Four passes, because text is not the only place content hides:

    1. <w:t> run content. Entities such as &gt; are decoded before
       measuring. A very short run is kept as it was, so the result is escaped
       again; otherwise a run holding only "<-" breaks the file. An
       earlier version skipped any run containing an entity, which silently
       left whole sentences in place.
    2. Bookmark names and the hyperlink anchors that point at them. Citation
       cross-references appear here as keys like ref-Cohen1988. Both sides are
       renamed through one mapping so the links still resolve.
    3. Field instruction text, which can carry file paths and citation keys.
    4. Equations, and the names and descriptions of pictures.
    """
    # 1. run text
    def repl_text(m):
        open_tag, body, close = m.group(1), m.group(2), m.group(3)
        plain = (body.replace("&amp;", "&").replace("&lt;", "<")
                     .replace("&gt;", ">").replace("&quot;", '"')
                     .replace("&apos;", "'"))
        new = (lorem.like(plain).replace("&", "&amp;").replace("<", "&lt;")
                                .replace(">", "&gt;"))
        return open_tag + new + close

    xml = re.sub(r"(<w:t(?:\s[^>]*)?>)([^<]*)(</w:t>)", repl_text, xml)

    # 2. bookmark names and hyperlink anchors, renamed consistently
    names = set(re.findall(r'<w:bookmarkStart[^>]*w:name="([^"]+)"', xml))
    names |= set(re.findall(r'<w:hyperlink[^>]*w:anchor="([^"]+)"', xml))
    mapping = {}
    for i, n in enumerate(sorted(names), start=1):
        # _GoBack and _Toc entries are Word's own and carry nothing.
        mapping[n] = n if n.startswith("_") else "bm%d" % i
    for old, new in mapping.items():
        if old == new:
            continue
        xml = xml.replace('w:name="%s"' % old, 'w:name="%s"' % new)
        xml = xml.replace('w:anchor="%s"' % old, 'w:anchor="%s"' % new)

    # 3. field instruction text
    xml = re.sub(
        r"(<w:instrText(?:\s[^>]*)?>)([^<]*)(</w:instrText>)",
        lambda m: m.group(1) + " PAGE " + m.group(3),
        xml,
    )

    # 4. equations, then picture names and descriptions
    xml = re.sub(r"(<m:t(?:\s[^>]*)?>)[^<]+(</m:t>)", r"\1x\2", xml)

    def clear_picture(m):
        tag = re.sub(r'\s(?:descr|title)="[^"]*"', "", m.group(0))
        return re.sub(r'\sname="[^"]*"', ' name="Picture"', tag)

    return re.sub(r"<(?:wp:docPr|pic:cNvPr)\b[^>]*>", clear_picture, xml)


def blank_png(data):
    """A plain gray PNG with the width and height of the original."""
    width, height = struct.unpack(">II", data[16:24])

    def chunk(kind, body):
        return (struct.pack(">I", len(body)) + kind + body
                + struct.pack(">I", zlib.crc32(kind + body)))

    rows = (b"\0" + b"\xe6" * width) * height
    return (b"\x89PNG\r\n\x1a\n"
            + chunk(b"IHDR", struct.pack(">IIBBBBB", width, height, 8, 0, 0, 0, 0))
            + chunk(b"IDAT", zlib.compress(rows))
            + chunk(b"IEND", b""))


def scrub_core(xml, label):
    xml = re.sub(r"(<dc:title>)[^<]*(</dc:title>)", r"\g<1>" + label + r"\g<2>", xml)
    for tag in ("dc:creator", "cp:lastModifiedBy", "dc:subject", "cp:keywords",
                "dc:description", "cp:category"):
        xml = re.sub(r"(<%s>)[^<]*(</%s>)" % (tag, tag), r"\1\2", xml)
    return xml


def scrub_app(xml):
    for tag in ("Company", "Manager", "Title", "Subject", "Author"):
        xml = re.sub(r"(<%s>)[^<]*(</%s>)" % (tag, tag), r"\1\2", xml)
    # TitlesOfParts carries the document title as a vector entry.
    xml = re.sub(
        r"(<TitlesOfParts>).*?(</TitlesOfParts>)",
        r"\1\2",
        xml,
        flags=re.S,
    )
    return xml


def scrub_custom(xml):
    return re.sub(r"(<vt:lpwstr>)[^<]+(</vt:lpwstr>)", r"\1\2", xml)


def scrub_rels(xml):
    """Replace external link targets.

    Relationships with TargetMode="External" hold every URL the document linked
    to, which for an academic manuscript is the DOI of every work it cited.
    Internal relationships point at parts of the package and must survive.
    """
    return re.sub(
        r'(<Relationship\b[^>]*?)Target="[^"]*"([^>]*TargetMode="External")',
        r'\1Target="https://example.org/"\2',
        xml,
    )


def main():
    if len(sys.argv) != 3:
        print(__doc__)
        return 2
    src, dst = sys.argv[1], sys.argv[2]
    label = "Pandoc reference document"
    lorem = Lorem()
    kept = []

    zin = zipfile.ZipFile(src)
    with zipfile.ZipFile(dst, "w", zipfile.ZIP_DEFLATED) as zout:
        for item in zin.infolist():
            data = zin.read(item.filename)
            name = item.filename

            if name in PRESERVE:
                pass
            elif name == "word/document.xml" or re.match(
                r"word/(header|footnotes|endnotes|comments)\d*\.xml$", name
            ):
                data = scrub_document_xml(data.decode("utf8"), lorem).encode("utf8")
            elif name == "docProps/core.xml":
                data = scrub_core(data.decode("utf8"), label).encode("utf8")
            elif name == "docProps/app.xml":
                data = scrub_app(data.decode("utf8")).encode("utf8")
            elif name == "docProps/custom.xml":
                data = scrub_custom(data.decode("utf8")).encode("utf8")
            elif name.endswith(".rels"):
                data = scrub_rels(data.decode("utf8")).encode("utf8")

            elif name.startswith("word/media/"):
                if data.startswith(b"\x89PNG\r\n\x1a\n"):
                    data = blank_png(data)
                else:
                    kept.append(name)

            if name.endswith((".xml", ".rels")):
                xml.dom.minidom.parseString(data)

            zout.writestr(item, data)
    zin.close()
    if kept:
        print("Not blanked, so check before sharing: " + ", ".join(kept))
    return 0


if __name__ == "__main__":
    sys.exit(main())
