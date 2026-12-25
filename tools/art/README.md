# Pictures of the interface (D-146)

The pets, eggs, crops and icons of the menus are pictures of **our own models**, rendered on this computer (0 credits).
In the game `src/client/Gameplay/Art.luau` knows the picture sheets and their Roblox ids; `ids.json` is the same list.

| File | What it does |
|---|---|
| `parse.py` | turns the model lists read out of Studio (part, size, position, colour, material) into `pets.json`, `eggs.json`, `crops.json` |
| `ico.py`, `mkicons.py` | the icons, described as simple shapes, into `icons.json` |
| `render.html`, `render.mjs` | draws each model with rounded edges and soft light in headless Chrome. Needs `npm i puppeteer-core three` with `three/` beside the page |
| `post.py` | cuts out, adds glow and the dark outline |
| `atlas.py` | puts the pictures on sheets of 1024 x 1024 in `up/`, in the order `Art.luau` expects |

Work in an empty folder outside the repo (set `ART` to it, or run from it). A new pet: add it at the END of the list in
`atlas.py` and in `Art.luau`, render, upload the changed sheets (ask the user first) and put the new ids in `Art.luau`.
