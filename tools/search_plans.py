"""Pack checked metadata classes and phonetic tokens. No names or descriptions."""
import argparse
import gzip
import hashlib
import json
from pathlib import Path
import zlib


def compile_plans(folder, destination):
    sets, plans = {}, []
    for path in sorted(folder.glob("*/jeiq_search_plan.json")):
        report, = path.parent.glob("search-plan*.json")
        result = json.loads(report.read_text(encoding="utf8"))
        if not (result["complete"] and result["passed"] and result["original_game_mods_saves_unchanged"]
                and not result["failures"] and result["exit_code"] == 0):
            raise ValueError(f"Unverified search plan: {path}")
        entry = json.loads(path.read_text(encoding="utf-8-sig"))
        rows = [[int(x) for x in row] for row in entry["plan"]]
        words = entry["words"] if any(entry["words"]) else []
        payload = [rows, words, entry["checks"] if words else []]
        if payload not in plans:
            plans.append(payload)
        base = entry["base"]
        index = plans.index(payload)
        if sets.setdefault(base, index) != index:
            raise ValueError(f"Inconsistent search metadata for {base}")
    if not sets:
        raise ValueError("No verified search plans")
    raw = json.dumps(dict(sets=sets, plans=plans), sort_keys=True, separators=(",", ":")).encode()
    destination.write_bytes(gzip.compress(raw, mtime=0))
    print(f"{len(sets)} verified bases use {len(plans)} distinct plans")


def attach_search_plans(folder, manifest, decoded, data):
    path = folder / "search-plans.json.gz"
    if not path.exists():
        return data
    profiles = json.loads(gzip.decompress(path.read_bytes()))
    parts, references = {}, {}
    blocks = bytearray(data)
    column = manifest["fields"].index("items")
    for base, index in profiles["sets"].items():
        rows, words, checks = profiles["plans"][index]
        if base in manifest["bases"]:
            signature, first, *_ = manifest["bases"][base]
        else:
            # A complete modded catalog has no reusable recipe template.
            # Only its verified numeric prefix may use the search plan.
            signature = base
            key_block = manifest["sets"][signature][manifest["fields"].index("itemKeys")]
            keys = json.loads(decoded[key_block][:-1])
            first = min(pos for key, pos in keys.items() if "@" in key)
        ids = json.loads(decoded[manifest["sets"][signature][column]][:-1])
        native = [i for i in ids if i < first]
        if native != [row[0] for row in rows] or ids[:len(rows)] != native:
            raise ValueError(f"Search plan does not cover the native prefix for {base}")
        if (words and len(words) != len(rows)) or len(checks) != (len(words)+31)//32:
            raise ValueError(f"Misaligned pinyin data for {base}")
        if index not in parts:
            if any(not 0 <= code <= 3 or not 0 <= group < len(rows) for _, group, code in rows):
                raise ValueError(f"Invalid description or class for {base}")
            flags = [group * 4 + mode for _, group, mode in rows]
            packed = [max(flags)//4 + 1, flags, words, checks]
            blob = zlib.compress(json.dumps(packed, separators=(",", ":")).encode() + b"\0", 9)
            parts[index] = [len(blocks), len(blob), hashlib.sha1(blob).hexdigest()]
            blocks.extend(blob)
        references[base] = parts[index]
    manifest["searchPlans"] = references
    return bytes(blocks)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("reports", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    compile_plans(args.reports, args.output)
