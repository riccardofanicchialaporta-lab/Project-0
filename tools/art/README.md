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

## Attack pictures and fight effects (D-149)

| Folder | What it does |
|---|---|
| `attacks/` | the 180 attack pictures: `atk.csv` says which shapes, `mkatk.py` turns it into models, `render_a.mjs` draws them with `render.html`, `atksheet.py` puts 36 on a sheet (`atk1` to `atk5`). The order is `FIGHTERS` in `Art.luau`: a new pet goes at the END |
| `effects/` | `fx.py` draws the white effect sheets (fire, ice, bolts, rings, smoke ...) that `Combat/Vfx.luau` tints in the pet's colours. Their Roblox ids stand at the top of `Vfx.luau` |

## New icons (D-157)

`icons2/icons.py OUT` draws 25 menu icons as a web page; headless Chrome at 1024 x 1024 with a see-through background makes the sheet (5 x 5, order of `ICONS2` in `Art.luau`). Uploaded 2026-12-27; its Roblox id is `ICON_SHEETS2`. `2c_stands.luau` takes the same pictures.
