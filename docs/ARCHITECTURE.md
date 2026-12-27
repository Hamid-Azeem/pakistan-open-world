# Architecture — Pakistan Open World (`v2.0.0`)

## Overview

**Pakistan Open World** is a modular, 100% offline 3D open-world Android game built in **Godot 4.4.1** using the **GL Compatibility (`gl_compatibility` / OpenGL ES 3.0)** mobile renderer with full PBR normal/roughness/emissive shading, ACES Filmic tonemapping, HDR bloom, and 5 scalable graphics presets (`Low` → `Extreme`).

## High-Level Module Diagram

```
MainMenu.tscn (MainMenuUI.gd)
  └── Live 3D rotating showcase (Muqu/Cuto + Pakistani vehicle + Mazar-e-Quaid / Faisal Mosque)
  └── City selector (Karachi / Islamabad) + Character selector (Muqu / Cuto) + Continue Save

WorldGame.tscn (WorldGame.gd)
  ├── CityManager.gd         ── Loads ONE city at a time, streams 250m² OSM chunks, A* GPS routing, wetness sync
  │     ├── ChunkBuilder.gd  ── PBR normal/roughness/emissive ArrayMesh roads, sidewalks, 6 building styles,
  │     │                       rooftop water tanks, overhead power cables, crosswalks, 3 tree types,
  │     │                       and movable RigidBody3D street props (cones, bins, crates)
  │     └── LandmarkBuilder.gd ── 20 handcrafted 3D Pakistani landmarks
  ├── InteriorManager.gd     ── 7 physical walk-in 3D Pakistani interiors per city (swinging doors, marble floors,
  │                             indoor shopkeepers, OmniLights, 16 sittable chairs/benches)
  ├── EnvironmentCycle.gd    ── 24h dynamic Pakistani sky, ACES Filmic, HDR bloom, 3D drifting cloud deck,
  │                             wet-road Monsoon Rain physics, live 5-preset graphics tuning
  ├── PlayerController.gd    ── Physics movement, RigidBody3D prop pushing, sitting, door reach, impact camera shake,
  │                             dynamic FOV, 3rd/1st-Person on foot & Chase/Hood/Cockpit in vehicles
  │     └── CharacterRig.gd  ── Articulated Muqu & Cuto rigs (elbows, knees), walk→sprint blend, turn bank,
  │                             jump/landing squash, sitting, steering, stumble & stride-synced footsteps
  ├── TrafficManager.gd      ── OSM road-graph traffic AI, signals, overtaking, pedestrian yielding,
  │                             Rescue 1122 ambulance priority, 16 Pakistani vehicles
  │     ├── VehicleCatalog.gd
  │     ├── VehicleMeshBuilder.gd ── Detailed exteriors, steerable wheels, brake/indicator lights, animated door,
  │     │                            First-Person Interior Dashboard Cockpit (steering wheel, gauges, screen)
  │     └── VehicleController.gd  ── Mass-weighted 2D tire friction & rain slip, suspension heave/dive/squat/roll,
  │                                  4/5/6-speed RPM transmission, hood damage buckling, sparks, prop impacts
  ├── NPCManager.gd          ── Pakistani pedestrians with personalities, daily routines, crosswalk yielding,
  │     ├── NPCController.gd    organic NPC-to-NPC street chats, horn/danger reactions & stumble/flee
  │     └── DialogueData.gd  ── Trilingual (Roman Urdu, Urdu script, English) dialogues & ambient chatter
  ├── ActivityManager.gd     ── Restaurants, PSO Petrol Stations, Malls, Showrooms, Parks, Collectibles
  ├── RandomEventManager.gd  ── Dynamic open-world Pakistani street events (stranded motorist, speed trap, chai drop)
  ├── MissionManager.gd      ── Story, Driving, Taxi, Delivery, Parking & Exploration missions + 3D beacon
  │     └── MissionData.gd
  └── UI Layer
        ├── GameHUD.gd       ── True per-finger multi-touch pointer tracker (joystick + camera + buttons),
        │                       safe-area padding, left-handed mode, drag-to-reposition editor,
        │                       RPM/gear/speedometer, CAM toggle, Inventory Bag & city loading screen
        ├── MinimapControl.gd ── Live vector OSM minimap + interactive Full City Map & fast travel
        ├── DialogueShopUI.gd ── NPC dialogue, Eat/Pack food, Inventory Bag, Fuel/Repair, Wardrobe, Showroom & Missions
        └── PauseSettingsUI.gd ── Offline save, character/city switch, 5 Graphics presets + custom toggles,
                                  Controls sensitivity/layout/HUD editor, Audio & Language settings

Autoload Singletons:
  ├── Localization.gd        ── Roman Urdu, Urdu (اردو with NotoSansArabic fallback), English + UI Theme
  ├── GameState.gd           ── Local JSON persistence (user://pakistan_open_world_save.json) + inventory + settings
  └── AudioManager.gd        ── 26 offline WAV tracks, 3D spatial soundscape emitters, tire screech,
                                heavy diesel engine, and automatic interior AudioEffectLowPassFilter
```

## Mobile Performance & Visual Quality Strategy

1. **Strict Single-City Memory Isolation**: Switching between Karachi and Islamabad completely frees the previous city's chunks, interiors, landmarks, ocean/mountain backdrop, traffic, NPCs, and spatial audio before streaming the target city.
2. **250m × 250m Chunk Streaming & 5 Graphics Presets**: Each city streams spatial OSM JSON chunks (`3×3` on Low up to `9×9` on Extreme) with configurable dynamic shadow resolution, MSAA (Off / 2× / 4×), render resolution scale (75%–100%), HDR bloom, 3D cloud deck, atmospheric fog, and movable `RigidBody3D` street props.
3. **Draw-Call Batching**:
   - Roads, sidewalks, crosswalks, utility poles, and sagging cables merge cleanly per chunk.
   - Buildings merge by 6 PBR architectural facade families (`residential`, `commercial`, `bazaar`, `islamabad`, `colonial`, `industrial`).
   - Trees (palms, broadleaf, Margalla pines) and streetlights render via GPU-instanced **`MultiMeshInstance3D`**.
   - All chunks share one cached set of PBR `StandardMaterial3D` instances with live rain-wetness roughness modulation.
4. **Shared Deterministic Terrain Heightfield**: Both `tools/osm_pipeline.py` and `CityManager.get_terrain_height(x, z)` evaluate the exact same mathematical elevation model across Karachi's coastal beach / Mazar hill and Islamabad's Margalla Hills (+65m to Daman-e-Koh) / Shakarparian hill.
5. **100% Offline Architecture**: The Android manifest intentionally declares **no `INTERNET` permission** (`permissions/internet=false`). All OSM city packs, 40 PBR textures, 26 WAV audio clips, and Urdu/Latin fonts are bundled into the APK `.pck`. Saves write directly to `user://pakistan_open_world_save.json`.
