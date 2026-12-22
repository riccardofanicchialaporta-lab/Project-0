#!/usr/bin/env python3
"""Saves the map scripts that were run in Studio (first line "-- MAP: name") from a Claude transcript to tools/map/.
usage: python3 tools/pull_map.py TRANSCRIPT.jsonl   (the newest successful run of each name wins)"""
import json, pathlib, sys

out = pathlib.Path(__file__).resolve().parent / "map"
out.mkdir(exist_ok=True)
calls, good = {}, {}
for line in open(sys.argv[1]):
    try:
        content = (json.loads(line).get("message") or {}).get("content")
    except Exception:
        continue
    if not isinstance(content, list):
        continue
    for c in content:
        if c.get("type") == "tool_use" and c.get("name", "").endswith("execute_luau"):
            code = (c.get("input") or {}).get("code", "")
            if code.startswith("-- MAP: "):
                calls[c["id"]] = code
        elif c.get("type") == "tool_result" and c.get("tool_use_id") in calls:
            if '"ok' in json.dumps(c.get("content")) and not c.get("is_error"):
                code = calls[c["tool_use_id"]]
                good[code.split("\n")[0][8:].strip()] = code
for name, code in good.items():
    (out / f"{name}.luau").write_text(code.rstrip("\n") + "\n")
    print(name, len(code))
