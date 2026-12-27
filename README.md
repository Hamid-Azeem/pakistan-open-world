# Pakistan Open World — Karachi & Islamabad 🇵🇰

**An offline 3D open-world Android exploration & driving game set in two real Pakistani cities — Karachi and Islamabad — built with Godot 4.4.1 and real OpenStreetMap geographical data.**

> **100% Offline Gameplay**: Zero login, zero cloud dependency, and **zero `INTERNET` permission** in the Android APK manifest. Every city road network, 3D landmark, vehicle, NPC dialogue, audio track, and local save runs natively on your Android phone.

---

## Gameplay Screenshots (Captured Directly from the Engine)

| Main Menu — City & Character Selection | Karachi — Muqu at Clifton & Teen Talwar |
| :---: | :---: |
| ![Main Menu](docs/screenshots/01_main_menu.png) | ![Karachi Clifton Muqu](docs/screenshots/02_karachi_clifton_muqu.png) |

| Karachi — Driving Corolla to Mazar-e-Quaid at Sunset | Authentic Pakistani NPC Dialogue (Roman Urdu & اردو) |
| :---: | :---: |
| ![Karachi Mazar-e-Quaid](docs/screenshots/03_karachi_mazar_e_quaid_driving.png) | ![Pakistani NPC Dialogue](docs/screenshots/04_pakistani_npc_dialogue.png) |

| Islamabad — Cuto at Faisal Mosque & Margalla Hills | Islamabad — Driving Honda Civic Past Centaurus Mall |
| :---: | :---: |
| ![Islamabad Faisal Mosque](docs/screenshots/05_islamabad_faisal_mosque_cuto.png) | ![Islamabad Centaurus Mall](docs/screenshots/06_islamabad_centaurus_blue_area.png) |

### Live Interactive Real OpenStreetMap City Map & A* GPS Navigation
![Islamabad Full OSM Map](docs/screenshots/07_islamabad_osm_full_map.png)

---

## Download & Install Android APK

1. Download the signed Android APK ([`pakistan-open-world.apk`](https://github.com/Hamid-Azeem/pakistan-open-world/releases/download/v1.0.0/pakistan-open-world.apk), ~52 MB) from the [**GitHub Releases**](https://github.com/Hamid-Azeem/pakistan-open-world/releases/tag/v1.0.0) page.
2. Transfer the APK to your Android phone (Android 7.0+ / API 24+, supports both `arm64-v8a` and `armeabi-v7a`).
3. On your Android device, tap the downloaded APK file. If prompted, allow **Install unknown apps** for your browser or file manager.
4. Tap **Install**, then launch **Pakistan Open World** — no internet connection required!

---

## Implemented Features

### 1. Two Real-World Pakistani Cities (OpenStreetMap Data)
Both cities are built from **real OpenStreetMap road networks, parks, and POIs** via `tools/osm_pipeline.py` and streamed dynamically in `250m × 250m` spatial chunks (**only one city is ever loaded in memory at a time**):
- **Karachi (کراچی)** — 6,496 OSM elements, 5,478 road nodes, 6,894 road edges, 222 streaming chunks, 3,314 buildings, 3,116 palm/neem trees, and the animated Arabian Sea:
  - **Districts & Landmarks**: Clifton (Teen Talwar, Dolmen Waterfront Mall), DHA, Saddar (Empress Market Clock Tower), Gulshan-e-Iqbal, Bahadurabad (Char Minar), Shahrah-e-Faisal, Burns Road Food Street, Mazar-e-Quaid, Sea View Clifton Beach, and Port Grand Waterfront.
- **Islamabad (اسلام آباد)** — 2,008 OSM elements, 2,411 road nodes, 3,089 road edges, 194 streaming chunks, 2,976 buildings, 6,113 pines & broadleaf trees, and the 3D Margalla Hills terrain ridge:
  - **Sectors & Landmarks**: F-6 (Super Market), F-7 (Jinnah Super), F-8, F-10, F-11, Blue Area (Jinnah Avenue), G-9 (Karachi Company), G-10, G-11, Faisal Mosque, Daman-e-Koh (elevated Margalla Hills viewpoint), Pakistan Monument (Shakarparian Hill), The Centaurus Mall (3-tower skyline), and Constitution Avenue / Parliament House.

### 2. Two Playable Pakistani Characters (Live Switching & Outfits)
- **Muqu (Male)** — Modern Pakistani casual style with 4 customizable outfits (*Karachi Street Casual*, *Classic Shalwar Kameez + Waistcoat*, *Margalla Smart Jacket*, *Green Team Jersey*).
- **Cuto (Female)** — Culturally authentic modern Pakistani attire with flowing dupatta and 4 customizable outfits (*Modern Embroidered Kurti*, *Emerald Shalwar Kameez*, *F-7 Pastel Cardigan*, *Festive Coral & Gold*).
- Full third-person smooth orbit camera, walking, sprinting, jumping, vehicle entry/exit, waving/interaction animations, and live **Muqu ⇄ Cuto** character switching.

### 3. 14 Recognizable Pakistani Vehicles & Traffic AI
- **Cars & SUVs**: Suzuki Mehran, Suzuki Alto, Suzuki Cultus, Honda Civic, Toyota Corolla, Toyota Yaris, Honda City, Toyota Fortuner.
- **Bikes, Rickshaws, Bus & Van**: Honda CD 70, Yamaha YBR 125, Auto-Rickshaw, Qingqi Rickshaw, Karachi W-11 Decorative Truck-Art Bus, and Suzuki Bolan Delivery Van.
- Arcade-realistic driving physics, slope pitching up Daman-e-Koh, fuel system with low-fuel alerts, vehicle damage & smoke, night headlights, Pakistani vehicle horns (including iconic melodic bus horn & double-beep rickshaw horn!), and live OSM road-graph AI traffic obeying intersections & traffic lights.

### 4. Pakistani NPCs & Trilingual Dialogue
- Autonomous Pakistani pedestrians walking sidewalks, pausing at shops, and dynamically reacting to vehicle horns and close passes.
- Natural **Roman Urdu**, native **Urdu script (`اردو`)** with bundled `NotoSansArabic.ttf`, and **English** — switchable anytime:
  - *"Assalam-o-Alaikum!"*, *"Bhai, kidhar jana hai?"*, *"Baji, aapko kahin jana hai?"*, *"Oye bhai, zara side pe!"*, *"Karachi ka traffic dekha hai?"*, *"Yaar, petrol khatam hone wala hai."*, *"Chalo bhai, jaldi karo!"* and dozens more city- and character-aware lines.

### 5. Missions, Open-World Activities & PKR Economy
- **12 Handcrafted City Missions** (Story, Checkpoint Races, Valet Parking Challenges, Landmark Exploration) + **Unlimited Dynamic Taxi Rides & Tez Food Deliveries**.
- **Interactive Locations**: Restaurants & Quetta Chai Dhabas (buy Biryani, Bun Kabab, Chai, Karahi, Lassi), PSO Petrol Stations (refuel & repair), Malls/Boutiques (unlock & equip outfits), Pakistani Motors Showrooms (buy & drive all 14 vehicles), Parks, and 10 Hidden Heritage Stars per city.
- **Navigation**: Live vector OSM Minimap, real-time **A* shortest-path GPS route**, glowing 3D sky waypoint beacons, and an interactive **Full City Map** with custom GPS waypoints and Fast Travel.

### 6. Dynamic Atmosphere, Mobile Controls & Offline Persistence
- 24-hour Day/Night cycle with automatic glowing night windows, streetlights, and headlights + Weather presets (*Clear*, *Haze*, *Monsoon Rain*, *Mist*).
- Responsive multi-touch Android HUD (Virtual Analog Joystick, Steering Buttons or Joystick mode, Gas/Brake/Horn/Lights/Jump/Sprint/Interact/Enter Vehicle, touch-drag 360° camera).
- 100% offline JSON save (`user://pakistan_open_world_save.json`) persisting active city, character, PKR balance, outfits, discovered landmarks, stars, missions, positions per city, and settings.

---

## Building from Source & CI/CD

### Prerequisites
- [Godot 4.4.1-stable](https://github.com/godotengine/godot/releases/tag/4.4.1-stable) + Godot 4.4.1 Android Export Templates
- JDK 17+ / 21 (`keytool`) & Android SDK Build-Tools (`apksigner`, `aapt2`)
- Python 3.10+ with `Pillow` (optional — only needed to regenerate OSM chunks, textures, or WAV audio)

### Build Commands
```bash
# 1. Import resources & run the automated headless verification test suite
godot --headless --import --quit
godot --headless -- --autotest

# 2. Export signed Android APK
godot --headless --export-release "Android" build/pakistan-open-world-v1.0.0.apk

# 3. Verify APK signature, manifest permissions, ABIs, and bundled maps
bash tools/verify_apk.sh build/pakistan-open-world-v1.0.0.apk
```

### Automated GitHub Actions Build
Every push to `main`, pull request, or `v*` tag automatically runs [`.github/workflows/build-android-apk.yml`](.github/workflows/build-android-apk.yml) to import resources, execute `--autotest`, export & sign the Android APK, verify it with `apksigner` and `aapt2`, and publish build artifacts / release APKs.

---

## Documentation
- [Technical Architecture](docs/ARCHITECTURE.md)
- [OSM Data & Asset Pipeline](docs/ASSET_PIPELINE.md)
- [Controls & Gameplay Guide](docs/GAMEPLAY_GUIDE.md)

---

## Known Limitations
- **Stylized Procedural 3D Art**: Characters, buildings, vehicles, and landmarks use stylized low-poly procedural geometry and procedural textures to stay lightweight (~50–65 MB APK), completely offline, and smooth on mid-range Android GPUs rather than photorealistic photogrammetry.
- **Compressed Open-World Map Scale**: Real-world OpenStreetMap coordinates are scaled (`0.25×` Karachi, `0.30×` Islamabad) in the style of classic GTA maps so players can drive seamlessly between all major districts (e.g., Sea View → Mazar-e-Quaid → Gulshan-e-Iqbal, or F-11 → Blue Area → Daman-e-Koh) in a few minutes while preserving recognizable geography and real road layouts.
- **Synthesized Audio & Text Dialogue**: Vehicle horns, engines, ambient cityscapes, and SFX are procedurally synthesized WAVs; NPC dialogues are delivered via floating 3D speech bubbles and trilingual interactive text modals rather than full voice-acted studio recordings.
- **Device Testing**: The APK build, signature (`apksigner`), manifest/ABI metadata (`aapt2`), zero-internet offline verification, and headless/OpenGL3 3D runtime tests were verified in the automated Linux build environment; real-device thermal/touch tuning on physical Android handsets can be refined further based on community feedback.

---

## License & Attributions
Released under the [MIT License](LICENSE).
- Map data © [OpenStreetMap](https://www.openstreetmap.org/copyright) contributors (ODbL).
- Fonts: `Noto Sans Arabic` (SIL OFL 1.1) and `DejaVu Sans`.
