# Safe Crossing 3D — sound effects

All 12 files were synthesized in plain Python (sine/sawtooth oscillators, filtered noise,
formant resonators) on 2026-12-15; no third-party recordings, so no licence obligations.
They are functional placeholders — swap any file for a recorded sound with the same name.

| File | Use |
|---|---|
| engine_loop.wav | player engine, loops; pitch/volume follow speed |
| ambience_loop.wav | city rumble + birds, loops |
| brake_squeal.wav | player hard braking (>6 m/s); lead vehicle braking (positional) |
| horn_car / horn_auto / horn_scooter.wav | random honks, overtakers |
| dog_bark.wav, cow_moo.wav, cow_bell.wav | animal hazards (positional) |
| ball_bounce.wav | child's ball, one thump per bounce |
| indicator_loop.wav | parked car about to pull out |
| crash.wav | any collision |

Loops are set in code (`_stream(file, true)` in sc3d_game.gd), not in the .import files.
