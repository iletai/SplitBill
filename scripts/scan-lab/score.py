#!/usr/bin/env python3
"""Scores scan-lab OCR results against the corpus ground truth and writes a Markdown report.

  python3 scripts/scan-lab/score.py results.jsonl report.md   (exit 1 when the pass rate drops below --min, default 0.8)
"""
import json, os, sys, unicodedata

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
BILLS = os.path.join(ROOT, "Packages/SplitBillCore/Tests/SplitBillCoreTests/Fixtures/bills")
results_path, report_path = sys.argv[1], sys.argv[2]
minimum = float(sys.argv[sys.argv.index("--min") + 1]) if "--min" in sys.argv else 0.8


def fold(text):
    text = text.lower().replace("đ", "d")
    return "".join(c for c in unicodedata.normalize("NFD", text) if unicodedata.category(c) != "Mn")


rows, by_kind = [], {}
for line in open(results_path, encoding="utf-8"):
    r = json.loads(line)
    bill_id, shot = r["file"].rsplit(".", 1)[0].split("__")
    bill = json.load(open(os.path.join(BILLS, bill_id + ".json"), encoding="utf-8"))
    exp = bill["expected"]
    exp_prices = sorted(i["price"] for i in exp["items"])
    got_prices = sorted(round(i["price"]) for i in r["items"])
    matched = sum(1 for p in got_prices if p in exp_prices)
    item_recall = min(matched, len(exp_prices)) / len(exp_prices)
    total_ok = r["total"] is not None and round(r["total"]) == exp["total"]
    exact = total_ok and r["reconciles"] and got_prices == exp_prices
    kind_ok = r["kind"] == bill["kind"]
    rows.append((bill_id, shot, bill["kind"], r["kind"], kind_ok, total_ok, r["reconciles"], item_recall, exact, r["confidence"], r["seconds"]))
    if not exact:
        # Enough to fix the reader without the artifact: what Vision saw and what was read.
        print(f"--- MISS {bill_id} {shot}: total {r['total']} (want {exp['total']}), reconciles {r['reconciles']}, kind {r['kind']}")
        print("    got  " + "; ".join(f"{i['name']}={round(i['price'])}" for i in r["items"]))
        print("    want " + "; ".join(f"{i['name']}={i['price']}" for i in exp["items"]))
        for text in r["lines"]:
            print("    | " + text)
    k = by_kind.setdefault(bill["kind"], [0, 0, 0, 0.0])
    k[0] += 1
    k[1] += exact
    k[2] += total_ok
    k[3] += item_recall

n = len(rows)
exact_rate = sum(r[8] for r in rows) / max(n, 1)
total_rate = sum(r[5] for r in rows) / max(n, 1)
recall = sum(r[7] for r in rows) / max(n, 1)
out = ["## Scan lab: Vision OCR on rendered Vietnamese bills", "",
       f"**{n} photos** · exact read (all items + total, reconciles): **{exact_rate:.0%}** · total right: **{total_rate:.0%}** · item recall: **{recall:.0%}**", "",
       "| Kind | Photos | Exact | Total right | Item recall |", "|---|---|---|---|---|"]
for kind, (count, ok, tot, rec) in sorted(by_kind.items()):
    out.append(f"| {kind} | {count} | {ok / count:.0%} | {tot / count:.0%} | {rec / count:.0%} |")
out += ["", "| Bill | Shot | Detected | Total | Reconciles | Items | Confidence | s |", "|---|---|---|---|---|---|---|---|"]
for bill_id, shot, kind, got, kind_ok, total_ok, rec, item_recall, exact, conf, secs in rows:
    mark = lambda ok: "✅" if ok else "❌"
    out.append(f"| {bill_id} | {shot} | {got}{'' if kind_ok else ' ⚠️'} | {mark(total_ok)} | {mark(rec)} | {item_recall:.0%} | {conf:.2f} | {secs:.1f} |")
open(report_path, "w", encoding="utf-8").write("\n".join(out) + "\n")
print("\n".join(out[:4 + len(by_kind) + 2]))
sys.exit(0 if exact_rate >= minimum else 1)
