# The PC build (`put_a_sock_in_it_pc/`)

Target: Windows 10/11 x64, i5-14400F, 16 GB, RTX 3050 6 GB, mouse and keyboard. Godot 4.7,
Forward+ (Vulkan).

## Direction

Not a modern game with a PS1 filter. The art is built to late-90s rules (RE1-3, Silent Hill 1,
Dino Crisis), and on top of it go the things that hardware couldn't do.

**Built like 1997**
- **Characters:** about 1,400 triangles, one 128 px page with clothes, face, eyes and hair
  painted in, on a small rig (`assets/people_psx`, `tools/people_pc/make_psx_people.py`).
- **Props:** a few hundred triangles each, one 32-64 px page (`assets/psx_props`).
- **Surfaces:** 64 or 128 px pages in 15-bit colour, ordered-dithered, sampled unfiltered
  (`assets/psx`, `tools/assets/bake_psx.py`). No normal maps and no roughness maps; the detail
  is painted into the colour.
- **Shader** (`shaders/ps1.gdshader`):
  - vertex snapping;
  - affine texture warp (`Tex.AFFINE`);
  - per-vertex snap of skinned meshes too.
  - Room walls are world-mapped, with a painted dado line between two pages.
- **The screen:** drawn at about 240 lines, cut to 15-bit colour with a 4x4 Bayer dither, shown
  whole-pixel (`addons/lowbit_ps1_look`, MIT; `PCLook.screen`).

**Not possible then**
- Every real lamp casts soft real-time shadows (`Level._pc_shadows`), the torch included.
- Volumetric fog that the lamps light and the torch beam cuts through (`PCLook.apply`).
- Mirrors, impossible rooms, the Lab's experiments.
- GPU skinning: smooth bodies on a PS1 budget.
- The systems: AI, sound propagation, infection and memory.

**Deliberately absent:** SSAO, GI, SSR, TAA. They read as a modern engine.

## Where the art comes from (all CC0 unless noted; `assets/CREDITS.md`)

- **Surfaces:** Poly Haven and ambientCG 2K PBR sets (`tools/assets/fetch_assets.py`, listed in
  `tools/assets/manifest.json`), baked down by `tools/assets/bake_psx.py`.
  - The 2K sources live in `assets/materials/`, which is not committed (about 400 MB). Run the
    fetch script to get them back.
- **People:** MakeHuman (MPFB 2 in Blender 4.2) with the CC0 system assets.
  - `make_people.py` builds the full person: skin, eyes, brows, hair, clothes. Its output goes to
    `assets/people_pc/`, which is not committed.
  - `make_psx_people.py` bakes that person onto MakeHuman's 741-vertex proxy (about 1,460
    triangles, 53 bones). The hair is baked separately with its own coverage.
  - Who the people are: `tools/people_pc/people_specs.py`.
- **Props:**
  - Hand-made PSX props from OpenGameArt: rotary phone, radio, stool
    (`assets/psx_props/CREDITS.md`).
  - Poly Haven models cut down by `tools/assets/psx_model.py` (list and budgets in
    `tools/assets/psx_batch.sh`). The method: decimate, a voxel shell for models with many
    loose parts, a fresh unwrap, a Cycles bake of colour times AO, then 15-bit dither.
    - Solid furniture comes through well: sofa, armchair, TV, stove, cabinet, table, stools.
    - Thin things don't: chair spindles, frames, chandelier arms, book rows. These want
      hand-built low-poly versions.
  - The Poly Haven sources live in `assets/models/`, which is not committed.
- **Templates looked at:**
  - "Immersive" First Person Controller (MIT, Levox98). It is kept for reference under
    `thirdparty/fp_controller` as `.gd.txt`, because its `class_name Player` clashes with ours.
    Its ledge grab is ported as the mantle (`Player._try_mantle`, Space or pad A; tested by
    `tools/mantle_test.gd`). It works on anything from 0.45 to 1.35 m with room on top; he comes
    up crouched, and it's loud and costs stamina. Our player already crouches, leans, sprints
    and carries.
  - PSX Visuals GD4 (MIT, `thirdparty/psx_visuals_gd4`): reference for the vertex-lit,
    affine shader family.
  - Lowbit PS1 Look (MIT, `addons/`): in use.

## Tools

- `tools/beauty.gd`: the intro's views (`--rendering-driver vulkan`).
- `tools/psx_people_view.gd`: the people.
- `tools/psx_props_view.gd`: every prop with its triangle count.
- Software Vulkan works headless with mesa lavapipe: `xvfb-run -a godot --rendering-driver vulkan ...`.
  - The game's autoloads take a few minutes to start there.
