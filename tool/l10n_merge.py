#!/usr/bin/env python3
"""Merge per-area translation fragments into the app's ARB files.

Each area of the app keeps its strings in lib/l10n/src/<area>_en.arb and
lib/l10n/src/<area>_bn.arb, so translators working on different screens
never edit the same file. This script combines them into lib/l10n/app_en.arb
and lib/l10n/app_bn.arb, then runs `flutter gen-l10n` unless --no-gen.

It fails on duplicate keys and on Bangla entries without an English source,
and reports English keys that still lack a Bangla translation.
"""

import argparse
import json
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "lib/l10n/src"
OUT = ROOT / "lib/l10n"
LOCALES = ("en", "bn")


def load(path):
    try:
        data = json.loads(path.read_text(encoding="utf-8"))
    except json.JSONDecodeError as error:
        sys.exit(f"{path.relative_to(ROOT)}: invalid JSON ({error})")
    if not isinstance(data, dict):
        sys.exit(f"{path.relative_to(ROOT)}: expected a JSON object")
    data.pop("@@locale", None)
    return data


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--no-gen", action="store_true")
    args = parser.parse_args()

    merged = {locale: {} for locale in LOCALES}
    owner = {}
    for locale in LOCALES:
        for path in sorted(SRC.glob(f"*_{locale}.arb")):
            for key, value in load(path).items():
                if key in merged[locale]:
                    sys.exit(f"Duplicate key '{key}' in {path.name} "
                             f"(already in {owner[(locale, key)]})")
                merged[locale][key] = value
                owner[(locale, key)] = path.name

    # Numeric placeholders use the locale's digits (Bengali in Bangla).
    for key, meta in merged["en"].items():
        if not key.startswith("@") or not isinstance(meta, dict):
            continue
        for spec in (meta.get("placeholders") or {}).values():
            if spec.get("type") in ("int", "num", "double") and "format" not in spec:
                spec["format"] = "decimalPattern"

    english = {k for k in merged["en"] if not k.startswith("@")}
    bangla = {k for k in merged["bn"] if not k.startswith("@")}
    extra = sorted(bangla - english)
    if extra:
        sys.exit("Bangla keys without an English source: " + ", ".join(extra))
    missing = sorted(english - bangla)

    for locale in LOCALES:
        ordered = {"@@locale": locale}
        for key in sorted(k for k in merged[locale] if not k.startswith("@")):
            ordered[key] = merged[locale][key]
            meta = merged[locale].get(f"@{key}")
            if meta is not None and locale == "en":
                ordered[f"@{key}"] = meta
        (OUT / f"app_{locale}.arb").write_text(
            json.dumps(ordered, ensure_ascii=False, indent=2) + "\n",
            encoding="utf-8",
        )

    print(f"Merged {len(english)} keys; {len(missing)} without Bangla.")
    if missing:
        print("Missing Bangla: " + ", ".join(missing[:40])
              + (" …" if len(missing) > 40 else ""))
    if not args.no_gen:
        subprocess.run(["flutter", "gen-l10n"], cwd=ROOT, check=True)


if __name__ == "__main__":
    main()
