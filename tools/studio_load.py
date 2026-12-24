#!/usr/bin/env python3
"""The game code (and the saved tests) as ONE Roblox model file: tools/ng_code.rbxmx (not in git).

The repo is the source of truth. How to load it into Studio (Edit mode):
  1. python3 tools/studio_load.py            only files that differ from the last load
     python3 tools/studio_load.py --all      every file      --tests   the saved tests too
  2. Studio: select ServerStorage, menu Model > Insert from File, choose tools/ng_code.rbxmx (folder NG_Code).
  3. Run tools/studio_install.luau in Edit: it checks every script compiles, installs them, removes NG_Code
     and prints the digest. It must equal: python3 tools/sync_gameplay_to_studio.py --digest
  4. python3 tools/studio_load.py --done     remembers what is loaded now
"""
import hashlib, json, pathlib, sys
from xml.sax.saxutils import escape

ROOT = pathlib.Path(__file__).resolve().parent.parent
STATE = ROOT / "tools" / ".ng_loaded.json"
OUT = ROOT / "tools" / "ng_code.rbxmx"
files = {}
for side in ("shared", "server", "client"):
    base = ROOT / "src" / side / "Gameplay"
    for f in sorted(base.rglob("*.luau")):
        rel = str(f.relative_to(base))
        kind = "Script" if rel.endswith(".server.luau") else "LocalScript" if rel.endswith(".client.luau") else "ModuleScript"
        for end in (".server.luau", ".client.luau", ".luau"):
            if rel.endswith(end):
                rel = rel[: -len(end)]
                break
        files[f"{side}/{rel}"] = (kind, f.read_text())
now = {k: hashlib.sha1((v[0] + v[1]).encode()).hexdigest() for k, v in files.items()}
if "--done" in sys.argv:
    STATE.write_text(json.dumps(now))
    sys.exit("remembered %d files" % len(now))
old = json.loads(STATE.read_text()) if STATE.exists() and "--all" not in sys.argv else {}
changed = [k for k in now if old.get(k) != now[k]]
gone = [k for k in old if k not in now]
items, n = [], 0
def item(cls, name, props=""):
    global n
    n += 1
    return f'<Item class="{cls}" referent="R{n}"><Properties><string name="Name">{escape(name)}</string>{props}</Properties>'
def source(cls, name, text, value):
    # the path and the kind travel as the name: "client/Panels|ModuleScript"
    return item("ModuleScript", value, f'<ProtectedString name="Source">{escape(text)}</ProtectedString>') + "</Item>"
out = ['<roblox version="4">', item("Folder", "NG_Code")]
for k in changed:
    out.append(source(None, k, files[k][1], f"{k}|{files[k][0]}"))
for k in gone:
    out.append(source(None, k, "return nil", f"{k}|gone"))
if "--tests" in sys.argv:
    here = ROOT / "tools" / "tests"
    for f in sorted(here.glob("*.luau")) + sorted(here.glob("kit/*.luau")):
        if f.stem.startswith("checksum"):
            continue
        name = f.stem.removesuffix("_server").removesuffix("_client")
        out.append(source(None, name, f.read_text() if f.parent.name == "kit" else "return function()\n" + f.read_text() + "\nend", f"{name}|test"))
out.append("</Item></roblox>")
OUT.write_text("".join(out))
print(len(changed), "changed:", ", ".join(changed[:40]), "| gone:", gone)
