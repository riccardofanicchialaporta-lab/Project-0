#!/usr/bin/env python3
"""Print Luau that installs the repo's Gameplay source files into Roblox Studio.

Used until a Rojo workflow exists (Stage 2 owns the project structure). The repo is the
source of truth: run this, execute the output in Studio (Edit mode), and the Gameplay
folders are replaced with the repo versions. Only Gameplay folders (and the old Stage 3
"Farming" folders they replace) are touched.

Mapping (docs/STAGE2_STAGE3_CONTRACT.md):
  src/server/Gameplay  -> ServerScriptService.Gameplay
  src/shared/Gameplay  -> ReplicatedStorage.Shared.Gameplay
  src/client/Gameplay  -> StarterPlayer.StarterPlayerScripts.Gameplay
  sub-folders become Folders
  *.server.luau = Script, *.client.luau = LocalScript, other .luau = ModuleScript

`--checksums` prints name, byte length and rolling hash per file instead, to compare with
the same hash computed inside Studio. `--digest` prints one line for all files (file count and
one hash), to compare with tools/tests/checksum_digest.luau: the cheap "is Studio in sync?" check.
"""
import pathlib, sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
TARGETS = [
    ("src/shared/Gameplay", 'game:GetService("ReplicatedStorage")', "Shared"),
    ("src/server/Gameplay", 'game:GetService("ServerScriptService")', None),
    ("src/client/Gameplay", 'game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts")', None),
]


def long_string(s: str) -> str:
    level = 0
    while ("]" + "=" * level + "]") in s:
        level += 1
    eq = "=" * level
    return f"[{eq}[\n{s}]{eq}]"


def classify(name: str):
    if name.endswith(".server.luau"):
        return "Script", name[: -len(".server.luau")]
    if name.endswith(".client.luau"):
        return "LocalScript", name[: -len(".client.luau")]
    return "ModuleScript", name[: -len(".luau")]


def rolling(b: bytes) -> int:
    h = 0
    for x in b:
        h = (h * 31 + x) % 2147483647
    return h


if "--checksums" in sys.argv or "--digest" in sys.argv:
    lines = []
    for rel, _, _ in TARGETS:
        for path in sorted((ROOT / rel).rglob("*.luau")):
            b = path.read_bytes()
            _, inst = classify(path.name)
            sub = path.relative_to(ROOT / rel).parent
            key = "/".join([rel.split("/")[1]] + ([str(sub)] if str(sub) != "." else []) + [inst])
            lines.append(f"{key} {len(b)} {rolling(b)}")
    if "--digest" in sys.argv:
        # one short line for all files: compare with tools/tests/checksum_digest.luau (cheap check)
        print(len(lines), rolling("\n".join(sorted(lines)).encode()))
    else:
        print("\n".join(lines))
    sys.exit(0)

if "--only" in sys.argv:
    # Replace or add only the named files, in place; nothing else in Studio is touched.
    # Usage: --only src/server/Gameplay/Net.luau,src/client/Gameplay/X.luau
    names = sys.argv[sys.argv.index("--only") + 1].split(",")
    out = ["local made = {}"]
    for name in names:
        path = (ROOT / name).resolve()
        for rel, parent_expr, sub in TARGETS:
            folder = (ROOT / rel).resolve()
            if folder in path.parents:
                break
        else:
            sys.exit(f"not a Gameplay source file: {name}")
        cls, inst = classify(path.name)
        parts = list(path.relative_to(folder).parent.parts)
        out.append("do")
        out.append(f"  local parent = {parent_expr}")
        for folder_name in ([sub] if sub else []) + ["Gameplay"] + parts:
            out.append(f'  do local f = parent:FindFirstChild("{folder_name}"); if not f then f = Instance.new("Folder"); f.Name = "{folder_name}"; f.Parent = parent end; parent = f end')
        out.append(f'  local old = parent:FindFirstChild("{inst}"); if old then old:Destroy() end')
        out.append(f'  local s = Instance.new("{cls}"); s.Name = "{inst}"; s.Source = {long_string(path.read_text())}; s.Parent = parent; table.insert(made, s:GetFullName())')
        out.append("end")
    out.append('return "installed: " .. table.concat(made, ", ")')
    sys.stdout.write("\n".join(out) + "\n")
    sys.exit(0)

out = ["local made = {}"]
for rel, parent_expr, sub in TARGETS:
    folder = ROOT / rel
    out.append("do")
    out.append(f"  local parent = {parent_expr}")
    if sub:
        out.append(f'  local sub = parent:FindFirstChild("{sub}") or Instance.new("Folder")')
        out.append(f'  sub.Name = "{sub}"; sub.Parent = parent; parent = sub')
    out.append('  for _, n in ipairs({"Gameplay", "Farming"}) do local old = parent:FindFirstChild(n); if old then old:Destroy() end end')
    out.append('  local root = Instance.new("Folder"); root.Name = "Gameplay"')
    out.append("  local folders = {}")
    out.append("  local function dir(path) if path == '' then return root end if folders[path] then return folders[path] end")
    out.append("    local parentPath, name = string.match(path, '^(.*)/([^/]+)$'); if not name then parentPath, name = '', path end")
    out.append("    local f = Instance.new('Folder'); f.Name = name; f.Parent = dir(parentPath); folders[path] = f; return f end")
    for path in sorted(folder.rglob("*.luau")):
        cls, inst = classify(path.name)
        sub_path = str(path.relative_to(folder).parent)
        sub_path = "" if sub_path == "." else sub_path
        src = path.read_text()
        out.append(
            f'  do local s = Instance.new("{cls}"); s.Name = "{inst}"; s.Source = {long_string(src)}; s.Parent = dir("{sub_path}"); table.insert(made, s:GetFullName()) end'
        )
    out.append("  root.Parent = parent")
    out.append("end")
out.append('return "installed: " .. table.concat(made, ", ")')
sys.stdout.write("\n".join(out) + "\n")
