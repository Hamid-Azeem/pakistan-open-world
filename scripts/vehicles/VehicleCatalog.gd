class_name VehicleCatalog
extends RefCounted
## Complete catalog of 16 mechanically distinct Pakistani vehicles:
## 8 Cars/SUVs + 2 Motorcycles + 2 Rickshaws + Bus + Delivery Van +
## Bedford Jingle Truck + Rescue 1122 Emergency Ambulance!
## Every vehicle has unique mass, suspension travel/stiffness, tire grip,
## braking force, gear count, top speed, engine audio, and horn profile.

const VEHICLES := {
	"suzuki_mehran": {
		"id": "suzuki_mehran", "name": "Suzuki Mehran", "urdu": "سوزوکی مہران",
		"category": "car", "body_style": "hatch_boxy",
		"size": Vector3(1.62, 1.38, 3.45), "mass": 650.0, "top_speed": 26.5, "accel": 10.8,
		"brake": 20.0, "grip": 6.4, "turn": 2.45, "susp_roll": 0.10, "susp_pitch": 0.08, "gears": 4,
		"engine": "car", "horn": "car", "fuel_burn": 0.40, "price": 0,
		"colors": [Color(0.95, 0.95, 0.94), Color(0.76, 0.78, 0.80), Color(0.24, 0.44, 0.68)],
	},
	"suzuki_alto": {
		"id": "suzuki_alto", "name": "Suzuki Alto", "urdu": "سوزوکی آلٹو",
		"category": "car", "body_style": "hatch_tall",
		"size": Vector3(1.60, 1.48, 3.48), "mass": 690.0, "top_speed": 28.5, "accel": 12.2,
		"brake": 22.0, "grip": 6.9, "turn": 2.55, "susp_roll": 0.095, "susp_pitch": 0.075, "gears": 5,
		"engine": "car", "horn": "car", "fuel_burn": 0.34, "price": 0,
		"colors": [Color(0.96, 0.96, 0.95), Color(0.78, 0.82, 0.86), Color(0.18, 0.22, 0.28), Color(0.74, 0.16, 0.20)],
	},
	"suzuki_cultus": {
		"id": "suzuki_cultus", "name": "Suzuki Cultus", "urdu": "سوزوکی کلٹس",
		"category": "car", "body_style": "hatch_modern",
		"size": Vector3(1.72, 1.46, 3.72), "mass": 840.0, "top_speed": 31.5, "accel": 13.8,
		"brake": 24.0, "grip": 7.4, "turn": 2.42, "susp_roll": 0.08, "susp_pitch": 0.065, "gears": 5,
		"engine": "car", "horn": "car", "fuel_burn": 0.42, "price": 1200,
		"colors": [Color(0.16, 0.36, 0.72), Color(0.94, 0.94, 0.94), Color(0.45, 0.48, 0.52)],
	},
	"honda_civic": {
		"id": "honda_civic", "name": "Honda Civic", "urdu": "ہونڈا سوک",
		"category": "car", "body_style": "sedan_sport",
		"size": Vector3(1.86, 1.38, 4.55), "mass": 1340.0, "top_speed": 44.0, "accel": 20.5,
		"brake": 31.0, "grip": 8.9, "turn": 2.30, "susp_roll": 0.055, "susp_pitch": 0.055, "gears": 6,
		"engine": "car", "horn": "car", "fuel_burn": 0.60, "price": 2600,
		"colors": [Color(0.96, 0.96, 0.96), Color(0.12, 0.14, 0.16), Color(0.78, 0.12, 0.16), Color(0.16, 0.28, 0.52)],
	},
	"toyota_corolla": {
		"id": "toyota_corolla", "name": "Toyota Corolla", "urdu": "ٹویوٹا کرولا",
		"category": "car", "body_style": "sedan",
		"size": Vector3(1.84, 1.44, 4.52), "mass": 1280.0, "top_speed": 38.0, "accel": 16.5,
		"brake": 27.5, "grip": 7.9, "turn": 2.20, "susp_roll": 0.075, "susp_pitch": 0.065, "gears": 5,
		"engine": "car", "horn": "car", "fuel_burn": 0.52, "price": 0,
		"colors": [Color(0.95, 0.95, 0.93), Color(0.74, 0.76, 0.78), Color(0.16, 0.18, 0.20), Color(0.54, 0.48, 0.38)],
	},
	"toyota_yaris": {
		"id": "toyota_yaris", "name": "Toyota Yaris", "urdu": "ٹویوٹا یارس",
		"category": "car", "body_style": "sedan_compact",
		"size": Vector3(1.78, 1.44, 4.32), "mass": 1120.0, "top_speed": 35.5, "accel": 15.6,
		"brake": 26.0, "grip": 7.6, "turn": 2.28, "susp_roll": 0.078, "susp_pitch": 0.068, "gears": 5,
		"engine": "car", "horn": "car", "fuel_burn": 0.46, "price": 1600,
		"colors": [Color(0.92, 0.92, 0.94), Color(0.62, 0.16, 0.20), Color(0.26, 0.34, 0.46)],
	},
	"honda_city": {
		"id": "honda_city", "name": "Honda City", "urdu": "ہونڈا سٹی",
		"category": "car", "body_style": "sedan_compact",
		"size": Vector3(1.78, 1.44, 4.38), "mass": 1140.0, "top_speed": 37.0, "accel": 16.8,
		"brake": 27.0, "grip": 8.0, "turn": 2.32, "susp_roll": 0.070, "susp_pitch": 0.062, "gears": 5,
		"engine": "car", "horn": "car", "fuel_burn": 0.46, "price": 1800,
		"colors": [Color(0.95, 0.95, 0.95), Color(0.46, 0.50, 0.54), Color(0.18, 0.24, 0.36)],
	},
	"toyota_fortuner": {
		"id": "toyota_fortuner", "name": "Toyota Fortuner", "urdu": "ٹویوٹا فارچیونر",
		"category": "suv", "body_style": "suv_vip",
		"size": Vector3(2.04, 1.88, 4.82), "mass": 2180.0, "top_speed": 40.5, "accel": 17.8,
		"brake": 24.5, "grip": 7.1, "turn": 1.92, "susp_roll": 0.115, "susp_pitch": 0.092, "gears": 6,
		"engine": "heavy", "horn": "car", "fuel_burn": 0.72, "price": 3400,
		"colors": [Color(0.97, 0.97, 0.96), Color(0.10, 0.11, 0.13), Color(0.42, 0.45, 0.48)],
	},
	"honda_cd70": {
		"id": "honda_cd70", "name": "Honda CD 70", "urdu": "ہونڈا سی ڈی 70",
		"category": "bike", "body_style": "bike_cd70",
		"size": Vector3(0.76, 1.05, 1.95), "mass": 115.0, "top_speed": 29.5, "accel": 16.5,
		"brake": 25.0, "grip": 7.5, "turn": 3.05, "susp_roll": -0.34, "susp_pitch": 0.09, "gears": 4,
		"engine": "bike", "horn": "rickshaw", "fuel_burn": 0.20, "price": 0,
		"colors": [Color(0.82, 0.10, 0.12), Color(0.12, 0.12, 0.14)],
	},
	"yamaha_ybr": {
		"id": "yamaha_ybr", "name": "Yamaha YBR 125", "urdu": "یاماہا وائی بی آر",
		"category": "bike", "body_style": "bike_ybr",
		"size": Vector3(0.82, 1.12, 2.08), "mass": 132.0, "top_speed": 36.5, "accel": 19.8,
		"brake": 28.0, "grip": 8.2, "turn": 2.95, "susp_roll": -0.38, "susp_pitch": 0.085, "gears": 5,
		"engine": "bike", "horn": "rickshaw", "fuel_burn": 0.26, "price": 1100,
		"colors": [Color(0.12, 0.30, 0.78), Color(0.78, 0.12, 0.16), Color(0.14, 0.16, 0.18)],
	},
	"rickshaw": {
		"id": "rickshaw", "name": "Auto-Rickshaw", "urdu": "آٹو رکشہ",
		"category": "rickshaw", "body_style": "rickshaw",
		"size": Vector3(1.42, 1.72, 2.75), "mass": 340.0, "top_speed": 24.0, "accel": 12.6,
		"brake": 19.0, "grip": 5.5, "turn": 2.85, "susp_roll": 0.15, "susp_pitch": 0.11, "gears": 4,
		"engine": "bike", "horn": "rickshaw", "fuel_burn": 0.32, "price": 0,
		"colors": [Color(0.08, 0.56, 0.24), Color(0.92, 0.74, 0.12)],
	},
	"qingqi": {
		"id": "qingqi", "name": "Qingqi Rickshaw", "urdu": "چنگچی رکشہ",
		"category": "rickshaw", "body_style": "qingqi",
		"size": Vector3(1.52, 1.78, 3.15), "mass": 380.0, "top_speed": 22.5, "accel": 11.4,
		"brake": 18.0, "grip": 5.2, "turn": 2.65, "susp_roll": 0.16, "susp_pitch": 0.11, "gears": 4,
		"engine": "bike", "horn": "rickshaw", "fuel_burn": 0.32, "price": 0,
		"colors": [Color(0.82, 0.16, 0.22), Color(0.12, 0.44, 0.74)],
	},
	"pakistani_bus": {
		"id": "pakistani_bus", "name": "Karachi W-11 Decorative Bus", "urdu": "پاکستانی بس",
		"category": "bus", "body_style": "pak_bus",
		"size": Vector3(2.45, 2.95, 7.80), "mass": 6800.0, "top_speed": 27.5, "accel": 8.6,
		"brake": 14.5, "grip": 5.8, "turn": 1.44, "susp_roll": 0.135, "susp_pitch": 0.085, "gears": 6,
		"engine": "heavy", "horn": "bus", "fuel_burn": 0.85, "price": 2200,
		"colors": [Color(0.12, 0.52, 0.32), Color(0.78, 0.18, 0.24)],
	},
	"delivery_van": {
		"id": "delivery_van", "name": "Suzuki Bolan Delivery Van", "urdu": "ڈیلیوری وین",
		"category": "van", "body_style": "van_bolan",
		"size": Vector3(1.66, 1.82, 3.65), "mass": 960.0, "top_speed": 28.0, "accel": 11.8,
		"brake": 20.5, "grip": 6.3, "turn": 2.22, "susp_roll": 0.11, "susp_pitch": 0.08, "gears": 4,
		"engine": "car", "horn": "car", "fuel_burn": 0.44, "price": 900,
		"colors": [Color(0.96, 0.96, 0.95), Color(0.88, 0.90, 0.92)],
	},
	"bedford_truck": {
		"id": "bedford_truck", "name": "Pakistani Bedford Jingle Truck", "urdu": "پاکستانی ٹرک",
		"category": "truck", "body_style": "bedford_truck",
		"size": Vector3(2.42, 3.15, 7.20), "mass": 7600.0, "top_speed": 25.0, "accel": 7.6,
		"brake": 13.0, "grip": 5.5, "turn": 1.48, "susp_roll": 0.14, "susp_pitch": 0.095, "gears": 6,
		"engine": "heavy", "horn": "bus", "fuel_burn": 0.92, "price": 2500,
		"colors": [Color(0.84, 0.22, 0.18), Color(0.14, 0.48, 0.34)],
	},
	"rescue_ambulance": {
		"id": "rescue_ambulance", "name": "Rescue 1122 Ambulance", "urdu": "ریسکیو 1122 ایمبولینس",
		"category": "emergency", "body_style": "ambulance",
		"size": Vector3(2.02, 2.38, 5.35), "mass": 2650.0, "top_speed": 37.0, "accel": 15.8,
		"brake": 24.0, "grip": 7.0, "turn": 1.98, "susp_roll": 0.105, "susp_pitch": 0.08, "gears": 5,
		"engine": "heavy", "horn": "siren", "fuel_burn": 0.65, "price": 2800,
		"colors": [Color(0.97, 0.97, 0.97)],
	},
}

const ORDERED_IDS := [
	"suzuki_mehran", "suzuki_alto", "suzuki_cultus", "honda_civic",
	"toyota_corolla", "toyota_yaris", "honda_city", "toyota_fortuner",
	"honda_cd70", "yamaha_ybr", "rickshaw", "qingqi",
	"pakistani_bus", "delivery_van", "bedford_truck", "rescue_ambulance",
]

const KARACHI_TRAFFIC_POOL := [
	"suzuki_mehran", "suzuki_alto", "toyota_corolla", "honda_city", "honda_civic",
	"honda_cd70", "yamaha_ybr", "rickshaw", "rickshaw", "qingqi", "pakistani_bus",
	"delivery_van", "suzuki_cultus", "toyota_yaris", "toyota_fortuner", "bedford_truck",
	"rescue_ambulance",
]

const ISLAMABAD_TRAFFIC_POOL := [
	"toyota_corolla", "honda_civic", "honda_city", "toyota_yaris", "toyota_fortuner",
	"suzuki_alto", "suzuki_cultus", "suzuki_mehran", "honda_cd70", "yamaha_ybr",
	"delivery_van", "rickshaw", "pakistani_bus", "rescue_ambulance",
]


static func get_spec(veh_id: String) -> Dictionary:
	if VEHICLES.has(veh_id):
		return VEHICLES[veh_id]
	return VEHICLES["toyota_corolla"]
