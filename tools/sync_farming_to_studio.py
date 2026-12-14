#!/usr/bin/env python3
"""Print Luau that installs the repo's Farming source files into Roblox Studio.

Used until a Rojo workflow exists (Stage 2 owns the project structure). The repo is the
source of truth: run this, paste/execute the output in Studio (Edit mode), and the
Farming folders are replaced with the repo versions. Only Farming folders are touched.

Mapping (docs/STAGE2_STAGE3_CONTRACT.md):
  src/server/Farming  -> ServerScriptService.Farming
  src/shared/Farming  -> ReplicatedStorage.Shared.Farming
  src/client/Farming  -> StarterPlayer.StarterPlayerScripts.Farming
  *.server.luau = Script, *.client.luau = LocalScript, other .luau = ModuleScript
"""
import pathlib, sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
TARGETS = [
    ("src/shared/Farming", 'game:GetService("ReplicatedStorage")', "Shared"),
    ("src/server/Farming", 'game:GetService("ServerScriptService")', None),
    ("src/client/Farming", 'game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts")', None),
]

def long_string(s: str) -> str:
    level = 0
    while ("]" + "=" * level + "]") in s:
        level += 1
    eq = "=" * level
    return f"[{eq}[\n{s}]{eq}]"

out = ["local made = {}"]
for rel, parent_expr, sub in TARGETS:
    folder = ROOT / rel
    out.append("do")
    out.append(f"  local parent = {parent_expr}")
    if sub:
        out.append(f'  local sub = parent:FindFirstChild("{sub}") or Instance.new("Folder")')
        out.append(f'  sub.Name = "{sub}"; sub.Parent = parent; parent = sub')
    out.append('  local old = parent:FindFirstChild("Farming"); if old then old:Destroy() end')
    out.append('  local f = Instance.new("Folder"); f.Name = "Farming"')
    for path in sorted(folder.glob("*.luau")):
        name = path.name
        if name.endswith(".server.luau"):
            cls, inst = "Script", name[: -len(".server.luau")]
        elif name.endswith(".client.luau"):
            cls, inst = "LocalScript", name[: -len(".client.luau")]
        else:
            cls, inst = "ModuleScript", name[: -len(".luau")]
        src = path.read_text()
        out.append(f'  do local s = Instance.new("{cls}"); s.Name = "{inst}"; s.Source = {long_string(src)}; s.Parent = f; table.insert(made, s:GetFullName()) end')
    out.append("  f.Parent = parent")
    out.append("end")
out.append('return "installed: " .. table.concat(made, ", ")')
sys.stdout.write("\n".join(out) + "\n")
