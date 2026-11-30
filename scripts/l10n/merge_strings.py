#!/usr/bin/env python3
"""Merges docs/design/strings.md (en | vi, keys from the design handoff) and scripts/l10n/extra.tsv into
App/Resources/Localizable.xcstrings. Keys whose value has %@/%lld become "<key> %@" (the Swift interpolation key).
Existing catalog entries are kept unless the same key is redefined here."""
import json, re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent
CATALOG = ROOT / "App/Resources/Localizable.xcstrings"
FAKE = ("(demo)", "splitbill.app")

def placeholders(text):
    return re.findall(r"%@|%lld", text)

def entry_key(key, en):
    ph = placeholders(en)
    return f"{key} {' '.join(ph)}" if ph and " " not in key else key

def parse_design():
    text = (ROOT / "docs/design/strings.md").read_text().split("## Additions proposed")[0]
    out = {}
    for line in text.splitlines():
        if line.startswith(("#", "Key =", "DEMO", "Frames", "Prices")) or "|" not in line:
            continue
        for part in line.split(" · "):
            m = re.match(r"^(\S+) (.+?) \| (.+)$", part.strip())
            if m and "." in m.group(1) and not any(f in part for f in FAKE):
                out[entry_key(m.group(1), m.group(2))] = (m.group(2).strip(), m.group(3).strip())
    return out

def parse_extra():
    out = {}
    path = ROOT / "scripts/l10n/extra.tsv"
    for line in path.read_text().splitlines():
        if line.strip():
            key, en, vi = line.split("\t")
            out[key] = (en, vi)
    return out

catalog = json.loads(CATALOG.read_text())
strings = catalog["strings"]
added = 0
for key, (en, vi) in {**parse_design(), **parse_extra()}.items():
    strings[key] = {"localizations": {
        "en": {"stringUnit": {"state": "translated", "value": en}},
        "vi": {"stringUnit": {"state": "translated", "value": vi}}}}
    added += 1
CATALOG.write_text(json.dumps(catalog, ensure_ascii=False, indent=2, sort_keys=True) + "\n")
print(f"{added} keys merged, {len(strings)} total")

# Widget extension catalog: only the widget.* keys.
widget = {k: v for k, v in strings.items() if k.startswith("widget.")}
WIDGET_CATALOG = ROOT / "Widgets/Localizable.xcstrings"
WIDGET_CATALOG.write_text(json.dumps({"sourceLanguage": "vi", "version": "1.0", "strings": widget}, ensure_ascii=False, indent=2, sort_keys=True) + "\n")
print(f"{len(widget)} widget keys")
