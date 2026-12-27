class_name VehicleCatalog
extends RefCounted
## Complete catalog of 14 recognizable Pakistani vehicles (8 cars + 6 bikes/rickshaws/bus/van)
## with realistic relative speeds, handling, fuel capacities, audio types, and showroom prices.

const VEHICLES := {
	"suzuki_mehran": {
		"id": "suzuki_mehran", "name": "Suzuki Mehran", "urdu": "سوزوکی مہران",
		"category": "car", "body_style": "hatch_boxy",
		"size": Vector3(1.62, 1.38, 3.45), "top_speed": 26.0, "accel": 11.5, "turn": 2.35,
		"engine": "car", "horn": "car", "fuel_burn": 0.42, "price": 0,
		"colors": [Color(0.95, 0.95, 0.94), Color(0.76, 0.78, 0.80), Color(0.24, 0.44, 0.68)],
	},
	"suzuki_alto": {
		"id": "suzuki_alto", "name": "Suzuki Alto", "urdu": "سوزوکی آلٹو",
		"category": "car", "body_style": "hatch_tall",
		"size": Vector3(1.60, 1.48, 3.48), "top_speed": 28.0, "accel": 12.8, "turn": 2.50,
		"engine": "car", "horn": "car", "fuel_burn": 0.36, "price": 0,
		"colors": [Color(0.96, 0.96, 0.95), Color(0.78, 0.82, 0.86), Color(0.18, 0.22, 0.28), Color(0.74, 0.16, 0.20)],
	},
	"suzuki_cultus": {
		"id": "suzuki_cultus", "name": "Suzuki Cultus", "urdu": "سوزوکی کلٹس",
		"category": "car", "body_style": "hatch_modern",
		"size": Vector3(1.72, 1.46, 3.72), "top_speed": 31.0, "accel": 14.0, "turn": 2.40,
		"engine": "car", "horn": "car", "fuel_burn": 0.44, "price": 1200,
		"colors": [Color(0.16, 0.36, 0.72), Color(0.94, 0.94, 0.94), Color(0.45, 0.48, 0.52)],
	},
	"honda_civic": {
		"id": "honda_civic", "name": "Honda Civic", "urdu": "ہونڈا سوک",
		"category": "car", "body_style": "sedan_sport",
		"size": Vector3(1.86, 1.38, 4.55), "top_speed": 42.0, "accel": 19.5, "turn": 2.25,
		"engine": "car", "horn": "car", "fuel_burn": 0.62, "price": 2600,
		"colors": [Color(0.96, 0.96, 0.96), Color(0.12, 0.14, 0.16), Color(0.76, 0.12, 0.16), Color(0.18, 0.28, 0.48)],
	},
	"toyota_corolla": {
		"id": "toyota_corolla", "name": "Toyota Corolla", "urdu": "ٹویوٹا کرولا",
		"category": "car", "body_style": "sedan",
		"size": Vector3(1.84, 1.44, 4.52), "top_speed": 37.5, "accel": 16.2, "turn": 2.15,
		"engine": "car", "horn": "car", "fuel_burn": 0.54, "price": 0,
		"colors": [Color(0.95, 0.95, 0.93), Color(0.74, 0.76, 0.78), Color(0.16, 0.18, 0.20), Color(0.54, 0.48, 0.38)],
	},
	"toyota_yaris": {
		"id": "toyota_yaris", "name": "Toyota Yaris", "urdu": "ٹویوٹا یارس",
		"category": "car", "body_style": "sedan_compact",
		"size": Vector3(1.78, 1.44, 4.32), "top_speed": 35.0, "accel": 15.5, "turn": 2.25,
		"engine": "car", "horn": "car", "fuel_burn": 0.48, "price": 1600,
		"colors": [Color(0.92, 0.92, 0.94), Color(0.62, 0.16, 0.20), Color(0.26, 0.34, 0.46)],
	},
	"honda_city": {
		"id": "honda_city", "name": "Honda City", "urdu": "ہونڈا سٹی",
		"category": "car", "body_style": "sedan_compact",
		"size": Vector3(1.78, 1.44, 4.38), "top_speed": 36.5, "accel": 16.4, "turn": 2.28,
		"engine": "car", "horn": "car", "fuel_burn": 0.48, "price": 1800,
		"colors": [Color(0.95, 0.95, 0.95), Color(0.46, 0.50, 0.54), Color(0.18, 0.24, 0.36)],
	},
	"toyota_fortuner": {
		"id": "toyota_fortuner", "name": "Toyota Fortuner", "urdu": "ٹویوٹا فارچیونر",
		"category": "suv", "body_style": "suv_vip",
		"size": Vector3(2.04, 1.88, 4.82), "top_speed": 39.5, "accel": 17.5, "turn": 1.92,
		"engine": "car", "horn": "car", "fuel_burn": 0.74, "price": 3400,
		"colors": [Color(0.97, 0.97, 0.96), Color(0.10, 0.11, 0.13), Color(0.42, 0.45, 0.48)],
	},
	"honda_cd70": {
		"id": "honda_cd70", "name": "Honda CD 70", "urdu": "ہونڈا سی ڈی 70",
		"category": "bike", "body_style": "bike_cd70",
		"size": Vector3(0.76, 1.05, 1.95), "top_speed": 29.0, "accel": 16.0, "turn": 2.95,
		"engine": "bike", "horn": "rickshaw", "fuel_burn": 0.22, "price": 0,
		"colors": [Color(0.80, 0.10, 0.12), Color(0.12, 0.12, 0.14)],
	},
	"yamaha_ybr": {
		"id": "yamaha_ybr", "name": "Yamaha YBR 125", "urdu": "یاماہا وائی بی آر",
		"category": "bike", "body_style": "bike_ybr",
		"size": Vector3(0.82, 1.12, 2.08), "top_speed": 35.0, "accel": 18.8, "turn": 2.85,
		"engine": "bike", "horn": "rickshaw", "fuel_burn": 0.28, "price": 1100,
		"colors": [Color(0.12, 0.30, 0.76), Color(0.78, 0.12, 0.16), Color(0.14, 0.16, 0.18)],
	},
	"rickshaw": {
		"id": "rickshaw", "name": "Auto-Rickshaw", "urdu": "آٹو رکشہ",
		"category": "rickshaw", "body_style": "rickshaw",
		"size": Vector3(1.42, 1.72, 2.75), "top_speed": 23.5, "accel": 12.2, "turn": 2.70,
		"engine": "bike", "horn": "rickshaw", "fuel_burn": 0.34, "price": 0,
		"colors": [Color(0.08, 0.56, 0.24), Color(0.92, 0.74, 0.12)],
	},
	"qingqi": {
		"id": "qingqi", "name": "Qingqi Rickshaw", "urdu": "چنگچی رکشہ",
		"category": "rickshaw", "body_style": "qingqi",
		"size": Vector3(1.52, 1.78, 3.15), "top_speed": 22.0, "accel": 11.4, "turn": 2.55,
		"engine": "bike", "horn": "rickshaw", "fuel_burn": 0.34, "price": 0,
		"colors": [Color(0.82, 0.16, 0.22), Color(0.12, 0.44, 0.74)],
	},
	"pakistani_bus": {
		"id": "pakistani_bus", "name": "Karachi W-11 Decorative Bus", "urdu": "پاکستانی بس",
		"category": "bus", "body_style": "pak_bus",
		"size": Vector3(2.45, 2.95, 7.80), "top_speed": 27.0, "accel": 9.8, "turn": 1.48,
		"engine": "car", "horn": "bus", "fuel_burn": 0.85, "price": 2200,
		"colors": [Color(0.12, 0.52, 0.32), Color(0.78, 0.18, 0.24)],
	},
	"delivery_van": {
		"id": "delivery_van", "name": "Suzuki Bolan Delivery Van", "urdu": "ڈیلیوری وین",
		"category": "van", "body_style": "van_bolan",
		"size": Vector3(1.66, 1.82, 3.65), "top_speed": 27.5, "accel": 12.0, "turn": 2.18,
		"engine": "car", "horn": "car", "fuel_burn": 0.46, "price": 900,
		"colors": [Color(0.96, 0.96, 0.95), Color(0.88, 0.90, 0.92)],
	},
}

const ORDERED_IDS := [
	"suzuki_mehran", "suzuki_alto", "suzuki_cultus", "honda_civic",
	"toyota_corolla", "toyota_yaris", "honda_city", "toyota_fortuner",
	"honda_cd70", "yamaha_ybr", "rickshaw", "qingqi", "pakistani_bus", "delivery_van",
]

const KARACHI_TRAFFIC_POOL := [
	"suzuki_mehran", "suzuki_alto", "toyota_corolla", "honda_city", "honda_civic",
	"honda_cd70", "yamaha_ybr", "rickshaw", "rickshaw", "qingqi", "pakistani_bus",
	"delivery_van", "suzuki_cultus", "toyota_yaris", "toyota_fortuner",
]

const ISLAMABAD_TRAFFIC_POOL := [
	"toyota_corolla", "honda_civic", "honda_city", "toyota_yaris", "toyota_fortuner",
	"suzuki_alto", "suzuki_cultus", "suzuki_mehran", "honda_cd70", "yamaha_ybr",
	"delivery_van", "rickshaw", "pakistani_bus",
]


static func get_spec(veh_id: String) -> Dictionary:
	if VEHICLES.has(veh_id):
		return VEHICLES[veh_id]
	return VEHICLES["toyota_corolla"]
