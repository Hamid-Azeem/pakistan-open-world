# Asset & OpenStreetMap Data Pipeline (`v2.0.0`)

All game data, maps, PBR textures, spatial audio, and fonts are reproducible, license-clean, and bundled locally for **100% offline gameplay** on Android.

## 1. Real-World OpenStreetMap Pipeline (`tools/osm_pipeline.py`)

- **Source**: Real OpenStreetMap (ODbL) road networks (`motorway`, `trunk`, `primary`, `secondary`, `tertiary`), parks (`leisure=park`), and POIs (`fuel`, `restaurant`, `cafe`, `fast_food`, `marketplace`) downloaded via Overpass API.
- **Karachi Coverage** (`24.782°N–24.922°N, 66.982°E–67.095°E`, scale `0.25`):
  - **6,496 OSM elements** → **5,478 road nodes**, **6,894 road edges**, **1,874 intersections**, **222 streaming chunks**, **3,314 buildings**, **3,116 trees**, **10 hero landmarks**, **33 interactive activities**, and **7 walk-in 3D interiors** (~1.07 MB total).
  - Covers Clifton, DHA, Saddar, Gulshan-e-Iqbal, Bahadurabad, Shahrah-e-Faisal, Burns Road, Mazar-e-Quaid, Sea View, and Port Grand.
- **Islamabad Coverage** (`33.660°N–33.748°N, 72.980°E–73.105°E`, scale `0.30`):
  - **2,008 OSM elements** → **2,411 road nodes**, **3,089 road edges**, **858 intersections**, **194 streaming chunks**, **2,976 buildings**, **6,113 trees**, **10 hero landmarks**, **33 interactive activities**, and **7 walk-in 3D interiors** (~670 KB total).
  - Covers Sectors F-6, F-7, F-8, F-10, F-11, Blue Area, G-9, G-10, G-11, Faisal Mosque, Daman-e-Koh, Pakistan Monument, Centaurus Mall, and Constitution Avenue.

To regenerate offline city maps from fresh OpenStreetMap data:
```bash
python3 tools/osm_pipeline.py
```

## 2. Procedural PBR Texture Pipeline (`tools/generate_textures.py`)

Generates **40 seamless PBR texture maps** (~4.1 MB) + `icon.png` using Python Pillow + NumPy Sobel height-to-normal computation:
- **Weathered Pakistani Asphalt (`road_asphalt[_normal/_rough].png`)**: Aggregate grain, tar repair seams, cracks, oil stains, amber/white lane markings, and roughness map for dynamic wet-rain reflections.
- **Interlocking Tuff-Tile Sidewalks (`sidewalk_tiles[_normal].png`)**: Beveled hexagonal/brick pedestrian tiles.
- **6 Pakistani Architectural Facade Families** (`Albedo + Tangent-Space Normal + Roughness + Night Emissive`):
  - `facade_residential`: Warm plaster, grilled windows, recessed balconies, AC outdoor units.
  - `facade_commercial`: Reflective blue-green curtain-wall glazing, dark anodized mullions.
  - `facade_bazaar`: Vibrant Pakistani market stalls, corrugated shutter doors, painted columns.
  - `facade_islamabad`: Crisp modernist travertine/white concrete with recessed glass louvers.
  - `facade_colonial`: Saddar sandstone heritage masonry with arched stone colonnades.
  - `facade_industrial`: Corrugated metal cladding and warehouse bay frames for Port Grand / industrial zones.
- **Interior Terrazzo Marble Tiles (`interior_tiles[_normal].png`)** for walk-in restaurants, boutiques, and showrooms.
- **Ground & Terrain PBR Maps**: Coastal sand (`sand_beach[_normal]`), park turf (`grass_park[_normal]`), urban earth (`ground_urban[_normal]`).
- **Pakistani Artwork**: 8 shopfront signboards (`shop_signs_atlas.png`) and authentic Pakistani Truck Art floral/geometric panels (`truck_art.png`).

To regenerate PBR textures:
```bash
python3 tools/generate_textures.py
```

## 3. Synthesized Pakistani Offline & 3D Spatial Audio (`tools/generate_audio.py`)

Generates **26 royalty-free 22050 Hz mono 16-bit WAV clips** (~1.5 MB) using pure Python synthesis:
- **Engines & Driving Telemetry**: Car cruise engine (`engine_car.wav`), Honda CD 70 / rickshaw thumper (`engine_bike.wav`), heavy diesel truck/bus engine (`engine_heavy.wav`), tire screech loop (`tire_screech.wav`), mechanical gear shift (`sfx_gear_shift.wav`), and turn indicator relay click (`sfx_indicator.wav`).
- **Pakistani Horns & Sirens**: Dual-tone car horn (`horn_car.wav`), festive musical Pakistani bus/truck air horn (`horn_bus.wav`), sharp rickshaw/bike double-beep (`horn_rickshaw.wav`), and Rescue 1122 ambulance siren (`siren_1122.wav`).
- **3D Spatial & City Soundscapes**: Karachi coastal hum (`ambient_karachi.wav`), Islamabad Margalla wind & birds (`ambient_islamabad.wav`), monsoon rain (`ambient_rain.wav`), Sea View ocean surf (`ambient_ocean.wav`), Burns Road / Melody Market bazaar chatter (`ambient_bazaar.wav`), and urban construction (`ambient_construction.wav`).
- **Gameplay & Interior SFX**: Footsteps, car door, glass shop door chime (`sfx_door_shop.wav`), collision crash, PKR cash chime, mission start/complete fanfares, UI click, greeting chime, and petrol pump refuel.

To regenerate audio:
```bash
python3 tools/generate_audio.py
```

## 4. Bundled Fonts (Open Licenses)

- `assets/fonts/DejaVuSans.ttf` & `DejaVuSans-Bold.ttf` (DejaVu License)
- `assets/fonts/NotoSansArabic.ttf` (SIL Open Font License 1.1) — configured as a HarfBuzz fallback in `Localization.gd` for native Urdu script rendering (`اردو`).
