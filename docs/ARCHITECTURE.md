# Architecture — Pakistan Open World (Karachi & Islamabad)

## Overview

**Pakistan Open World** is a modular, 100% offline 3D open-world Android game built in **Godot 4.4.1** using the **GL Compatibility (`gl_compatibility` / OpenGL ES 3.0)** mobile renderer targeting 30–60 FPS on mid-range Android devices.

## High-Level Module Diagram

```
MainMenu.tscn (MainMenuUI.gd)
  └── Live 3D rotating showcase (Muqu/Cuto + Pakistani vehicle + Mazar-e-Quaid / Faisal Mosque)
  └── City selector (Karachi / Islamabad) + Character selector (Muqu / Cuto) + Continue Save

WorldGame.tscn (WorldGame.gd)
  ├── CityManager.gd        ── Loads ONE city at a time, streams 250m² OSM chunks, A* GPS routing
  │     ├── ChunkBuilder.gd ── Merged ArrayMesh roads/buildings + MultiMesh trees/streetlights
  │     └── LandmarkBuilder.gd ── 20 handcrafted 3D Pakistani landmarks
  ├── EnvironmentCycle.gd   ── 24h dynamic Pakistani sky, lighting, night window glow, weather
  ├── PlayerController.gd   ── Third-person movement, jump, sprint, spring-arm camera, vehicle enter/exit
  │     └── CharacterRig.gd ── Articulated 3D Muqu & Cuto rigs, Pakistani outfits, procedural anims
  ├── TrafficManager.gd     ── OSM road-graph traffic AI, traffic signals, parked cars, 14 vehicles
  │     ├── VehicleCatalog.gd
  │     ├── VehicleMeshBuilder.gd
  │     └── VehicleController.gd
  ├── NPCManager.gd         ── Dynamic Pakistani pedestrians, daily routines, vehicle/horn reactions
  │     ├── NPCController.gd
  │     └── DialogueData.gd ── Trilingual (Roman Urdu, Urdu script, English) Pakistani dialogues
  ├── ActivityManager.gd    ── Restaurants, PSO Petrol Stations, Malls, Showrooms, Parks, Collectibles
  ├── MissionManager.gd     ── Story, Driving, Taxi, Delivery, Parking & Exploration missions + 3D beacon
  │     └── MissionData.gd
  └── UI Layer
        ├── GameHUD.gd      ── Multi-touch virtual joystick, driving buttons, speedometer, district HUD
        ├── MinimapControl.gd ── Live vector OSM minimap + interactive Full City Map & fast travel
        ├── DialogueShopUI.gd ── NPC dialogue, food, fuel/repair, wardrobe, showroom & mission modals
        └── PauseSettingsUI.gd ── Offline save, character/city switch, graphics/language/weather settings

Autoload Singletons:
  ├── Localization.gd       ── Roman Urdu, Urdu (اردو with NotoSansArabic fallback), English + UI Theme
  ├── GameState.gd          ── Local JSON persistence (user://pakistan_open_world_save.json)
  └── AudioManager.gd       ── Offline WAV engine loops, Pakistani horns, Karachi/Islamabad ambience, SFX
```

## Mobile Performance & Memory Strategy

1. **Strict Single-City Memory Isolation**: Switching between Karachi and Islamabad completely frees the previous city's chunks, landmarks, ocean/mountain backdrop, traffic, and NPCs before streaming the target city. Never are both cities resident in RAM simultaneously.
2. **250m × 250m Chunk Streaming**: Each city is split into spatial JSON chunks (~222 chunks for Karachi, ~194 for Islamabad). Only a `3×3` (Low), `5×5` (Medium), or `7×7` (High) window of chunks exists in the 3D scene tree at any time, streaming at most 2 chunks per frame to prevent frame spikes.
3. **Draw-Call Batching**:
   - All road ribbons in a chunk merge into **1 `ArrayMesh`**, sidewalks into **1 `ArrayMesh`**.
   - All buildings in a chunk merge by architectural facade family into at most **4 `ArrayMesh`es**.
   - All trees and streetlights in a chunk render via GPU-instanced **`MultiMeshInstance3D`**.
   - All chunks share one cached set of `StandardMaterial3D` instances (eliminating runtime shader compilation stutters on Android).
4. **Shared Deterministic Terrain Heightfield**: Both `tools/osm_pipeline.py` and `CityManager.get_terrain_height(x, z)` evaluate the exact same mathematical elevation model (Karachi coastal beach slope + Mazar hill; Islamabad Margalla Hills climbing +65m to Daman-e-Koh + Shakarparian Monument hill), guaranteeing roads, buildings, vehicles, and NPCs align cleanly on slopes.
5. **100% Offline Architecture**: The Android manifest intentionally declares **no `INTERNET` permission** (`permissions/internet=false`). All OSM city packs, procedural textures, synthesized WAV audio, and Urdu/Latin fonts are bundled into the APK `.pck`. Saves write directly to local `user://pakistan_open_world_save.json`.
