#!/usr/bin/env python3
"""Print small Luau that brings Studio's Gameplay scripts up to date with the repo.

Saves credits: instead of sending whole files, it sends only the changed parts
(old text -> new text) of files changed since a Git commit, and full text only for
new files. Each patch checks that its old text appears exactly once, so a script in
Studio that differs from the base commit is refused, never half-edited.

Usage:
  python3 tools/studio_patch.py                 # changes since HEAD (uncommitted work)
  python3 tools/studio_patch.py --base abc123   # changes since another commit
  python3 tools/studio_patch.py --max 30000     # split output into parts of ~30 KB
  python3 tools/studio_patch.py --only src/server,src/shared   # just these paths
Output goes to stdout; with --max, parts are separated by a line "-- ==== PART ====".
Run each part in Studio (Edit mode) with execute_luau. Then check hashes:
  python3 tools/sync_gameplay_to_studio.py --checksums
"""
import difflib, pathlib, subprocess, sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
MAP = {
    "src/shared/Gameplay/": ('game:GetService("ReplicatedStorage")', ["Shared", "Gameplay"]),
    "src/server/Gameplay/": ('game:GetService("ServerScriptService")', ["Gameplay"]),
    "src/client/Gameplay/": ('game:GetService("StarterPlayer").StarterPlayerScripts', ["Gameplay"]),
}

def arg(name, default=None):
    return sys.argv[sys.argv.index(name) + 1] if name in sys.argv else default

def long_string(s):
    lvl = 0
    while ("]" + "=" * lvl + "]") in s:
        lvl += 1
    e = "=" * lvl
    return f"[{e}[\n{s}]{e}]"

def classify(name):
    for suf, cls in ((".server.luau", "Script"), (".client.luau", "LocalScript"), (".luau", "ModuleScript")):
        if name.endswith(suf):
            return cls, name[: -len(suf)]

def locate(path):
    for prefix, (root, base) in MAP.items():
        if path.startswith(prefix):
            parts = path[len(prefix):].split("/")
            cls, inst = classify(parts[-1])
            return root, base + parts[:-1], cls, inst
    return None

def git(*a):
    return subprocess.run(["git", *a], cwd=ROOT, capture_output=True, text=True).stdout

base = arg("--base", "HEAD")
changed = [l for l in git("diff", "--name-only", base, "--", "src").splitlines() if l.endswith(".luau")]
changed += [l for l in git("ls-files", "--others", "--exclude-standard", "src").splitlines() if l.endswith(".luau")]
only = arg("--only")
if only:
    changed = [c for c in changed if c.startswith(tuple(only.split(",")))]
HEADER = ['local log = {}',
          'local function folder(root, names) local p = root for _, n in ipairs(names) do local f = p:FindFirstChild(n) if not f then f = Instance.new("Folder") f.Name = n f.Parent = p end p = f end return p end',
          'local function patch(s, pairs) local src = s.Source for i, p in ipairs(pairs) do local a, b = string.find(src, p[1], 1, true) assert(a, s.Name .. " hunk " .. i .. " not found: Studio differs from the base commit") assert(not string.find(src, p[1], b + 1, true), s.Name .. " hunk " .. i .. " not unique") src = string.sub(src, 1, a - 1) .. p[2] .. string.sub(src, b + 1) end s.Source = src table.insert(log, s.Name) end',
          'local function swap(s, len, hash, src) local x = 0 for i = 1, #s.Source do x = (x * 31 + string.byte(s.Source, i)) % 2147483647 end assert(#s.Source == len and x == hash, s.Name .. ": Studio differs from the base commit") s.Source = src table.insert(log, s.Name .. " (whole)") end',
          'local function put(parent, cls, name, src) local old = parent:FindFirstChild(name) if old then old:Destroy() end local s = Instance.new(cls) s.Name = name s.Source = src s.Parent = parent table.insert(log, name .. " (new)") end']
blocks = []
for f in sorted(set(changed)):
    loc = locate(f)
    if not loc:
        continue
    root, folders, cls, inst = loc
    parent = f'folder({root}, {{{", ".join(repr(n).replace(chr(39), chr(34)) for n in folders)}}})'
    fp = ROOT / f
    if not fp.exists():
        blocks.append(f'do local p = {parent} local o = p:FindFirstChild("{inst}") if o then o:Destroy() table.insert(log, "{inst} (removed)") end end')
        continue
    new = fp.read_text()
    old = subprocess.run(["git", "show", f"{base}:{f}"], cwd=ROOT, capture_output=True, text=True)
    if old.returncode != 0:
        blocks.append(f'put({parent}, "{cls}", "{inst}", {long_string(new)})')
        continue
    old = old.stdout
    if old == new:
        continue
    a, b = old.splitlines(True), new.splitlines(True)
    hunks, t = [], old
    for g in list(difflib.SequenceMatcher(None, a, b, autojunk=False).get_grouped_opcodes(1))[::-1]:
        i1, i2, j1, j2 = g[0][1], g[-1][2], g[0][3], g[-1][4]
        o, n = "".join(a[i1:i2]), "".join(b[j1:j2])
        while t.count(o) != 1:
            i1, j1 = i1 - 1, j1 - 1
            o, n = "".join(a[i1:i2]), "".join(b[j1:j2])
        t = t.replace(o, n)
        hunks.append((o, n))
    assert t == new, f
    if sum(len(o) + len(n) for o, n in hunks) > len(new):
        # mostly rewritten: the whole new text is shorter. Still refused if Studio differs.
        h = 0
        for c in old.encode():
            h = (h * 31 + c) % 2147483647
        blocks.append(f'swap({parent}:FindFirstChild("{inst}"), {len(old.encode())}, {h}, {long_string(new)})')
        continue
    blocks.append(f'patch({parent}:FindFirstChild("{inst}"), {{' + ",".join("{" + long_string(o) + "," + long_string(n) + "}" for o, n in hunks) + "})")

limit = int(arg("--max", "0") or 0)
parts, cur = [], []
for blk in blocks:
    if limit and cur and sum(len(x) for x in cur) + len(blk) > limit:
        parts.append(cur); cur = []
    cur.append(blk)
if cur:
    parts.append(cur)
out = []
for p in parts:
    out.append("\n".join(HEADER + p + ['return table.concat(log, ", ")']))
print("\n-- ==== PART ====\n".join(out) if out else "-- nothing changed")
