class_name BasinEconomy
extends RefCounted

const Extraction = preload("res://game/extraction_state.gd")
const Industry = preload("res://game/industry.gd")
const FactorySupply = preload("res://game/factory_supply.gd")
const TYPES := {
	"apple": [140, 0, 22], "orange": [140, 0, 22],
	"cucumber": [100, 0, 18],
	"fire_station": [390, 8, 34],
	"tunnel": [350, 5, 34], "pumpjack": [300, 12, 24], "tank": [120, 2, 15],
	"refinery": [440, 35, 40], "fuel_station": [240, 4, 24], "drill": [320, 18, 35],
	"solar": [370, 0, 28], "diesel_generator": [260, 0, 25], "wind_turbine": [320, 0, 28],
	"battery": [240, 0, 24], "house": [150, 5, 22],
	"market": [180, 5, 26], "road": [25, 0, 0], "school": [280, 8, 30], "hospital": [410, 14, 38], "apartments": [330, 10, 36], "park": [85, 2, 12], "intake": [220, 12, 30], "water_tank": [140, 2, 18],
	"field": [100, 0, 18], "cornfield": [120, 0, 20],
	"potato": [100, 0, 18], "tomato": [100, 0, 18], "carrot": [100, 0, 18],
	"cabbage": [100, 0, 18], "sunflower": [100, 0, 18], "grain_silo": [180, 3, 22], "workshop": [200, 8, 27],
	"mine_site": [0, 10, 0], "oilfield_site": [0, 12, 0],
	"cow_pen": [280, 0, 26], "sheep_pen": [220, 0, 22], "horse_pen": [300, 0, 28],
	"llama_pen": [250, 0, 24], "zebra_pen": [300, 0, 28], "chicken_pen": [160, 0, 18],
	"silo_iron": [140, 0, 19], "silo_copper": [140, 0, 19], "silo_gold": [140, 0, 19], "silo_coal": [140, 0, 19],
}
const FREE_BUILDINGS := ["road", "house", "apartments", "school", "hospital", "market", "fire_station",
	"park", "tank", "refinery", "fuel_station", "solar", "diesel_generator", "wind_turbine", "battery", "workshop",
	"silo_iron", "silo_copper", "silo_gold", "silo_coal"]
const CROP_KINDS := ["field", "cornfield", "potato", "tomato", "carrot", "cabbage", "sunflower", "cucumber", "apple", "orange"]
const CROP_YIELDS := {"field": 12, "cornfield": 16, "potato": 16, "tomato": 14, "carrot": 14, "cabbage": 12, "sunflower": 13, "cucumber": 14, "apple": 14, "orange": 14}
const FARM_BED_GRID := Vector2i(3, 2)
const FARM_BED_COUNT := FARM_BED_GRID.x * FARM_BED_GRID.y
const SEED_BED_SECONDS := 3
const HARVEST_BED_SECONDS := 6
const ANIMAL_PENS := ["cow_pen", "sheep_pen", "horse_pen", "llama_pen", "zebra_pen", "chicken_pen"]
const HERD_LIMIT := 8
const VALLEY_RANCH_FRONT := 5.25
const PEN_ROOM := {"cow_pen": 1.8, "sheep_pen": 1.35, "horse_pen": 1.9, "llama_pen": 1.5,
	"zebra_pen": 1.75, "chicken_pen": .85}
const ANIMAL_GROWTH_TICKS := 180
const ANIMAL_JOBS := {
	"cow_pen": {"label": "حلب", "product": "milk", "name": "حليب", "amount": 4, "seconds": 8},
	"sheep_pen": {"label": "جزّ الصوف", "product": "wool", "name": "صوف", "amount": 3, "seconds": 9},
	"horse_pen": {"label": "تمشيط الخيل", "product": "", "name": "", "amount": 0, "seconds": 7},
	"llama_pen": {"label": "جزّ اللاما", "product": "llama_fiber", "name": "وبر اللاما", "amount": 3, "seconds": 9},
	"zebra_pen": {"label": "تقديم العلف", "product": "", "name": "", "amount": 0, "seconds": 7},
	"chicken_pen": {"label": "جمع البيض", "product": "eggs", "name": "بيض", "amount": 5, "seconds": 7},
}
const FARM_BUILDINGS := ["intake", "water_tank", "grain_silo"] + CROP_KINDS + ANIMAL_PENS
const ANCHORED_BUILDINGS := ["hub", "road", "tunnel", "pumpjack", "drill", "intake", "water_tank",
	"grain_silo", "tank", "refinery", "mine_site", "oilfield_site"] + CROP_KINDS
const MANUAL_PLACEMENT_LIMIT := 8.5
const WATER_TANK_CAPACITY := 160
const IRRIGATION_PIPE_PRICE := 15
const INTAKE_THROUGHPUT := 4
const GENERATOR_CAPACITY := 60
const DIESEL_GENERATOR_CAPACITY := 65
const SOLAR_CAPACITY := 45
const WIND_CAPACITY := 32
const BATTERY_CAPACITY := 3600 # kW-seconds (1 kWh)
const BATTERY_RATE := 45 # kW
const POWER_SOURCE_KINDS := ["hub", "solar", "diesel_generator", "wind_turbine", "battery"]
const SOLAR_CYCLE_TICKS := 240
const SOLAR_DAYLIGHT_TICKS := 160
const ZONES := {
	"housing": "سكن", "industrial": "صناعة", "agricultural": "زراعة",
	"exploration": "أرض محجوزة"
}
const STAGES := ["الطاقم بالطريق", "تهيئة الأرض", "صبّ الأساسات", "تركيب السقالات", "بناء الجدران والسقف"]
const SAVE_PATH := "user://basin-fresh-v1.json"
const MAP_MIN := Vector2i(-10, -10)
const MAP_MAX := Vector2i(14, 12)
const DISTRICT_SIZE := 5
const DISTRICT_ORIGIN := Vector2i(-10, -11)
const DISTRICT_PRICE := 160
const START_DISTRICT := Vector2i(2, 2)
const HUB_CELL := Vector2i(1, 1)
const BRIDGE_ROW := 4
const BRIDGE_COLUMNS := [0, 3]
const LEGACY_ROAD_ROW := -100
const NO_ROAD := Vector2i(100, 100)
const ROAD_SIDE := 1.55
const ROAD_ACCESS_NEEDED := "مدّ شارعًا واصلًا لمستودع الإمداد."
const GRAIN_STORAGE_LIMIT := 300
const GRAIN_TRUCK_SPEED := 2.55
const CARDINAL := [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
const LEGACY_SITES := [
	Vector2i(0,0), Vector2i(1,0), Vector2i(2,0),
	Vector2i(0,1), Vector2i(1,1), Vector2i(2,1),
	Vector2i(0,2), Vector2i(1,2), Vector2i(2,2),
	Vector2i(0,3), Vector2i(1,3), Vector2i(2,3),
	Vector2i(-1,-1), Vector2i(0,-1), Vector2i(1,-1), Vector2i(2,-1), Vector2i(3,-1), Vector2i(4,-1),
	Vector2i(-1,0), Vector2i(3,0), Vector2i(4,0),
	Vector2i(-1,1), Vector2i(3,1), Vector2i(4,1),
	Vector2i(-1,2), Vector2i(3,2), Vector2i(4,2),
	Vector2i(-1,3), Vector2i(3,3), Vector2i(4,3),
	Vector2i(-1,5), Vector2i(0,5), Vector2i(1,5), Vector2i(2,5), Vector2i(3,5), Vector2i(4,5),
	Vector2i(-2,-3), Vector2i(-1,-3), Vector2i(0,-3), Vector2i(1,-3), Vector2i(2,-3), Vector2i(3,-3),
	Vector2i(4,-3), Vector2i(5,-3), Vector2i(6,-3), Vector2i(-2,-2), Vector2i(-1,-2), Vector2i(0,-2),
	Vector2i(1,-2), Vector2i(2,-2), Vector2i(3,-2), Vector2i(4,-2), Vector2i(5,-2), Vector2i(6,-2),
	Vector2i(-2,-1), Vector2i(5,-1), Vector2i(6,-1), Vector2i(-2,0), Vector2i(5,0), Vector2i(6,0),
	Vector2i(-2,1), Vector2i(5,1), Vector2i(6,1), Vector2i(-2,2), Vector2i(5,2), Vector2i(6,2),
	Vector2i(-2,3), Vector2i(5,3), Vector2i(6,3), Vector2i(-2,5), Vector2i(5,5), Vector2i(6,5)
]

static var SITES: Array[Vector2i] = make_sites()
static var SITE_INDEX: Dictionary = index_sites()


static func make_sites() -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	result.assign(LEGACY_SITES)
	var occupied := {}
	for cell: Vector2i in LEGACY_SITES:
		occupied[cell] = true
	for row in range(MAP_MIN.y, MAP_MAX.y + 1):
		if row == BRIDGE_ROW:
			continue
		for column in range(MAP_MIN.x, MAP_MAX.x + 1):
			var cell := Vector2i(column, row)
			if not occupied.has(cell):
				result.append(cell)
	return result


static func index_sites() -> Dictionary:
	var index := {}
	for id in range(SITES.size()):
		index[SITES[id]] = str(id)
	return index


var stock := {"cash": 1400, "oil": 0, "fuel": 30, "ore": 0, "crop": 0, "crop_residue": 0,
	"water": 0, "fertilizer": 0, "goods": 0, "milk": 0, "wool": 0, "llama_fiber": 0, "eggs": 0}
var plots: Dictionary = {}
var extraction := Extraction.new()
var industry := FactorySupply.new()
var car_fuel: Dictionary = {}
var recovered_crude := 0
var owned_districts: Dictionary = {}
var grid: Dictionary = {}
var power_taps: Dictionary = {}
var power_tap_cells: Dictionary = {}
var power_revision := 0
var routed_power_revision := -1
var routed_street_revision := -1
var routed_legacy := false
var routed_power: Dictionary = {}
var power_connectivity: Dictionary = {}
var connectivity_key: Array = []
var power_dispatch_cache := {"groups": []}
var energized_sites: Dictionary = {}
var wire_power_tick := -1
var wire_grid_size := 0
var wire_generator_has_fuel := false
var battery_power_flow: Dictionary = {}
var pipes: Dictionary = {}
var oil_pipe_revision := 0
var irrigation_pipes: Dictionary = {}
var irrigation_junctions: Dictionary = {}
var irrigation_flow: Dictionary = {}
var tick := 0
var supply := 0
var served := 0
var power_demand := 0
var residents := 0
var legacy_starter_road := false
var waiting_grain: Dictionary = {}
var standing_grain: Dictionary = {}
var grain_cargo := 0
var grain_manifest: Dictionary = {}
var grain_silo := ""
var grain_stop := ""
var grain_road_stop := NO_ROAD
var grain_trip: Dictionary = {}
var grain_retry_tick := 0
var street_revision := 0
var connected_revision := -1
var connected_legacy := false
var connected_roads: Dictionary = {}
var road_access_cache: Dictionary = {}
var road_access_revision := -1
var road_access_legacy := false
var supply_streets: Dictionary = {}
var grain_street_revision := -1
var grain_streets: Dictionary = {}


func _init() -> void:
	for id in range(SITES.size()):
		plots[str(id)] = {"owned": id == 4, "survey": false, "kind": "", "work": 0, "reserve": 1500}
	plots["4"]["kind"] = "hub"
	unlock_district(START_DISTRICT)


func setup_extraction_sites() -> void:
	for pair: Array in [["mine_site", ["13", "18", "0", "14", "21"]], ["oilfield_site", ["17", "14", "1", "2", "19"]]]:
		var kind: String = pair[0]
		var site: String = extraction.mine_site if kind == "mine_site" else extraction.oil_site
		if plots.has(site) and plots[site].kind == kind:
			continue
		site = ""
		for id: String in plots:
			if plots[id].kind == kind:
				site = id
				break
		if site == "":
			for id: String in pair[1]:
				if plots[id].kind == "" and plots[id].get("zone", "") == "":
					site = id
					break
		if site == "" or not plots.has(site) or plots[site].kind not in ["", kind]:
			continue
		plots[site].kind = kind
		if kind == "mine_site":
			extraction.mine_site = site
		else:
			extraction.oil_site = site


func is_extraction_site(id: String) -> bool:
	return id != "" and id in [extraction.mine_site, extraction.oil_site]


func facility_id(kind: String) -> String:
	return extraction.mine_site if kind == "mine" else extraction.oil_site


func extraction_problem(kind: String) -> String:
	var id := facility_id(kind)
	if not plots.has(id):
		return "الموقع غير متاح."
	if not plots[id].owned:
		return "اشترِ الأرض من خريطة المدينة."
	if not has_road_access(id):
		return ROAD_ACCESS_NEEDED
	if not plots[id].get("powered", false):
		return power_status(id)
	return ""


func lease_extraction(kind: String) -> String:
	var id := facility_id(kind)
	if not plots.has(id) or not plots[id].owned:
		return "اشترِ الأرض من خريطة المدينة."
	if extraction.leased(kind):
		return "الامتياز مفعّل."
	if not pay(extraction.initial_lease(kind)):
		return "الرصيد غير كافٍ."
	extraction.buy_lease(kind)
	return "تجهّز مدخل المنجم." if kind == "mine" else "حقل النفط جاهز للمسح."


func extraction_action(kind: String, tool: String, cell: Vector2i, ore := "", shift := 0.0) -> String:
	var problem := extraction_problem(kind)
	if problem != "":
		return problem
	problem = extraction.mine_problem(tool, cell, ore, shift)
	if problem != "":
		return problem
	if not pay(extraction.mine_price(tool, cell)):
		return "الرصيد غير كافٍ."
	return extraction.mine_action(tool, cell, ore, shift)


func edit_mine_path(tool: String, path: Array[Vector2i]) -> String:
	var problem := extraction_problem("mine")
	if problem != "":
		return problem
	if path.is_empty() or tool not in ["dig", "rail", "demolish"]:
		return "حدّد المسار داخل المنجم."
	var plan := extraction.mine_plan(tool, path)
	var cells: Array[Vector2i] = plan.cells
	if cells.is_empty():
		return extraction.mine_problem(tool, path[0])
	if not pay(plan.price):
		return "المسار يكلف $%d. الرصيد غير كافٍ." % plan.price
	for cell: Vector2i in cells:
		extraction.mine_action(tool, cell, "", 0.0, false)
	if tool == "demolish":
		extraction.refresh_mine_routes()
	elif tool == "rail":
		extraction.rail_routes.clear()
	if cells.size() == 1:
		return {"dig": "انفتح النفق.", "rail": "انمدّت السكة.", "demolish": "انشال النفق والسكة."}[tool]
	return {"dig": "انحفرت %d قطع.", "rail": "انمدّت السكة على %d قطع.", "demolish": "انشالت %d قطع."}[tool] % cells.size()


func use_oil_tool(command: String, point: Vector2, source: int, origin: Vector2) -> String:
	var problem := extraction_problem("oil")
	if problem != "":
		return problem
	problem = extraction.oil_command_problem(command, point, source, origin)
	if problem != "":
		return problem
	if not pay(extraction.oil_command_price(command, point, source, origin)):
		return "الرصيد غير كافٍ."
	return extraction.oil_command_action(command, point, source, origin)


func ship_mine_ore() -> String:
	var problem := extraction_problem("mine")
	if problem != "":
		return problem
	industry.mine_retry_tick = tick
	return mine_shipping_status()


func mine_shipping_status() -> String:
	if industry.jobs.has("mine"):
		var trip: Dictionary = industry.jobs.mine
		if trip.cells.is_empty():
			return "شاحنة الخام تنتظر إصلاح الطريق."
		var name_value: String = Extraction.ORE_NAMES[trip.ore]
		var load_amount := int(trip.cargo.get(trip.ore, 0))
		return "شاحنة الخام تنقل %d %s." % [load_amount, name_value] if trip.to == trip.home \
			else "شاحنة الخام بالطريق إلى المنجم لجمع %s." % name_value
	if extraction.ore_stock() == 0:
		return "الشاحنة تنتظر الخام بصوامع المنجم."
	if not has_road_access(industry.mine_truck_stop):
		return "اربط موقف شاحنة الخام بطريق المنجم."
	var missing_route := ""
	for id: String in plots:
		var plot: Dictionary = plots[id]
		var ore: String = Industry.SILOS.get(plot.kind, "")
		if ore != "" and extraction.ore_stock(ore) > 0 and industry.silo_stock(plot) < Industry.SILO_CAPACITY:
			if plot.work > 0:
				return "الشحنة تنتظر اكتمال صومعة %s." % Extraction.ORE_NAMES[ore]
			if operating(id) and not freight_route(extraction.mine_site, id).is_empty():
				return "شاحنة الخام تجهّز شحنة %s." % Extraction.ORE_NAMES[ore]
			missing_route = ore
	if missing_route != "":
		return "اربط صومعة %s بطريق المنجم وشغّلها." % Extraction.ORE_NAMES[missing_route]
	return "ابنِ صومعة مدينة للخام المطلوب أو فرّغ صومعته."


func link_extraction_refinery() -> String:
	var problem := extraction_problem("oil")
	if problem != "":
		return problem
	var tanks: Array[String] = []
	for id: String in plots:
		if plots[id].kind == "tank" and operating(id):
			tanks.append(id)
	if tanks.is_empty():
		return "جهّز خزان نفط بالمدينة حتى يستلم شحنات الصهريج."
	for id: String in plots:
		if plots[id].kind != "refinery" or not operating(id):
			continue
		for tank: String in tanks:
			if not crude_pipe_in_reach(tank, id) or freight_route(tank, id).is_empty():
				continue
			if pipes.has(tank + ":" + id):
				extraction.refinery = id
				return "خزان المدينة مربوط بالمصفاة."
			var result := connect_sites(tank, id, true)
			if pipes.has(tank + ":" + id):
				extraction.refinery = id
				return "ربطنا خزان المدينة بالمصفاة. الصهريج يغذّي الخزان."
			return result
	return "تحتاج مصفاة شغّالة قرب خزان النفط، وطريق يوصل بينهما."


func oil_shipping_status() -> String:
	var trip: Dictionary = industry.jobs.get("oil", {})
	if not trip.is_empty():
		if trip.cells.is_empty() or not operating(trip.home):
			return "صهريج المدينة ينتظر خزانًا وطريقًا صالحين."
		if trip.to == extraction.oil_site:
			return "صهريج المدينة بالطريق إلى حقل النفط."
		return "صهريج المدينة ينقل %d لتر إلى الخزان." % int(trip.cargo.oil)
	if extraction.crude <= 0:
		return "صهريج المدينة ينتظر تجمع الخام بالحقل."
	var tanks := 0
	var free_storage := 0
	for id: String in plots:
		if plots[id].kind == "tank" and operating(id) and not freight_route(extraction.oil_site, id).is_empty():
			tanks += 1
			free_storage += oil_tank_room(id)
	if tanks == 0:
		return "ابنِ خزان نفط شغّال على طريق متصل بالحقل."
	if free_storage == 0:
		return "خزانات النفط بالمدينة ممتلئة."
	return "صهريج المدينة يتجهّز لجمع الخام."


func migrate_field_oil_connections(tank: String) -> void:
	var field := extraction.oil_site
	var updated := false
	for key: String in pipes.keys():
		var link: Array = pipes[key]
		if link[0] != field:
			continue
		var destination: String = link[1]
		if plots.has(destination) and plots[destination].kind == "workshop":
			if freight_route(tank, destination).is_empty():
				continue
			pipes[tank + ":" + destination] = [tank, destination]
		pipes.erase(key)
		updated = true
	var refinery := extraction.refinery
	var refinery_ready: bool = plots.has(refinery) and plots[refinery].kind == "refinery"
	if refinery_ready and refinery_inlet(refinery).is_empty() and crude_pipe_in_reach(tank, refinery) and not freight_route(tank, refinery).is_empty():
		pipes[tank + ":" + refinery] = [tank, refinery]
		updated = true
	if updated:
		oil_pipe_revision += 1


static func district_at(cell: Vector2i) -> Vector2i:
	return Vector2i((cell - DISTRICT_ORIGIN) / DISTRICT_SIZE)


func district_state(district: Vector2i) -> int:
	if owned_districts.has(district):
		return 2
	for direction: Vector2i in CARDINAL:
		if owned_districts.has(district + direction):
			return 1
	return 0


func unlock_district(district: Vector2i) -> void:
	owned_districts[district] = true
	for id: String in plots:
		if district_at(SITES[int(id)]) == district:
			plots[id].owned = true


func buy(id: String) -> String:
	if not plots.has(id):
		return "حدّد مربع توسعة."
	var district := district_at(SITES[int(id)])
	match district_state(district):
		2: return "هذا المربع ملكك."
		0: return "اشترِ مربعًا ملاصقًا لأرضك أولًا."
	if not pay(DISTRICT_PRICE):
		return "الرصيد غير كافٍ لشراء المربع."
	unlock_district(district)
	return "تم شراء مربع التوسعة بالكامل."


static func adjacent_cells(a: Vector2i, b: Vector2i) -> bool:
	if absi(a.x - b.x) + absi(a.y - b.y) == 1:
		return true
	return a.x == b.x and absi(a.y - b.y) == 2 and is_bridge_cell(Vector2i(a.x, mini(a.y, b.y) + 1))


static func is_bridge_cell(cell: Vector2i) -> bool:
	return cell.y == BRIDGE_ROW and cell.x in BRIDGE_COLUMNS


static func riverside(id: String) -> bool:
	return SITES[int(id)].y in [3, 5]


static func extraction_site(id: String) -> bool:
	var site: Vector2i = SITES[int(id)]
	return id == "1" or (site.x <= 0 and site.y in [0, 1, 2])


static func allowed_buildings(id: String, farming := false) -> Array:
	if extraction_site(id):
		return [] if farming else ["road", "pumpjack", "drill"]
	if farming:
		return FARM_BUILDINGS if riverside(id) else ["water_tank", "grain_silo"] + CROP_KINDS + ANIMAL_PENS
	return FREE_BUILDINGS


func geology(id: String) -> String:
	if riverside(id):
		return "ضفة النهر"
	return "مكمن نفط في الحجر الرملي" if posmod(SITES[int(id)].x, 3) != 0 else "خام معدني عميق"


func survey(id: String) -> String:
	if not plots[id].owned:
		return "اشترِ هذه القطعة أولاً."
	if not plots[id].survey and not pay(40):
		return "تكلفة المسح ٤٠ دولارًا."
	plots[id].survey = true
	return geology(id)


func build_problem(id: String, kind: String, offset := Vector2.INF, check_road := true, check_supplies := true) -> String:
	if not plots.has(id) or not TYPES.has(kind):
		return "اختَر مبنى وموقعًا صالحين."
	var p: Dictionary = plots[id]
	if not p.owned or p.kind != "":
		return "اختَر قطعة فارغة تملكها."
	if kind == "intake" and not riverside(id):
		return "مكان مضخة الماء يكون على ضفة النهر."
	if kind not in allowed_buildings(id, kind in FARM_BUILDINGS):
		return "اختَر الأرض المناسبة. التنقيب داخل السياج ومضخة الري قرب النهر."
	if kind == "pumpjack" and (not p.survey or geology(id) != "مكمن نفط في الحجر الرملي"):
		return "امسح قطعة فيها مكمن نفطي أولاً."
	if kind == "drill" and (not p.survey or geology(id) != "خام معدني عميق"):
		return "امسح قطعة فيها خام معدني أولاً."
	if stock.cash < int(TYPES[kind][0]):
		return "الرصيد غير كافٍ."
	if check_road and kind != "road" and not has_road_access(id, offset):
		return ROAD_ACCESS_NEEDED
	if check_supplies:
		return construction_problem(kind)
	return ""


static func supports_manual_offset(kind: String) -> bool:
	return TYPES.has(kind) and kind not in ANCHORED_BUILDINGS


static func placement_offset_for(plot: Dictionary) -> Vector2:
	var offset: Variant = plot.get("placement_offset")
	if not supports_manual_offset(plot.kind) or not offset is Array or offset.size() != 2:
		return Vector2.INF
	for axis: Variant in offset:
		if not axis is float and not axis is int:
			return Vector2.INF
	var position := Vector2(float(offset[0]), float(offset[1]))
	return position if valid_manual_offset(position) else Vector2.INF


static func valid_manual_offset(offset: Vector2) -> bool:
	return offset.is_finite() and absf(offset.x) <= MANUAL_PLACEMENT_LIMIT and absf(offset.y) <= MANUAL_PLACEMENT_LIMIT


func build(id: String, kind: String, quarter_turns := 0, placement_offset := Vector2.INF, variant := -1) -> String:
	road_access_cache.erase(id)
	if placement_offset != Vector2.INF and (not supports_manual_offset(kind) or not valid_manual_offset(placement_offset)):
		return "اختَر موقعًا داخل حدود الأرض."
	var problem := build_problem(id, kind, placement_offset)
	if problem != "":
		return problem
	var p: Dictionary = plots[id]
	pay_for_construction(kind)
	p.facing = posmod(quarter_turns, 4)
	if placement_offset != Vector2.INF:
		p.placement_offset = [placement_offset.x, placement_offset.y]
	if kind in ["house", "apartments"] and variant >= 0:
		p.model_variant = variant
	p.kind = kind
	p.work = TYPES[kind][2]
	if kind in ANIMAL_PENS:
		p.pen_pieces = []
		p.herd_ages = []
	if kind == "road":
		street_revision += 1
		wire_power_tick = -1
		grain_retry_tick = tick
	if kind == "battery":
		p.stored_energy = 0
	return "تم تعبيد الطريق." if kind == "road" else "انطلق طاقم البناء."


func build_livestock_complex(anchor: String) -> String:
	var origin: Vector2i = SITES[int(anchor)]
	var sections: Array[String] = []
	for axis: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
		var row := Vector2i(-axis.y, axis.x)
		for side: int in [1, -1]:
			var candidate: Array[String] = []
			for index in ANIMAL_PENS.size():
				var cell := origin + axis * (index % 3) + row * side * floori(index / 3.0)
				var id: String = SITE_INDEX.get(cell, "")
				if id == "" or build_problem(id, ANIMAL_PENS[index]) != "":
					break
				candidate.append(id)
			if candidate.size() == ANIMAL_PENS.size():
				sections = candidate
				break
		if not sections.is_empty():
			break
	if sections.is_empty():
		return "اختَر زاوية ست قطع فارغة تملكها ومتّصلة بالطريق."
	var cost := 0
	for kind: String in ANIMAL_PENS:
		cost += int(TYPES[kind][0])
	if stock.cash < cost:
		return "المجمّع يكلف $%d." % cost
	var streets := connected_road_cells()
	for index in sections.size():
		var id := sections[index]
		var cell: Vector2i = SITES[int(id)]
		var street: Vector2i = access_streets(id, streets)[0]
		var toward := street - cell
		var turns := roundi(atan2(float(toward.x), float(toward.y)) / (PI * .5))
		build(id, ANIMAL_PENS[index], turns)
		plots[id].pen_pieces = full_pen_pieces()
	return "بدأ بناء مجمّع المواشي بستة أقسام قابلة للتعديل."


static func full_pen_pieces(edge := 3.0) -> Array:
	return [
		["fence", -edge, -edge, edge, -edge], ["fence", edge, -edge, edge, edge],
		["fence", edge, edge, .75, edge], ["gate", .75, edge, -.75, edge],
		["fence", -.75, edge, -edge, edge], ["fence", -edge, edge, -edge, -edge],
		["shelter", -1.75, -1.5, -1.75, -1.5],
	]


static func valley_ranch_pieces() -> Array:
	var pieces := full_pen_pieces(3.5)
	for piece: Array in pieces:
		for axis: int in [2, 4]:
			if piece[axis] == 3.5:
				piece[axis] = VALLEY_RANCH_FRONT
	return pieces


func construction_supplies(kind: String) -> Dictionary:
	if kind == "house":
		var houses := 0
		for plot: Dictionary in plots.values():
			if plot.kind == "house":
				houses += 1
				if houses == 2:
					break
		if houses < 2:
			return {}
	return Industry.CONSTRUCTION.get(kind, {})


func construction_problem(kind: String) -> String:
	var materials := construction_supplies(kind)
	for item: String in materials:
		var needed := int(materials[item])
		var missing := needed - industry.product_amount(self, item)
		if missing > 0:
			return "ينقصك %d من %s." % [missing, Industry.RECIPES[item].name]
	return ""


func pay_for_construction(kind: String) -> bool:
	if construction_problem(kind) != "" or not pay(int(TYPES[kind][0])):
		return false
	var materials := construction_supplies(kind)
	for item: String in materials:
		industry.add_product(self, item, -int(materials[item]))
	return true


func pay(cost: int) -> bool:
	if stock.cash < cost:
		return false
	stock.cash -= cost
	return true


func connection_problem(a: String, b: String, pipe: bool) -> String:
	if not plots.has(a) or not plots.has(b) or a == b or plots[a].kind in ["", "road"] or plots[b].kind in ["", "road"]:
		return "اختَر موقعين مختلفين فيهما مبانٍ."
	var links := pipes if pipe else grid
	var key := a + ":" + b
	if links.has(key) or (not pipe and links.has(b + ":" + a)):
		return "الموقعان متصلان بالفعل."
	if pipe:
		var pair: Array = [plots[a].kind, plots[b].kind]
		if pair[0] == "oilfield_site":
			return "الصهريج يوصل خام الحقل لخزان نفط على الطريق."
		if pair not in [["pumpjack", "tank"], ["tank", "refinery"], ["tank", "workshop"]]:
			return "وصّل المضخة بالخزان، أو وصّل خزان النفط بالمصفاة أو المعمل."
		if pair[1] == "refinery" and not crude_pipe_in_reach(a, b):
			return "خلي خزان النفط على بعد ثلاث قطع تقريبًا من المصفاة."
		if not has_road_access(a) or not has_road_access(b):
			return ROAD_ACCESS_NEEDED
		if pair[1] == "refinery" and freight_route(a, b).is_empty():
			return "اربط شارع الخزان بشارع المصفاة."
	elif not has_road_access(a) or not has_road_access(b):
		return "لازم المصدر والمبنى يوصلهم شارع متصل."
	elif power_route(a, b).is_empty():
		return "اربط الشارعين حتى يمر سلك الكهرباء بينهما."
	if stock.cash < (35 if pipe else 25):
		return "الرصيد غير كافٍ."
	return ""


func connect_sites(a: String, b: String, pipe: bool) -> String:
	var problem := connection_problem(a, b, pipe)
	if problem != "":
		return problem
	pay(35 if pipe else 25)
	var links := pipes if pipe else grid
	links[a + ":" + b] = [a, b]
	if not pipe:
		invalidate_power_routes()
	else:
		oil_pipe_revision += 1
	return "تم توصيل الأنبوب." if pipe else "تم توصيل الكهرباء."


func power_wire_live(a: String, b: String) -> bool:
	var routes := power_routes()
	if not routes.has(a + ":" + b) and not routes.has(b + ":" + a):
		return false
	refresh_energized_sites()
	return energized_sites.has(a) or energized_sites.has(b)


func power_drop_live(id: String) -> bool:
	refresh_energized_sites()
	return energized_sites.has(id)


func power_tap_problem(id: String, point: Vector3) -> String:
	if not point.is_finite() or not plots.has(id) or plots[id].kind in ["", "road"]:
		return "اختَر مبنى وعمود كهرباء."
	if not has_road_access(id):
		return ROAD_ACCESS_NEEDED
	var pole := street_for_pole(point)
	if pole == NO_ROAD or not road_pole_position(pole).is_equal_approx(point):
		return "اختَر عمودًا على جانب شارع متصل."
	var layout := power_layout()
	if not layout.poles.has(pole):
		return "العمود ينتظر سلكًا على طريق متصل."
	if layout.taps.get(id) == pole:
		return "المبنى متصل بهذا العمود بالفعل."
	if stock.cash < 25:
		return "الرصيد غير كافٍ."
	return ""


func connect_power_tap(id: String, point: Vector3) -> String:
	var problem := power_tap_problem(id, point)
	if not problem.is_empty():
		return problem
	pay(25)
	power_taps[id] = [point.x, point.y, point.z]
	var cell := street_for_pole(point)
	power_tap_cells[id] = [cell.x, cell.y]
	invalidate_power_routes()
	return "تم توصيل المبنى بالعمود."


func disconnect_power(edges: Array, tapped_site: String) -> String:
	var removed := power_taps.erase(tapped_site)
	power_tap_cells.erase(tapped_site)
	for edge: Array in edges:
		var key := "%s:%s" % [edge[0], edge[1]]
		if grid.erase(key):
			removed = true
	if not removed:
		return "هذا السلك غير موجود."
	battery_power_flow.clear()
	invalidate_power_routes()
	return "تم حذف سلك الكهرباء."


func power_tap_point(id: String) -> Vector3:
	var point: Variant = power_taps.get(id)
	if point is Array and point.size() == 3:
		return Vector3(float(point[0]), float(point[1]), float(point[2]))
	return Vector3.INF


func refresh_energized_sites() -> void:
	var has_fuel := int(stock.fuel) > 0
	if wire_power_tick != tick or wire_grid_size != grid.size() or wire_generator_has_fuel != has_fuel or routed_legacy != legacy_starter_road:
		update_energized_sites()
		wire_power_tick = tick
		wire_grid_size = grid.size()
		wire_generator_has_fuel = has_fuel


func invalidate_power_routes() -> void:
	power_revision += 1
	wire_power_tick = -1


func update_energized_sites() -> void:
	energized_sites.clear()
	var sites: Array[String] = []
	for node: String in power_connections():
		if plots.has(node):
			sites.append(node)
	for component: Array in active_power_groups(sites):
		for id: String in component:
			if source_capacity(id) <= 0 and battery_flow_kw(id) >= 0:
				continue
			for energized: String in component:
				energized_sites[energized] = true
			break


func refresh_service_connections() -> void:
	battery_power_flow.clear()
	var buildings := completed_road_sites()
	for id: String in plots:
		if plots[id].kind != "":
			plots[id].powered = false
	distribute_power(buildings, false)
	wire_power_tick = -1


func completed_road_sites() -> Array[String]:
	var buildings: Array[String] = []
	var connected := connected_road_cells()
	for id: String in plots:
		var plot: Dictionary = plots[id]
		if plot.kind not in ["", "road"] and plot.work == 0 and not plot.get("paused", false) and road_access(id, connected):
			buildings.append(id)
	return buildings


func source_capacity(id: String) -> int:
	var plot: Dictionary = plots[id]
	if plot.kind not in POWER_SOURCE_KINDS or plot.work != 0 or plot.get("paused", false) or not has_road_access(id):
		return 0
	match plot.kind:
		"hub": return GENERATOR_CAPACITY if stock.fuel > 0 else 0
		"diesel_generator": return DIESEL_GENERATOR_CAPACITY if stock.fuel > 0 else 0
		"solar": return SOLAR_CAPACITY if tick % SOLAR_CYCLE_TICKS < SOLAR_DAYLIGHT_TICKS else 0
		"wind_turbine": return WIND_CAPACITY
		"battery": return mini(BATTERY_RATE, battery_level(id))
	return 0


func battery_level(id: String) -> int:
	return int(plots.get(id, {}).get("stored_energy", 0))


func battery_flow_kw(id: String) -> int:
	var plot: Dictionary = plots.get(id, {})
	if plot.get("kind", "") != "battery" or plot.get("work", 0) > 0 or plot.get("paused", false) or not has_road_access(id):
		return 0
	return int(battery_power_flow.get(id, 0))


func battery_status(id: String) -> String:
	var plot: Dictionary = plots.get(id, {})
	var stored := battery_level(id)
	var flow := battery_flow_kw(id)
	var status := "جاهز"
	if plot.get("work", 0) > 0:
		status = "قيد الإنشاء"
	elif plot.get("paused", false):
		status = "متوقف"
	elif not has_road_access(id):
		status = "ينتظر طريقًا متصلًا"
	elif flow > 0:
		status = "يشحن · %d ك.و" % flow
	elif flow < 0:
		status = "يغذّي الشبكة · %d ك.و" % -flow
	elif stored >= BATTERY_CAPACITY:
		status = "ممتلئ"
	elif stored == 0:
		status = "فارغ، بانتظار الشحن"
	return "%s\nالشحن %d%% · %.2f / %.1f ك.و.س · قدرة %d ك.و" % [status,
		int(100.0 * stored / BATTERY_CAPACITY), stored / 3600.0, BATTERY_CAPACITY / 3600.0, BATTERY_RATE]


func power_status(id: String) -> String:
	if not plots.has(id):
		return "اختَر مبنى من الخريطة."
	var plot: Dictionary = plots[id]
	if not active(id):
		return "كمّل البناء حتى يشتغل على الكهرباء."
	if plot.get("paused", false):
		return "المبنى متوقف."
	var demand := int(TYPES.get(plot.kind, [0, 0])[1])
	if demand == 0:
		return "هذا الموقع ما يحتاج كهرباء."
	if not has_road_access(id):
		return ROAD_ACCESS_NEEDED
	if plot.get("powered", false):
		return "الكهرباء واصلة."
	if not has_power_connection(id):
		if power_taps.has(id) or grid.values().any(func(edge: Array): return id in edge):
			return "السلك ينتظر مسارًا على شارع متصل."
		return "وصّل المبنى بشبكة فيها مصدر كهرباء."

	var start: Array[String] = [id]
	var component: Array = active_power_groups(start)[0]
	var has_source := false
	var needs_fuel := false
	var solar_at_night := false
	var flat_battery := false
	var generator_limits: Array[int] = []
	var available := 0
	for site: String in component:
		var source: Dictionary = plots[site]
		if not has_road_access(site):
			continue
		if source.kind in POWER_SOURCE_KINDS:
			has_source = true
		if source.get("paused", false):
			continue
		var capacity := source_capacity(site)
		match source.kind:
			"hub", "diesel_generator":
				needs_fuel = needs_fuel or capacity == 0
				if capacity > 0:
					generator_limits.append(capacity)
			"solar":
				solar_at_night = solar_at_night or capacity == 0
				available += capacity
			"wind_turbine": available += capacity
			"battery":
				flat_battery = flat_battery or capacity == 0
				available += capacity
	generator_limits.sort()
	generator_limits.reverse()
	for index in range(mini(int(stock.fuel), generator_limits.size())):
		available += generator_limits[index]
	if available == 0:
		if needs_fuel and solar_at_night:
			return "مصدر الكهرباء يحتاج وقودًا والألواح متوقفة بالليل."
		if needs_fuel:
			return "السلك واصل لمصدر الكهرباء. يحتاج وقودًا حتى يشتغل."
		if flat_battery and solar_at_night:
			return "مخزن الطاقة فارغ، وإنتاج الألواح يرجع بالنهار."
		if solar_at_night:
			return "السلك واصل للألواح، والإنتاج يرجع بالنهار."
		if flat_battery:
			return "مخزن الطاقة فارغ. وصّله بالشمس أو الرياح حتى يشحن."
		if has_source:
			return "مصدر الكهرباء متوقف."
		return "السلك واصل، بس ما مرتبط بمصدر كهرباء جاهز."

	for site: String in component:
		if site == id:
			break
		if plots[site].get("paused", false):
			continue
		var other_demand := int(TYPES.get(plots[site].kind, [0, 0])[1])
		if other_demand <= available:
			available -= other_demand
	return "السلك واصل والمصدر متاح. بانتظار تحديث الشبكة." if available >= demand else "مصدر الكهرباء شغّال، بس قدرة الشبكة ما تكفي."


func irrigation_connection_problem(source: String, target: String) -> String:
	if not plots.has(source) or not plots.has(target) or source == target:
		return "اختَر نقطتين مختلفتين لمنظومة الري."
	var from_kind: String = plots[source].kind
	var to_kind: String = plots[target].kind
	if not ((from_kind == "intake" and to_kind == "water_tank") or (from_kind == "water_tank" and to_kind in CROP_KINDS)):
		return "مدّ الأنبوب من مضخة النهر إلى الخزان، ومن الخزان إلى الحقل."
	if irrigation_pipes.has(source + ":" + target):
		return "أنبوب الري موجود بالفعل."
	if to_kind in CROP_KINDS:
		for edge: Array in irrigation_pipes.values():
			if edge[1] == target:
				return "هذا الحقل متصل بخزان ري."
	if stock.cash < IRRIGATION_PIPE_PRICE:
		return "الرصيد غير كافٍ."
	return ""


func connect_irrigation(source: String, target: String) -> String:
	var problem := irrigation_connection_problem(source, target)
	if not problem.is_empty():
		return problem
	pay(IRRIGATION_PIPE_PRICE)
	irrigation_pipes[source + ":" + target] = [source, target]
	return "تم توصيل أنبوب الري."


func irrigation_branch_source(parent: String) -> String:
	if not irrigation_pipes.has(parent):
		return ""
	var edge: Array = irrigation_pipes[parent]
	for id: String in edge:
		if plots.has(id) and plots[id].kind == "water_tank":
			return id
	return ""


func irrigation_branch_problem(parent: String, target: String) -> String:
	var source := irrigation_branch_source(parent)
	if source == "":
		return "اختَر أنبوب ري متصل بخزان."
	if not plots.has(target) or plots[target].kind not in CROP_KINDS:
		return "اسحب من الأنبوب إلى الحقل."
	return irrigation_connection_problem(source, target)


func connect_irrigation_branch(parent: String, target: String, point: Vector3) -> String:
	var problem := irrigation_branch_problem(parent, target)
	if problem != "":
		return problem
	if not point.is_finite():
		return "اختَر نقطة صالحة على الأنبوب."
	var source := irrigation_branch_source(parent)
	pay(IRRIGATION_PIPE_PRICE)
	var key := source + ":" + target
	irrigation_pipes[key] = [source, target]
	irrigation_junctions[key] = {"parent": parent, "point": [point.x, point.y, point.z]}
	return "تم تفريع أنبوب الري إلى الحقل."


func remove_irrigation_at(id: String) -> void:
	var removed: Array[String] = []
	for key: String in irrigation_pipes:
		if id in irrigation_pipes[key]:
			removed.append(key)
	while not removed.is_empty():
		var key: String = removed.pop_back()
		irrigation_pipes.erase(key)
		irrigation_flow.erase(key)
		irrigation_junctions.erase(key)
		for branch: String in irrigation_junctions:
			if irrigation_junctions[branch].parent == key:
				removed.append(branch)


func water_tank_level(id: String) -> int:
	return int(plots.get(id, {}).get("stored_water", 0))


func irrigation_flowing(source: String, target: String) -> bool:
	return irrigation_flow.has(source + ":" + target)


func irrigation_status(id: String) -> String:
	if not plots.has(id):
		return ""
	var p: Dictionary = plots[id]
	if p.kind not in FARM_BUILDINGS:
		return ""
	if p.work > 0:
		return "قيد الإنشاء"
	if p.get("paused", false):
		return "متوقف"
	if not has_road_access(id):
		return "ينتظر طريقًا متصلًا"
	if p.kind == "intake":
		if not p.get("powered", false):
			return power_status(id)
		for edge: Array in irrigation_pipes.values():
			if edge[0] == id:
				return "يضخ الماء للخزان" if irrigation_flowing(id, edge[1]) else "متصل بخزان الماء"
		return "مد أنبوبًا من المضخة للخزان"
	if p.kind == "water_tank":
		return "المخزون %d من %d وحدة ماء" % [water_tank_level(id), WATER_TANK_CAPACITY]
	for edge: Array in irrigation_pipes.values():
		if edge[1] == id:
			if irrigation_flowing(edge[0], id) or (water_tank_level(edge[0]) > 0 and operating(edge[0])):
				return "متصل بالري"
			return "ينتظر ماءً من الخزان"
	return "يستخدم الماء المخزّن سابقًا" if stock.water > 0 else "وصّل الحقل بالخزان أو بأقرب أنبوب ري."


func active(id: String) -> bool:
	return plots[id].kind != "" and plots[id].work == 0


func operating(id: String) -> bool:
	var plot: Dictionary = plots[id]
	return active(id) and not plot.get("paused", false) and has_road_access(id) \
		and (int(TYPES.get(plot.kind, [0, 0])[1]) == 0 or plot.get("powered", false))


func outgoing(id: String, kind: String) -> bool:
	for edge: Array in pipes.values():
		if edge[0] == id and plots[edge[1]].kind == kind and operating(edge[1]):
			return true
	return false


func designate(ids: Array[String], zone: String) -> String:
	if zone != "" and not ZONES.has(zone):
		return "اختَر نوع المنطقة."
	var count := 0
	var locked := 0
	for id in ids:
		if not plots.has(id) or not plots[id].owned:
			locked += 1
			continue
		var plot: Dictionary = plots[id]
		plot.zone = zone
		plot.hold = false
		if zone == "housing" and plot.kind in ["house", "market"] or zone == "industrial" and plot.kind == "workshop":
			plot.automatic = true
		elif zone == "agricultural" and plot.kind in CROP_KINDS and not plot.get("automatic", false):
			plot.automatic = true
			plot.planted = int(plot.get("growth", 0)) > 0
		count += 1
	if count == 0:
		return "اشترِ الأرض قبل تحديد منطقتها."
	if zone == "":
		return "تم إلغاء التخطيط عن %d قطعة." % count
	return "حددت %d قطعة لمنطقة %s.%s" % [count, ZONES[zone], " مربعات التوسعة تحتاج شراء." if locked > 0 else ""]


func demolish(id: String) -> String:
	road_access_cache.erase(id)
	var plot: Dictionary = plots[id]
	if plot.kind == "hub":
		return "مستودع الإمداد يبقى بالمدينة."
	if is_extraction_site(id):
		return "امتياز التنقيب ثابت بموقعه على الخريطة."
	if plot.kind == "":
		return "ماكو مبنى بهالقطعة."
	if standing_grain.has(id):
		var order: Dictionary = standing_grain[id]
		if int(order.loaded_beds) == 0:
			stock.fuel += int(order.fuel)
			stock.fertilizer += int(order.fertilizer)
		standing_grain.erase(id)
		waiting_grain.erase(id)
		if grain_trip.get("to", "") == id:
			grain_trip.clear()
		grain_retry_tick = tick
	if plot.kind == "road":
		street_revision += 1
		grain_retry_tick = tick
	industry.salvage(plot)
	if plot.kind == "tank":
		recovered_crude += oil_tank_amount(id)
	car_fuel.erase(id)
	for property in ["growth", "seed_bed_seconds", "irrigation", "stored_water", "stored_energy", "level", "income_cycles", "planted", "paused", "automatic", "facing", "placement_offset", "model_variant"]:
		plot.erase(property)
	for property in ["ore_stock", "factory_stock", "recipe", "production", "crude", "petroleum", "station_gasoline"]:
		plot.erase(property)
	battery_power_flow.erase(id)
	if extraction.refinery == id:
		extraction.refinery = ""
	power_taps.erase(id)
	power_tap_cells.erase(id)
	plot.kind = ""
	plot.work = 0
	plot.powered = false
	plot.hold = true
	for network: Dictionary in [grid, pipes]:
		for edge in network.keys():
			if id in network[edge]:
				network.erase(edge)
	oil_pipe_revision += 1
	invalidate_power_routes()
	remove_irrigation_at(id)
	return "انشال المبنى وتوقّف البناء التلقائي بهالقطعة."


func can_plant(id: String) -> bool:
	if not plots.has(id):
		return false
	var plot: Dictionary = plots[id]
	return plot.kind in CROP_KINDS and active(id) and not waiting_grain.has(id) and not plot.get("planted", not plot.get("automatic", false))


func plant(id: String, crop: String) -> String:
	var plot: Dictionary = plots[id]
	if crop not in CROP_KINDS or plot.kind not in CROP_KINDS or not active(id):
		return "انتظر تجهيز الحقل."
	if waiting_grain.has(id):
		return "انتظر الشاحنة حتى تفرّغ الحقل."
	if plot.get("planted", not plot.get("automatic", false)):
		return "احصد المحصول الحالي قبل الزراعة."
	if not operating(id):
		return service_problem(id)
	if not pay(10):
		return "البذور تكلف ١٠ دولارات."
	plot.kind = crop
	plot.growth = 0
	plot.planted = true
	plot.seed_bed_seconds = 0
	return "البستاني يزرع القطع الست."


func is_seeding(plot: Dictionary) -> bool:
	return int(plot.get("seed_bed_seconds", FARM_BED_COUNT * SEED_BED_SECONDS)) < FARM_BED_COUNT * SEED_BED_SECONDS


func manage(id: String) -> String:
	var plot: Dictionary = plots[id]
	if plot.kind == "":
		plot.hold = not plot.get("hold", false)
		return "البناء التلقائي متوقف هنا." if plot.hold else "رجعت القطعة لقائمة البناء."
	plot.paused = not plot.get("paused", false)
	if plot.paused:
		plot.powered = false
	if plot.kind == "battery":
		battery_power_flow.erase(id)
	if plot.kind in POWER_SOURCE_KINDS:
		wire_power_tick = -1
	if plot.paused:
		return "توقّف التشغيل مؤقتًا."
	var problem := service_problem(id)
	return "استؤنف التشغيل." if problem.is_empty() else problem


func road_problem(cell: Vector2i) -> String:
	var id: String = SITE_INDEX.get(cell, "")
	if id == "":
		if cell.y == BRIDGE_ROW and cell.x >= MAP_MIN.x and cell.x <= MAP_MAX.x:
			return "" if is_bridge_cell(cell) else "اعبر النهر من الجسر."
		return "المسار خارج حدود الخريطة."
	var plot: Dictionary = plots[id]
	if not plot.owned:
		return "اشترِ الأرض قبل تعبيد الطريق."
	if plot.kind not in ["", "road"]:
		return "يوجد مبنى يقطع مسار الطريق."
	return ""


func lay_roads(ids: Array[String]) -> String:
	var vacancies: Array[String] = []
	for id in ids:
		if not plots.has(id):
			return "المسار خارج حدود الخريطة."
		var problem := road_problem(SITES[int(id)])
		if problem != "":
			return problem
		if plots[id].kind == "" and id not in vacancies:
			vacancies.append(id)
	if vacancies.is_empty():
		return "حدّد مربعات جديدة للطريق."
	if not pay(vacancies.size() * TYPES["road"][0]):
		return "الرصيد لا يكفي لتعبيد الطريق بالكامل."
	for id in vacancies:
		var plot: Dictionary = plots[id]
		plot.kind = "road"
		plot.zone = ""
		plot.hold = false
	street_revision += 1
	wire_power_tick = -1
	grain_retry_tick = tick
	return "تم تعبيد %d قطعة طريق." % vacancies.size()


static func starter_frontage(cell: Vector2i) -> bool:
	return cell.x >= -1 and cell.x <= 2 and cell.y in [1, 2]


func road_seed(cell: Vector2i) -> bool:
	return cell - HUB_CELL in CARDINAL or (legacy_starter_road and starter_frontage(cell))


static func road_neighbors(cell: Vector2i) -> Array[Vector2i]:
	var neighbors: Array[Vector2i] = []
	for direction: Vector2i in CARDINAL:
		neighbors.append(cell + direction)
	if cell.x in BRIDGE_COLUMNS and absi(cell.y - BRIDGE_ROW) == 1:
		neighbors.append(Vector2i(cell.x, BRIDGE_ROW * 2 - cell.y))
	return neighbors


static func street_graph(roads: Dictionary, legacy: bool) -> Dictionary:
	var streets := roads.duplicate()
	if legacy:
		for column in range(-1, 3):
			streets[Vector2i(column, LEGACY_ROAD_ROW)] = true
	for cell: Vector2i in streets:
		var nearby: Array[Vector2i]
		if cell.y == LEGACY_ROAD_ROW:
			nearby = [cell + Vector2i.LEFT, cell + Vector2i.RIGHT, Vector2i(cell.x, 1), Vector2i(cell.x, 2)]
		else:
			nearby = road_neighbors(cell)
			if legacy and starter_frontage(cell):
				nearby.append(Vector2i(cell.x, LEGACY_ROAD_ROW))
		var connected: Array[Vector2i] = []
		for neighbor: Vector2i in nearby:
			if streets.has(neighbor):
				connected.append(neighbor)
		streets[cell] = connected
	return streets


func connected_road_cells() -> Dictionary:
	if connected_revision == street_revision and connected_legacy == legacy_starter_road:
		return connected_roads
	var connected := {}
	var pending: Array[Vector2i] = []
	for id: String in plots:
		if plots[id].kind == "road":
			var cell: Vector2i = SITES[int(id)]
			if road_seed(cell):
				connected[cell] = true
				pending.append(cell)
	while not pending.is_empty():
		var cell: Vector2i = pending.pop_back()
		for next: Vector2i in road_neighbors(cell):
			var id: String = SITE_INDEX.get(next, "")
			if id != "" and not connected.has(next) and plots[id].kind == "road":
				connected[next] = true
				pending.append(next)
	connected_roads = connected
	supply_streets = street_graph(connected, legacy_starter_road)
	connected_revision = street_revision
	connected_legacy = legacy_starter_road
	return connected_roads


func road_access(id: String, connected: Dictionary) -> bool:
	if road_access_revision != street_revision or road_access_legacy != legacy_starter_road:
		road_access_cache.clear()
		road_access_revision = street_revision
		road_access_legacy = legacy_starter_road
	if road_access_cache.has(id):
		return road_access_cache[id]
	var ok := not access_streets(id, connected).is_empty()
	road_access_cache[id] = ok
	return ok


func has_road_access(id: String, proposed_offset := Vector2.INF) -> bool:
	return not access_streets(id, connected_road_cells(), proposed_offset).is_empty()


static func street_center(cell: Vector2i) -> Vector3:
	return Vector3((cell.x - 1) * 7.0, .10, 0.0 if cell.y == LEGACY_ROAD_ROW else (cell.y - 1.5) * 7.0)


func access_street(id: String, connected: Dictionary, offset := Vector2.INF) -> Vector2i:
	var entrances := access_streets(id, connected, offset)
	if entrances.is_empty():
		return NO_ROAD
	var at := street_center(SITES[int(id)])
	if not offset.is_finite():
		offset = placement_offset_for(plots[id])
	if offset.is_finite():
		at += Vector3(offset.x, 0, offset.y)
	var nearest := entrances[0]
	var best := street_center(nearest).distance_squared_to(at)
	for cell: Vector2i in entrances:
		var distance := street_center(cell).distance_squared_to(at)
		if distance < best:
			nearest = cell
			best = distance
	return nearest


func access_streets(id: String, connected: Dictionary, offset := Vector2.INF) -> Array[Vector2i]:
	var streets: Array[Vector2i] = []
	if not plots.has(id):
		return streets
	var cell := SITES[int(id)]
	if connected.has(cell):
		streets.append(cell)
		return streets
	if not offset.is_finite():
		offset = placement_offset_for(plots[id])
	if not offset.is_finite():
		if legacy_starter_road and starter_frontage(cell):
			streets.append(Vector2i(cell.x, LEGACY_ROAD_ROW))
		for direction: Vector2i in CARDINAL:
			if connected.has(cell + direction):
				streets.append(cell + direction)
		return streets
	var at := Vector2(cell) + offset / 7.0
	var origin := Vector2i(roundi(at.x), roundi(at.y))
	if legacy_starter_road and origin.x >= -1 and origin.x <= 2:
		if absf(at.y - 1.5) < 1.01:
			streets.append(Vector2i(origin.x, LEGACY_ROAD_ROW))
	for z in range(origin.y - 1, origin.y + 2):
		for x in range(origin.x - 1, origin.x + 2):
			var candidate := Vector2i(x, z)
			if not connected.has(candidate):
				continue
			var delta := at - Vector2(candidate)
			if delta.length_squared() < 1.0201:
				streets.append(candidate)
				continue
			for direction: Vector2i in CARDINAL:
				if not connected.has(candidate + direction):
					continue
				var arm := Vector2(direction)
				var curb := arm * clampf(delta.dot(arm), 0.0, .5)
				if delta.distance_squared_to(curb) < 1.0201:
					streets.append(candidate)
					break
	return streets


func service_problem(id: String) -> String:
	if not has_road_access(id):
		return ROAD_ACCESS_NEEDED
	if int(TYPES.get(plots[id].kind, [0, 0])[1]) > 0 and not plots[id].get("powered", false):
		return power_status(id)
	return ""


func road_pole_position(cell: Vector2i) -> Vector3:
	var at := street_center(cell)
	if cell.y == LEGACY_ROAD_ROW:
		var junction := is_road_cell(Vector2i(cell.x, 1)) or is_road_cell(Vector2i(cell.x, 2))
		return at + Vector3(ROAD_SIDE if junction else 0.0, 0.0, -ROAD_SIDE)
	var horizontal := is_road_cell(cell + Vector2i.LEFT) or is_road_cell(cell + Vector2i.RIGHT)
	var vertical := is_road_cell(cell + Vector2i.UP) or is_road_cell(cell + Vector2i.DOWN)
	vertical = vertical or (legacy_starter_road and starter_frontage(cell)) \
		or (cell.x in BRIDGE_COLUMNS and absi(cell.y - BRIDGE_ROW) == 1)
	# The two curb offsets meet at the same corner regardless of the route direction.
	var x := ROAD_SIDE if vertical else 0.0
	var z := -ROAD_SIDE if horizontal or not vertical else 0.0
	return at + Vector3(x, 0.0, z)


func is_road_cell(cell: Vector2i) -> bool:
	var id: String = SITE_INDEX.get(cell, "")
	return id != "" and plots[id].kind == "road"


func street_for_pole(point: Vector3) -> Vector2i:
	connected_road_cells()
	var cell := Vector2i(roundi(point.x / 7.0 + 1.0), roundi(point.z / 7.0 + 1.5))
	var legacy := Vector2i(cell.x, LEGACY_ROAD_ROW)
	if supply_streets.has(legacy) and absf(absf(point.z) - ROAD_SIDE) < .03:
		return legacy
	return cell if connected_roads.has(cell) else NO_ROAD


func power_route(a: String, b: String) -> Array[Vector2i]:
	var connected := connected_road_cells()
	var pending := access_streets(a, connected)
	var targets := access_streets(b, connected)
	return street_route(pending, targets)


func street_route(starts: Array[Vector2i], targets: Array[Vector2i]) -> Array[Vector2i]:
	var pending: Array[Vector2i] = starts.duplicate()
	if pending.is_empty() or targets.is_empty():
		return []
	var parents := {}
	for entrance: Vector2i in pending:
		parents[entrance] = entrance
	var cursor := 0
	while cursor < pending.size():
		var cell := pending[cursor]
		cursor += 1
		if cell in targets:
			var path: Array[Vector2i] = [cell]
			while cell != parents[cell]:
				cell = parents[cell]
				path.push_front(cell)
			return path
		for neighbor: Vector2i in supply_streets[cell]:
			if not parents.has(neighbor):
				parents[neighbor] = cell
				pending.append(neighbor)
	return []


func freight_route(from: String, to: String) -> Array[Vector2i]:
	return power_route(from, to)


func power_routes() -> Dictionary:
	if routed_power_revision == power_revision and routed_street_revision == street_revision and routed_legacy == legacy_starter_road:
		return routed_power
	routed_power.clear()
	for key: String in grid:
		var edge: Array = grid[key]
		var path := power_route(edge[0], edge[1])
		if not path.is_empty():
			routed_power[key] = path
	routed_power_revision = power_revision
	routed_street_revision = street_revision
	routed_legacy = legacy_starter_road
	return routed_power


func power_tap_street(id: String, points: Dictionary) -> Vector2i:
	var point := power_tap_point(id)
	if not point.is_finite() or not has_road_access(id):
		return NO_ROAD
	if power_tap_cells.has(id):
		var coords: Array = power_tap_cells[id]
		var saved := Vector2i(int(coords[0]), int(coords[1]))
		return saved if points.has(saved) else NO_ROAD
	var cell := street_for_pole(point)
	if points.has(cell):
		return cell
	# Older saves stored poles at a plot edge. Move a nearby tap to a supported road pole.
	if supply_streets.has(cell) and road_pole_position(cell).is_equal_approx(point):
		return NO_ROAD
	var nearest := NO_ROAD
	var best := 5.2 * 5.2
	for candidate: Vector2i in points:
		var distance := road_pole_position(candidate).distance_squared_to(point)
		if distance < best:
			best = distance
			nearest = candidate
	return nearest


func power_layout() -> Dictionary:
	var routes := power_routes()
	var points := {}
	for path: Array in routes.values():
		for cell: Vector2i in path:
			points[cell] = true
	var taps := {}
	for id: String in power_taps:
		var cell := power_tap_street(id, points)
		if cell != NO_ROAD:
			taps[id] = cell
	return {"routes": routes, "taps": taps, "poles": points}


func has_power_connection(id: String) -> bool:
	return power_connections().has(id)


func develop_zones(site_ids: Array) -> void:
	var in_progress := 0
	var houses := 0
	var factories := 0
	var has_tunnel := false
	var has_market := false
	var farms := 0
	var services := 0
	var vacant := {"housing": [], "industrial": [], "agricultural": []}
	for id: String in site_ids:
		var p: Dictionary = plots[id]
		if p.kind == "":
			var zone: String = p.get("zone", "")
			if vacant.has(zone) and not p.get("hold", false):
				vacant[zone].append(id)
			continue
		if p.kind == "road":
			continue
		in_progress += int(p.work > 0 and p.get("automatic", false) and has_road_access(id))
		houses += int(p.kind in ["house", "apartments"] and p.work == 0)
		factories += int(p.kind == "workshop" and p.work == 0)
		farms += int(p.kind in CROP_KINDS and p.work == 0)
		services += int(p.kind in ["school", "hospital", "market", "park"] and p.work == 0 and not p.get("paused", false))
		has_tunnel = has_tunnel or p.kind == "tunnel"
		has_market = has_market or p.kind == "market"
	if in_progress >= 2 or (vacant.housing.is_empty() and vacant.industrial.is_empty() and vacant.agricultural.is_empty()):
		return
	var connected := connected_road_cells()
	var order := ["housing", "industrial", "agricultural"]
	for index in range(order.size()):
		var zone: String = order[posmod(index + floori(tick / 5.0), order.size())]
		if zone == "industrial" and factories >= 2 + floori(houses / 2.0) + services:
			continue
		if zone == "housing" and houses >= 6 + (services + factories + farms) * 3:
			continue
		for id: String in vacant[zone]:
			if not road_access(id, connected):
				continue
			var kind := "house"
			match zone:
				"housing":
					if houses >= 4 and not has_market:
						kind = "market"
				"industrial":
					kind = "tunnel" if factories >= 2 and not has_tunnel and stock.cash >= TYPES["tunnel"][0] + 150 \
						and construction_problem("tunnel") == "" else "workshop"
				"agricultural":
					kind = "field"
			var cost: int = TYPES[kind][0]
			if zone != "housing" and houses < 2:
				cost += TYPES["house"][0]
			if stock.cash < cost or not pay_for_construction(kind):
				continue
			var plot: Dictionary = plots[id]
			plot.kind = kind
			plot.work = TYPES[kind][2]
			plot.automatic = true
			plot.planted = false
			return


func offline_step() -> Callable:
	var active_sites: Array[String] = []
	for id: String in plots:
		var plot: Dictionary = plots[id]
		if plot.kind != "" or plot.get("zone", "") != "":
			active_sites.append(id)
	return simulate.bind(active_sites)


# At matching simulation phases an identical economy repeats deterministically.
# Only mature-house counters and cash above every automatic purchase threshold
# can drift without affecting decisions. All other saved state must match.
func extrapolate_solar_cycles(remaining: int, checkpoints: Dictionary) -> int:
	if remaining < SOLAR_CYCLE_TICKS * 2:
		return 0
	var active_count := 0
	var levels_sum := 0
	var herd_total := 0
	var reserves := {}
	var incomes := {}
	var tanks := {}
	for id: String in plots:
		var plot: Dictionary = plots[id]
		if plot.get("zone", "") != "" and plot.kind == "":
			checkpoints.erase("_cycle_sample")
			return 0
		if plot.kind == "" or plot.kind == "road":
			continue
		if int(plot.get("work", 0)) > 0 or plot.has("seed_bed_seconds"):
			checkpoints.erase("_cycle_sample")
			return 0
		active_count += 1
		if plot.kind == "house":
			var lvl := int(plot.get("level", 0))
			levels_sum += lvl
			incomes[id] = int(plot.get("income_cycles", 0))
		elif plot.kind in ["pumpjack", "drill"]:
			reserves[id] = int(plot.get("reserve", 0))
		elif plot.kind == "tank":
			tanks[id] = int(plot.get("stored", 0))
		elif plot.kind in ANIMAL_PENS:
			var ages := herd_ages(plot)
			herd_total += ages.size()
			for age: int in ages:
				if age < ANIMAL_GROWTH_TICKS:
					checkpoints.erase("_cycle_sample")
					return 0
	var sig := [active_count, levels_sum, herd_total]
	var cur := {
		"tick": tick, "sig": sig, "stock": stock.duplicate(),
		"reserves": reserves, "incomes": incomes, "tanks": tanks,
	}
	var prev: Dictionary = checkpoints.get("_cycle_sample", {})
	checkpoints["_cycle_sample"] = cur
	if prev.is_empty() or prev.sig != sig or tick - int(prev.tick) != SOLAR_CYCLE_TICKS:
		return 0
	var cycles := floori((remaining - SOLAR_CYCLE_TICKS) / float(SOLAR_CYCLE_TICKS))
	if cycles < 2:
		return 0
	var prev_stock: Dictionary = prev.stock
	for k: String in stock:
		var delta := int(stock[k]) - int(prev_stock.get(k, 0))
		if delta < 0:
			cycles = mini(cycles, floori(float(int(stock[k])) / float(-delta)))
		elif delta > 0 and k == "ore":
			cycles = mini(cycles, floori(float(maxi(0, 500 - int(stock[k]))) / float(delta)))
	for id: String in reserves:
		var d_res := int(reserves[id]) - int(prev.reserves.get(id, 0))
		if d_res < 0:
			cycles = mini(cycles, floori(float(int(reserves[id])) / float(-d_res)))
	for id: String in tanks:
		var d_tank := int(tanks[id]) - int(prev.tanks.get(id, 0))
		if d_tank < 0:
			cycles = mini(cycles, floori(float(int(tanks[id])) / float(-d_tank)))
		elif d_tank > 0:
			var cap := source_capacity(id)
			cycles = mini(cycles, floori(float(maxi(0, cap - int(tanks[id]))) / float(d_tank)))
	for id: String in incomes:
		var plot: Dictionary = plots[id]
		var lvl := int(plot.get("level", 0))
		if lvl < 3:
			var d_inc := int(incomes[id]) - int(prev.incomes.get(id, 0))
			if d_inc > 0:
				var next_lvl_cycles := (lvl + 1) * 3 - int(incomes[id])
				cycles = mini(cycles, maxi(0, floori(float(next_lvl_cycles - 1) / float(d_inc))))
	if cycles < 2:
		return 0
	var skipped := cycles * SOLAR_CYCLE_TICKS
	for k: String in stock:
		var delta := int(stock[k]) - int(prev_stock.get(k, 0))
		if delta != 0:
			stock[k] = maxi(0, int(stock[k]) + delta * cycles)
	if int(stock.ore) > 500:
		stock.ore = 500
	for id: String in reserves:
		var d_res := int(reserves[id]) - int(prev.reserves.get(id, 0))
		if d_res != 0:
			plots[id].reserve = maxi(0, int(reserves[id]) + d_res * cycles)
	for id: String in tanks:
		var d_tank := int(tanks[id]) - int(prev.tanks.get(id, 0))
		if d_tank != 0:
			plots[id].stored = clampi(int(tanks[id]) + d_tank * cycles, 0, source_capacity(id))
	for id: String in incomes:
		var d_inc := int(incomes[id]) - int(prev.incomes.get(id, 0))
		if d_inc != 0:
			plots[id].income_cycles = int(incomes[id]) + d_inc * cycles
			plots[id].level = mini(3, floori(float(plots[id].income_cycles) / 3.0))
	if grain_retry_tick > tick:
		grain_retry_tick += skipped
	if industry.fuel_retry_tick > tick:
		industry.fuel_retry_tick += skipped
	if industry.mine_retry_tick > tick:
		industry.mine_retry_tick += skipped
	if industry.oil_retry_tick > tick:
		industry.oil_retry_tick += skipped
	for site: String in industry.factory_retry_tick:
		if int(industry.factory_retry_tick[site]) > tick:
			industry.factory_retry_tick[site] += skipped
	tick += skipped
	checkpoints.erase("_cycle_sample")
	return skipped


func skip_repeated_days(remaining: int, checkpoints: Dictionary) -> int:
	if remaining <= SOLAR_CYCLE_TICKS or not grain_trip.is_empty() or not industry.jobs.is_empty():
		return 0
	var fast := extrapolate_solar_cycles(remaining, checkpoints)
	if fast > 0:
		return fast
	for id: String in plots:
		var plot: Dictionary = plots[id]
		if plot.kind in ANIMAL_PENS and herd_ages(plot).size() < herd_capacity(plot):
			return 0
	var state := snapshot(0, true)
	state.erase("tick")
	var cash := int(stock.cash)
	var purchase_threshold := maxi(TYPES["tunnel"][0] + 150, TYPES["workshop"][0] + TYPES["house"][0])
	state.stock.cash = mini(cash, purchase_threshold)
	var incomes := {}
	var field_count := 0
	var tank_count := 0
	for id: String in state.plots:
		var plot: Dictionary = state.plots[id]
		if plot.kind in ANIMAL_PENS and herd_ages(plot).size() < herd_capacity(plot):
			return 0
		if plot.kind == "house" and int(plot.get("level", 0)) == 3 and int(plot.get("income_cycles", 0)) >= 9:
			incomes[id] = int(plot.income_cycles)
			plot.income_cycles = 9
		if plot.kind in CROP_KINDS and plot.owned and not plot.get("paused", false) and active(id) and has_road_access(id):
			field_count += 1
		if plot.kind == "water_tank":
			tank_count += 1
	# Irrigation rotates among eligible fields and currently powered tanks.
	var phases := [tick % SOLAR_CYCLE_TICKS, tick % maxi(1, field_count)]
	for count in range(2, tank_count + 1):
		phases.append(tick % count)
	state.phases = phases
	var deadlines := [grain_retry_tick, industry.fuel_retry_tick, industry.mine_retry_tick, industry.oil_retry_tick]
	var retry_in := []
	for deadline: int in deadlines:
		retry_in.append(maxi(0, deadline - tick))
	state.retry_in = retry_in
	state.factory_retry = {}
	for site: String in industry.factory_retry_tick:
		state.factory_retry[site] = maxi(0, int(industry.factory_retry_tick[site]) - tick)

	var key := state.hash()
	var previous: Dictionary = checkpoints.get(key, {})
	if previous.is_empty() or previous.state != state:
		if checkpoints.size() >= 16:
			checkpoints.erase(checkpoints.keys()[0])
		checkpoints[key] = {"state": state, "tick": tick, "cash": cash, "incomes": incomes}
		return 0
	var period := tick - int(previous.tick)
	var cycles := floori((remaining - 1) / float(period))
	if cycles <= 0:
		return 0
	var skipped := cycles * period
	stock.cash += (cash - int(previous.cash)) * cycles
	for id: String in incomes:
		plots[id].income_cycles += (int(incomes[id]) - int(previous.incomes[id])) * cycles
	if grain_retry_tick > tick:
		grain_retry_tick += skipped
	if industry.fuel_retry_tick > tick:
		industry.fuel_retry_tick += skipped
	if industry.mine_retry_tick > tick:
		industry.mine_retry_tick += skipped
	if industry.oil_retry_tick > tick:
		industry.oil_retry_tick += skipped
	for site: String in industry.factory_retry_tick:
		if int(industry.factory_retry_tick[site]) > tick:
			industry.factory_retry_tick[site] += skipped
	tick += skipped
	return skipped


func simulate(site_ids: Array = []) -> void:
	if site_ids.is_empty():
		site_ids = plots.keys()
	tick += 1
	battery_power_flow.clear()
	if tick % 5 == 0:
		develop_zones(site_ids)
	residents = 0
	var fields: Array[String] = []
	var buildings: Array[String] = []
	var silos: Array[String] = []
	var connected := connected_road_cells()
	for id: String in site_ids:
		var plot: Dictionary = plots[id]
		if plot.kind == "":
			continue
		plot.powered = false
		if plot.kind == "road" or not plot.owned or plot.get("paused", false) or not road_access(id, connected):
			continue
		if plot.work > 0:
			plot.work -= 1
		if active(id):
			buildings.append(id)
			if plot.kind in CROP_KINDS:
				fields.append(id)
			elif plot.kind == "grain_silo":
				silos.append(id)

	distribute_power(buildings, true)

	simulate_irrigation(fields)
	var ready_silos: Array[String] = []
	for id: String in silos:
		if operating(id):
			ready_silos.append(id)
	advance_grain_delivery(ready_silos)

	produce(buildings)
	industry.advance(self, buildings)


func distribute_power(buildings: Array[String], advance_storage: bool) -> void:
	supply = 0
	served = 0
	power_demand = 0
	var revision := [street_revision, power_revision, legacy_starter_road, buildings]
	if power_dispatch_cache.get("revision", []) != revision:
		power_dispatch_cache.revision = revision
		power_dispatch_cache.groups = active_power_groups(buildings)
	var fuel_budget := int(stock.fuel)
	for component: Array in power_dispatch_cache.groups:
		var generators_used := dispatch_power(component, fuel_budget, advance_storage)
		fuel_budget -= generators_used
		if advance_storage and tick % 10 == 0:
			stock.fuel -= generators_used


func start_animal_job(id: String) -> String:
	var pen: Dictionary = plots.get(id, {})
	var recipe: Dictionary = ANIMAL_JOBS.get(pen.get("kind", ""), {})
	if recipe.is_empty() or not operating(id):
		return "جهّز الحظيرة والطريق أولًا."
	if industry.jobs.has("livestock:" + id):
		return "الراعي مشغول بتسليم الحيوان."
	if herd_ages(pen).count(ANIMAL_GROWTH_TICKS) == 0:
		return "تحتاج حيوان بالغ قبل بدء الإنتاج."
	if pen.has("pen_pieces") and pen_boundary(pen).is_empty():
		return "كمّل السياج بسياج مغلق وبوابة ومأوى."
	if int(pen.get("animal_work", 0)) > 0:
		return "الراعي مشغول بهالعمل."
	pen.animal_work = recipe.seconds
	pen.animal_work_tick = tick
	pen.erase("animal_job_done")
	return "الراعي بدأ العمل."


static func herd_ages(pen: Dictionary) -> Array:
	return pen.get("herd_ages", [ANIMAL_GROWTH_TICKS, ANIMAL_GROWTH_TICKS])


static func herd_capacity(pen: Dictionary) -> int:
	if not pen.has("pen_pieces"):
		return HERD_LIMIT
	if not pen.has("herd_capacity"):
		pen.herd_capacity = pen_slots(pen).size()
	return int(pen.herd_capacity)


static func pen_slots(pen: Dictionary) -> Array[Vector3]:
	var slots: Array[Vector3] = []
	var boundary := pen_boundary(pen)
	if boundary.is_empty():
		return slots
	var spacing: float = PEN_ROOM.get(pen.kind, 1.5)
	var clearance := .29 if pen.kind == "chicken_pen" else .65
	var bounds := Rect2(boundary[0], Vector2.ZERO)
	for point: Vector2 in boundary:
		bounds = bounds.expand(point)
	for z in range(ceili(bounds.position.y * 2), floori(bounds.end.y * 2) + 1):
		for x in range(ceili(bounds.position.x * 2), floori(bounds.end.x * 2) + 1):
			var point := Vector2(x, z) * .5
			if not Geometry2D.is_point_in_polygon(point, boundary):
				continue
			var clear := true
			for piece: Array in pen.pen_pieces:
				var a := Vector2(piece[1], piece[2])
				var b := Vector2(piece[3], piece[4])
				if (piece[0] == "shelter" and point.distance_to(a) < 1.2) or (
						a != b and point.distance_to(Geometry2D.get_closest_point_to_segment(point, a, b)) < clearance):
					clear = false
					break
			if not clear:
				continue
			for slot: Vector3 in slots:
				if point.distance_squared_to(Vector2(slot.x, slot.z)) < spacing * spacing:
					clear = false
					break
			if clear:
				slots.append(Vector3(point.x, .08, point.y))
	return slots


static func pen_boundary(pen: Dictionary) -> PackedVector2Array:
	var links := {}
	var gate_count := 0
	var shelters := PackedVector2Array()
	for piece: Array in pen.get("pen_pieces", []):
		var start := Vector2(piece[1], piece[2])
		if piece[0] == "shelter":
			shelters.append(start)
			continue
		var end := Vector2(piece[3], piece[4])
		links.get_or_add(start, []).append(end)
		links.get_or_add(end, []).append(start)
		gate_count += int(piece[0] == "gate")
	if links.size() < 3 or gate_count == 0 or shelters.is_empty():
		return PackedVector2Array()
	for neighbors: Array in links.values():
		if neighbors.size() != 2 or neighbors[0] == neighbors[1]:
			return PackedVector2Array()
	var first: Vector2 = links.keys()[0]
	var point := first
	var previous := Vector2.INF
	var boundary := PackedVector2Array()
	for i in links.size():
		boundary.append(point)
		var neighbors: Array = links[point]
		var next: Vector2 = neighbors[1] if neighbors[0] == previous else neighbors[0]
		previous = point
		point = next
		if point == first and i != links.size() - 1:
			return PackedVector2Array()
	if point != first or Geometry2D.triangulate_polygon(boundary).is_empty():
		return PackedVector2Array()
	for shelter: Vector2 in shelters:
		if not Geometry2D.is_point_in_polygon(shelter, boundary):
			return PackedVector2Array()
	return boundary



func edit_pen_piece(id: String, tool: String, start: Vector2, end: Vector2) -> String:
	var pen: Dictionary = plots[id]
	var pieces: Array = pen.get("pen_pieces", []).duplicate()
	if tool == "erase":
		var nearest := -1
		var distance := .55
		for i in pieces.size():
			var piece: Array = pieces[i]
			var a := Vector2(piece[1], piece[2])
			var b := Vector2(piece[3], piece[4])
			var target := a if a == b else Geometry2D.get_closest_point_to_segment(start, a, b)
			if target.distance_to(start) < distance:
				nearest = i
				distance = target.distance_to(start)
		if nearest < 0:
			return "ماكو قطعة قريبة حتى تنشال."
		pieces.remove_at(nearest)
	else:
		if pieces.size() >= 32:
			return "وصلت حد القطع بهالحظيرة."
		var item := [tool, start.x, start.y, end.x, end.y]
		if item in pieces or [tool, end.x, end.y, start.x, start.y] in pieces:
			return "هاي القطعة موجودة."
		pieces.append(item)
	var previous: Array = pen.get("pen_pieces", [])
	var had_layout := pen.has("pen_pieces")
	pen.pen_pieces = pieces
	pen.erase("herd_capacity")
	if not pen_boundary(pen).is_empty() and herd_capacity(pen) < herd_ages(pen).size():
		if had_layout:
			pen.pen_pieces = previous
		else:
			pen.erase("pen_pieces")
		pen.erase("herd_capacity")
		return "المساحة ما تكفي للحيوانات الموجودة. وسّع السياج."
	return "تعدّل تصميم الحظيرة."


func advance_herd(pen: Dictionary) -> void:
	if not pen.has("herd_ages"):
		pen.herd_ages = herd_ages(pen)
		pen.next_birth = tick + ANIMAL_GROWTH_TICKS
	var ages: Array = pen.herd_ages
	if ages.size() < herd_capacity(pen) and tick >= int(pen.get("next_birth", tick + 1)) \
			and ages.count(ANIMAL_GROWTH_TICKS) >= 2:
		ages.append(0)
		pen.next_birth = tick + (90 if pen.kind == "chicken_pen" else ANIMAL_GROWTH_TICKS)
	for i in ages.size():
		if int(ages[i]) < ANIMAL_GROWTH_TICKS:
			ages[i] = int(ages[i]) + 1


func advance_animal_job(pen: Dictionary) -> void:
	var left := int(pen.get("animal_work", 0))
	if left <= 0:
		return
	pen.animal_work = left - 1
	pen.animal_work_tick = tick
	if left == 1:
		var recipe: Dictionary = ANIMAL_JOBS[pen.kind]
		var product: String = recipe.product
		if not product.is_empty():
			stock[product] += int(recipe.amount)
		pen.animal_job_done = true


func produce(buildings: Array[String]) -> void:
	if extraction.leased("mine") and extraction_problem("mine") == "":
		extraction.mine_step()
	if extraction.leased("oil") and extraction_problem("oil") == "":
		if tick % 3 == 0:
			extraction.oil_step()
		extraction.oil_haul_step()
	var food_service := false
	var services := 0
	for id: String in buildings:
		var p: Dictionary = plots[id]
		if p.kind in ANIMAL_JOBS:
			if not p.has("pen_pieces") or not pen_boundary(p).is_empty():
				advance_herd(p)
				advance_animal_job(p)
			continue
		if not p.powered and int(TYPES.get(p.kind, [0, 0])[1]) > 0:
			continue
		if p.kind == "house":
			var level := int(p.get("level", 0))
			residents += 4 + level * 2
			if tick % 12 == 0:
				stock.cash += 13 + level * 7
				p.income_cycles = int(p.get("income_cycles", 0)) + 1
				p.level = mini(3, floori(int(p.income_cycles) / 3.0))
			continue
		if p.kind == "apartments":
			residents += 12
			continue
		if p.get("automatic", false):
			if p.kind == "market":
				food_service = food_service or stock.crop > 0
				if tick % 15 == 0:
					var shipment := mini(4, stock.goods)
					stock.goods -= shipment
					stock.cash += shipment * 7
				continue
		match p.kind:
			"pumpjack":
				var volume := mini(1 + int(p.get("level", 0)), int(p.reserve))
				for edge: Array in pipes.values():
					if volume <= 0:
						break
					if edge[0] != id or plots[edge[1]].kind != "tank" or not operating(edge[1]):
						continue
					var delivered := store_tank_oil(edge[1], volume)
					volume -= delivered
					p.reserve -= delivered
			"refinery":
				refine_crude(id)
			"drill":
				if tick % 3 == 0 and p.reserve > 0 and stock.ore < 500:
					stock.ore += 1
					p.reserve -= 1
			"market":
				food_service = food_service or stock.crop > 0
			"school", "hospital":
				services += 1
	if tick % 30 == 0 and residents > 0:
		if food_service:
			consume_crops(1)
		stock.cash += residents * (3 if food_service else 1) + mini(services, residents) * 3


func crude_pipe_in_reach(a: String, b: String) -> bool:
	var start := street_center(SITES[int(a)])
	var end := street_center(SITES[int(b)])
	var a_offset := placement_offset_for(plots[a])
	var b_offset := placement_offset_for(plots[b])
	if a_offset.is_finite():
		start += Vector3(a_offset.x, 0, a_offset.y)
	if b_offset.is_finite():
		end += Vector3(b_offset.x, 0, b_offset.y)
	return start.distance_squared_to(end) <= Industry.CRUDE_PIPE_REACH * Industry.CRUDE_PIPE_REACH + 0.01


func oil_tank_amount(id: String) -> int:
	var plot: Dictionary = plots.get(id, {})
	return int(plot.get("crude", 0)) if plot.get("kind", "") == "tank" else 0


func oil_tank_room(id: String) -> int:
	return Industry.OIL_TANK_CAPACITY - oil_tank_amount(id)


func store_tank_oil(id: String, litres: int) -> int:
	if plots[id].kind != "tank" or not active(id):
		return 0
	var stored := clampi(litres, 0, oil_tank_room(id))
	plots[id].crude = oil_tank_amount(id) + stored
	stock.oil += stored
	return stored


func take_tank_oil(id: String, litres: int) -> int:
	var amount := clampi(litres, 0, oil_tank_amount(id))
	if amount > 0:
		plots[id].crude = oil_tank_amount(id) - amount
		stock.oil -= amount
	return amount


func seed_crude(litres: int) -> void:
	for id: String in plots:
		if litres <= 0:
			return
		if plots[id].kind == "tank":
			litres -= store_tank_oil(id, litres)
	recovered_crude += litres
	stock.oil += litres


func oil_tank_feeds_refinery(id: String) -> bool:
	for edge: Array in pipes.values():
		if edge[0] == id and plots.get(edge[1], {}).get("kind", "") == "refinery" and crude_pipe_in_reach(id, edge[1]) and has_road_access(edge[1]):
			return true
	return false


func factory_oil_source(id: String, litres := 0) -> String:
	var source := ""
	var largest := -1
	for edge: Array in pipes.values():
		if edge[1] != id or plots.get(edge[0], {}).get("kind", "") != "tank" or not operating(edge[0]):
			continue
		if plots[id].kind == "refinery" and not crude_pipe_in_reach(edge[0], id):
			continue
		var amount := oil_tank_amount(edge[0])
		if amount >= litres and amount > largest:
			source = edge[0]
			largest = amount
	return source


func factory_oil_amount(id: String) -> int:
	return oil_tank_amount(factory_oil_source(id))


func refinery_inlet(id: String) -> String:
	for edge: Array in pipes.values():
		if edge[1] == id and plots.get(edge[0], {}).get("kind", "") == "tank" and crude_pipe_in_reach(edge[0], id):
			return edge[0]
	return ""


func refinery_product_amount(id: String, kind: String) -> int:
	return int(plots.get(id, {}).get("petroleum", {}).get(kind, 0))


func refinery_products(id: String) -> Dictionary:
	if not plots[id].has("petroleum"):
		plots[id].petroleum = {}
	return plots[id].petroleum


func refine_crude(id: String) -> void:
	var inventory := refinery_products(id)
	var diesel_reserve := mini(refinery_product_amount(id, "diesel"), maxi(0, Industry.CITY_DIESEL_RESERVE - int(stock.fuel)))
	if diesel_reserve > 0:
		inventory.diesel -= diesel_reserve
		stock.fuel += diesel_reserve
	if tick % Industry.REFINERY_BATCH_SECONDS != 0:
		return
	if not Industry.PETROLEUM_PRODUCTS.keys().any(func(kind: String) -> bool: return refinery_product_amount(id, kind) < Industry.PETROLEUM_CAPACITY):
		return
	var source := factory_oil_source(id, Industry.CRUDE_BATCH_SIZE)
	if source.is_empty():
		return
	take_tank_oil(source, Industry.CRUDE_BATCH_SIZE)
	for kind: String in Industry.PETROLEUM_YIELD:
		var current := refinery_product_amount(id, kind)
		var produced: int = Industry.PETROLEUM_YIELD[kind]
		var stored := mini(produced, Industry.PETROLEUM_CAPACITY - current)
		inventory[kind] = current + stored
		stock.cash += (produced - stored) * int(Industry.PETROLEUM_SALE[kind])


func sell_petroleum_product(id: String, kind: String) -> String:
	var units := refinery_product_amount(id, kind)
	if units <= 0 or not Industry.PETROLEUM_SALE.has(kind):
		return "ماكو مخزون من هذا المنتج للبيع."
	var amount: int = units * Industry.PETROLEUM_SALE[kind]
	refinery_products(id)[kind] = 0
	stock.cash += amount
	return "بعت %d من %s مقابل $%d." % [units, Industry.PETROLEUM_PRODUCTS[kind], amount]


func refinery_status(id: String) -> Array[String]:
	var tank := factory_oil_source(id)
	if tank.is_empty():
		tank = refinery_inlet(id)
		if tank.is_empty():
			return ["وصّل خزان خام قريب بالمصفاة بأنبوب نفط."]
		var state := "ينتظر الكهرباء."
		if not active(tank):
			state = "قيد البناء."
		elif plots[tank].get("paused", false):
			state = "متوقف."
		elif not has_road_access(tank):
			state = "ينتظر طريقًا واصلًا."
		return ["خزان الخام متصل بالأنبوب · %s" % state]
	var amount := oil_tank_amount(tank)
	if amount < Industry.CRUDE_BATCH_SIZE:
		return ["الخام بالأنبوب: %d لتر · الدفعة تحتاج %d لتر" % [amount, Industry.CRUDE_BATCH_SIZE]]
	return ["الخام بالأنبوب: %d لتر · دفعة كل %d ثوانٍ" % [amount, Industry.REFINERY_BATCH_SECONDS]]


func fuel_station_stock(id: String) -> int:
	var plot: Dictionary = plots.get(id, {})
	return int(plot.get("station_gasoline", 0)) if plot.get("kind", "") == "fuel_station" else 0


func take_station_gasoline(id: String, litres: int) -> int:
	if litres <= 0 or plots.get(id, {}).get("kind", "") != "fuel_station" or not operating(id):
		return 0
	var amount := mini(litres, fuel_station_stock(id))
	if amount > 0:
		plots[id].station_gasoline = fuel_station_stock(id) - amount
	return amount


func fuel_station_status(id: String) -> Array[String]:
	var lines: Array[String] = ["مخزون البنزين: %d / %d لتر" % [fuel_station_stock(id), Industry.FUEL_STATION_CAPACITY]]
	for job: Dictionary in industry.jobs.values():
		if job.kind == "fuel" and job.to == id:
			lines.append("المصفاة تجهّز الصهريج." if job.phase == "loading" else "صهريج المصفاة بالطريق.")
			return lines
	if fuel_station_stock(id) < Industry.FUEL_STATION_REORDER:
		lines.append("تنتظر شحنة بنزين من مصفاة متصلة بالطريق.")
	return lines


func set_factory_recipe(id: String, recipe: String) -> String:
	if not plots.has(id) or plots[id].kind != "workshop" or not active(id):
		return "كمّل بناء المعمل أولًا."
	if recipe != "" and not Industry.RECIPES.has(recipe):
		return "اختَر وصفة صالحة."
	var plot: Dictionary = plots[id]
	if plot.get("recipe", "") != recipe:
		plot.recipe = recipe
		plot.production = 0
		industry.factory_retry_tick.erase(id)
	return "أوقف التصنيع." if recipe == "" else "اختير إنتاج %s." % Industry.RECIPES[recipe].name


func sell_product(kind: String) -> String:
	if not Industry.RECIPES.has(kind):
		return "اختَر منتجًا."
	var amount := industry.product_amount(self, kind)
	if amount < 1:
		return "هذا المنتج غير متوفر."
	industry.add_product(self, kind, -1)
	var revenue := int(Industry.RECIPES[kind].sale)
	stock.cash += revenue
	return "تم البيع مقابل %d دولارًا." % revenue


# During offline replay, only construction can change completion or network membership.
func dispatch_power(component: Array, fuel_budget: int, advance_storage := true) -> int:
	var renewable_supply := 0
	var battery_supply := 0
	var generator_supply := 0
	var batteries: Array[String] = []
	var generator_limits: Array[int] = []
	for id: String in component:
		var plot: Dictionary = plots[id]
		if plot.get("paused", false):
			continue
		match plot.kind:
			"solar", "wind_turbine": renewable_supply += source_capacity(id)
			"battery":
				batteries.append(id)
				battery_supply += source_capacity(id)
			"hub", "diesel_generator":
				if fuel_budget > 0:
					generator_limits.append(source_capacity(id))
	if generator_limits.size() > 1:
		generator_limits.sort()
		generator_limits.reverse()
	var available_generators := mini(fuel_budget, generator_limits.size())
	for index in range(available_generators):
		generator_supply += generator_limits[index]
	var capacity := renewable_supply + battery_supply + generator_supply
	supply += capacity
	var requested := 0
	var load := 0
	for id: String in component:
		var plot: Dictionary = plots[id]
		if plot.get("paused", false):
			continue
		var demand := int(TYPES.get(plot.kind, [0, 0])[1])
		requested += demand
		if demand <= capacity:
			plot.powered = true
			capacity -= demand
			load += demand
	served += load
	power_demand += requested

	# Renewables come first. Their surplus is stored, and diesel starts only after stored energy is used.
	var renewable_balance := renewable_supply - load
	var generator_load := maxi(0, -renewable_balance - battery_supply)
	for id: String in batteries:
		if renewable_balance == 0:
			break
		var level := battery_level(id)
		var change := clampi(renewable_balance, -mini(BATTERY_RATE, level), mini(BATTERY_RATE, BATTERY_CAPACITY - level))
		if advance_storage:
			plots[id].stored_energy = level + change
		if change != 0:
			battery_power_flow[id] = change # One simulation tick is one second.
		renewable_balance -= change
	var generators_used := 0
	for index in range(available_generators):
		if generator_load <= 0:
			break
		generator_load -= generator_limits[index]
		generators_used += 1
	return generators_used


func power_connections() -> Dictionary:
	var revision := [street_revision, power_revision, legacy_starter_road]
	if revision == connectivity_key:
		return power_connectivity
	var neighbors := {}
	var layout := power_layout()
	for key: String in layout.routes:
		var edge: Array = grid[key]
		var path: Array = layout.routes[key]
		for index in range(1, path.size()):
			add_power_neighbors(neighbors, pole_key(path[index - 1]), pole_key(path[index]))
		add_power_neighbors(neighbors, edge[0], pole_key(path[0]))
		add_power_neighbors(neighbors, edge[1], pole_key(path[-1]))
	for id: String in layout.taps:
		add_power_neighbors(neighbors, id, pole_key(layout.taps[id]))
	connectivity_key = revision
	power_connectivity = neighbors
	return power_connectivity


static func pole_key(cell: Vector2i) -> String:
	return "pole:%d:%d" % [cell.x, cell.y]


func active_power_groups(buildings: Array[String]) -> Array:
	var groups: Array = []
	var neighbors := power_connections()
	var seen := {}
	for start: String in buildings:
		if seen.has(start):
			continue
		var component: Array[String] = []
		var pending: Array[String] = [start]
		seen[start] = true
		var index := 0
		while index < pending.size():
			var current := pending[index]
			if plots.has(current) and active(current) and not plots[current].get("paused", false):
				component.append(current)
			for next: String in neighbors.get(current, {}):
				if not seen.has(next):
					seen[next] = true
					pending.append(next)
			index += 1
		component.sort()
		groups.append(component)
	return groups


func add_power_neighbors(neighbors: Dictionary, a: String, b: String) -> void:
	if not neighbors.has(a):
		neighbors[a] = {}
	if not neighbors.has(b):
		neighbors[b] = {}
	neighbors[a][b] = true
	neighbors[b][a] = true


func simulate_irrigation(fields: Array[String]) -> void:
	irrigation_flow.clear()
	var tank_destinations := {}
	var field_suppliers := {}
	for edge: Array in irrigation_pipes.values():
		var source: String = edge[0]
		var target: String = edge[1]
		if plots[source].kind == "water_tank":
			field_suppliers[target] = source
			continue
		if operating(source) and operating(target):
			if not tank_destinations.has(source):
				tank_destinations[source] = []
			tank_destinations[source].append(target)

	for source: String in tank_destinations:
		var tanks: Array = tank_destinations[source]
		var remaining := INTAKE_THROUGHPUT
		for index in range(tanks.size()):
			var tank: String = tanks[posmod(index + tick, tanks.size())]
			var stored := water_tank_level(tank)
			var transferred := mini(remaining, WATER_TANK_CAPACITY - stored)
			if transferred > 0:
				plots[tank].stored_water = stored + transferred
				remaining -= transferred
				irrigation_flow[source + ":" + tank] = [source, tank]
			if remaining == 0:
				break

	for index in range(fields.size()):
		var id := fields[posmod(index + tick, fields.size())]
		var field: Dictionary = plots[id]
		if standing_grain.has(id):
			continue
		var automatic: bool = field.get("automatic", false)
		var growth := int(field.get("growth", 0))
		if growth >= 60:
			if not automatic:
				if growth >= 75:
					harvest(id)
				else:
					field.growth = growth + 1
			continue
		if not field.get("planted", not automatic):
			continue
		if is_seeding(field):
			field.seed_bed_seconds = int(field.seed_bed_seconds) + 1
			continue
		var tank: String = field_suppliers.get(id, "")
		if tank != "" and operating(tank) and water_tank_level(tank) > 0:
			plots[tank].stored_water = water_tank_level(tank) - 1
			irrigation_flow[tank + ":" + id] = [tank, id]
		elif tank == "" and stock.water > 0:
			# Previously saved water is finite, and new pumps only fill physical tanks.
			stock.water -= 1
		else:
			continue
		var step := 2 if automatic else 1
		if field.get("irrigation", false):
			step *= 2
		field.growth = mini(60, growth + step)


func harvest(id: String) -> String:
	var p: Dictionary = plots[id]
	if waiting_grain.has(id):
		return "الحقل بانتظار الشاحنة."
	if p.kind not in CROP_KINDS or not active(id) or p.get("paused", false) or int(p.get("growth", 0)) < 60:
		return "المحصول بعده ما نضج."
	if not operating(id):
		return service_problem(id)
	var fuel := 0 if p.get("automatic", false) else 1
	var fertilizer := int(stock.fertilizer > 0)
	if stock.fuel < fuel:
		return "الجرار يحتاج وقودًا."
	var yield_amount := int(CROP_YIELDS[p.kind]) + fertilizer * 8
	if stock.crop + undelivered_grain() + yield_amount > GRAIN_STORAGE_LIMIT:
		return "مخزن المحاصيل ممتلئ."
	stock.fuel -= fuel
	stock.fertilizer -= fertilizer
	standing_grain[id] = {"kind": p.kind, "fuel": fuel, "fertilizer": fertilizer, "total": yield_amount, "loaded_beds": 0}
	waiting_grain[id] = yield_amount
	grain_retry_tick = tick
	return "انطلب حصاد الحقل."


func collect_field_grain(id: String, completed_beds := FARM_BED_COUNT) -> void:
	var amount := int(waiting_grain.get(id, 0))
	if amount <= 0:
		return
	var plot: Dictionary = plots[id]
	var kind: String = plot.kind if plot.kind in CROP_KINDS else "grain"
	if standing_grain.has(id):
		var order: Dictionary = standing_grain[id]
		kind = order.kind
		if completed_beds <= int(order.loaded_beds):
			return
		if completed_beds < FARM_BED_COUNT:
			var total := int(order.total)
			var remaining := total - floori(total * float(completed_beds) / FARM_BED_COUNT)
			amount -= remaining
			waiting_grain[id] = remaining
			order.loaded_beds = completed_beds
		else:
			plot.growth = 0
			plot.erase("seed_bed_seconds")
			plot.planted = false
			standing_grain.erase(id)
	if completed_beds == FARM_BED_COUNT:
		waiting_grain.erase(id)
	grain_cargo += amount
	grain_manifest[kind] = int(grain_manifest.get(kind, 0)) + amount


func undelivered_grain() -> int:
	var total := grain_cargo
	for amount: int in waiting_grain.values():
		total += amount
	return total


func grain_access(id: String, streets: Dictionary) -> Array[Vector2i]:
	var cell: Vector2i = SITES[int(id)]
	var candidates: Array[Vector2i] = [cell, Vector2i(cell.x, LEGACY_ROAD_ROW)]
	for direction: Vector2i in CARDINAL:
		candidates.append(cell + direction)
	if not starter_frontage(cell):
		candidates.erase(Vector2i(cell.x, LEGACY_ROAD_ROW))
	var result: Array[Vector2i] = []
	for candidate in candidates:
		if streets.has(candidate):
			result.append(candidate)
	return result


func grain_route(from: String, to: String, streets: Dictionary) -> Array[Vector2i]:
	var starts := grain_access(from, streets)
	var ends := grain_access(to, streets)
	if from == grain_stop and grain_road_stop in starts:
		starts = [grain_road_stop]
	if starts.is_empty() or ends.is_empty():
		return []
	var visited: Dictionary = {}
	var pending: Array[Vector2i] = starts.duplicate()
	for start in starts:
		visited[start] = start
	var cursor := 0
	while cursor < pending.size():
		var cell := pending[cursor]
		cursor += 1
		if cell in ends:
			var route: Array[Vector2i] = [cell]
			while visited[cell] != cell:
				cell = visited[cell]
				route.push_front(cell)
			return route
		for neighbor: Vector2i in streets[cell]:
			if not visited.has(neighbor):
				visited[neighbor] = cell
				pending.append(neighbor)
	return []


func grain_arrival_tick() -> int:
	return int(grain_trip.depart) + int(grain_trip.travel) + int(grain_trip.get("traffic_wait", 0))


func delay_grain_arrival() -> void:
	grain_trip.traffic_wait = int(grain_trip.get("traffic_wait", 0)) + 1
	grain_trip.finish = int(grain_trip.finish) + 1


func advance_grain_delivery(silos: Array[String]) -> void:
	if (waiting_grain.is_empty() and grain_cargo == 0 and grain_trip.is_empty()) or silos.is_empty():
		if silos.is_empty():
			grain_trip.clear()
		return
	if grain_street_revision != street_revision:
		connected_road_cells()
		grain_streets = supply_streets
		grain_street_revision = street_revision
	if not grain_trip.is_empty():
		var cells: Array[Vector2i] = grain_trip.cells
		var target: String = grain_trip.to
		var traversable := grain_silo in silos and plots.has(target) and operating(target)
		for index in range(cells.size()):
			var cell := cells[index]
			if not grain_streets.has(cell) or (index > 0 and cells[index - 1] not in grain_streets[cell]):
				traversable = false
				break
		if traversable:
			if grain_trip.has("bed_start"):
				var arrival := grain_arrival_tick()
				if tick >= arrival:
					var loaded := int(grain_trip.bed_start) + floori((tick - arrival) / float(HARVEST_BED_SECONDS))
					collect_field_grain(target, mini(loaded, FARM_BED_COUNT))
			if tick < int(grain_trip.finish):
				return
			grain_stop = grain_trip.to
			grain_road_stop = cells[-1]
			if grain_stop == grain_silo:
				stock.crop += grain_cargo
				for kind: String in CROP_KINDS:
					stock["crop_" + kind] = crop_amount(kind) + int(grain_manifest.get(kind, 0))
				stock.crop_residue += grain_cargo / 3
				grain_cargo = 0
				grain_manifest.clear()
			else:
				collect_field_grain(grain_stop)
		grain_trip.clear()
	if tick < grain_retry_tick or (waiting_grain.is_empty() and grain_cargo == 0):
		return
	if grain_cargo == 0 and grain_stop not in silos:
		grain_stop = ""
		grain_road_stop = NO_ROAD
	if grain_stop == "":
		for silo in silos:
			if next_grain_field(silo, silo):
				return
	elif grain_silo not in silos:
		for silo in silos:
			var route := grain_route(grain_stop, silo, grain_streets)
			if not route.is_empty():
				start_grain_trip(grain_stop, silo, silo, route)
				return
	else:
		if next_grain_field(grain_stop, grain_silo):
			return
		if grain_cargo > 0:
			for silo in silos:
				var route := grain_route(grain_stop, silo, grain_streets)
				if not route.is_empty():
					start_grain_trip(grain_stop, silo, silo, route)
					return
		elif grain_stop in silos:
			for silo in silos:
				if silo != grain_stop and next_grain_field(silo, silo):
					return
	grain_retry_tick = tick + 5


func next_grain_field(from: String, silo: String) -> bool:
	var target := ""
	var shortest: Array[Vector2i] = []
	for id: String in waiting_grain:
		if not operating(id):
			continue
		var route := grain_route(from, id, grain_streets)
		if not route.is_empty() and (shortest.is_empty() or route.size() < shortest.size()):
			shortest = route
			target = id
	if target == "":
		return false
	start_grain_trip(from, target, silo, shortest)
	return true


func start_grain_trip(from: String, to: String, silo: String, cells: Array[Vector2i]) -> void:
	var distance := 5.0
	for index in range(1, cells.size()):
		var a := cells[index - 1]
		var b := cells[index]
		distance += 3.5 if LEGACY_ROAD_ROW in [a.y, b.y] and a.y != b.y else a.distance_to(b) * 7.0
	var travel := ceili(distance / GRAIN_TRUCK_SPEED)
	grain_stop = from
	grain_road_stop = cells[0]
	grain_silo = silo
	grain_trip = {"from": from, "to": to, "cells": cells, "depart": tick, "travel": travel, "finish": tick + travel + 2}
	schedule_field_pickup(grain_trip, int(standing_grain.get(to, {}).get("loaded_beds", 0)))


func schedule_field_pickup(trip: Dictionary, first_bed: int) -> void:
	if not standing_grain.has(trip.to):
		return
	trip.bed_start = first_bed
	trip.finish = int(trip.depart) + int(trip.travel) + (FARM_BED_COUNT - first_bed) * HARVEST_BED_SECONDS


func upgrade_irrigation(id: String) -> String:
	var p: Dictionary = plots[id]
	if p.kind not in CROP_KINDS or not active(id):
		return "اختَر حقل مكتمل."
	if p.get("irrigation", false):
		return "الري مطوّر في هذا الحقل."
	if not pay(90):
		return "الرصيد غير كافٍ."
	p.irrigation = true
	return "تم تطوير الري بـ٩٠ دولارًا. الحقل يستهلك نصف الماء."


func upgrade(id: String) -> String:
	var p: Dictionary = plots[id]
	if p.kind != "pumpjack" or not active(id):
		return "اختَر مضخة نفط مكتملة."
	var level := int(p.get("level", 0))
	if level >= 2:
		return "وصلت المضخة لأقصى ترقية."
	if not pay(150 * (level + 1)):
		return "الرصيد غير كافٍ."
	p.level = level + 1
	return "المضخة تنتج الآن %d لتر/ثانية." % (2 + level)


func crop_amount(kind: String) -> int:
	return int(stock.get("crop_" + kind, 0))


func unclassified_crops() -> int:
	var amount := int(stock.crop)
	for kind: String in CROP_KINDS:
		amount -= crop_amount(kind)
	return maxi(0, amount)


func consume_crops(amount: int) -> void:
	var remaining := maxi(0, amount - unclassified_crops())
	for kind: String in CROP_KINDS:
		if remaining == 0:
			break
		var available := crop_amount(kind)
		var consumed := mini(available, remaining)
		stock["crop_" + kind] = available - consumed
		remaining -= consumed
	stock.crop -= amount


func sell(kind: String) -> String:
	var rates := {"oil": 2, "fuel": 4, "ore": 3, "crop": 3, "goods": 6}
	var reserve := 15 if kind == "fuel" else 0
	var units := maxi(0, int(stock[kind]) - reserve)
	if units == 0:
		return "ماكو فائض للبيع."
	var revenue: int = units * int(rates[kind])
	if kind == "oil":
		for id: String in plots:
			take_tank_oil(id, oil_tank_amount(id))
		stock.oil -= recovered_crude
		recovered_crude = 0
	elif kind == "crop":
		consume_crops(units)
	else:
		stock[kind] -= units
	stock.cash += revenue
	return "تم بيع %d وحدة مقابل %d دولارًا." % [units, revenue]


func market_trade(id: String, kind: String) -> String:
	var p: Dictionary = plots[id]
	if p.kind != "market" or not operating(id):
		return "كمّل السوق ووصّله بالطريق والكهرباء حتى تبدأ التجارة."
	if kind == "fuel":
		if not pay(34):
			return "الرصيد غير كافٍ."
		stock.fuel += 20
		return "وصلت شحنة ٢٠ لتر وقود للسوق."
	var rates := {"crop": 4, "ore": 4}
	var units := mini(30, int(stock[kind]))
	if units == 0:
		return "ماكو بضاعة للبيع."
	var revenue := units * int(rates[kind])
	if kind == "crop":
		consume_crops(units)
	else:
		stock[kind] -= units
	stock.cash += revenue
	return "بعت %d وحدة في السوق مقابل %d دولارًا." % [units, revenue]


func snapshot(checkpoint: int, copy_for_autosave := false) -> Dictionary:
	var trip := grain_trip.duplicate()
	if not trip.is_empty():
		var positions: Array = []
		for cell: Vector2i in grain_trip.cells:
			positions.append([cell.x, cell.y])
		trip.cells = positions
	var saved_plots: Dictionary = plots
	if copy_for_autosave:
		# Empty default plots are rebuilt from the map when loading. Keep edited and owned land.
		saved_plots = {}
		for id: String in plots:
			var plot: Dictionary = plots[id]
			if plot.kind != "" or plot.owned or plot.get("zone", "") != "" or plot.get("survey", false) or plot.get("hold", false):
				saved_plots[id] = plot
	var data := {"utc": checkpoint, "tick": tick, "plots": saved_plots, "grid": grid,
		"power_taps": power_taps, "power_tap_cells": power_tap_cells,
		"pipes": pipes, "irrigation_pipes": irrigation_pipes, "irrigation_junctions": irrigation_junctions,
		"stock": stock, "legacy_starter_road": legacy_starter_road, "extraction": extraction.save_data(), "industry": industry.save_data(),
		"recovered_crude": recovered_crude, "car_fuel": car_fuel,
		"grain": {"waiting": waiting_grain, "standing": standing_grain, "cargo": grain_cargo, "manifest": grain_manifest, "silo": grain_silo,
			"stop": grain_stop, "road": [grain_road_stop.x, grain_road_stop.y], "trip": trip}}
	return data.duplicate(true) if copy_for_autosave else data


func restore(data: Dictionary) -> void:
	tick = int(data.get("tick", 0))
	battery_power_flow.clear()
	road_access_cache.clear()
	var migrating_roads := not data.has("legacy_starter_road")
	legacy_starter_road = bool(data.get("legacy_starter_road", false))
	# Defaults reserve new sites after the older save's buildings and zones are merged.
	for id: String in [extraction.mine_site, extraction.oil_site]:
		if plots.has(id) and is_extraction_site(id):
			plots[id].kind = ""
	if not data.has("extraction"):
		extraction = Extraction.new()
	else:
		extraction.restore(data.extraction)
	restore_grain(data.get("grain", {}))
	for key in stock:
		stock[key] = int(data.stock.get(key, stock[key]))
	for kind: String in CROP_KINDS:
		var key := "crop_" + kind
		stock[key] = maxi(0, int(data.stock.get(key, 0)))
	if not data.stock.has("crop_residue"):
		stock.crop_residue = int(stock.crop) / 3
	for key in plots:
		if data.plots.has(key):
			plots[key].merge(data.plots[key], true)
			if plots[key].kind == "pug_pen":
				plots[key].kind = ""
				plots[key].work = 0
			if placement_offset_for(plots[key]) == Vector2.INF:
				plots[key].erase("placement_offset")
			if migrating_roads and (plots[key].kind not in ["", "hub", "mine_site", "oilfield_site"] or plots[key].get("zone", "") != ""):
				legacy_starter_road = true
			for field in ["work", "reserve", "growth", "stored_water"]:
				if plots[key].has(field):
					plots[key][field] = int(plots[key][field])
			if plots[key].kind in ANIMAL_PENS and plots[key].get("herd_ages") is Array:
				var ages: Array = plots[key].herd_ages
				for index in ages.size():
					ages[index] = clampi(int(ages[index]), 0, ANIMAL_GROWTH_TICKS)
			if plots[key].kind == "water_tank":
				plots[key].stored_water = clampi(water_tank_level(key), 0, WATER_TANK_CAPACITY)
			if plots[key].kind == "battery":
				plots[key].stored_energy = clampi(battery_level(key), 0, BATTERY_CAPACITY)
			if plots[key].kind == "fuel_station":
				plots[key].station_gasoline = clampi(fuel_station_stock(key), 0, Industry.FUEL_STATION_CAPACITY)
			if plots[key].kind == "refinery":
				var inventory := refinery_products(key)
				for kind: String in Industry.PETROLEUM_PRODUCTS:
					inventory[kind] = clampi(refinery_product_amount(key, kind), 0, Industry.PETROLEUM_CAPACITY)
	var saved_car_fuel: Dictionary = data.get("car_fuel", {})
	car_fuel = {}
	for id: String in saved_car_fuel:
		if plots.get(id, {}).get("kind", "") in ["house", "apartments"]:
			car_fuel[id] = maxf(0.0, float(saved_car_fuel[id]))
	var legacy_crude := maxi(0, int(stock.oil))
	if data.has("recovered_crude"):
		recovered_crude = maxi(0, int(data.recovered_crude))
		stock.oil = recovered_crude
		for id: String in plots:
			if plots[id].kind != "tank":
				continue
			plots[id].crude = clampi(oil_tank_amount(id), 0, Industry.OIL_TANK_CAPACITY)
			stock.oil += oil_tank_amount(id)
	else:
		recovered_crude = 0
		stock.oil = 0
		seed_crude(legacy_crude)
	industry.restore(data.get("industry", {}), plots)
	if not data.has("industry") and stock.ore > 0:
		industry.recover("iron", int(stock.ore))
		stock.ore = 0
	var restored_districts := {START_DISTRICT: true}
	for key: String in plots:
		if plots[key].owned:
			restored_districts[district_at(SITES[int(key)])] = true
	owned_districts.clear()
	for district: Vector2i in restored_districts:
		unlock_district(district)
	grid = data.get("grid", {})
	power_taps = {}
	power_tap_cells = {}
	for id: String in data.get("power_taps", {}):
		if plots.has(id) and plots[id].kind not in ["", "road"]:
			power_taps[id] = data.power_taps[id]
			if not power_tap_point(id).is_finite():
				power_taps.erase(id)
			else:
				var coords: Variant = data.get("power_tap_cells", {}).get(id)
				if coords is Array and coords.size() == 2 and coords.all(func(value: Variant): return value is int or value is float):
					power_tap_cells[id] = coords
	street_revision += 1
	invalidate_power_routes()
	pipes = data.get("pipes", {}).duplicate(true)
	for key: String in pipes.keys():
		var edge: Array = pipes[key]
		if plots.get(edge[0], {}).get("kind", "") == "tank" and plots.get(edge[1], {}).get("kind", "") == "refinery" and not crude_pipe_in_reach(edge[0], edge[1]):
			pipes.erase(key)
	oil_pipe_revision += 1
	irrigation_pipes = data.get("irrigation_pipes", {}).duplicate(true)
	irrigation_junctions.clear()
	var saved_junctions: Variant = data.get("irrigation_junctions", {})
	if saved_junctions is Dictionary:
		for key: String in saved_junctions:
			var junction: Variant = saved_junctions[key]
			if not irrigation_pipes.has(key) or not junction is Dictionary:
				continue
			var parent: String = str(junction.get("parent", ""))
			var coordinates: Variant = junction.get("point", [])
			if parent == key or not irrigation_pipes.has(parent) or not coordinates is Array or coordinates.size() != 3:
				continue
			if not coordinates.all(func(value: Variant): return value is float or value is int):
				continue
			var point := Vector3(float(coordinates[0]), float(coordinates[1]), float(coordinates[2]))
			if point.is_finite() and irrigation_branch_source(parent) == irrigation_pipes[key][0]:
				irrigation_junctions[key] = junction.duplicate(true)
	irrigation_flow.clear()


func restore_grain(saved: Dictionary) -> void:
	waiting_grain.clear()
	standing_grain.clear()
	grain_manifest.clear()
	grain_trip.clear()
	grain_street_revision = -1
	grain_retry_tick = 0
	grain_cargo = maxi(0, int(saved.get("cargo", 0)))
	var saved_manifest: Dictionary = saved.get("manifest", {})
	var unclassified := grain_cargo
	for kind: String in CROP_KINDS:
		var quantity := clampi(int(saved_manifest.get(kind, 0)), 0, unclassified)
		if quantity > 0:
			grain_manifest[kind] = quantity
			unclassified -= quantity
	if unclassified > 0:
		grain_manifest["grain"] = unclassified
	grain_silo = str(saved.get("silo", ""))
	grain_stop = str(saved.get("stop", ""))
	if not plots.has(grain_silo):
		grain_silo = ""
	if not plots.has(grain_stop):
		grain_stop = ""
	var road: Array = saved.get("road", [NO_ROAD.x, NO_ROAD.y])
	grain_road_stop = Vector2i(int(road[0]), int(road[1])) if road.size() == 2 else NO_ROAD
	var waiting: Dictionary = saved.get("waiting", {})
	var standing: Dictionary = saved.get("standing", {})
	for id: String in waiting:
		if plots.has(id) and int(waiting[id]) > 0:
			waiting_grain[id] = int(waiting[id])
			var order: Dictionary = standing.get(id, {})
			if order.get("kind", "") in CROP_KINDS:
				standing_grain[id] = {"kind": order.kind, "fuel": clampi(int(order.get("fuel", 0)), 0, 1),
					"fertilizer": clampi(int(order.get("fertilizer", 0)), 0, 1),
					"total": maxi(int(order.get("total", waiting[id])), int(waiting[id])),
					"loaded_beds": clampi(int(order.get("loaded_beds", 0)), 0, FARM_BED_COUNT - 1)}
	var trip: Dictionary = saved.get("trip", {})
	if trip.is_empty() or not plots.has(trip.get("from")) or not plots.has(trip.get("to")):
		return
	var route: Array[Vector2i] = []
	for pair: Variant in trip.get("cells", []):
		if not pair is Array or pair.size() != 2:
			return
		route.append(Vector2i(int(pair[0]), int(pair[1])))
	if not route.is_empty() and int(trip.get("travel", 0)) > 0:
		grain_trip = trip.duplicate()
		grain_trip.cells = route
		if not grain_trip.has("bed_start"):
			schedule_field_pickup(grain_trip, int(standing_grain.get(grain_trip.to, {}).get("loaded_beds", 0)))
