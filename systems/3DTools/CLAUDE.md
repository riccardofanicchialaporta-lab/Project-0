# Nightgarden 3D Toolchain — subsystem instructions

Canonical tooling assessment: `docs/TOOLING.md`.

## Scope
Use the lightweight wrong-nebula tools only when an approved feature needs authored 3D assets, mesh conditioning, rigging/animation, rendering previews, procedural environment assets, or PBR materials. They are external authoring tools, not Roblox runtime dependencies.

## Tool roles
- Sculta: geometry and procedural mesh modeling.
- BoneDry: rigs, kinematics, and procedural animation.
- Hullyeah: mesh repair/conditioning, UVs, LODs, and collision hulls.
- Jolteon: offline preview rendering and look-development.
- RootCause: optional procedural trees/terrain/environment.
- HypBR: optional PBR material map synthesis; no verified MCP skill was found during the latest review.

## Installation gate
Do not install during Stage 1. After the user approves the greybox map, re-check each current upstream README, SKILL.md, license, version, macOS Apple Silicon support, and installation steps. Install outside the game source tree. Install only the core tools first; RootCause/HypBR stay optional until a real task needs them.

## Output gate
Every asset must be exported to a standard interchange format and imported into Roblox Studio. Verify scale, axis orientation, mesh hierarchy, materials, rig/bone names, skinning, animation clips, collision, and performance. Do not treat a successful CLI export or preview render as proof that Roblox import/playback works. Roblox's current Importer supports FBX/glTF/OBJ and documents rigging/animation data for FBX/glTF; the Animation Editor's dedicated clip-import workflow has its own format requirements. Follow current Creator Hub documentation and test a representative asset.

## Licensing and security
- Sculta: GPL-3.0-or-later. Keep source separate; do not vendor or redistribute modified Sculta code with Nightgarden without reviewing GPL obligations.
- BoneDry/Hullyeah: dual MIT or Apache-2.0.
- Jolteon/RootCause: MIT.
- HypBR code: MIT; optional neural model weights have separate license notices.
- Pin versions/commits and record them. Inspect scripts before execution. Never expose secrets or credentials to a tool.

## Quality rules
- Use stylized, performant low-poly assets consistent with the approved Nightgarden style.
- Prefer reusable rigs and animation sets over one-off animations for every pet.
- Do not let tool choice override the approved smooth, stylized, responsive combat direction.
- Keep Roblox runtime animation playback and gameplay logic in Roblox Studio/Luau.
- Record tool version, commit, tests, exported files, and import results in the changelog/tooling docs.
- Do not spend ForgeGUI credits as a substitute for tool testing; ForgeGUI remains a separate approved visual/audio enhancement workflow.
