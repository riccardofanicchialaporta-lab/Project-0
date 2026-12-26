#!/usr/bin/env python3
"""Write to the repo what was installed in Studio with `_G.NG` (one write for both sides).

A call to execute_luau holds operations: {"client","Looks/PetKit","new",[====[ source ]====]} replaces or
adds a file, {"server","Pets/Pets","sub",[====[old]====],[====[new]====]} replaces one exact piece of text,
and {.., "cut", start, end, new} replaces everything from start up to end.
This tool reads the session transcript and applies the same operations to src/, once each.
Usage: pull_ops.py <transcript.jsonl> <state file>. Then compare checksums (studio-sync skill).
"""
import json, pathlib, re, sys

ROOT = pathlib.Path(__file__).resolve().parent.parent / "src"
log, state = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
done = set(json.loads(state.read_text())) if state.exists() else set()
S = r'(?:\[====\[\n?(.*?)\]====\]|\[\[\n?(.*?)\]\]|"")'
OP = re.compile(r'\{"(client|server|shared)","([^"]+)","(new|sub|cut)",' + S + r"(?:," + S + r")?(?:," + S + r")?\}", re.S)


def file_for(side, name):
    folder = ROOT / side / "Gameplay"
    for ext in (".server.luau", ".client.luau", ".luau"):
        if (folder / (name + ext)).exists():
            return folder / (name + ext)
    return folder / (name + ".luau")


ok = set()
calls = []
# a long session has a transcript of hundreds of MB: read on from a little before the last time (20 MB)
mark = state.with_suffix(".offset")
start = max(0, (int(mark.read_text()) if mark.exists() else log.stat().st_size) - 20_000_000)
source = log.open("rb")
source.seek(start)
if start:
    source.readline()
for raw in source:
    if b"_G.NG" not in raw and b"NG ok" not in raw:
        continue
    line = raw.decode()
    if "tool_use" not in line and "tool_result" not in line:
        continue
    try:
        content = json.loads(line).get("message", {}).get("content")
    except ValueError:
        continue
    for b in content if isinstance(content, list) else []:
        code = str(b.get("input", {}).get("code", "")) if b.get("type") == "tool_use" else ""
        code = re.sub(r"\](=+)\]", "]====]", re.sub(r"\[(=+)\[", "[====[", code))  # any level of long brackets
        if "_G.NG{" in code:
            calls.append((b["id"], code))
        elif "return _G.NGR{" in code and calls:  # the last failed call again, with these pieces of text changed
            fixed = calls[-1][1]
            for old, new in re.findall(r"\{\[====\[(.*?)\]====\],\[====\[(.*?)\]====\]\}", code, re.S):
                fixed = fixed.replace(old, new)
            calls.append((b["id"], fixed))
        if b.get("type") == "tool_result" and "NG ok" in json.dumps(b.get("content")):
            ok.add(b["tool_use_id"])
for cid, code in calls:
    if cid in done or cid not in ok:
        continue
    texts = {}  # written only when every operation of this call fits
    count = 0
    for side, name, kind, a, a2, b, b2, c, c2 in OP.findall(code):  # [====[ text ]====] or [[ text ]]
        a, b, c = a or a2, b or b2, c or c2
        path = file_for(side, name)
        if kind == "new":
            texts[path] = a
        else:
            text = texts.get(path) or path.read_text()
            if text.count(a) != 1:
                sys.exit(f"{name}: old text found {text.count(a)} times: {a[:80]!r}")
            i = text.index(a)
            if kind == "cut":  # from text a up to (not including) the next text b: becomes c
                texts[path] = text[:i] + c + text[text.index(b, i + len(a)):]
            else:
                texts[path] = text.replace(a, b)
        count += 1
    if count != code.count('{"client","') + code.count('{"server","') + code.count('{"shared","'):
        sys.exit(f"call {cid}: only {count} operations could be read")
    for path, text in texts.items():
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text)
    print(count, "operations in", ", ".join(p.name for p in texts))
    done.add(cid)
state.write_text(json.dumps(sorted(done)))
mark.write_text(str(source.tell()))
