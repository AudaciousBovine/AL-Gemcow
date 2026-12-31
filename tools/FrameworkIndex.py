"""
Framework Index
Makes the page that lists everything in Matrix's Framework, so we check for an existing piece before making a new one.
It only reads the notes at the top of each file, or the comment above a function if those don't say. So the words stay
in one place, and fixing a line on the page means fixing it in the code, then running this again.

    python FrameworkIndex.py <Framework folder> <page to write>

A file that isn't in GROUPS still gets on the page, under Not sorted yet.
"""

import re
import sys
from pathlib import Path

GROUPS = {
    "Mouse and keys": "Presses RightClick MouseOn Actions ActionKeys QuestionKeys GameKeys Keys KeySlots KeyUses "
        "KeyGroups SharedKeys ExtraKeyRows BlockWhileHeld SilenceKey EscapeGuard Hold Dragging ScrollAnywhere",
    "Screens, windows and questions": "OwnScreen OwnWindow OwnQuestion QuestionKind NameWindow NotesWindow Panel "
        "OverGame Curtain SettingsScreen SettingsLayout LanguageBar TopBar PopUp Notice GameNotice Freeze",
    "Buttons, lists and other parts": "Style Pieces Place OwnButton ButtonLook ReturnButton OwnDropdown OwnSwitch "
        "OwnSlider OwnTextBox TypeInPlace OwnKeyBox OwnKeyPair OwnScroll TabList SettingRow OwnTooltip TooltipBox",
    "Words, keycaps and pictures": "Localization Words OneLine ScrollWords Keycap Cap KeyHint Icons ModIcons Picture "
        "Images",
    "Fades, movement and waiting": "Fade FadeShow FadeSwap Slide Soon WhenGone WhenSharp",
    "The game: what's going on, and finding things": "State/State State/Places State/Menus State/Watch ByName Found "
        "Follow KeepFollowing GameClick Press GameSettings HeldTool Conversation OreCard KeptOres CurrentSave",
    "Files, settings and mods": "Files Json ModsFolder OpenFolder OurSettings Startup",
    "Frames, for Bezel": "Frames Looks Frames/Styles Frames/Label Frames/Colours Frames/LiningUp Frames/Preview",
}
LONGEST = 300  # letters in one line of the page

CALL = re.compile(r"(?<!\")\b[A-Za-z]\w*[.:][A-Za-z]\w*(?:\([^()]*\))?|\b[A-Z]\w+\([^()]*\)")
SENTENCE = re.compile(r"(?<=[.])\s+(?=[A-Z]|[a-z]+[.:][A-Z])")


def notes_of(code):
    """The note at the top, as its blocks. A bullet and a line that starts with a call are blocks of their own."""
    found = re.match(r"\s*--\[\[\n(.*?)\]\]", code, re.S)
    if not found:
        return None
    blocks, is_new = [], True
    for line in found.group(1).split("\n")[1:]:  # the first is its name
        words = line.strip()
        starts = words.startswith("- ") or re.match(r"[A-Z]\w+(\.\w+)?\(", words)
        if not words:
            is_new = True
        elif is_new or starts:
            blocks.append(words.removeprefix("- "))
            is_new = False
        else:
            blocks[-1] += " " + words
    return [re.sub(r"\s+", " ", block) for block in blocks]


def functions_of(code):
    """Each function others can use: its name, whether it's an object's, what it takes, and the comment above it."""
    module = re.findall(r"^return (\w+)\s*$", code, re.M)
    lines, found = code.split("\n"), []
    for i, line in enumerate(lines):
        match = re.match(r"function (\w+)([.:])(\w+)\(([^)]*)\)", line)
        if not match or match.group(2) == "." and match.group(1) not in module:
            continue
        above, at = [], i - 1
        while at >= 0 and lines[at].startswith("-- "):
            above.insert(0, lines[at][3:].strip())
            at -= 1
        table, mark, name, takes = match.groups()
        found.append((table + mark + name, name, takes, " ".join(above)))
    return found


def shorten(words):
    return words if len(words) <= LONGEST else words[:LONGEST].rsplit(" ", 1)[0] + " ..."


def as_code(words):
    return CALL.sub(lambda match: match.group(0) if match.group(0).endswith((".lua", ".json")) else
        "`" + match.group(0) + "`", words)


def describe(path):
    """What it's for, its lines, the functions that its notes leave out, and whether it has notes at all."""
    code = path.read_text(encoding="utf-8").replace("\r\n", "\n")
    notes = notes_of(code)
    if notes is None:
        return "**No notes at the top.**", [], [name for name, *_ in functions_of(code)], False
    sentences = [sentence for block in notes for sentence in SENTENCE.split(block)]
    lines, told, left = [], set(), []
    functions = functions_of(code)
    for sentence in sentences:
        said = {name for _, name, *_ in functions if re.search(rf"[.:]{name}\b|\b{name}\(|^{name} (is|has) ", sentence)}
        is_itself = sentence.startswith(path.stem + "(")
        if is_itself or said - told:
            lines.append(shorten(sentence))
            told |= said
    has_told = bool(told) or bool(lines)
    for full, name, takes, comment in functions:
        if name in told:
            continue
        if has_told or not comment:
            left.append(full)
        else:
            lines.append(shorten(f"{full}({takes}): {SENTENCE.split(comment)[0]}"))
    first = sentences[0] if sentences else ""
    if len(sentences) > 1 and sentences[1].startswith("This "):  # the first is only why it's needed
        first += " " + sentences[1]
    lines = [line for line in lines if line not in first]
    return first, lines, left, True


def main(folder, page):
    folder = Path(folder)
    files = {str(path.relative_to(folder).with_suffix("")).replace("\\", "/"): path for path in folder.rglob("*.lua")}
    groups = {name: files_in.split() for name, files_in in GROUPS.items()}
    sorted_ones = {name for names in groups.values() for name in names}
    groups["Not sorted yet"] = sorted(set(files) - sorted_ones)
    gone = sorted(sorted_ones - set(files))

    short, full, gaps = [], [], []
    for group, names in groups.items():
        names = [name for name in names if name in files]
        if not names:
            continue
        short += ["", f"### {group}", ""]
        full += ["", f"## {group}"]
        for name in names:
            what, lines, left, has_notes = describe(files[name])
            short.append(f"- **{name}:** {as_code(what)}")
            full += ["", f"### {name}", as_code(what)]
            full += [f"- {as_code(line)}" for line in lines]
            if not has_notes:
                gaps.append(f"- {name}: no notes at the top")
            if left:
                gaps.append(f"- {name}: {', '.join(f'`{one}`' for one in left)}")
    top = ["# Framework Index", "",
        "Everything in Matrix's `Scripts/Framework`, by what it's for. **Check here before planning anything new, and "
        "say in the plan what's reused.**", "",
        "A script makes this page from the notes in the code, so don't change it by hand. Fix the note in the file, "
        "then run `tools/FrameworkIndex.py` again. It's run again whenever something in `Framework` is committed.", "",
        f"{len(files)} files. The short list comes first, then what each one can do.", "", "## Short list"]
    end = ["", "## Gaps", "",
        "Functions that their file's notes don't mention. Many are only for the file itself, or for one that works "
        "closely with it."]
    end += [""] + gaps if gaps else ["", "None."]
    if gone:
        end += ["", "In the script's groups, but not in the folder any more: " + ", ".join(gone) + "."]
    Path(page).write_text("\n".join(top + short + full + end) + "\n", encoding="utf-8", newline="\n")
    print(f"{len(files)} files, {len(gaps)} with gaps, not sorted: {groups['Not sorted yet']}, gone: {gone}")


if __name__ == "__main__":
    main(*sys.argv[1:3])
