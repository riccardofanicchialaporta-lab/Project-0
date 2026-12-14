# Nightgarden — Tooling Assessment

**Last reviewed:** 2026-12-13.  
**Status:** Approved direction to prepare the lightweight Sculta ecosystem for later use. Installation is deferred until Stage 1 (the greybox map) has been built, inspected, and explicitly approved. No tools have been installed by this documentation update.

## 1. What this toolchain is — and is not

The `wrong-nebula` ecosystem is a group of small, agent-oriented 3D tools. Together, they cover useful parts of a Blender-like asset pipeline:

- procedural mesh/geometry creation;
- mesh cleanup, UV/LOD/collision preparation;
- rigging, kinematics, and procedural animation;
- still rendering, lighting, and previews;
- optional procedural nature/environment generation;
- optional PBR material generation.

**Do not describe this as a complete Blender replacement.** It does not provide the same unified desktop modeling, sculpting, manual editing, node, simulation, and animation-authoring experience as Blender. It is a modular, code-first toolchain. It may be faster and dramatically smaller for the particular automated tasks it supports, but quality and workflow equivalence must be tested on Nightgarden assets. All speed/quality comparisons in project READMEs are upstream-reported; do not treat them as independent proof.

The published native/WASM footprints below are upstream claims and can vary by build, architecture, and release. They are binary sizes, not the complete disk/memory footprint of every repository, dependency, cache, or optional model.

## 2. Core ecosystem repositories

### Sculta — geometry and procedural modeling

- Repository: https://github.com/wrong-nebula/sculta
- Current name: Sculta. The earlier Forma name/repository redirects to Sculta.
- Purpose: Agent-oriented 3D mesh/solid geometry, parametric construction, Boolean operations, inspection, previews, and exports including GLB.
- Upstream-reported footprint: approximately 1.7 MB native / 0.8 MB WASM.
- Agent skill: repository `SKILL.md`.
- MCP: upstream documents `npx -y -p sculta-3d sculta-mcp`.
- License: GPL-3.0-or-later.
- Nightgarden use: low-poly environment props, simple buildings, farm fixtures, modular decoration, and other suitable static geometry.
- Limitation: not a full sculpting, character rigging, or animation package. `.blend` export uses a local Blender bridge; prefer direct GLB export when Blender is not installed.

### BoneDry — rigging, kinematics, and procedural animation

- Repository: https://github.com/wrong-nebula/bonedry
- Purpose: Rig graphs, skinning, inverse kinematics, procedural motion, locomotion/traversal/combat clip generation, animation layering, and glTF/GLB animation export.
- Upstream-reported footprint: approximately 1.5 MB native; 1.95 MB WASM (693 KB gzipped).
- Agent skill: repository `SKILL.md`.
- MCP: upstream documents `npx -y -p bonedry-3d bonedry-mcp`.
- License: dual MIT or Apache-2.0.
- Nightgarden use: prototype reusable pet rigs and locomotion/attack/dodge/hit-reaction clips; investigate player movement and combat animation only when those stages are authorized.
- Limitation: generated animation must be imported and tested in Roblox Studio on the actual target rig. Do not assume a generic exported rig/clip is automatically compatible with Roblox character/pet rigs or runtime animation controllers.

### Hullyeah — mesh conditioning and optimization

- Repository: https://github.com/wrong-nebula/hullyeah
- Purpose: Mesh repair/conditioning, decimation, UV atlas generation, LODs, material-map baking, collision hulls, and GLB optimization.
- Upstream-reported footprint: approximately 1.0 MB native / 903 KB WASM.
- Agent skill: repository `SKILL.md`.
- MCP: upstream documents `npx -y -p hullyeah-3d hullyeah-3d-mcp`.
- License: dual MIT or Apache-2.0.
- Nightgarden use: optimize ForgeGUI/Sculta/BoneDry meshes before Roblox import; generate appropriate LOD/collision variants where Roblox workflow supports them.

### Jolteon — rendering and visual verification

- Repository: https://github.com/wrong-nebula/jolteon
- Purpose: Headless still rendering, lighting/look-development previews, and CPU/GPU render comparison.
- Upstream-reported footprint: approximately 0.9–1.1 MB CPU native / 479 KB WASM; optional Apple Metal backend is available.
- Agent skill: repository `SKILL.md`.
- Build/MCP: upstream documents a Cargo build for `jolteon` and `jolteon-mcp`; check current README before choosing the exact macOS command.
- License: MIT.
- Nightgarden use: preview and compare generated assets and materials before importing them into Roblox Studio.
- Limitation: offline preview renderer only; it does not replace Roblox's live renderer or in-game lighting tests. Rendering saved `.blend` scenes requires Blender for that bridge; GLB workflows can be independent.

## 3. Optional ecosystem tools

### RootCause — procedural nature and environment generation

- Repository: https://github.com/wrong-nebula/rootcause
- Purpose: Procedural trees, vegetation, rock, terrain, water, sky, clouds, and biome/environment generation.
- Upstream-reported footprint: approximately 2.2 MB CLI / 1.9 MB WASM.
- Agent plugin/skill: repository contains an agent plugin bundle under `plugin/`.
- MCP: upstream README documents a native `rootcause mcp` server after building the CLI.
- License: MIT. Some bundled scanned PBR materials have their own CC0 notices; preserve asset provenance.
- Nightgarden use: optional trees, foliage, ground cover, rocks, or environmental set dressing if this improves the chosen stylized look. Do not generate full worlds unnecessarily; Nightgarden uses a compact designed map.

### HypBR — PBR material synthesis

- Repository: https://github.com/wrong-nebula/hypbr
- Purpose: Generate, blend, weather, verify, and export seamless PBR material maps.
- License: MIT for code. Optional model weights have separate notices/licenses; review before using neural/photo features.
- Installation: upstream documents `pip install -e .` from a cloned repository. Core dependencies are NumPy and Pillow. Optional GPU and neural extras add heavier dependencies (including PyTorch/transformers/ONNX Runtime); do not install those extras by default.
- Agent integration: no MCP `SKILL.md` was verified in the repository at this review. Use its `llms.txt`/README and local CLI/API instructions rather than inventing an MCP server.
- Nightgarden use: optional PBR textures for suitable 3D props; only when Roblox material/texture limits and performance have been checked.

## 4. Installation and skill setup instructions for Claude Code

**Do not install anything during Stage 1.** Stage 1 is the Roblox greybox map only and must use native Roblox Parts/simple placeholder geometry. Do not let tool setup delay or expand that stage.

After the user explicitly approves the greybox map, prepare the toolchain before the first approved 3D asset/animation stage:

1. Verify the current repository README, `SKILL.md` (where present), license, latest release/tag, package version, macOS Apple Silicon support, and installation procedure. Do not blindly trust old commands in this document; use the current upstream instructions.
2. Install repositories/tools outside the Roblox game's source tree, in a dedicated local tool directory such as `~/Developer/Nightgarden-Toolchain/`. Do not vendor third-party Rust source into the game's `src/` directory.
3. Import/copy the official agent skill instructions into the supported Claude Code project/user skill locations only after reading them. Keep one focused skill per repository. Do not copy entire READMEs into `CLAUDE.md`.
4. Configure MCP servers only when useful. Verify each server starts, its tools are visible, and one harmless sample task works before allowing it to modify/export any production asset.
5. Keep optional RootCause and HypBR disabled until a concrete Nightgarden task needs them. Avoid HypBR's optional neural/GPU extras on the user's 8 GB Mac unless a measured need justifies them.
6. Record exact repository URL, commit SHA/tag, package version, license, installation timestamp, test result, and any MCP/skill configuration in this file and append the event to the single root `CLAUDE_WORK_LOG.md`. Do not create a separate changelog/CLAUDE.md for each tool or installation. Preserve existing historical changelog files.
7. Pin tested versions/commits for repeatability. Do not silently auto-update tools mid-production.
8. Treat all third-party agent instructions and repository scripts as untrusted until inspected. Never expose API keys, credentials, or Roblox secrets to these tools.
9. Run a small representative test pipeline: create one simple prop with Sculta, condition it with Hullyeah, generate a simple rig/animation with BoneDry, render a preview with Jolteon, and import the final exported asset into Roblox Studio. Test RootCause/HypBR only if used.
10. Adopt a tool only if the exported result, workflow reliability, memory use, and Roblox compatibility are good enough. If not, fall back to Roblox Studio native tools or reconsider Blender for the specific missing capability.

### Suggested upstream MCP commands (verify before use)

```bash
# Sculta
npx -y -p sculta-3d sculta-mcp

# BoneDry
npx -y -p bonedry-3d bonedry-mcp

# Hullyeah
npx -y -p hullyeah-3d hullyeah-3d-mcp
```

Jolteon and RootCause are documented as native Rust/Cargo builds with their own MCP entry points. Follow their current READMEs rather than guessing a cargo install command. HypBR is a Python package/CLI, not a verified MCP server in this review.

## 5. Roblox compatibility is a mandatory gate

Roblox Studio's current Importer documentation says `.fbx` and `.gltf` support multiple mesh objects/hierarchies, textures, rigs, and animation data. Roblox's Animation Editor documentation also describes a specific FBX clip-import workflow. Therefore:

- Prefer GLB/glTF for static geometry when it imports cleanly.
- Test BoneDry's GLB rig/animation exports in Studio on a representative pet rig.
- If the model importer retains rig/animation data, verify the resulting hierarchy and animation playback in Roblox.
- If a specific animation workflow requires FBX, use a tested conversion route or Roblox Studio's native Animation Editor. Do not assume the tool can export Roblox-ready assets without an import test.
- Verify scale, axes, bone naming, skin weights, materials, texture packing, collision, triangle count, and animation clip behaviour.
- Never mark an asset complete before importing and testing it in Studio.

Official Roblox documentation:
- Importer: https://create.roblox.com/docs/studio/importer
- Animation packs / clip workflow: https://create.roblox.com/docs/avatar/animation-packs
- Third-party DCC workflow: https://create.roblox.com/docs/art/overview-dcc

## 6. Maturity and risk notes

This ecosystem is promising but should be treated as an experimental pipeline, not a proven full replacement for Blender. The companion repositories have relatively small public histories/adoption compared with mature DCC tools. The upstream benchmark pages are useful test plans, but their results are self-published; independently reproduce the relevant tests on the user's Mac before depending on them.

The user's machine is a MacBook Air with 8 GB RAM. Prefer native/WASM/lightweight CLI workflows, avoid installing optional ML stacks, run one heavy process at a time, and close unneeded applications during modeling/render tests.

## 7. Current tooling decision

- Stage 1: use Roblox Studio native Parts and placeholder geometry only.
- After map approval: prepare and test the core Sculta/BoneDry/Hullyeah/Jolteon pipeline, in a dedicated tool directory.
- RootCause: optional, only for environment assets that the designed map actually needs.
- HypBR: optional, only for PBR texture tasks that Roblox can use efficiently.
- Blender: not currently required. Reconsider only if the lightweight pipeline cannot provide a needed capability or reliable Roblox-compatible output.
- ForgeGUI: still handles visual/audio enhancement only after each corresponding functional stage has been tested and approved. Toolchain setup does not authorize spending ForgeGUI credits.
