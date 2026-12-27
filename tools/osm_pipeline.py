#!/usr/bin/env python3
"""
Pakistan Open World — Real-World OpenStreetMap (OSM) City Data Pipeline.

Fetches real road networks, landuse/parks, and Points of Interest (restaurants,
petrol stations, markets, malls, mosques) from OpenStreetMap Overpass API for:
  1. Karachi (Clifton, DHA, Saddar, Gulshan-e-Iqbal, Bahadurabad, Shahrah-e-Faisal,
     Burns Road, Mazar-e-Quaid, Sea View, Port Grand)
  2. Islamabad (F-6, F-7, F-8, F-10, F-11, Blue Area, G-9, G-10, G-11,
     Faisal Mosque, Daman-e-Koh, Pakistan Monument, Centaurus Mall, Constitution Avenue)

Projects WGS84 coordinates into optimized chunked 3D open-world datasets stored
locally under assets/maps/<city>/ so the Android game runs 100% offline.
"""

import json
import math
import os
import random
import sys
import time
import urllib.parse
import urllib.request
from collections import defaultdict

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MAPS_DIR = os.path.join(ROOT, "assets", "maps")
RAW_CACHE_DIR = os.path.join(ROOT, "tmp", "osm_cache")
os.makedirs(RAW_CACHE_DIR, exist_ok=True)

OVERPASS_MIRRORS = [
    "https://maps.mail.ru/osm/tools/overpass/api/interpreter",
    "https://overpass.kumi.systems/api/interpreter",
    "https://overpass.private.coffee/api/interpreter",
    "https://overpass-api.de/api/interpreter",
]

CHUNK_SIZE = 250.0  # meters per streaming chunk

ROAD_CLASS_SPEC = {
    "motorway":      {"class": 0, "width": 16.0, "lanes": 4},
    "motorway_link": {"class": 1, "width": 11.0, "lanes": 2},
    "trunk":         {"class": 0, "width": 15.0, "lanes": 4},
    "trunk_link":    {"class": 1, "width": 10.5, "lanes": 2},
    "primary":       {"class": 1, "width": 13.0, "lanes": 3},
    "primary_link":  {"class": 2, "width": 9.5,  "lanes": 2},
    "secondary":     {"class": 2, "width": 10.5, "lanes": 2},
    "secondary_link":{"class": 3, "width": 8.5,  "lanes": 2},
    "tertiary":      {"class": 3, "width": 8.5,  "lanes": 2},
    "residential":   {"class": 4, "width": 7.0,  "lanes": 2},
    "unclassified":  {"class": 3, "width": 7.5,  "lanes": 2},
}

# ============================================================================
# Deterministic terrain height function (mirrored verbatim in CityManager.gd!)
# ============================================================================
def get_terrain_height(city_id: str, x: float, z: float) -> float:
    if city_id == "karachi":
        # Mazar-e-Quaid gentle ceremonial mound around (158, -568)
        dx_m = x - 158.0
        dz_m = z - (-568.0)
        d2_m = dx_m * dx_m + dz_m * dz_m
        mazar_hill = 5.5 * math.exp(-d2_m / (220.0 * 220.0))

        # Coastal slope toward Arabian Sea (south-west Sea View & Port Grand)
        # Coastline roughly runs along z = 1480 - 0.55 * (x + 150)
        coast_z = 1760.0 - 0.35 * x
        if z > coast_z - 120.0:
            t = min(1.0, max(0.0, (z - (coast_z - 120.0)) / 240.0))
            coastal = -3.2 * (t * t)
        else:
            coastal = 0.0
        return round(mazar_hill + coastal, 3)

    elif city_id == "islamabad":
        # Margalla Hills rise dramatically north of Margalla Road (z < -780)
        # Daman-e-Koh sits around (378, -1140)
        margalla = 0.0
        if z < -760.0:
            t = (-760.0 - z) / 520.0
            margalla = 68.0 * (t ** 1.45)
            # Natural ridge undulation
            ridge = 14.0 * math.sin(x * 0.0022 + 0.6) * min(1.0, t * 1.4)
            margalla += max(0.0, ridge)

        # Gentle base slope from south (G-sectors) upward toward Margalla foothills
        slope = max(0.0, (-z + 400.0) * 0.0045)

        # Shakarparian / Pakistan Monument hill around (745, 396)
        dx_p = x - 745.0
        dz_p = z - 396.0
        d2_p = dx_p * dx_p + dz_p * dz_p
        monument_hill = 24.0 * math.exp(-d2_p / (260.0 * 260.0))

        return round(slope + margalla + monument_hill, 3)

    return 0.0


# ============================================================================
# City Specifications with REAL WGS84 GPS coordinates
# ============================================================================
CITIES = {
    "karachi": {
        "display_name": "Karachi",
        "urdu_name": "کراچی",
        "subtitle": "City of Lights — Bustling Coastal Metropolis",
        "origin_lat": 24.8550,
        "origin_lon": 67.0350,
        "scale": 0.25,  # 1 real km = 250 game meters
        "bbox": (24.782, 66.982, 24.922, 67.095),  # (south, west, north, east)
        "spawn_latlon": (24.8325, 67.0342),  # Clifton Teen Talwar area
        "districts": [
            {"id": "clifton", "name": "Clifton", "urdu": "کلفٹن", "lat": 24.8329, "lon": 67.0338, "radius": 420, "style": "upscale", "desc": "Upscale coastal avenues, Teen Talwar & Dolmen Mall"},
            {"id": "dha", "name": "DHA (Defence)", "urdu": "ڈی ایچ اے", "lat": 24.8055, "lon": 67.0580, "radius": 550, "style": "suburban_modern", "desc": "Wide leafy boulevards, Zamzama cafes & modern homes"},
            {"id": "saddar", "name": "Saddar", "urdu": "صدر", "lat": 24.8632, "lon": 67.0268, "radius": 380, "style": "heritage_bazaar", "desc": "Historic heart of Karachi, Empress Market & dense bazaars"},
            {"id": "gulshan", "name": "Gulshan-e-Iqbal", "urdu": "گلشنِ اقبال", "lat": 24.9110, "lon": 67.0815, "radius": 520, "style": "residential_dense", "desc": "Lively residential blocks, University Road & markets"},
            {"id": "bahadurabad", "name": "Bahadurabad", "urdu": "بہادرآباد", "lat": 24.8819, "lon": 67.0685, "radius": 360, "style": "commercial_bazaar", "desc": "Famous Char Minar roundabout, eateries & shopping"},
            {"id": "shahrah_e_faisal", "name": "Shahrah-e-Faisal", "urdu": "شاہراہِ فیصل", "lat": 24.8635, "lon": 67.0620, "radius": 450, "style": "highrise", "desc": "Karachi's iconic multi-lane business expressway"},
            {"id": "burns_road", "name": "Burns Road", "urdu": "برنس روڈ", "lat": 24.8568, "lon": 67.0165, "radius": 300, "style": "food_street", "desc": "Legendary late-night biryani, nihari & bun kabab street"},
            {"id": "mazar_district", "name": "Mazar-e-Quaid", "urdu": "مزارِ قائد", "lat": 24.8754, "lon": 67.0410, "radius": 340, "style": "monument", "desc": "National mausoleum of Quaid-e-Azam & grand gardens"},
            {"id": "sea_view", "name": "Sea View", "urdu": "سی ویو", "lat": 24.7945, "lon": 67.0345, "radius": 480, "style": "beachfront", "desc": "Clifton Beach promenade along the Arabian Sea"},
            {"id": "port_grand", "name": "Port Grand", "urdu": "پورٹ گرینڈ", "lat": 24.8473, "lon": 66.9896, "radius": 350, "style": "waterfront", "desc": "Festive harbor promenade & culinary boardwalk"},
        ],
        "landmarks": [
            {"id": "mazar_e_quaid", "name": "Mazar-e-Quaid", "urdu": "مزارِ قائد", "type": "mazar_e_quaid", "lat": 24.8754, "lon": 67.0410, "yaw": 0.0, "radius": 85, "reward_pkr": 500, "desc": "White marble mausoleum of Pakistan's founder Quaid-e-Azam Muhammad Ali Jinnah."},
            {"id": "teen_talwar", "name": "Teen Talwar (Clifton)", "urdu": "تین تلوار", "type": "teen_talwar", "lat": 24.8329, "lon": 67.0338, "yaw": 0.0, "radius": 45, "reward_pkr": 300, "desc": "Iconic Three Swords marble monument symbolizing Unity, Faith, and Discipline."},
            {"id": "empress_market", "name": "Empress Market (Saddar)", "urdu": "ایمپریس مارکیٹ", "type": "empress_market", "lat": 24.8632, "lon": 67.0268, "yaw": 0.2, "radius": 65, "reward_pkr": 400, "desc": "Historic Victorian clocktower bazaar in the heart of Saddar."},
            {"id": "char_minar", "name": "Char Minar (Bahadurabad)", "urdu": "چار مینار", "type": "char_minar", "lat": 24.8819, "lon": 67.0685, "yaw": 0.0, "radius": 45, "reward_pkr": 300, "desc": "Beloved four-minaret roundabout landmark of Bahadurabad."},
            {"id": "sea_view_promenade", "name": "Sea View Clifton Beach", "urdu": "سی ویو کلفٹن", "type": "sea_view", "lat": 24.7937, "lon": 67.0345, "yaw": -0.35, "radius": 90, "reward_pkr": 400, "desc": "Golden sandy promenade where Karachi gathers for sea breeze & sunsets."},
            {"id": "port_grand_pier", "name": "Port Grand Waterfront", "urdu": "پورٹ گرینڈ", "type": "port_grand", "lat": 24.8473, "lon": 66.9896, "yaw": 0.4, "radius": 75, "reward_pkr": 450, "desc": "Harborfront cultural boardwalk illuminated by festive lanterns."},
            {"id": "burns_road_gate", "name": "Burns Road Food Street", "urdu": "برنس روڈ فوڈ اسٹریٹ", "type": "burns_road", "lat": 24.8568, "lon": 67.0165, "yaw": 0.0, "radius": 55, "reward_pkr": 350, "desc": "Karachi's most iconic culinary street famous for biryani and nihari."},
            {"id": "dolmen_clifton", "name": "Dolmen Waterfront Mall", "urdu": "ڈولمن مال", "type": "mall_tower", "lat": 24.8020, "lon": 67.0305, "yaw": -0.3, "radius": 70, "reward_pkr": 350, "desc": "Premier beachfront shopping complex along Clifton Marine Promenade."},
            {"id": "shahrah_faisal_hub", "name": "Shahrah-e-Faisal Business Hub", "urdu": "شاہراہِ فیصل", "type": "office_tower", "lat": 24.8628, "lon": 67.0615, "yaw": 0.15, "radius": 65, "reward_pkr": 350, "desc": "Towering corporate skyline lining Karachi's main arterial expressway."},
            {"id": "gulshan_civic", "name": "Gulshan-e-Iqbal Civic Plaza", "urdu": "گلشنِ اقبال", "type": "civic_plaza", "lat": 24.9045, "lon": 67.0765, "yaw": 0.0, "radius": 65, "reward_pkr": 350, "desc": "Bustling community landmark and transit hub of Gulshan-e-Iqbal."},
        ],
        "curated_activities": [
            {"id": "khi_rest_burns", "type": "restaurant", "name": "Burns Road Royal Biryani & Nihari", "urdu": "برنس روڈ بریانی", "lat": 24.8565, "lon": 67.0172, "district": "Burns Road"},
            {"id": "khi_rest_bahadur", "type": "restaurant", "name": "Bahadurabad Quetta Chai & Paratha", "urdu": "کوئٹہ چائے ہوٹل", "lat": 24.8812, "lon": 67.0695, "district": "Bahadurabad"},
            {"id": "khi_rest_dha", "type": "restaurant", "name": "Zamzama BBQ & Karahi Lounge", "urdu": "زمزمہ کڑاہی", "lat": 24.8125, "lon": 67.0410, "district": "DHA"},
            {"id": "khi_rest_seaview", "type": "restaurant", "name": "Sea View Corn & Gola Ganda Stall", "urdu": "سی ویو گولا گنڈا", "lat": 24.7955, "lon": 67.0362, "district": "Sea View"},
            {"id": "khi_rest_portgrand", "type": "restaurant", "name": "Port Grand Harbor Grill", "urdu": "پورٹ گرینڈ گرل", "lat": 24.8478, "lon": 66.9912, "district": "Port Grand"},
            {"id": "khi_fuel_clifton", "type": "petrol", "name": "PSO Fuel Station — Clifton", "urdu": "پی ایس او پٹرول پمپ", "lat": 24.8280, "lon": 67.0365, "district": "Clifton"},
            {"id": "khi_fuel_faisal", "type": "petrol", "name": "PakFuel Express — Shahrah-e-Faisal", "urdu": "پاک فیول اسٹیشن", "lat": 24.8638, "lon": 67.0580, "district": "Shahrah-e-Faisal"},
            {"id": "khi_fuel_dha", "type": "petrol", "name": "DHA Khayaban Fuel & Auto Care", "urdu": "ڈی ایچ اے پٹرول پمپ", "lat": 24.8068, "lon": 67.0550, "district": "DHA"},
            {"id": "khi_fuel_gulshan", "type": "petrol", "name": "Gulshan University Rd Petrol Pump", "urdu": "گلشن پٹرول پمپ", "lat": 24.9095, "lon": 67.0790, "district": "Gulshan-e-Iqbal"},
            {"id": "khi_mall_dolmen", "type": "mall", "name": "Clifton Fashion Galleria", "urdu": "کلفٹن فیشن مال", "lat": 24.8032, "lon": 67.0320, "district": "Clifton"},
            {"id": "khi_mall_zainab", "type": "mall", "name": "Saddar Zainab Market Boutique", "urdu": "زینب مارکیٹ صدر", "lat": 24.8555, "lon": 67.0285, "district": "Saddar"},
            {"id": "khi_showroom_clifton", "type": "showroom", "name": "Karachi Motors Showroom — Clifton", "urdu": "کراچی موٹرز شوروم", "lat": 24.8350, "lon": 67.0360, "district": "Clifton"},
            {"id": "khi_showroom_faisal", "type": "showroom", "name": "Shahrah-e-Faisal Auto Plaza", "urdu": "آٹو پلازہ", "lat": 24.8655, "lon": 67.0650, "district": "Shahrah-e-Faisal"},
            {"id": "khi_park_ibnqasim", "type": "park", "name": "Bagh Ibn-e-Qasim Park", "urdu": "باغِ ابنِ قاسم", "lat": 24.8120, "lon": 67.0280, "district": "Clifton"},
            {"id": "khi_park_hillpark", "type": "park", "name": "Hill Park Gardens", "urdu": "ہل پارک", "lat": 24.8720, "lon": 67.0720, "district": "Bahadurabad"},
        ],
    },
    "islamabad": {
        "display_name": "Islamabad",
        "urdu_name": "اسلام آباد",
        "subtitle": "The Green Capital — Organized Sectors & Margalla Hills",
        "origin_lat": 33.7050,
        "origin_lon": 73.0420,
        "scale": 0.30,  # 1 real km = 300 game meters
        "bbox": (33.660, 72.980, 33.748, 73.105),
        "spawn_latlon": (33.7125, 73.0585),  # Blue Area / F-7 Jinnah Avenue
        "districts": [
            {"id": "f6", "name": "Sector F-6", "urdu": "سیکٹر ایف 6", "lat": 33.7302, "lon": 73.0762, "radius": 340, "style": "sector_green", "desc": "Super Market, Kohsar cafes & tranquil leafy streets"},
            {"id": "f7", "name": "Sector F-7", "urdu": "سیکٹر ایف 7", "lat": 33.7215, "lon": 73.0562, "radius": 350, "style": "sector_upscale", "desc": "Jinnah Super Market, bookshops & upscale villas"},
            {"id": "f8", "name": "Sector F-8", "urdu": "سیکٹر ایف 8", "lat": 33.7115, "lon": 73.0405, "radius": 350, "style": "sector_green", "desc": "F-8 Markaz near Centaurus & Fatima Jinnah Park"},
            {"id": "f10", "name": "Sector F-10", "urdu": "سیکٹر ایف 10", "lat": 33.6962, "lon": 73.0122, "radius": 360, "style": "sector_green", "desc": "Organized residential sector & bustling F-10 Markaz"},
            {"id": "f11", "name": "Sector F-11", "urdu": "سیکٹر ایف 11", "lat": 33.6845, "lon": 72.9895, "radius": 360, "style": "sector_modern", "desc": "Modern western sector with sweeping Margalla views"},
            {"id": "blue_area", "name": "Blue Area", "urdu": "بلیو ایریا", "lat": 33.7130, "lon": 73.0630, "radius": 420, "style": "blue_area", "desc": "Jinnah Avenue commercial spine of glass office towers"},
            {"id": "g9", "name": "Sector G-9 (Karachi Co.)", "urdu": "سیکٹر جی 9", "lat": 33.6889, "lon": 73.0338, "radius": 350, "style": "sector_bazaar", "desc": "Lively Karachi Company market & central city hub"},
            {"id": "g10", "name": "Sector G-10", "urdu": "سیکٹر جی 10", "lat": 33.6795, "lon": 73.0155, "radius": 350, "style": "sector_green", "desc": "Spacious family neighborhoods & G-10 Markaz"},
            {"id": "g11", "name": "Sector G-11", "urdu": "سیکٹر جی 11", "lat": 33.6685, "lon": 72.9990, "radius": 360, "style": "sector_green", "desc": "Peaceful southern sector along Srinagar Highway"},
            {"id": "faisal_mosque_area", "name": "Faisal Mosque Precinct", "urdu": "فیصل مسجد", "lat": 33.7297, "lon": 73.0372, "radius": 340, "style": "monument", "desc": "Iconic national mosque nestled under Margalla Hills"},
            {"id": "daman_e_koh", "name": "Daman-e-Koh", "urdu": "دامنِ کوہ", "lat": 33.7393, "lon": 73.0556, "radius": 360, "style": "mountain_view", "desc": "Scenic Margalla hilltop viewpoint overlooking all of Islamabad"},
            {"id": "pakistan_monument", "name": "Pakistan Monument", "urdu": "پاکستان مونیومنٹ", "lat": 33.6931, "lon": 73.0689, "radius": 360, "style": "monument", "desc": "Shakarparian Hill national heritage lotus monument"},
            {"id": "centaurus_area", "name": "Centaurus Precinct", "urdu": "سینٹورس", "lat": 33.7077, "lon": 73.0499, "radius": 260, "style": "blue_area", "desc": "Iconic three-tower shopping & luxury complex on Jinnah Ave"},
            {"id": "constitution_ave", "name": "Constitution Avenue", "urdu": "شاہراہِ دستور", "lat": 33.7308, "lon": 73.0955, "radius": 420, "style": "ceremonial", "desc": "Grand boulevard of Parliament House & Supreme Court"},
        ],
        "landmarks": [
            {"id": "faisal_mosque", "name": "Faisal Mosque", "urdu": "فیصل مسجد", "type": "faisal_mosque", "lat": 33.7297, "lon": 73.0372, "yaw": 0.45, "radius": 95, "reward_pkr": 550, "desc": "Pakistan's iconic white Bedouin-tent mosque with four soaring minarets."},
            {"id": "daman_e_koh_view", "name": "Daman-e-Koh Viewpoint", "urdu": "دامنِ کوہ", "type": "daman_e_koh", "lat": 33.7393, "lon": 73.0556, "yaw": 0.0, "radius": 75, "reward_pkr": 500, "desc": "Mountain terrace perched high in the Margalla Hills with panoramic city views."},
            {"id": "pakistan_monument_lm", "name": "Pakistan Monument", "urdu": "پاکستان مونیومنٹ", "type": "pakistan_monument", "lat": 33.6931, "lon": 73.0689, "yaw": -0.2, "radius": 80, "reward_pkr": 500, "desc": "Blooming marble petal monument celebrating Pakistan's provinces and heritage."},
            {"id": "centaurus_mall", "name": "The Centaurus Mall", "urdu": "سینٹورس مال", "type": "centaurus_mall", "lat": 33.7077, "lon": 73.0499, "yaw": -0.45, "radius": 75, "reward_pkr": 450, "desc": "Futuristic three-tower skyscraper and premier shopping hub on Jinnah Avenue."},
            {"id": "constitution_parliament", "name": "Constitution Avenue & Parliament", "urdu": "شاہراہِ دستور", "type": "parliament", "lat": 33.7308, "lon": 73.0955, "yaw": -0.45, "radius": 90, "reward_pkr": 450, "desc": "Ceremonial avenue housing Pakistan's Parliament and national institutions."},
            {"id": "jinnah_super", "name": "F-7 Jinnah Super Market", "urdu": "جناح سپر مارکیٹ", "type": "markaz_plaza", "lat": 33.7215, "lon": 73.0562, "yaw": 0.0, "radius": 55, "reward_pkr": 300, "desc": "Islamabad's vibrant shopping, bookshop and cafe square."},
            {"id": "super_market_f6", "name": "F-6 Super Market", "urdu": "سپر مارکیٹ ایف 6", "type": "markaz_plaza", "lat": 33.7302, "lon": 73.0762, "yaw": 0.0, "radius": 55, "reward_pkr": 300, "desc": "Tree-lined heritage market plaza at the heart of Sector F-6."},
            {"id": "karachi_company_g9", "name": "G-9 Karachi Company", "urdu": "کراچی کمپنی جی 9", "type": "markaz_plaza", "lat": 33.6889, "lon": 73.0338, "yaw": 0.0, "radius": 60, "reward_pkr": 300, "desc": "Bustling commercial center famous for electronics, fabrics, and pulao."},
            {"id": "fatima_jinnah_park", "name": "Fatima Jinnah Park (F-9)", "urdu": "فاطمہ جناح پارک", "lat": 33.7025, "lon": 73.0250, "type": "park_pavilion", "yaw": 0.0, "radius": 90, "reward_pkr": 350, "desc": "Expansive green recreational sanctuary in the center of Islamabad."},
            {"id": "f10_markaz_lm", "name": "F-10 Markaz Promenade", "urdu": "ایف 10 مرکز", "type": "markaz_plaza", "lat": 33.6962, "lon": 73.0122, "yaw": 0.0, "radius": 55, "reward_pkr": 300, "desc": "Popular western sector commercial hub with bakeries and cafes."},
        ],
        "curated_activities": [
            {"id": "isb_rest_f7", "type": "restaurant", "name": "F-7 Kohsar Chai & Espresso House", "urdu": "ایف 7 چائے کیفے", "lat": 33.7222, "lon": 73.0575, "district": "Sector F-7"},
            {"id": "isb_rest_blue", "type": "restaurant", "name": "Blue Area Savour Pulao & Kabab", "urdu": "بلیو ایریا پلاؤ", "lat": 33.7138, "lon": 73.0642, "district": "Blue Area"},
            {"id": "isb_rest_daman", "type": "restaurant", "name": "Margalla Viewpoint Tea Terrace", "urdu": "مارگلہ ٹی ٹیرس", "lat": 33.7385, "lon": 73.0548, "district": "Daman-e-Koh"},
            {"id": "isb_rest_g9", "type": "restaurant", "name": "G-9 Karachi Company Chapli Kabab", "urdu": "جی 9 چپلی کباب", "lat": 33.6895, "lon": 73.0345, "district": "Sector G-9 (Karachi Co.)"},
            {"id": "isb_rest_f10", "type": "restaurant", "name": "F-10 Markaz Karahi & Naan", "urdu": "ایف 10 کڑاہی", "lat": 33.6968, "lon": 73.0130, "district": "Sector F-10"},
            {"id": "isb_fuel_blue", "type": "petrol", "name": "PSO Capital Station — Blue Area", "urdu": "پی ایس او بلیو ایریا", "lat": 33.7118, "lon": 73.0590, "district": "Blue Area"},
            {"id": "isb_fuel_f8", "type": "petrol", "name": "F-8 Jinnah Avenue Fuel Stop", "urdu": "ایف 8 پٹرول پمپ", "lat": 33.7092, "lon": 73.0435, "district": "Sector F-8"},
            {"id": "isb_fuel_f10", "type": "petrol", "name": "F-10 Margalla Petrol Pump", "urdu": "ایف 10 پٹرول پمپ", "lat": 33.6948, "lon": 73.0155, "district": "Sector F-10"},
            {"id": "isb_fuel_g10", "type": "petrol", "name": "G-10 Srinagar Highway Fuel", "urdu": "جی 10 پٹرول پمپ", "lat": 33.6790, "lon": 73.0170, "district": "Sector G-10"},
            {"id": "isb_mall_centaurus", "type": "mall", "name": "Centaurus Designer Boutique", "urdu": "سینٹورس بوتیک", "lat": 33.7082, "lon": 73.0510, "district": "Centaurus Precinct"},
            {"id": "isb_mall_f6", "type": "mall", "name": "F-6 Super Market Couture", "urdu": "ایف 6 سپر مارکیٹ", "lat": 33.7295, "lon": 73.0750, "district": "Sector F-6"},
            {"id": "isb_showroom_blue", "type": "showroom", "name": "Capital Motors — Blue Area", "urdu": "کیپٹل موٹرز شوروم", "lat": 33.7145, "lon": 73.0610, "district": "Blue Area"},
            {"id": "isb_showroom_g11", "type": "showroom", "name": "Islamabad Auto Hub — G-11", "urdu": "اسلام آباد آٹو ہب", "lat": 33.6695, "lon": 73.0010, "district": "Sector G-11"},
            {"id": "isb_park_f9", "type": "park", "name": "Fatima Jinnah Park (F-9)", "urdu": "فاطمہ جناح پارک", "lat": 33.7025, "lon": 73.0250, "district": "Sector F-8"},
            {"id": "isb_park_shakar", "type": "park", "name": "Shakarparian Scenic Gardens", "urdu": "شکرپڑیاں پارک", "lat": 33.6950, "lon": 73.0715, "district": "Pakistan Monument"},
        ],
    },
}


def latlon_to_xz(lat: float, lon: float, origin_lat: float, origin_lon: float, scale: float):
    """Equirectangular local projection: +X = East, -Z = North (Godot 3D right-handed)."""
    meters_per_deg_lat = 111320.0
    meters_per_deg_lon = 111320.0 * math.cos(math.radians(origin_lat))
    x = (lon - origin_lon) * meters_per_deg_lon * scale
    z = -(lat - origin_lat) * meters_per_deg_lat * scale
    return round(x, 2), round(z, 2)


def fetch_overpass(city_id: str, bbox):
    """Downloads real OSM road network, parks, and POIs from Overpass API (with local cache)."""
    cache_path = os.path.join(RAW_CACHE_DIR, f"{city_id}_osm.json")
    if os.path.exists(cache_path) and os.path.getsize(cache_path) > 10000:
        print(f"[{city_id}] Using cached OSM data: {cache_path}")
        with open(cache_path, "r", encoding="utf-8") as f:
            return json.load(f)

    s, w, n, e = bbox
    query = f"""
    [out:json][timeout:60];
    (
      way["highway"~"^(motorway|motorway_link|trunk|trunk_link|primary|primary_link|secondary|secondary_link|tertiary)$"]({s},{w},{n},{e});
      way["leisure"="park"]({s},{w},{n},{e});
      node["amenity"~"^(fuel|restaurant|cafe|fast_food|marketplace)$"]({s},{w},{n},{e});
    );
    out body geom;
    """
    encoded = urllib.parse.urlencode({"data": query}).encode("utf-8")
    last_err = None
    for mirror in OVERPASS_MIRRORS:
        print(f"[{city_id}] Querying Overpass mirror: {mirror} ...")
        try:
            req = urllib.request.Request(
                mirror,
                data=encoded,
                headers={"User-Agent": "PakistanOpenWorldGamePipeline/1.0 (+https://github.com/Hamid-Azeem)"},
            )
            with urllib.request.urlopen(req, timeout=75) as resp:
                raw = resp.read().decode("utf-8")
            if raw.lstrip().startswith("{"):
                data = json.loads(raw)
                elems = data.get("elements", [])
                if len(elems) > 50:
                    with open(cache_path, "w", encoding="utf-8") as f:
                        json.dump(data, f)
                    print(f"[{city_id}] Downloaded {len(elems)} real OSM elements!")
                    return data
                else:
                    print(f"[{city_id}] Mirror returned only {len(elems)} elements, trying next...")
            else:
                print(f"[{city_id}] Mirror returned non-JSON (busy/rate-limit), trying next...")
        except Exception as exc:
            last_err = exc
            print(f"[{city_id}] Mirror error: {exc}")
        time.sleep(1.0)

    raise RuntimeError(f"Failed to download OSM data for {city_id}: {last_err}")


def simplify_polyline(pts, min_dist=18.0):
    """Keep endpoints and vertices spaced at least min_dist apart for smooth drivable roads."""
    if len(pts) <= 2:
        return pts
    out = [pts[0]]
    for p in pts[1:-1]:
        dx = p[0] - out[-1][0]
        dz = p[1] - out[-1][1]
        if dx * dx + dz * dz >= min_dist * min_dist:
            out.append(p)
    if out[-1] != pts[-1]:
        out.append(pts[-1])
    return out


def point_to_segment_dist_sq(px, pz, x1, z1, x2, z2):
    vx = x2 - x1
    vz = z2 - z1
    l2 = vx * vx + vz * vz
    if l2 < 1e-6:
        return (px - x1) ** 2 + (pz - z1) ** 2
    t = max(0.0, min(1.0, ((px - x1) * vx + (pz - z1) * vz) / l2))
    proj_x = x1 + t * vx
    proj_z = z1 + t * vz
    return (px - proj_x) ** 2 + (pz - proj_z) ** 2


def nearest_district(x, z, districts):
    best = districts[0]
    best_d2 = 1e18
    for d in districts:
        dx = x - d["x"]
        dz = z - d["z"]
        d2 = dx * dx + dz * dz
        if d2 < best_d2:
            best_d2 = d2
            best = d
    return best


def build_city(city_id: str):
    cfg = CITIES[city_id]
    rng = random.Random(4207 if city_id == "karachi" else 9021)

    osm = fetch_overpass(city_id, cfg["bbox"])
    elements = osm.get("elements", [])

    olat, olon, scale = cfg["origin_lat"], cfg["origin_lon"], cfg["scale"]

    # Project districts, landmarks, curated activities
    districts = []
    for d in cfg["districts"]:
        x, z = latlon_to_xz(d["lat"], d["lon"], olat, olon, scale)
        districts.append({
            "id": d["id"],
            "name": d["name"],
            "urdu": d["urdu"],
            "x": x,
            "z": z,
            "y": get_terrain_height(city_id, x, z),
            "radius": d["radius"],
            "style": d["style"],
            "desc": d["desc"],
        })

    landmarks = []
    for lm in cfg["landmarks"]:
        x, z = latlon_to_xz(lm["lat"], lm["lon"], olat, olon, scale)
        landmarks.append({
            "id": lm["id"],
            "name": lm["name"],
            "urdu": lm["urdu"],
            "type": lm["type"],
            "x": x,
            "z": z,
            "y": get_terrain_height(city_id, x, z),
            "yaw": lm["yaw"],
            "radius": lm["radius"],
            "reward_pkr": lm["reward_pkr"],
            "desc": lm["desc"],
        })

    activities = []
    for act in cfg["curated_activities"]:
        x, z = latlon_to_xz(act["lat"], act["lon"], olat, olon, scale)
        activities.append({
            "id": act["id"],
            "type": act["type"],
            "name": act["name"],
            "urdu": act["urdu"],
            "x": x,
            "z": z,
            "y": get_terrain_height(city_id, x, z),
            "district": act["district"],
        })

    # Extract OSM roads, parks, and extra POIs
    raw_roads = []
    parks = []
    osm_pois = []

    min_x, max_x = 1e9, -1e9
    min_z, max_z = 1e9, -1e9

    for el in elements:
        tags = el.get("tags", {})
        etype = el.get("type")
        if etype == "way" and "highway" in tags and "geometry" in el:
            hw = tags["highway"]
            if hw not in ROAD_CLASS_SPEC:
                continue
            pts = []
            for g in el["geometry"]:
                px, pz = latlon_to_xz(g["lat"], g["lon"], olat, olon, scale)
                pts.append((px, pz))
            pts = simplify_polyline(pts, min_dist=20.0)
            if len(pts) < 2:
                continue
            spec = ROAD_CLASS_SPEC[hw]
            name = tags.get("name", tags.get("name:en", ""))
            oneway = 1 if tags.get("oneway") in ("yes", "1", "true") else 0
            raw_roads.append({
                "pts": pts,
                "class": spec["class"],
                "width": spec["width"],
                "lanes": spec["lanes"],
                "name": name,
                "oneway": oneway,
            })
            for px, pz in pts:
                min_x = min(min_x, px)
                max_x = max(max_x, px)
                min_z = min(min_z, pz)
                max_z = max(max_z, pz)

        elif etype == "way" and tags.get("leisure") == "park" and "geometry" in el:
            pts = [latlon_to_xz(g["lat"], g["lon"], olat, olon, scale) for g in el["geometry"]]
            if len(pts) >= 3:
                cx = sum(p[0] for p in pts) / len(pts)
                cz = sum(p[1] for p in pts) / len(pts)
                rx = max(18.0, min(140.0, (max(p[0] for p in pts) - min(p[0] for p in pts)) * 0.5))
                rz = max(18.0, min(140.0, (max(p[1] for p in pts) - min(p[1] for p in pts)) * 0.5))
                parks.append([round(cx, 1), round(cz, 1), round(rx, 1), round(rz, 1)])

        elif etype == "node" and "amenity" in tags:
            am = tags["amenity"]
            name = tags.get("name", "")
            if not name:
                continue
            px, pz = latlon_to_xz(el["lat"], el["lon"], olat, olon, scale)
            osm_pois.append((am, name, px, pz))

    # Add up to 18 real OSM named restaurants/petrol pumps spaced away from existing activities
    rng.shuffle(osm_pois)
    added_osm_pois = 0
    for am, name, px, pz in osm_pois:
        if added_osm_pois >= 18:
            break
        atype = "petrol" if am == "fuel" else ("restaurant" if am in ("restaurant", "cafe", "fast_food") else "market")
        if any((px - a["x"]) ** 2 + (pz - a["z"]) ** 2 < 180.0 ** 2 for a in activities):
            continue
        dist = nearest_district(px, pz, districts)
        activities.append({
            "id": f"{city_id}_osm_{added_osm_pois}",
            "type": atype,
            "name": name[:42],
            "urdu": dist["urdu"],
            "x": px,
            "z": pz,
            "y": get_terrain_height(city_id, px, pz),
            "district": dist["name"],
        })
        added_osm_pois += 1

    print(f"[{city_id}] Extracted {len(raw_roads)} real OSM road ways, {len(parks)} parks, {len(activities)} activities")

    # ========================================================================
    # Build snapped, clean road graph (merges vertices within 16m for crisp intersections)
    # ========================================================================
    CELL_SNAP = 18.0
    node_grid = {}
    graph_nodes = []  # [[x, z], ...]
    node_degree = defaultdict(int)
    edges_set = set()
    graph_edges = []  # [u, v, road_class, width, name_idx]
    road_names = [""]
    road_name_map = {"": 0}

    def get_or_add_node(x, z):
        gx = int(round(x / CELL_SNAP))
        gz = int(round(z / CELL_SNAP))
        for dx in (-1, 0, 1):
            for dz in (-1, 0, 1):
                key = (gx + dx, gz + dz)
                if key in node_grid:
                    nid = node_grid[key]
                    nx, nz = graph_nodes[nid]
                    if (nx - x) ** 2 + (nz - z) ** 2 <= (CELL_SNAP * 0.95) ** 2:
                        return nid
        nid = len(graph_nodes)
        graph_nodes.append([round(x, 1), round(z, 1)])
        node_grid[(gx, gz)] = nid
        return nid

    # Sort roads so major highways register their wider width first
    raw_roads.sort(key=lambda r: r["class"])

    for r in raw_roads:
        rname = r["name"]
        if rname not in road_name_map:
            road_name_map[rname] = len(road_names)
            road_names.append(rname)
        nidx = road_name_map[rname]

        pts = r["pts"]
        prev_id = get_or_add_node(pts[0][0], pts[0][1])
        for p in pts[1:]:
            cur_id = get_or_add_node(p[0], p[1])
            if cur_id == prev_id:
                continue
            ekey = (min(prev_id, cur_id), max(prev_id, cur_id))
            if ekey not in edges_set:
                edges_set.add(ekey)
                graph_edges.append([prev_id, cur_id, r["class"], r["width"], nidx])
                node_degree[prev_id] += 1
                node_degree[cur_id] += 1
            prev_id = cur_id

    # Guarantee every landmark and district connects cleanly into the road graph!
    # (Especially important for scenic mountain roads like Daman-e-Koh or beachfront promenades)
    def nearest_graph_node(x, z, exclude_id=-1):
        best_i = -1
        best_d2 = 1e18
        for idx, (nx, nz) in enumerate(graph_nodes):
            if idx == exclude_id:
                continue
            d2 = (nx - x) ** 2 + (nz - z) ** 2
            if d2 < best_d2:
                best_d2 = d2
                best_i = idx
        return best_i, math.sqrt(best_d2)

    for lm in landmarks:
        nid, dist = nearest_graph_node(lm["x"], lm["z"])
        if nid >= 0 and dist > 55.0:
            # Create an access road connecting the landmark plaza to nearest road node
            steps = max(2, int(dist / 45.0))
            prev_id = nid
            sx, sz = graph_nodes[nid]
            for s in range(1, steps + 1):
                t = s / float(steps)
                ix = sx + (lm["x"] - sx) * t
                iz = sz + (lm["z"] - sz) * t
                cur_id = get_or_add_node(ix, iz)
                if cur_id != prev_id:
                    ekey = (min(prev_id, cur_id), max(prev_id, cur_id))
                    if ekey not in edges_set:
                        edges_set.add(ekey)
                        graph_edges.append([prev_id, cur_id, 2, 10.0, 0])
                        node_degree[prev_id] += 1
                        node_degree[cur_id] += 1
                    prev_id = cur_id

    intersections = [nid for nid, deg in node_degree.items() if deg >= 3]
    print(f"[{city_id}] Road graph: {len(graph_nodes)} nodes, {len(graph_edges)} edges, {len(intersections)} intersections")

    # Snap spawn point onto the closest road edge/sidewalk near spawn_latlon
    sp_x, sp_z = latlon_to_xz(cfg["spawn_latlon"][0], cfg["spawn_latlon"][1], olat, olon, scale)
    sp_nid, _ = nearest_graph_node(sp_x, sp_z)
    if sp_nid >= 0:
        sp_x, sp_z = graph_nodes[sp_nid][0] + 6.0, graph_nodes[sp_nid][1] + 6.0
    spawn_point = {
        "x": round(sp_x, 2),
        "y": round(get_terrain_height(city_id, sp_x, sp_z) + 0.5, 2),
        "z": round(sp_z, 2),
        "yaw": 0.0,
    }

    # Build 10 hidden exploration collectibles (1 near each key scenic area/district)
    collectibles = []
    for i, d in enumerate(districts[:10]):
        angle = (i * 1.17 + 0.5)
        cx = round(d["x"] + math.cos(angle) * 58.0, 1)
        cz = round(d["z"] + math.sin(angle) * 58.0, 1)
        collectibles.append({
            "id": f"{city_id}_star_{i+1}",
            "name": f"{d['name']} Heritage Star",
            "x": cx,
            "y": round(get_terrain_height(city_id, cx, cz) + 1.2, 2),
            "z": cz,
            "district": d["name"],
            "reward_pkr": 250,
        })

    # ========================================================================
    # Partition roads, parks, streetlights, traffic lights, parked spots,
    # procedural buildings, and trees into 250m x 250m spatial chunks!
    # ========================================================================
    chunk_roads = defaultdict(list)
    chunk_parks = defaultdict(list)
    chunk_tlights = defaultdict(list)
    chunk_slights = defaultdict(list)
    chunk_parked = defaultdict(list)
    chunk_buildings = defaultdict(list)
    chunk_trees = defaultdict(list)

    def chunk_key(x, z):
        return (int(math.floor(x / CHUNK_SIZE)), int(math.floor(z / CHUNK_SIZE)))

    # Map roads to chunks (assign to all chunks overlapped by segment bbox)
    for u, v, rclass, width, nidx in graph_edges:
        x1, z1 = graph_nodes[u]
        x2, z2 = graph_nodes[v]
        seg = [x1, z1, x2, z2, width, rclass]
        c_min_x = int(math.floor((min(x1, x2) - width) / CHUNK_SIZE))
        c_max_x = int(math.floor((max(x1, x2) + width) / CHUNK_SIZE))
        c_min_z = int(math.floor((min(z1, z2) - width) / CHUNK_SIZE))
        c_max_z = int(math.floor((max(z1, z2) + width) / CHUNK_SIZE))
        for cx in range(c_min_x, c_max_x + 1):
            for cz in range(c_min_z, c_max_z + 1):
                chunk_roads[(cx, cz)].append(seg)

        # Add streetlights & parked vehicle spots along roads
        dx = x2 - x1
        dz = z2 - z1
        seg_len = math.hypot(dx, dz)
        if seg_len > 15.0:
            ux, uz = dx / seg_len, dz / seg_len
            nx, nz = -uz, ux
            yaw = round(math.atan2(dx, dz), 3)
            # Streetlight every ~65m on alternating sides
            if rclass <= 2 and seg_len >= 32.0:
                mx = (x1 + x2) * 0.5 + nx * (width * 0.5 + 2.2)
                mz = (z1 + z2) * 0.5 + nz * (width * 0.5 + 2.2)
                ck = chunk_key(mx, mz)
                if len(chunk_slights[ck]) < 14:
                    chunk_slights[ck].append([round(mx, 1), round(mz, 1), yaw])
            # Parked car slot along secondary/tertiary roads
            if rclass >= 1 and seg_len >= 28.0 and rng.random() < 0.22:
                px = (x1 + x2) * 0.5 + nx * (width * 0.5 + 1.8)
                pz = (z1 + z2) * 0.5 + nz * (width * 0.5 + 1.8)
                ck = chunk_key(px, pz)
                if len(chunk_parked[ck]) < 5:
                    chunk_parked[ck].append([round(px, 1), round(pz, 1), yaw])

    # Traffic lights at major intersections (degree >= 3, limit per chunk)
    for nid in intersections:
        ix, iz = graph_nodes[nid]
        ck = chunk_key(ix, iz)
        if len(chunk_tlights[ck]) < 4:
            chunk_tlights[ck].append([round(ix + 7.5, 1), round(iz + 7.5, 1), 0.0])

    # Parks into chunks
    for pk in parks:
        ck = chunk_key(pk[0], pk[1])
        chunk_parks[ck].append(pk)

    # Generate rich, district-styled Pakistani buildings & trees along road frontages
    # while STRICTLY clearing roads, landmarks, parks, and water!
    all_chunks = set(chunk_roads.keys())
    # Also include chunks around landmarks and districts
    for lm in landmarks:
        ck = chunk_key(lm["x"], lm["z"])
        for dx in (-1, 0, 1):
            for dz in (-1, 0, 1):
                all_chunks.add((ck[0] + dx, ck[1] + dz))

    style_to_id = {
        "upscale": 0,
        "suburban_modern": 1,
        "heritage_bazaar": 2,
        "residential_dense": 3,
        "commercial_bazaar": 4,
        "highrise": 5,
        "food_street": 6,
        "monument": 7,
        "beachfront": 8,
        "waterfront": 9,
        "sector_green": 10,
        "sector_upscale": 11,
        "sector_modern": 12,
        "blue_area": 13,
        "sector_bazaar": 14,
        "mountain_view": 15,
        "ceremonial": 16,
    }

    total_buildings = 0
    total_trees = 0

    for ck in sorted(all_chunks):
        cx, cz = ck
        c_x0 = cx * CHUNK_SIZE
        c_z0 = cz * CHUNK_SIZE
        roads_here = chunk_roads.get(ck, [])
        # Also gather neighbor roads to prevent overlapping across chunk borders
        nearby_roads = list(roads_here)
        for dx in (-1, 0, 1):
            for dz in (-1, 0, 1):
                if dx == 0 and dz == 0:
                    continue
                nearby_roads.extend(chunk_roads.get((cx + dx, cz + dz), [])[:40])

        parks_here = chunk_parks.get(ck, [])
        dist_info = nearest_district(c_x0 + CHUNK_SIZE * 0.5, c_z0 + CHUNK_SIZE * 0.5, districts)
        dstyle = dist_info["style"]
        sid = style_to_id.get(dstyle, 3)

        # Skip buildings underwater in Karachi Arabian Sea!
        def is_blocked(bx, bz, radius):
            if city_id == "karachi":
                coast_z = 1760.0 - 0.35 * bx
                if bz > coast_z - 35.0:
                    return True
            if city_id == "islamabad":
                # Keep steep Margalla forest slopes green & natural (except Daman-e-Koh plaza)
                if bz < -830.0:
                    return True
            # Keep clear of landmarks
            for lm in landmarks:
                if (bx - lm["x"]) ** 2 + (bz - lm["z"]) ** 2 < (lm["radius"] + radius + 10.0) ** 2:
                    return True
            # Keep clear of activity interactive markers
            for act in activities:
                if (bx - act["x"]) ** 2 + (bz - act["z"]) ** 2 < (16.0 + radius) ** 2:
                    return True
            # Keep clear of parks
            for pk in parks_here:
                if abs(bx - pk[0]) < pk[2] + radius and abs(bz - pk[1]) < pk[3] + radius:
                    return True
            # Keep clear of all roads!
            for seg in nearby_roads:
                clearance = seg[4] * 0.5 + radius + 3.2
                if point_to_segment_dist_sq(bx, bz, seg[0], seg[1], seg[2], seg[3]) < clearance * clearance:
                    return True
            return False

        placed_b = []  # (x, z, r)

        # Strategy 1: Place road-aligned buildings along road edges (authentic streetscapes!)
        max_buildings = 36 if city_id == "karachi" else 28
        if dstyle in ("mountain_view", "beachfront"):
            max_buildings = 14
        elif dstyle in ("highrise", "blue_area", "heritage_bazaar", "commercial_bazaar", "food_street"):
            max_buildings = 42

        for seg in roads_here:
            if len(placed_b) >= max_buildings:
                break
            x1, z1, x2, z2, width, rclass = seg
            seg_len = math.hypot(x2 - x1, z2 - z1)
            if seg_len < 16.0:
                continue
            ux, uz = (x2 - x1) / seg_len, (z2 - z1) / seg_len
            nx, nz = -uz, ux
            yaw = round(math.atan2(x2 - x1, z2 - z1), 3)

            # Sample 1-3 lots along each side of road
            num_lots = min(3, max(1, int(seg_len / 28.0)))
            for li in range(num_lots):
                if len(placed_b) >= max_buildings:
                    break
                t = (li + 0.5) / float(num_lots)
                rx = x1 + (x2 - x1) * t
                rz = z1 + (z2 - z1) * t

                for side in (-1.0, 1.0):
                    if len(placed_b) >= max_buildings:
                        break
                    # Building dimensions based on Pakistani district architecture!
                    if dstyle in ("highrise", "blue_area"):
                        bw = rng.uniform(14.0, 24.0)
                        bd = rng.uniform(12.0, 20.0)
                        bh = rng.uniform(22.0, 52.0)
                    elif dstyle in ("heritage_bazaar", "commercial_bazaar", "food_street", "sector_bazaar"):
                        bw = rng.uniform(10.0, 18.0)
                        bd = rng.uniform(10.0, 15.0)
                        bh = rng.uniform(9.0, 22.0)
                    elif dstyle in ("suburban_modern", "sector_green", "sector_upscale", "sector_modern"):
                        bw = rng.uniform(11.0, 17.0)
                        bd = rng.uniform(10.0, 15.0)
                        bh = rng.uniform(7.5, 14.5)
                    elif dstyle in ("upscale", "ceremonial"):
                        bw = rng.uniform(14.0, 22.0)
                        bd = rng.uniform(12.0, 18.0)
                        bh = rng.uniform(14.0, 32.0)
                    else:
                        bw = rng.uniform(11.0, 19.0)
                        bd = rng.uniform(10.0, 16.0)
                        bh = rng.uniform(10.0, 26.0)

                    rad = math.hypot(bw * 0.5, bd * 0.5)
                    offset = width * 0.5 + bd * 0.5 + rng.uniform(4.5, 7.5)
                    bx = rx + nx * side * offset
                    bz = rz + nz * side * offset

                    if not (c_x0 <= bx < c_x0 + CHUNK_SIZE and c_z0 <= bz < c_z0 + CHUNK_SIZE):
                        continue
                    if is_blocked(bx, bz, rad):
                        continue
                    if any((bx - px) ** 2 + (bz - pz) ** 2 < (rad + pr + 2.0) ** 2 for px, pz, pr in placed_b):
                        continue

                    has_shop = 1 if (dstyle in ("heritage_bazaar", "commercial_bazaar", "food_street", "sector_bazaar", "blue_area", "highrise") or rng.random() < 0.35) else 0
                    color_idx = rng.randint(0, 7)
                    sign_idx = rng.randint(0, 9) if has_shop else -1
                    chunk_buildings[ck].append([
                        round(bx, 1), round(bz, 1),
                        round(bw, 1), round(bd, 1), round(bh, 1),
                        yaw, sid, color_idx, has_shop, sign_idx
                    ])
                    placed_b.append((bx, bz, rad))
                    total_buildings += 1

        # Strategy 2: Fill interior block buildings lightly so cities feel truly dense & alive!
        if len(placed_b) < max_buildings and len(roads_here) > 0:
            attempts = 26
            for _ in range(attempts):
                if len(placed_b) >= max_buildings:
                    break
                bx = c_x0 + rng.uniform(14.0, CHUNK_SIZE - 14.0)
                bz = c_z0 + rng.uniform(14.0, CHUNK_SIZE - 14.0)
                bw = rng.uniform(11.0, 18.0)
                bd = rng.uniform(10.0, 16.0)
                bh = rng.uniform(8.0, 24.0) if city_id == "karachi" else rng.uniform(7.5, 16.0)
                rad = math.hypot(bw * 0.5, bd * 0.5)
                if is_blocked(bx, bz, rad):
                    continue
                if any((bx - px) ** 2 + (bz - pz) ** 2 < (rad + pr + 3.0) ** 2 for px, pz, pr in placed_b):
                    continue
                chunk_buildings[ck].append([
                    round(bx, 1), round(bz, 1),
                    round(bw, 1), round(bd, 1), round(bh, 1),
                    round(rng.choice([0.0, 1.57, 0.45, -0.45]), 2),
                    sid, rng.randint(0, 7), 0, -1
                ])
                placed_b.append((bx, bz, rad))
                total_buildings += 1

        # Trees! Islamabad is famously lush & green (2x trees); Karachi has coastal palms & neem trees
        tree_target = 26 if city_id == "islamabad" else 14
        if dstyle in ("mountain_view", "sector_green", "ceremonial"):
            tree_target = 38
        elif dstyle in ("beachfront", "waterfront", "upscale"):
            tree_target = 22

        for _ in range(tree_target * 2):
            if len(chunk_trees[ck]) >= tree_target:
                break
            tx = c_x0 + rng.uniform(6.0, CHUNK_SIZE - 6.0)
            tz = c_z0 + rng.uniform(6.0, CHUNK_SIZE - 6.0)
            if city_id == "karachi":
                coast_z = 1760.0 - 0.35 * tx
                if tz > coast_z + 5.0:
                    continue
            # Clear roads & buildings
            bad = False
            for seg in nearby_roads:
                c = seg[4] * 0.5 + 3.0
                if point_to_segment_dist_sq(tx, tz, seg[0], seg[1], seg[2], seg[3]) < c * c:
                    bad = True
                    break
            if bad:
                continue
            for px, pz, pr in placed_b:
                if (tx - px) ** 2 + (tz - pz) ** 2 < (pr + 2.5) ** 2:
                    bad = True
                    break
            if bad:
                continue
            for lm in landmarks:
                if (tx - lm["x"]) ** 2 + (tz - lm["z"]) ** 2 < (lm["radius"] * 0.65) ** 2:
                    bad = True
                    break
            if bad:
                continue
            # Tree types: 0 = Palm (Karachi beach/DHA), 1 = Broadleaf/Neem/Banyan, 2 = Margalla Pine
            if city_id == "karachi":
                ttype = 0 if (dstyle in ("beachfront", "waterfront", "upscale", "suburban_modern") or rng.random() < 0.45) else 1
            else:
                ttype = 2 if (tz < -680.0 or rng.random() < 0.45) else 1
            tscale = round(rng.uniform(0.85, 1.45), 2)
            chunk_trees[ck].append([round(tx, 1), round(tz, 1), tscale, ttype])
            total_trees += 1

    # Write chunk files
    out_dir = os.path.join(MAPS_DIR, city_id)
    chunks_dir = os.path.join(out_dir, "chunks")
    os.makedirs(chunks_dir, exist_ok=True)
    # Clean old chunks if regenerating
    for fn in os.listdir(chunks_dir):
        if fn.endswith(".json"):
            os.remove(os.path.join(chunks_dir, fn))

    chunks_index = []
    for ck in sorted(all_chunks):
        key_str = f"{ck[0]}_{ck[1]}"
        chunks_index.append(key_str)
        cdata = {
            "cx": ck[0],
            "cz": ck[1],
            "r": chunk_roads.get(ck, []),
            "b": chunk_buildings.get(ck, []),
            "t": chunk_trees.get(ck, []),
            "sl": chunk_slights.get(ck, []),
            "tl": chunk_tlights.get(ck, []),
            "ps": chunk_parked.get(ck, []),
            "pk": chunk_parks.get(ck, []),
        }
        with open(os.path.join(chunks_dir, f"c_{key_str}.json"), "w", encoding="utf-8") as f:
            json.dump(cdata, f, separators=(",", ":"))

    # Compact minimap roads (only arterial/primary/secondary/tertiary edges for crisp 2D drawing)
    minimap_roads = []
    for u, v, rclass, width, _ in graph_edges:
        x1, z1 = graph_nodes[u]
        x2, z2 = graph_nodes[v]
        minimap_roads.append([x1, z1, x2, z2, rclass])

    manifest = {
        "city_id": city_id,
        "display_name": cfg["display_name"],
        "urdu_name": cfg["urdu_name"],
        "subtitle": cfg["subtitle"],
        "osm_attribution": "Map data (c) OpenStreetMap contributors (ODbL)",
        "chunk_size": CHUNK_SIZE,
        "origin_lat": olat,
        "origin_lon": olon,
        "scale": scale,
        "bounds": {
            "min_x": round(min_x - 200.0, 1),
            "max_x": round(max_x + 200.0, 1),
            "min_z": round(min_z - 200.0, 1),
            "max_z": round(max_z + 200.0, 1),
        },
        "spawn_point": spawn_point,
        "districts": districts,
        "landmarks": landmarks,
        "activities": activities,
        "collectibles": collectibles,
        "chunks_index": chunks_index,
        "road_names": road_names,
        "graph_nodes": graph_nodes,
        "graph_edges": [[e[0], e[1], e[2], e[4]] for e in graph_edges],
        "intersections": intersections,
        "minimap_roads": minimap_roads,
        "minimap_parks": parks[:120],
    }

    with open(os.path.join(out_dir, "manifest.json"), "w", encoding="utf-8") as f:
        json.dump(manifest, f, separators=(",", ":"))

    total_kb = sum(
        os.path.getsize(os.path.join(dp, fn))
        for dp, _, fns in os.walk(out_dir)
        for fn in fns
    ) / 1024.0
    print(
        f"[{city_id}] DONE! Chunks={len(chunks_index)}, Buildings={total_buildings}, "
        f"Trees={total_trees}, Landmarks={len(landmarks)}, Activities={len(activities)}, "
        f"Total Size={total_kb:.1f} KB"
    )


if __name__ == "__main__":
    targets = sys.argv[1:] if len(sys.argv) > 1 else ["karachi", "islamabad"]
    for cid in targets:
        build_city(cid)
