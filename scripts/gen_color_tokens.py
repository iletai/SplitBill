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
    "Canvas": ("#FFF6E9", "#120E24"), "CanvasElevated": ("#FFFFFF", "#241C42"),
    "Surface": ("#FFFFFF", "#1C1636"), "SurfaceWarm": ("#FFE7C2", "#2E2350"),
    "Ink": ("#2A1A12", "#FFF4E2"), "InkSecondary": ("#6B5446", "#C9BBD9"), "InkMeta": ("#7A6457", "#8E80A8"),
    "Lantern": ("#FFB547", "#FFB547"), "LanternInk": ("#A34B06", "#FFB547"), "LanternOn": ("#2A1A12", "#1A0F05"),
    "Lantern0": ("#FFC56B", "#FFC56B"), "Lantern1": ("#FF8A3D", "#FF8A3D"), "Lantern2": ("#E8452F", "#E8452F"),
    "Owe": ("#B8301E", "#FF6B5E"), "Owed": ("#0B7356", "#3FD9A6"),
    "Sky": ("#2F7FD1", "#6FB8FF"), "Plum": ("#7B4FD6", "#B98CFF"),
    "Person1": ("#FFB547", "#FFB547"), "Person2": ("#FF6B5E", "#FF6B5E"), "Person3": ("#3FD9A6", "#3FD9A6"),
    "Person4": ("#6FB8FF", "#6FB8FF"), "Person5": ("#B98CFF", "#B98CFF"), "Person6": ("#FF8FB8", "#FF8FB8"),
    "PersonInk": ("#2A1A12", "#2A1A12"),
    "GlowTop": ("#FFE2B0", "#3A2A5E"),
    "ReceiptPaper": ("#FFFDF7", "#FFF4E2"), "ReceiptInk": ("#2A1A12", "#2A1A12"),
    "Fill1": (("#2A1A12", 0.06), ("#FFF4E2", 0.06)), "Fill2": (("#2A1A12", 0.10), ("#FFF4E2", 0.10)),
    "Border": (("#2A1A12", 0.14), ("#FFF4E2", 0.14)), "BorderSoft": (("#2A1A12", 0.08), ("#FFF4E2", 0.08)),
    "Scrim": (("#2A1A12", 0.45), ("#000000", 0.55)),
    "AccentColor": ("#A34B06", "#FFB547"),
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
