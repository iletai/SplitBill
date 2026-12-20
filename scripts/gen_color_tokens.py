#!/usr/bin/env python3
"""Writes the design tokens (docs/design/style/tokens.css) as asset-catalog colour sets.
The catalog is the only place raw hex values live; Swift reads them via generated symbols (Color(.canvas))."""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CATALOGS = [ROOT / "App/Resources/Assets.xcassets", ROOT / "Widgets/Assets.xcassets"]

def rgba(hexval, alpha=1.0):
    h = hexval.lstrip("#")
    r, g, b = (int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))
    return {"color-space": "srgb", "components": {"red": f"{r:.4f}", "green": f"{g:.4f}", "blue": f"{b:.4f}", "alpha": f"{alpha:.2f}"}}

# name: (light, dark) as hex or (hex, alpha)
TOKENS = {
    # 2026-12 redesign: quiet neutral ground, one green accent, money colours that pass 4.5:1 in both modes.
    "Canvas": ("#F5F6F8", "#0B0F14"), "CanvasElevated": ("#FFFFFF", "#151B23"),
    "Surface": ("#FFFFFF", "#151B23"), "SurfaceWarm": ("#E8F5EF", "#12382C"),
    "Ink": ("#101828", "#F2F4F7"), "InkSecondary": ("#475467", "#C3C9D3"), "InkMeta": ("#5B6474", "#98A2B3"),
    "Lantern": ("#0E7C5A", "#32D583"), "LanternInk": ("#0E7C5A", "#32D583"), "LanternOn": ("#FFFFFF", "#05231A"),
    "Lantern0": ("#12A273", "#2BC07E"), "Lantern1": ("#0E7C5A", "#16956A"), "Lantern2": ("#095C43", "#0E7C5A"),
    "Owe": ("#B42318", "#F97066"), "Owed": ("#0E7C5A", "#32D583"),
    "Warn": ("#B54708", "#FDB022"), "WarnFill": ("#FFFAEB", "#3A2A12"),
    "Sky": ("#2563EB", "#84ADFF"), "Plum": ("#6941C6", "#B692F6"),
    "Person1": ("#D1FADF", "#D1FADF"), "Person2": ("#D1E9FF", "#D1E9FF"), "Person3": ("#FCE7F6", "#FCE7F6"),
    "Person4": ("#FEF0C7", "#FEF0C7"), "Person5": ("#EBE9FE", "#EBE9FE"), "Person6": ("#FEE4E2", "#FEE4E2"),
    "PersonInk": ("#101828", "#101828"),
    "GlowTop": ("#F5F6F8", "#0B0F14"),
    "ReceiptPaper": ("#FFFDF7", "#F4F1EA"), "ReceiptInk": ("#2A2A2A", "#2A2A2A"),
    "Fill1": (("#101828", 0.05), ("#F2F4F7", 0.07)), "Fill2": (("#101828", 0.09), ("#F2F4F7", 0.12)),
    "Border": (("#101828", 0.14), ("#F2F4F7", 0.16)), "BorderSoft": (("#101828", 0.08), ("#F2F4F7", 0.09)),
    "Scrim": (("#101828", 0.45), ("#000000", 0.55)),
    "AccentColor": ("#0E7C5A", "#32D583"),
}

def spec(value):
    return rgba(*value) if isinstance(value, tuple) else rgba(value)

for catalog, (name, (light, dark)) in ((c, t) for c in CATALOGS for t in TOKENS.items()):
    catalog.mkdir(exist_ok=True)
    (catalog / "Contents.json").write_text(json.dumps({"info": {"author": "xcode", "version": 1}}))
    folder = catalog / f"{name}.colorset"
    folder.mkdir(exist_ok=True)
    colors = [
        {"idiom": "universal", "color": spec(light)},
        {"idiom": "universal", "appearances": [{"appearance": "luminosity", "value": "dark"}], "color": spec(dark)},
    ]
    (folder / "Contents.json").write_text(json.dumps({"colors": colors, "info": {"author": "xcode", "version": 1}}, indent=2))
print(f"{len(TOKENS)} colour sets written to {len(CATALOGS)} catalogs")
