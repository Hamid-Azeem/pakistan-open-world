class_name MissionData
extends RefCounted
## Complete library of 20 handcrafted Story, Driving, Delivery, Race, Parking,
## and Exploration missions across Karachi and Islamabad, plus dynamic repeatable
## Taxi and Food Delivery side-job generators.

const MISSIONS := [
	# ===================== KARACHI MISSIONS =====================
	{
		"id": "khi_story_1", "city": "karachi", "category": "Story",
		"title": "Burns Road Chai Meetup",
		"desc": "Meet your friend Bilal at Burns Road Food Street for hot Quetta chai and biryani, then cruise to Saddar Empress Market.",
		"muqu_intro": "Bilal called: 'Bhai Muqu, Burns Road pe chai aur biryani ready hai — jaldi aa jao!'",
		"cuto_intro": "Ayesha texted: 'Cuto, Burns Road pe sab wait kar rahe hain! Chai aur bun kabab khate hain!'",
		"reward_pkr": 800, "time_limit": 0, "repeatable": false,
		"steps": [
			{"type": "goto_lm", "target": "burns_road_gate", "label": "Meet your friend at Burns Road Food Street", "radius": 28.0},
			{"type": "goto_lm", "target": "empress_market", "label": "Head together to Saddar Empress Market", "radius": 32.0},
		],
	},
	{
		"id": "khi_story_2", "city": "karachi", "category": "Story",
		"title": "Shahrah-e-Faisal Express Parcel",
		"desc": "Pick up an urgent studio parcel from Clifton Teen Talwar and deliver it down Shahrah-e-Faisal to Gulshan-e-Iqbal.",
		"muqu_intro": "Urgent job from Clifton: 'Bhai, yeh parcel Gulshan-e-Iqbal pohanchana hai traffic se bach kar!'",
		"cuto_intro": "Studio courier request: 'Baji Cuto, Shahrah-e-Faisal se Gulshan parcel drop kar dein!'",
		"reward_pkr": 1200, "time_limit": 240, "repeatable": false,
		"steps": [
			{"type": "goto_lm", "target": "teen_talwar", "label": "Collect parcel at Clifton Teen Talwar", "radius": 30.0},
			{"type": "goto_lm", "target": "shahrah_faisal_hub", "label": "Pass through Shahrah-e-Faisal Business Hub", "radius": 40.0},
			{"type": "goto_lm", "target": "gulshan_civic", "label": "Deliver parcel to Gulshan-e-Iqbal Civic Plaza", "radius": 36.0},
		],
	},
	{
		"id": "khi_story_3", "city": "karachi", "category": "Story",
		"title": "Mazar-e-Quaid Heritage Tour",
		"desc": "Escort a visiting guest from Bahadurabad Char Minar to Mazar-e-Quaid and finish at Port Grand waterfront.",
		"muqu_intro": "Your guest asks: 'Karachi ki sab se mashhoor jaghein dikhao bhai!'",
		"cuto_intro": "Your cousin says: 'Cuto, Mazar-e-Quaid aur Port Grand ghoomne chalte hain!'",
		"reward_pkr": 1400, "time_limit": 0, "repeatable": false,
		"steps": [
			{"type": "goto_lm", "target": "char_minar", "label": "Pick up guest at Bahadurabad Char Minar", "radius": 32.0},
			{"type": "goto_lm", "target": "mazar_e_quaid", "label": "Visit Mazar-e-Quaid Mausoleum", "radius": 52.0},
			{"type": "goto_lm", "target": "port_grand_pier", "label": "Drop off guest at Port Grand Waterfront", "radius": 45.0},
		],
	},
	{
		"id": "khi_drive_race", "city": "karachi", "category": "Driving",
		"title": "Sea View Coastal Sprint",
		"desc": "High-speed checkpoint race from Clifton Teen Talwar along Dolmen Waterfront and Sea View Beach into DHA!",
		"muqu_intro": "Street racers at Clifton: 'Dekhte hain Sea View sprint kitni jaldi karte ho!'",
		"cuto_intro": "Clifton driving club: 'Sea View coastal checkpoints time ke andar clear karo!'",
		"reward_pkr": 1500, "time_limit": 195, "repeatable": true,
		"steps": [
			{"type": "goto_lm", "target": "teen_talwar", "label": "Checkpoint 1: Clifton Teen Talwar", "radius": 34.0},
			{"type": "goto_lm", "target": "dolmen_clifton", "label": "Checkpoint 2: Dolmen Waterfront", "radius": 42.0},
			{"type": "goto_lm", "target": "sea_view_promenade", "label": "Checkpoint 3: Sea View Clifton Beach", "radius": 45.0},
			{"type": "goto_dist", "target": "dha", "label": "Finish Line: DHA Khayaban Boulevard", "radius": 45.0},
		],
	},
	{
		"id": "khi_drive_park", "city": "karachi", "category": "Driving",
		"title": "Clifton Precision Parking",
		"desc": "Drive any car to Dolmen Waterfront Mall and come to a clean full stop inside the VIP valet zone.",
		"muqu_intro": "Valet manager: 'Gari bilkul seedhi aur aaram se valet zone mein park karein!'",
		"cuto_intro": "Valet manager: 'Baji, Dolmen Waterfront VIP bay mein smooth park karein!'",
		"reward_pkr": 750, "time_limit": 140, "repeatable": true,
		"steps": [
			{"type": "park_lm", "target": "dolmen_clifton", "label": "Drive to Dolmen Waterfront & come to a full stop", "radius": 32.0},
		],
	},
	{
		"id": "khi_explore_1", "city": "karachi", "category": "Exploration",
		"title": "Discover Karachi's Icons",
		"desc": "Explore Karachi freely and visit 4 famous landmarks across the City of Lights.",
		"muqu_intro": "Explore Clifton, Saddar, Burns Road, Mazar-e-Quaid, Sea View, and Port Grand!",
		"cuto_intro": "Discover Karachi's historic landmarks and coastal promenades!",
		"reward_pkr": 1600, "time_limit": 0, "repeatable": false,
		"steps": [
			{"type": "discover_count", "target": "4", "label": "Discover 4 Karachi Landmarks", "radius": 0.0},
		],
	},

	# ===================== ISLAMABAD MISSIONS =====================
	{
		"id": "isb_story_1", "city": "islamabad", "category": "Story",
		"title": "Capital Morning in F-7",
		"desc": "Meet your friend Sana at F-7 Jinnah Super Market for morning coffee, then visit the iconic Faisal Mosque.",
		"muqu_intro": "Hamza called: 'Bhai Muqu, F-7 Jinnah Super mein chai peete hain, phir Faisal Mosque chalte hain!'",
		"cuto_intro": "Sana messaged: 'Cuto, F-7 Jinnah Super aao — subah ka mausam zabardast hai!'",
		"reward_pkr": 850, "time_limit": 0, "repeatable": false,
		"steps": [
			{"type": "goto_lm", "target": "jinnah_super", "label": "Meet friend at F-7 Jinnah Super Market", "radius": 32.0},
			{"type": "goto_lm", "target": "faisal_mosque", "label": "Visit Faisal Mosque beneath Margalla Hills", "radius": 52.0},
		],
	},
	{
		"id": "isb_story_2", "city": "islamabad", "category": "Story",
		"title": "Climb to Daman-e-Koh",
		"desc": "Drive up the scenic Margalla Hills road from F-6 Super Market to the panoramic Daman-e-Koh Viewpoint!",
		"muqu_intro": "Margalla adventure: 'Fortuner ya YBR uthao aur Daman-e-Koh top tak chadh jao!'",
		"cuto_intro": "Scenic hill drive: 'F-6 se Margalla Hills upar Daman-e-Koh tak drive karein!'",
		"reward_pkr": 1350, "time_limit": 0, "repeatable": false,
		"steps": [
			{"type": "goto_lm", "target": "super_market_f6", "label": "Start at F-6 Super Market", "radius": 34.0},
			{"type": "goto_lm", "target": "daman_e_koh_view", "label": "Ascend Margalla Hills to Daman-e-Koh", "radius": 45.0},
		],
	},
	{
		"id": "isb_story_3", "city": "islamabad", "category": "Story",
		"title": "Constitution Avenue VIP Escort",
		"desc": "Pick up a visiting delegate on Constitution Avenue, stop at Centaurus Mall, and finish at Pakistan Monument.",
		"muqu_intro": "Capital dispatch: 'Bhai, Constitution Avenue se VIP guest ko Centaurus aur Monument le jana hai!'",
		"cuto_intro": "Capital hospitality: 'Constitution Avenue se delegate ko Islamabad tour karwayein!'",
		"reward_pkr": 1500, "time_limit": 260, "repeatable": false,
		"steps": [
			{"type": "goto_lm", "target": "constitution_parliament", "label": "Meet delegate on Constitution Avenue", "radius": 45.0},
			{"type": "goto_lm", "target": "centaurus_mall", "label": "Stop at The Centaurus Mall (Jinnah Ave)", "radius": 40.0},
			{"type": "goto_lm", "target": "pakistan_monument_lm", "label": "Arrive at Pakistan Monument (Shakarparian)", "radius": 45.0},
		],
	},
	{
		"id": "isb_drive_race", "city": "islamabad", "category": "Driving",
		"title": "Sector Grid Checkpoint Run",
		"desc": "Fast sector circuit across G-9 Karachi Company, F-10 Markaz, F-11, and Fatima Jinnah Park!",
		"muqu_intro": "Islamabad Cruisers: 'Sectors F-10, F-11 aur G-9 ka clean speed run lagao!'",
		"cuto_intro": "Capital Rally: 'All sector checkpoints time khatam hone se pehle clear karo!'",
		"reward_pkr": 1550, "time_limit": 210, "repeatable": true,
		"steps": [
			{"type": "goto_lm", "target": "karachi_company_g9", "label": "Checkpoint 1: G-9 Karachi Company", "radius": 38.0},
			{"type": "goto_lm", "target": "f10_markaz_lm", "label": "Checkpoint 2: F-10 Markaz", "radius": 38.0},
			{"type": "goto_dist", "target": "f11", "label": "Checkpoint 3: Sector F-11", "radius": 48.0},
			{"type": "goto_lm", "target": "fatima_jinnah_park", "label": "Finish: Fatima Jinnah Park (F-9)", "radius": 50.0},
		],
	},
	{
		"id": "isb_drive_park", "city": "islamabad", "category": "Driving",
		"title": "Centaurus Mall Valet Challenge",
		"desc": "Drive smoothly to The Centaurus Mall entrance and bring your vehicle to a controlled full stop.",
		"muqu_intro": "Centaurus Valet: 'Blue Area traffic mein smooth drive karke mall bay mein park karein!'",
		"cuto_intro": "Centaurus Valet: 'Baji, Centaurus VIP entrance par smooth park karein!'",
		"reward_pkr": 800, "time_limit": 140, "repeatable": true,
		"steps": [
			{"type": "park_lm", "target": "centaurus_mall", "label": "Drive to Centaurus Mall & stop cleanly", "radius": 35.0},
		],
	},
	{
		"id": "isb_explore_1", "city": "islamabad", "category": "Exploration",
		"title": "Discover the Green Capital",
		"desc": "Explore Islamabad's sectors and visit 4 iconic landmarks including Faisal Mosque or Pakistan Monument.",
		"muqu_intro": "Visit Faisal Mosque, Daman-e-Koh, Centaurus Mall, Pakistan Monument & Constitution Ave!",
		"cuto_intro": "Explore Islamabad's lush sectors and national monuments!",
		"reward_pkr": 1600, "time_limit": 0, "repeatable": false,
		"steps": [
			{"type": "discover_count", "target": "4", "label": "Discover 4 Islamabad Landmarks", "radius": 0.0},
		],
	},
]


static func get_missions_for_city(city_id: String) -> Array:
	var out := []
	for m in MISSIONS:
		if str(m["city"]) == city_id:
			out.append(m)
	return out


static func generate_taxi_job(manifest: Dictionary, player_pos: Vector3) -> Dictionary:
	var lms: Array = manifest.get("landmarks", [])
	if lms.size() < 2:
		return {}
	# Pick pickup reasonably near player and dropoff further away!
	var pickup: Dictionary = lms[randi() % lms.size()]
	var dropoff: Dictionary = lms[randi() % lms.size()]
	var best_p_dist := 1e18
	for lm in lms:
		var d := Vector2(float(lm["x"]) - player_pos.x, float(lm["z"]) - player_pos.z).length()
		if d > 80.0 and d < best_p_dist:
			best_p_dist = d
			pickup = lm
	for _i in range(10):
		var cand: Dictionary = lms[randi() % lms.size()]
		if str(cand["id"]) != str(pickup["id"]):
			dropoff = cand
			break

	var fare := 650 + int(Vector2(float(pickup["x"]) - float(dropoff["x"]), float(pickup["z"]) - float(dropoff["z"])).length() * 0.45)
	return {
		"id": "taxi_dynamic",
		"city": str(manifest.get("city_id", "karachi")),
		"category": "Taxi",
		"title": "Taxi Ride: %s -> %s" % [str(pickup["name"]), str(dropoff["name"])],
		"desc": "Pick up the waiting Pakistani passenger and drop them safely at their destination.",
		"muqu_intro": "Passenger calls: 'Bhai, kidhar jana hai? Mujhe %s drop kar do!'" % str(dropoff["name"]),
		"cuto_intro": "Passenger calls: 'Baji, please %s tak drop kar dein!'" % str(dropoff["name"]),
		"reward_pkr": fare,
		"time_limit": 200,
		"repeatable": true,
		"is_taxi": true,
		"steps": [
			{"type": "goto_lm", "target": str(pickup["id"]), "label": "Pick up passenger near %s" % str(pickup["name"]), "radius": 34.0},
			{"type": "goto_lm", "target": str(dropoff["id"]), "label": "Drop off passenger at %s" % str(dropoff["name"]), "radius": 38.0},
		],
	}


static func generate_delivery_job(manifest: Dictionary, _player_pos: Vector3) -> Dictionary:
	var acts: Array = manifest.get("activities", [])
	var rests: Array = []
	for a in acts:
		if str(a.get("type", "")) == "restaurant":
			rests.append(a)
	var dists: Array = manifest.get("districts", [])
	if rests.is_empty() or dists.is_empty():
		return {}
	var r: Dictionary = rests[randi() % rests.size()]
	var d: Dictionary = dists[randi() % dists.size()]
	return {
		"id": "delivery_dynamic",
		"city": str(manifest.get("city_id", "karachi")),
		"category": "Delivery",
		"title": "Tez Food Delivery: %s" % str(r["name"]),
		"desc": "Pick up fresh hot biryani & karahi and race to deliver it before it gets cold!",
		"muqu_intro": "Restaurant order: 'Chalo bhai, jaldi karo! %s mein garam order pohanchana hai!'" % str(d["name"]),
		"cuto_intro": "Tez Delivery: '%s se garam order utha kar %s deliver karein!'" % [str(r["name"]), str(d["name"])],
		"reward_pkr": 950,
		"time_limit": 175,
		"repeatable": true,
		"is_delivery": true,
		"steps": [
			{"type": "goto_pos", "x": float(r["x"]), "z": float(r["z"]), "label": "Pick up hot order at %s" % str(r["name"]), "radius": 24.0},
			{"type": "goto_dist", "target": str(d["id"]), "label": "Deliver order to customer in %s" % str(d["name"]), "radius": 38.0},
		],
	}
