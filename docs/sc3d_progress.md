# Safe Crossing 3D — work log (resume point for new sessions)

## Done before 2026-12-15
- v3 realistic street (code-built road, buildings, lamps, trees), v2 props, signals.
- Junction with traffic lights + queued cross traffic (traffic_vehicle.gd).
- Player hatchback with cockpit, TPP/FPP camera (C key).
- Codex hazard sprites -> assets/safecrossing3D/v3/sprites/hazards/

## Pass 2 (2026-12-15) — "hazards + passing traffic"
Status legend: [x] done, [ ] todo
- [x] Fix: device brake is active-low (button == 0 means pressed); mechanism-aware like sc_game.gd
- [x] Player drives in LEFT lane (+X; screen-left), x = PLAYER_X
- [x] Oncoming traffic (-Z, lane x<0) + overtaking two-wheelers (+Z) obeying signals/crossings/hazards
- [x] Hazards between main events: jaywalker, child+ball, cow, dog, false alarm (go/no-go)
- [x] Standing people on pavements, denser trees + hedges
- [x] Reaction time per hazard -> rawdata/*-events.csv; avg on game-over panel
- [x] Difficulty via mode_select (GameDefs.SafeCrossing3D table), trial logging, achievement
- [x] Headless run + screenshots check

Notes:
- Verified headless (bot runs at easy/normal/hard + no-brake) and with screenshots on 2026-12-15.
- Hazard reaction window = clamp(get_speed_for(diff), 1.8, 6.0) s; per-event results go to
  rawdata/<raw file>-events.csv (GameTime, Event, Outcome, ReactionTime, MinGap, Difficulty).
- Not done yet (next pass): lead vehicle that brakes ahead, parked cars pulling out,
  swaying trees, sounds (horn, brake squeal, cow bell, dog bark), unhiding the SC3D card
  in game_selection.gd.

## Pass 3 (2026-12-15) — "vehicles that stop / pull out, swaying trees, sounds"
- [x] Hazard "lead": vehicle ahead in the player's lane brakes hard, waits, pulls over to the kerb
- [x] Hazard "pullout": parked car (indicator flashing) pulls out into the lane, then drives on as traffic
- [x] Any main-road vehicle in the player's lane obeys signals/crossings; rear-ending it = fail
- [x] Trees sway (shader billboard, gentle)
- [x] Synthesized SFX in assets/safecrossing3D/v3/audio (engine, ambience, brake, horns, dog, cow, bell,
      indicator, ball, crash) + hookups
- [x] Bot + screenshot verification

Pass 3 notes:
- PLAYER_X moved 3.2 -> 2.7 and OVERTAKE_X 1.0 -> 0.6 so a 2.12 m car fits at the kerb
  beside the player's lane; only Auto/Hatchback/Sedan stop or park at the kerb.
- Background music turned down to MUSIC_DB (-16 dB) during SC3D, restored on exit.
- Remaining ideas: recorded sounds instead of synthesized ones, leaf-shadow flicker,
  unhide the SC3D card in game_selection.gd.
