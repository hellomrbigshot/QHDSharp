"""Check the repository offline. Requires Python 3 and macOS plutil."""

import argparse
from collections import Counter
import json
import os
from pathlib import Path
import plistlib
import re
import subprocess
import sys
from urllib.parse import unquote, urlsplit


def check_links():
    # Index exact spelling even on a case-insensitive Mac volume.
    paths = set()
    for root, dirs, files in os.walk("."):
        dirs[:] = [d for d in dirs if d != "build" and (not d.startswith(".") or d == ".github")]
        paths.add(Path(root))
        paths.update(Path(root, name) for name in files)

    # The docs use ATX headings, inline Markdown links and HTML images.
    anchors = {}
    links = []
    for doc in sorted(p for p in paths if p.suffix == ".md"):
        ids = anchors[doc] = set()
        fence = None
        for number, line in enumerate(doc.read_text(encoding="utf-8").splitlines(), 1):
            marker = line.lstrip()[:3]
            if marker in ("```", "~~~") and (not fence or marker == fence):
                fence = None if fence else marker
                continue
            if fence:
                continue
            heading = re.match(r"^#{1,6}\s+(.+)", line)
            if heading:
                title = re.sub(r"\[([^]]+)\]\([^)]+\)", r"\1", heading[1])
                slug = re.sub(r"[^\w -]", "", title.strip().lower()).replace(" ", "-")
                anchor = slug
                index = 0
                while anchor in ids:
                    index += 1
                    anchor = f"{slug}-{index}"
                ids.add(anchor)
            line = re.sub(r"`[^`]*`", "", line)
            ids.update(re.findall(r"""<a\s+(?:id|name)=["']([^"']+)["']""", line))
            for url in re.findall(r"""(?:\]\(<?|(?:src|href)=["'])([^\s"')>]+)""", line):
                parsed = urlsplit(url)
                if not parsed.scheme and not parsed.netloc:
                    links.append((doc, number, url, parsed))

    for doc, number, url, parsed in links:
        path = unquote(parsed.path)
        target = Path(os.path.normpath(doc.parent / path)) if path else doc
        if target not in paths:
            yield f"{doc}:{number}: missing local target or incorrect case: {url}"
        elif parsed.fragment and target in anchors and unquote(parsed.fragment) not in anchors[target]:
            yield f"{doc}:{number}: missing heading: {url}"


def check_diagnostics():
    # Bracketed reason labels are the bridge between Inspect and the two guides.
    source = Path("Scripts/Inspect.m").read_text(encoding="utf-8")
    reasons = set(re.findall(r'(?<=[ "])(\[[a-z][a-z0-9-]*\]) ', source))
    for path in (Path("docs/Guide.md"), Path("docs/Guide.zh-CN.md")):
        guide = path.read_text(encoding="utf-8")
        documented = set(re.findall(r"`(\[[a-z][a-z0-9-]*\])`", guide))
        for code in sorted(reasons - documented):
            yield f"{path}: missing diagnosis for {code}"
        for code in sorted(documented - reasons):
            yield f"{path}: unknown diagnostic code {code}"


def check_table(table, keys):
    # Ordered arguments at stringWithFormat: call sites in main.m.
    formats = {"active": ["%@", "%d", "%d"], "displayName": ["%lu", "%@", "%d", "%d"]}
    result = subprocess.run(["plutil", "-convert", "json", "-o", "-", table], capture_output=True)
    if result.returncode:
        yield f"{table}: invalid strings file, run plutil -lint {table}"
        return
    strings = json.loads(result.stdout)
    # plutil silently collapses repeated keys.
    names = re.findall(r'^\s*"([^"]+)"\s*=', table.read_text(encoding="utf-8"), re.M)
    for key, count in Counter(names).items():
        if count > 1:
            yield f"{table}: duplicate translation for {key}"
    for key in sorted(keys - strings.keys()):
        yield f"{table}: missing translation for {key}"
    for key in sorted(strings.keys() - keys):
        yield f"{table}: unused translation for {key}"
    for key, value in strings.items():
        if not isinstance(value, str) or not value.strip():
            yield f"{table}: empty or invalid translation for {key}"
            continue
        expected = formats.get(key, [])
        pattern = r"%(?:lu|.|$)" if expected else r"%(?:lu|[a-zA-Z@])"
        tokens = re.findall(pattern, value.replace("%%", ""))
        if tokens != expected:
            yield f"{table}: {key} expects {expected}, found {tokens}"


def check_resources(app):
    resources = Path("Resources")
    plist = resources / "Info.plist"
    info = plistlib.loads(plist.read_bytes())
    for field in ("CFBundleDevelopmentRegion", "CFBundleExecutable", "CFBundleIconFile",
                  "CFBundleIdentifier", "CFBundleVersion", "LSMinimumSystemVersion"):
        if not isinstance(info.get(field), str) or not info[field].strip():
            yield f"{plist}: missing or empty {field}"
            return
    if info.get("CFBundlePackageType") != "APPL" or info.get("LSUIElement") is not True:
        yield f"{plist}: expected a menu bar application"
    if not re.fullmatch(r"\d+\.\d+\.\d+", str(info.get("CFBundleShortVersionString", ""))):
        yield f"{plist}: Scripts/dmg.sh requires a major.minor.patch version"

    # Match literal Tr(@"key") calls.
    keys = set()
    for source in Path("Sources").glob("*.[mh]"):
        keys.update(re.findall(r'\bTr\(\s*@"([^"]+)"', source.read_text(encoding="utf-8")))
    locales = {folder.stem for folder in resources.glob("*.lproj")}
    for locale in sorted({"en", "zh-Hans", info["CFBundleDevelopmentRegion"]} - locales):
        yield f"{plist}: missing {locale}.lproj"
    copies = {plist: Path("Info.plist")}
    for locale in sorted(locales):
        table = resources / f"{locale}.lproj" / "Localizable.strings"
        if not table.is_file():
            yield f"{table}: missing translation table"
            continue
        copies[table] = table
        yield from check_table(table, keys)

    if app:
        contents = app / "Contents"
        binary = contents / "MacOS" / info["CFBundleExecutable"]
        icon = contents / "Resources" / info["CFBundleIconFile"]
        if not binary.is_file() or not os.access(binary, os.X_OK):
            yield f"{plist}: missing executable at {binary}"
        if not icon.is_file() or not icon.stat().st_size:
            yield f"{plist}: missing or empty icon at {icon}"
        for notice in (Path("LICENSE"), Path("docs/m1ddc-LICENSE.txt")):
            copies[notice] = Path("Resources") / notice.name
        for source, relative in copies.items():
            bundled = contents / relative
            if not source.is_file() or not bundled.is_file() or bundled.read_bytes() != source.read_bytes():
                yield f"{bundled}: missing or differs from {source}"


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--app", type=Path, help="also verify the built .app bundle")
    args = parser.parse_args()
    app = args.app.resolve() if args.app else None
    os.chdir(Path(__file__).resolve().parents[1])
    try:
        errors = [*check_links(), *check_diagnostics(), *check_resources(app)]
    except (OSError, ValueError, plistlib.InvalidFileException) as exc:
        sys.exit(f"Repository check failed: {exc}")
    if errors:
        sys.exit("\n".join(errors))
    print("Local links, headings, diagnostic codes and translations passed.")
    if app:
        print("Bundle resources passed.")
