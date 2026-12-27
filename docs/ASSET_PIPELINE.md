# Asset & OpenStreetMap Data Pipeline

All game data, maps, textures, audio, and fonts are reproducible, license-clean, and bundled locally for **100% offline gameplay** on Android.

## 1. Real-World OpenStreetMap Pipeline (`tools/osm_pipeline.py`)

- **Source**: Real OpenStreetMap (ODbL) road networks (`motorway`, `trunk`, `primary`, `secondary`, `tertiary`), parks (`leisure=park`), and POIs (`fuel`, `restaurant`, `cafe`, `fast_food`, `marketplace`) downloaded via Overpass API.
- **Karachi Coverage** (`24.782°N–24.922°N, 66.982°E–67.095°E`, scale `0.25`):
  - **6,496 OSM elements** → **5,478 road nodes**, **6,894 road edges**, **1,874 intersections**, **222 streaming chunks**, **3,314 buildings**, **3,116 trees**, **10 hero landmarks**, **33 interactive activities** (~1.07 MB total).
  - Covers Clifton, DHA, Saddar, Gulshan-e-Iqbal, Bahadurabad, Shahrah-e-Faisal, Burns Road, Mazar-e-Quaid, Sea View, and Port Grand.
- **Islamabad Coverage** (`33.660°N–33.748°N, 72.980°E–73.105°E`, scale `0.30`):
  - **2,008 OSM elements** → **2,411 road nodes**, **3,089 road edges**, **858 intersections**, **194 streaming chunks**, **2,976 buildings**, **6,113 trees**, **10 hero landmarks**, **33 interactive activities** (~670 KB total).
  - Covers Sectors F-6, F-7, F-8, F-10, F-11, Blue Area, G-9, G-10, G-11, Faisal Mosque, Daman-e-Koh, Pakistan Monument, Centaurus Mall, and Constitution Avenue.

To regenerate offline city maps from fresh OpenStreetMap data:
```bash
python3 tools/osm_pipeline.py
```

## 2. Procedural Textures & Pakistani Artwork (`tools/generate_textures.py`)

Generates 16 seamless textures + `icon.png` using Python Pillow:
- Road asphalt with Pakistani amber/white lane markings & curbs (`road_asphalt.png`)
- Interlocking tuff-tile sidewalks (`sidewalk_tiles.png`)
- 4 Pakistani architectural facade families + paired nighttime window emissive masks (`facade_{residential,commercial,bazaar,islamabad}[_emissive].png`)
- 8 colorful Pakistani shopfront signboards (`shop_signs_atlas.png`)
- Authentic Pakistani Truck Art geometric floral panels (`truck_art.png`) applied to decorative buses, auto-rickshaws, Port Grand, and Burns Road arches
- Coastal sand, green park turf, and urban ground textures

To regenerate textures:
```bash
python3 tools/generate_textures.py
```

## 3. Synthesized Pakistani Offline Audio (`tools/generate_audio.py`)

Generates 17 royalty-free 22050 Hz mono 16-bit WAV clips using pure Python synthesis:
- Horns: dual-tone Pakistani car horn (`horn_car.wav`), festive melodic Pakistani bus/truck air horn (`horn_bus.wav`), sharp rickshaw/bike double-beep (`horn_rickshaw.wav`)
- Seamless loopable engines: car cruise rumble (`engine_car.wav`), Honda CD 70 / rickshaw thumper (`engine_bike.wav`)
- City soundscapes: Karachi coastal breeze + urban hum (`ambient_karachi.wav`), Islamabad Margalla wind + birdsong (`ambient_islamabad.wav`), monsoon rain (`ambient_rain.wav`)
- Gameplay SFX: footsteps, car door, crash, PKR cash chime, mission start/complete fanfares, UI click, greeting chime, petrol pump refuel

To regenerate audio:
```bash
python3 tools/generate_audio.py
```

## 4. Bundled Fonts (Open Licenses)

- `assets/fonts/DejaVuSans.ttf` & `DejaVuSans-Bold.ttf` (DejaVu License)
- `assets/fonts/NotoSansArabic.ttf` (SIL Open Font License 1.1) — configured as a HarfBuzz fallback in `Localization.gd` for native Urdu script rendering (`اردو`).
