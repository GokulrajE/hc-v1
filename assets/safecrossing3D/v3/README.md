# Safe Crossing 3D — v3 realistic assets (Codex generated)

- `textures/` — sky panorama, skyline cut-out, asphalt, paving, kerb, shopfront_a–c (2:1, one storey = 4.5 m),
  upper_a–c (square, two storeys = 7 m). Used by `scripts/safecrossing3D/sc3d_street.gd`.
- `sprites/walk_01–06.png` — 8-frame walk cycles (256×512 per frame, facing right).
- `sprites/tree_*.png` — photo tree billboards, trunk base at bottom centre.
- `models/PlayerHatchback.glb` — player car (same node names/markers as the old v2 player car:
  Cam_FPP, Cam_TPP, SpeedoNeedle, Wheel_*, BrakeLight material).
- `models/StreetLamp.glb` — 8 m LED lamp, pole at origin, arm reaches +X.
- `image_manifest.json` — prompts used for the generated images.

Traffic vehicles live in `../vehicles/`.
