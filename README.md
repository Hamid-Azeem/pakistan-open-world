# Pakistan Open World — Karachi & Islamabad (`v2.0.0`) 🇵🇰

**An offline 3D open-world Android driving, exploration & life-simulation game set in Karachi and Islamabad — built with Godot 4.4.1, real OpenStreetMap data, PBR graphics, suspension vehicle physics, walk-in Pakistani interiors, and true multi-touch mobile controls.**

> **100% Offline Gameplay**: Zero login, zero cloud dependency, and **zero `INTERNET` permission** in the Android APK manifest. Every road network, PBR material, 3D interior, vehicle, NPC, spatial audio track, and local save runs natively on your phone.

---

## Gameplay Screenshots (`v2.0.0` Engine Captures)

| Main Menu — Live 3D Showcase | Karachi Clifton — PBR Roads, Cables, Palms & Truck Art |
| :---: | :---: |
| ![Main Menu](docs/screenshots/01_main_menu.png) | ![Karachi Clifton PBR](docs/screenshots/02_karachi_clifton_muqu.png) |

| First-Person Interior Dashboard Driving (Mazar-e-Quaid Sunset) | Walk-In 3D Pakistani Dhaba Interior (Swinging Door & Chairs) |
| :---: | :---: |
| ![First-Person Cockpit](docs/screenshots/03_first_person_interior_driving.png) | ![Walk-In Pakistani Dhaba](docs/screenshots/04_walkin_pakistani_dhaba_interior.png) |

| Islamabad — Cuto at Faisal Mosque & 3-Tier Margalla Pines | Islamabad — Monsoon Rain Wet Reflective Asphalt (Centaurus) |
| :---: | :---: |
| ![Islamabad Faisal Mosque](docs/screenshots/05_islamabad_faisal_mosque_cuto.png) | ![Islamabad Monsoon Rain](docs/screenshots/06_islamabad_monsoon_centaurus.png) |

### Interactive Real OpenStreetMap Full City Map & A* GPS Navigation
![Islamabad Full OSM Map](docs/screenshots/07_islamabad_osm_full_map.png)

---

## Download & Install Android APK (`v2.0.0`)

1. Download the signed Android APK ([`pakistan-open-world.apk`](https://github.com/Hamid-Azeem/pakistan-open-world/releases/download/v2.0.0/pakistan-open-world.apk)) from the [**GitHub Releases (`v2.0.0`)**](https://github.com/Hamid-Azeem/pakistan-open-world/releases/tag/v2.0.0) page.
2. Open the APK on your Android device (**Android 7.0+ / API 24+**, supports both `arm64-v8a` and `armeabi-v7a`).
3. Allow **Install unknown apps** if prompted, tap **Install**, and launch **Pakistan Open World** — 100% offline!

---

## What's Transformed in `v2.0.0`

### 1. Realistic PBR Open World & Walk-In 3D Interiors
- **40 PBR Texture Maps** (`Albedo + Tangent-Space Normal + Roughness + Night Emissive`) across **6 Pakistani architectural facade families** (`Residential`, `Commercial`, `Bazaar`, `Islamabad`, `Saddar Colonial`, `Port Grand Industrial`), weathered asphalt with tar patches/cracks & wet-rain specular shine, and beveled interlocking tuff-tile sidewalks.
- **Architectural & Street Realism**: Rooftop parapet rims, overhead Pakistani water tanks, suburban compound boundary walls, ground-floor shop awnings & signboards, arching 6-frond coastal palms, 3-lobe neem/banyan trees, 3-tier Margalla pines, overhead utility poles & sagging power cables, zebra crosswalks, and **movable `RigidBody3D` street props** (road cones, municipal bins, market crates).
- **Real Walk-In 3D Interiors**: Physical enterable Pakistani restaurants, fashion boutiques, and showrooms with **animated swinging glass/wood doors**, warm interior lighting, marble terrazzo floors, shopkeepers behind counters, **sittable wooden chairs & park benches**, and automatic indoor low-pass acoustic muffling.
- **Dynamic Atmosphere & 5 Graphics Presets**: ACES Filmic tonemapping + HDR bloom, drifting 3D cloud deck, wet-road Monsoon Rain physics, and **`Low / Medium / High / Ultra / Extreme`** presets with individual toggles for Shadows, Clouds, Bloom, Fog, MSAA (Off/2×/4×), and Render Resolution Scale.

### 2. Advanced Suspension Vehicle Physics & 16 Pakistani Vehicles
- **16 Mechanically Distinct Vehicles**: Suzuki Mehran, Alto, Cultus, Honda Civic, Toyota Corolla, Yaris, Honda City, Toyota Fortuner, Honda CD 70, Yamaha YBR 125, Auto-Rickshaw, Qingqi, Karachi W-11 Truck-Art Bus, Suzuki Bolan Delivery Van, **Pakistani Bedford Jingle Truck**, and **Rescue 1122 Emergency Ambulance** (flashing red/blue lightbar & 3D spatial siren).
- **Real Physics**: Mass-weighted acceleration & realistic braking distances (`115 kg` bike → `7,600 kg` Bedford truck), lateral/longitudinal tire friction with wet-road rain slip & tire screech audio, spring-damper suspension heave/dive/squat/body roll (and inward motorcycle lean!), 4/5/6-speed automatic transmission with live RPM & shift audio, steerable front wheels, working brake lights & blinking amber turn indicators, animated swinging driver door, visual hood damage buckling & collision sparks, and physical prop knocking.
- **Multi-Mode Camera System**: Cycle anytime (`CAM` button or `C`) across **3rd-Person Chase**, **Hood Cam**, **First-Person Interior Dashboard Cockpit** (with rotating 3D steering wheel, glowing gauges & muffled cabin acoustics!), plus **3rd-Person / 1st-Person** on foot with impact shake & dynamic FOV.

### 3. Articulated Animations, Intelligent NPCs & Traffic AI
- **Articulated Muqu & Cuto**: Full elbow & knee humanoid joints, smooth idle → walk → sprint blending, turn banking, jump/landing squash, sitting on furniture, door-opening reach, steering animations, stumble reactions, and exact stride-synced footsteps.
- **Intelligent Pakistani NPCs**: Personalities (`calm`, `hurried`, `friendly`, `cautious`), sidewalk walking with crosswalk vehicle-yield checks, organic **NPC-to-NPC Pakistani street conversations** in Roman Urdu / Urdu (`اردو`) / English, time-of-day crowd density, and horn/danger dodge reactions.
- **Advanced Traffic AI**: OSM road-graph lane following, traffic signal compliance, pedestrian awareness, slow-vehicle overtaking, and Rescue 1122 emergency ambulance priority.

### 4. True Multi-Touch Mobile Controls, Inventory & Spatial Audio
- **Independent Multi-Touch Pointer Tracking**: Every finger ID is tracked independently (`InputEventScreenTouch` / `Drag`) — simultaneously walk/run + orbit camera + jump, or hold gas + steer + honk + orbit camera with zero input conflict or accidental button releases.
- **Full Control Customization**: Left-Handed / Right-Handed layout toggle, Button Size Scale, Joystick & Camera Sensitivity, Haptic vibration feedback, safe-area notch margins, and an **interactive Drag-to-Reposition HUD Editor**.
- **Spatial 3D Audio & Dynamic Gameplay**: 26 offline WAV tracks including 3D spatial ocean surf, bazaar chatter, urban construction, tire screech, diesel engines, and interior acoustic muffling; usable **Inventory Bag** (Biryani, Chai, Karahi, Emergency Fuel Can, Repair Kit); 12 city missions + unlimited Taxi & Tez Food Delivery jobs; and **Dynamic Random Open-World Street Events** (stranded motorists, street speed traps, urgent chai drops).

---

## Building from Source & CI/CD

```bash
godot --headless --import --quit
godot --headless -- --autotest
godot --headless --export-release "Android" build/pakistan-open-world-v2.0.0.apk
bash tools/verify_apk.sh build/pakistan-open-world-v2.0.0.apk
```

Every push to `main` or `v*` tag automatically runs [`.github/workflows/build-android-apk.yml`](.github/workflows/build-android-apk.yml) to execute `--autotest`, build and sign the APK, verify with `apksigner` and `aapt2`, and publish release artifacts.

---

## Documentation
- [Technical Architecture](docs/ARCHITECTURE.md)
- [OSM Data & PBR Asset Pipeline](docs/ASSET_PIPELINE.md)
- [Controls & Gameplay Guide](docs/GAMEPLAY_GUIDE.md)

## License & Attributions
MIT License. Map data © OpenStreetMap contributors (ODbL). Fonts: `Noto Sans Arabic` (SIL OFL 1.1) and `DejaVu Sans`.
