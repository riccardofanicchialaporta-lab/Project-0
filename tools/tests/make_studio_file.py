#!/usr/bin/env python3
"""All saved tests as one Roblox model file: tools/tests/ng_load.rbxmx (not in git), to insert into ServerStorage in one go
(right-click ServerStorage, Insert from File). It becomes the folder NG_Tests with one ModuleScript per test: `require(...)()` runs it.
kit/ holds the helpers: kit (used by most tests), runner (many tests in one go), install (_G.NG and _G.DIG for code changes from Edit).
Set ServerStorage.UseTestStore = true first. Delete the folder again before the place is saved for players."""
import pathlib
from xml.sax.saxutils import escape
here = pathlib.Path(__file__).parent
out = ['<roblox version="4"><Item class="Folder" referent="F"><Properties><string name="Name">NG_Tests</string></Properties>']
n = 0
for f in sorted(here.glob("*.luau")) + sorted(here.glob("kit/*.luau")):
    if f.stem.startswith("checksum"):
        continue
    name = f.stem.removesuffix("_server").removesuffix("_client")
    src = f.read_text() if f.parent.name == "kit" else "return function()\n" + f.read_text() + "\nend"
    n += 1
    out.append(f'<Item class="ModuleScript" referent="M{n}"><Properties><string name="Name">{escape(name)}</string><ProtectedString name="Source">{escape(src)}</ProtectedString></Properties></Item>')
out.append("</Item></roblox>")
(here / "ng_load.rbxmx").write_text("".join(out))
print(n, "tests in", here / "ng_load.rbxmx")
