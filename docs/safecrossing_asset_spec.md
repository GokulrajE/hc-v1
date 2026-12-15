# Safe Crossing 3D — Asset Spec (TPP + FPP)

**For:** Codex / GPT Astra, generating assets for the 3D Safe Crossing game in this repo.
**Engine:** Godot 4 (GDScript), Forward+ renderer, Windows. The game is `scene/safecrossing3D/sc3d_game.tscn` + `scripts/safecrossing3D/sc3d_game.gd`.

## 0. The game in one paragraph

The player's car drives forward along an endless straight city road. The patient's only control is **brake** (a hardware button): release to drive, press to stop. Two events alternate: a **zebra crossing** where pedestrians walk across, and a **signal junction** where cross-traffic drives left↔right. Stopping in time scores a point, and hitting anything is a miss. The camera can switch between **TPP** (behind and above the car) and **FPP** (driver's seat, looking through the windscreen at the dashboard and road). The audience is rehabilitation patients, so everything must be **calm, friendly and highly readable**. No gore, no crash damage.

## 1. What already exists — do NOT regenerate

Already in `assets/safecrossing3D/` (Kenney CC0 packs):

- **Pedestrians:** `kenney_mini-characters` are rigged, with `idle`, `walk`, `drive`, `wheelchair-*` and other animations, plus wheelchairs and canes. These are used as they are.
- **Road tiles:** `kenney_city-kit-roads`: `road-straight`, `road-crossing`, `road-crossroad`.
- **Traffic cars:** `kenney_car-kit` (taxi, police, van, suv, ambulance, …). These are fine for cross-traffic.
- **Buildings:** `kenney_city-kit-commercial_2.1`.

Match their look: **low-poly, flat-coloured, soft cartoon**. New assets must sit next to them without clashing.

## 2. What to make

Output root: **`assets/safecrossing3D/v2/`**

```
assets/safecrossing3D/v2/
  models/     *.glb               (Godot loads these)
  textures/   *.png               (images used by the models or the scene)
  sky/        *.png / *.hdr       (sky panorama)
  _source/    generator scripts   (contains an empty .gdignore)
  manifest.json
  README.md   (what each file is, node names, any deviations from this spec)
```

### 2.1 3D models (`models/`)

There is **no Blender on this machine**. Build the models **procedurally in Python** by writing glTF 2.0 binary (`.glb`) directly. The Python standard library (`json`, `struct`) is enough, plus `Pillow` for textures. Keep each generator script in `_source/` so a model can be regenerated with changed parameters. If you need extra packages, create a venv at `_tools/venv/` in the repo root. Do not install anything globally.

**A. `player_car.glb` — the most important asset (needed for FPP)**

A friendly compact hatchback, about 4.0 m long × 1.8 m wide × 1.5 m tall, body colour **teal `#1FB5A8`**.

Unlike the Kenney cars, it needs a **full interior** visible from the driver's seat:
- Dashboard with a speedometer dial (textured face, see §2.2) and a **separate needle node**
- Steering wheel, seats, centre console, interior door panels, roof lining, A-pillars, rear-view mirror, side mirrors visible through the side windows
- Windscreen and windows as **separate meshes** with a material named `Glass` (lightly tinted, about 15% opacity)
- Bonnet visible from the driver's eye, so the patient sees the car's front edge in FPP

Required **node names** (the game script finds these by name):

| Node | Purpose |
|---|---|
| `Body` | exterior shell |
| `Interior` | everything inside the cabin |
| `SteeringWheel` | origin at the steering column axis, so it can rotate |
| `SpeedoNeedle` | origin at the dial centre; 0 km/h at rotation 0, rotating around its local Z |
| `Wheel_FL`, `Wheel_FR`, `Wheel_RL`, `Wheel_RR` | origin at wheel centre, spin around local X |
| `BrakeLights` | mesh with its own material named `BrakeLight` (the game toggles emission) |
| `Headlights` | mesh with its own material named `Headlight` |
| `Glass` | all window meshes |
| `Cam_FPP` | empty node at the **driver's eye position** (about 1.15 m above the ground) |
| `Cam_TPP` | empty node about 6 m behind and 2.6 m above the car centre, looking forward |

- **Driver side:** put the steering wheel on the **right** (right-hand drive) by default. Expose it as a `DRIVER_SIDE = "right"` parameter at the top of the generator script so it can be flipped and regenerated.
- Budget: ≤ 15k triangles in total.

**B. `traffic_signal.glb`**

A pole about 4.5 m tall, with an arm reaching over the lane and a 3-lamp head (red, amber, green) facing the player (−Z), plus a second head on the pole at eye level for FPP visibility.
- Each lamp is a separate mesh with its own material: `Lamp_Red`, `Lamp_Amber`, `Lamp_Green`. Godot turns their emission on and off.
- Node names: `Pole`, `Head_Overhead`, `Head_Pole`, and the lamp meshes inside each head.
- ≤ 3k triangles.

**C. `ped_signal.glb`**

A pedestrian push-button signal post (about 2.8 m) with a box showing a walking figure and a standing figure, as separate meshes with materials `Ped_Walk` (green) and `Ped_Stop` (red). ≤ 1.5k triangles.

**D. `sign_ped_crossing.glb`**

A post with a blue square sign showing a white triangle and walking figure (generic pedestrian-crossing sign, using the texture from §2.2). About 2.5 m tall. ≤ 500 triangles.

**E. `zebra_overlay.glb`**

A flat set of white zebra stripes plus a stop line for **one road width (15 m wide road tile, stripes 3 m deep along Z)**. Place it 1 cm above y = 0 to avoid z-fighting. It goes over `road-straight` so the crossing is clearly visible from FPP. ≤ 200 triangles.

**F. Props:** `tree_a.glb`, `tree_b.glb` (low-poly round canopies, about 5 m), `bench.glb`, `bollard.glb`, `bus_stop.glb` (simple shelter). ≤ 1.5k triangles each.

### 2.2 Images (`textures/`, `sky/`)

Generate these as images:

| File | Size | Notes |
|---|---|---|
| `sky/sky_panorama.png` | 4096×2048 | **Equirectangular** sky for Godot's PanoramaSkyMaterial. Soft daytime: light clouds, gentle blue, no sun disc. Must wrap seamlessly left↔right. |
| `textures/skyline_far.png` | 4096×1024, transparent | Distant city skyline silhouette, hazy blue-grey. Placed as a far backdrop at the horizon so FPP/TPP doesn't show emptiness. Must tile horizontally. |
| `textures/speedo_face.png` | 512×512, transparent | Dashboard speedometer dial, 0–60 km/h, large readable numbers, friendly style. Needle **not** drawn (it is a separate mesh). |
| `textures/dashboard_trim.png` | 512×512 | Subtle soft-touch plastic texture for the dashboard (tileable). |
| `textures/sign_ped_crossing.png` | 512×512 | Pedestrian-crossing sign face used by model D. |
| `textures/asphalt_detail.png` | 1024×1024 | Optional subtle tileable asphalt detail. Low contrast, nothing that looks like an obstacle. |
| `textures/facade_a.png`, `facade_b.png`, `facade_c.png` | 1024×1024 | Optional tileable shopfront and window facades, flat cartoon style. |

Copy every generated image into the repo paths above. Images saved only in the Codex app's own image folder are not usable by the game.

## 3. Technical rules (all models)

- glTF 2.0 **binary `.glb`**, embedded textures or textures referenced from `../textures/`.
- **1 unit = 1 metre. +Y is up. The model's forward is +Z** (the car drives toward +Z; the signal heads face −Z, toward the oncoming player).
- Origin at **ground level, horizontal centre** of the object.
- Materials: `pbrMetallicRoughness`, mostly flat base colours, roughness about 0.7, metallic 0. Glass uses `alphaMode: BLEND`.
- Give every mesh correct normals (flat-shaded is fine) and counter-clockwise front faces.
- Name every node and material meaningfully. The names in §2.1 are mandatory.
- Put an **empty `.gdignore`** file in `_source/` and in `_tools/` so Godot never imports scripts or the venv.

## 4. Rules for the Codex run

1. Only create files under `assets/safecrossing3D/v2/`, `_tools/`, and `docs/`. **Do not** edit any `.gd`, `.tscn`, `project.godot`, or existing asset files. Integration is done separately.
2. Write a small `_source/validate.py` that loads each `.glb` back, prints its bounding box, triangle count and node names, and checks that the mandatory node and material names exist. Run it and include the output in `README.md`.
3. Write `manifest.json` with one entry per file:
   ```json
   { "file": "models/player_car.glb", "kind": "model", "tris": 13820,
     "bounds_m": [[-0.9,0,-2.0],[0.9,1.5,2.0]], "nodes": ["Body","Cam_FPP", "..."] }
   ```
4. If something in this spec can't be done, do the closest thing and **record the deviation in `README.md`**. Don't silently skip it.

## 5. Acceptance checks

- `player_car.glb`: dashboard, steering wheel and bonnet are visible from `Cam_FPP`, with the windscreen see-through. All mandatory nodes are present. Size is within 10% of 4.0 × 1.8 × 1.5 m.
- `traffic_signal.glb`: three separately-materialled lamps per head.
- `sky_panorama.png` wraps left↔right without a seam, and `skyline_far.png` tiles horizontally.
- `validate.py` passes for every model.
