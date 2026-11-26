class_name BasinExtraction
extends RefCounted

const COLUMNS := 6
const ROWS := 4
const MINE_COLUMNS := 10
const MINE_ROWS := 16384
const SILO_SPACING := .84
const ORES := ["iron", "copper", "gold", "coal"]
const ORE_NAMES := {"iron": "حديد", "copper": "نحاس", "gold": "ذهب", "coal": "فحم"}
const MINE_COSTS := {"explore": 15, "dig": 25, "rail": 12, "silo": 75, "demolish": 0, "remove_silo": 0}
const OIL_COSTS := {"scan": 24, "well": 65, "bore": 22, "pump": 12}
const OIL_BAND_DEPTH := 8.0
const OIL_METRES := 100.0
const OIL_POCKET_STRIDE := 100
const OIL_DEPTH_STRIDE := 4294967296
const OIL_SURVEY_RADIUS := Vector2(.078, .163)
const OIL_POCKETS := [
	Rect2(.31, .222, .16, .322),
	Rect2(.186, .592, .171, .297),
	Rect2(.678, .399, .168, .302),
	Rect2(.853, .718, .109, .237),
	Rect2(.152, 1.22, .16, .31),
	Rect2(.543, 1.62, .203, .39),
	Rect2(.302, 2.10, .12, .32),
	Rect2(.745, 2.58, .196, .44),
	Rect2(.087, 3.12, .173, .39),
	Rect2(.449, 3.72, .224, .52),
	Rect2(.769, 4.42, .153, .40),
	Rect2(.245, 4.88, .238, .55),
	Rect2(.103, 5.57, .192, .43),
	Rect2(.625, 5.95, .222, .54),
	Rect2(.335, 6.76, .18, .48),
	Rect2(.719, 7.29, .224, .54),
]
const ORE_CAPACITY := 100
const CRUDE_CAPACITY := 120
const WELL_CRUDE_CAPACITY := 36
const OIL_TANKER_CAPACITY := 24
const OIL_TANKER_SPEED := .18
const OIL_TANKER_LOADING_RATE := 12
const OIL_STORAGE_X := 1.064
const OIL_TANKER_DEPOT_X := .848
const CART_CAPACITY := 10
const CART_LOADING_RATE := 2
const CART_SPEED := 1.5
const DEEP_ORE := {
	Vector2i(7, 0):"coal", Vector2i(9, 0):"iron", Vector2i(6, 1):"copper",
	Vector2i(8, 2):"gold", Vector2i(7, 3):"iron", Vector2i(9, 3):"coal",
	Vector2i(1, 4):"coal", Vector2i(4, 4):"copper", Vector2i(8, 4):"iron",
	Vector2i(2, 5):"iron", Vector2i(6, 5):"gold", Vector2i(9, 5):"copper",
	Vector2i(0, 6):"gold", Vector2i(3, 6):"coal", Vector2i(7, 6):"copper",
	Vector2i(2, 7):"copper", Vector2i(5, 7):"iron", Vector2i(9, 7):"gold",
	Vector2i(1, 8):"iron", Vector2i(4, 8):"gold", Vector2i(8, 8):"coal",
	Vector2i(0, 9):"copper", Vector2i(3, 9):"coal", Vector2i(7, 9):"iron",
	Vector2i(2, 10):"gold", Vector2i(5, 10):"copper", Vector2i(9, 10):"coal",
	Vector2i(1, 11):"coal", Vector2i(6, 11):"iron", Vector2i(8, 11):"gold",
}

var mine_site := ""
var oil_site := ""
var mine_licensed := false
var mine_layout_revision := 0
var surveyed: Dictionary = {}
var dug: Dictionary = {}
var rails: Dictionary = {}
var silos: Dictionary = {}
var recovered_ore: Dictionary = {}
var shipped: Dictionary = {}
var carts: Dictionary = {}
var next_worker := 0
var rail_routes: Dictionary = {}
var excavation_access: Dictionary = {}
var access_dirty := true
var wells: Dictionary = {}
var oil_well_x: Dictionary = {}
var oil_spans: Array[Dictionary] = []
var oil_surveys: Array = []
var oil_sectors := Vector2i(0, 1)
var oil_survey_tiles: Dictionary = {}
var oil_pumping: Dictionary = {}
var oil_well_stock: Dictionary = {}
var oil_tanker := parked_tanker()
var next_oil_well := 0
var drained: Dictionary = {}
var crude := 0
var refinery := ""


func index(cell: Vector2i) -> int:
	return cell.y * MINE_COLUMNS + cell.x


func cell_at(id: int) -> Vector2i:
	return Vector2i(id % MINE_COLUMNS, id / MINE_COLUMNS)


func inside(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.x < MINE_COLUMNS and cell.y >= 0 and cell.y < MINE_ROWS


func key(cell: Vector2i) -> String:
	return str(index(cell))


func ore_at(cell: Vector2i) -> String:
	if not inside(cell):
		return ""
	if cell.x >= COLUMNS or cell.y >= ROWS:
		if cell.y < 12:
			return DEEP_ORE.get(cell, "")
		var bed := cell.y / 3
		var seam := posmod((cell.x / 2) * 11 + bed * 17 + cell.y * 3 + cell.x * 5, 41)
		return ORES[posmod(bed * 7 + cell.x / 2, ORES.size())] if seam < 10 else ""
	match cell.y * COLUMNS + cell.x:
		1, 9, 21: return "iron"
		4, 7, 17: return "copper"
		13, 23: return "gold"
		2, 8, 16, 20: return "coal"
	return ""


func remaining_ore(cell: Vector2i) -> int:
	var ore := ore_at(cell)
	if ore == "":
		return 0
	var reserve := (115 if ore == "gold" else 260) + mini(240, (cell.y / 6) * 18)
	return maxi(0, reserve - int(shipped.get(key(cell), 0)))


func initial_lease(kind: String) -> int:
	return 110 if kind == "mine" else 145


func leased(kind: String) -> bool:
	return mine_licensed if kind == "mine" else wells.has("lease")


func buy_lease(kind: String) -> void:
	if kind == "mine":
		mine_licensed = true
		mine_layout_revision += 1
		access_dirty = true
		dug["0"] = true
		surveyed["0"] = true
	else:
		wells["lease"] = true


func mine_problem(tool: String, cell: Vector2i, ore := "", shift := 0.0) -> String:
	if not leased("mine"):
		return "اشترِ امتياز المنجم أولًا."
	if not inside(cell):
		return "اختَر جزءًا من المنجم."
	var id := key(cell)
	match tool:
		"explore":
			if surveyed.has(id):
				return "المستكشف فحص هذي القطعة."
		"dig":
			if dug.has(id):
				return "النفق مفتوح."
		"rail":
			if rails.has(id):
				return "السكة موجودة."
		"silo":
			if cell.y != 0 or ore not in ORES:
				return "اختَر نوع الخام ومكان الصومعة على السطح."
			if silo_ore(cell.x) == ore:
				return "الصومعة مخصّصة لهذا الخام."
			if not silos.has(str(cell.x)):
				var at := float(cell.x) + clampf(shift, -.47, .47)
				for slot: String in silos:
					if absf(float(slot) + silo_shift(int(slot)) - at) < SILO_SPACING:
						return "خلّ مسافة بين الصوامع."
		"demolish":
			if not dug.has(id):
				return "حدّد نفقًا أو سكة حتى تهدمها."
		"remove_silo":
			if cell.y != 0 or not silos.has(str(cell.x)):
				return "اختَر صومعة مبنية على السطح."
		_:
			return "اختَر عملًا للمنجم."
	return ""


func mine_price(tool: String, cell: Vector2i) -> int:
	var cost := int(MINE_COSTS[tool])
	var excavation := int(MINE_COSTS.dig) + cell.y * 4 + (cell.y / 6) * 8
	if tool == "dig":
		return excavation
	if tool == "rail":
		cost += (cell.y / 4) * 2
	if tool == "rail" and not dug.has(key(cell)):
		cost += excavation
	if tool == "silo" and silos.has(str(cell.x)):
		return 0
	return cost


func mine_plan(tool: String, path: Array[Vector2i]) -> Dictionary:
	var cells: Array[Vector2i] = []
	var added := {}
	var price := 0
	for cell: Vector2i in path:
		if added.has(cell) or mine_problem(tool, cell) != "":
			continue
		added[cell] = true
		cells.append(cell)
		price += mine_price(tool, cell)
	return {"cells": cells, "price": price}


func mine_action(tool: String, cell: Vector2i, silo_material := "", shift := 0.0, update_routes := true) -> String:
	var id := key(cell)
	match tool:
		"explore":
			surveyed[id] = true
			var ore := ore_at(cell)
			return "المستكشف كشف عرق %s." % ORE_NAMES[ore] if ore != "" else "المستكشف رسم حدود الطبقة."
		"dig", "rail":
			mine_layout_revision += 1
			if not dug.has(id):
				access_dirty = true
			dug[id] = true
			surveyed[id] = true
			if ore_at(cell) != "" and not carts.has(id):
				carts[id] = parked_cart()
			if tool == "rail":
				rails[id] = true
				if update_routes:
					rail_routes.clear()
				return "تم مدّ السكة."
			return "العمّال فتحوا النفق."
		"demolish":
			mine_layout_revision += 1
			rails.erase(id)
			dug.erase(id)
			access_dirty = true
			if update_routes:
				refresh_mine_routes()
			return "أُزيل النفق والسكة."
		"silo", "remove_silo":
			mine_layout_revision += 1
			var position := silo_shift(cell.x) if silos.has(str(cell.x)) else clampf(shift, -.47, .47)
			var previous := silo_ore(cell.x)
			if previous != "":
				recovered_ore[previous] = int(recovered_ore.get(previous, 0)) + silo_level(cell.x)
			silos.erase(str(cell.x))
			if tool == "silo":
				silos[str(cell.x)] = {"ore": silo_material, "stock": 0, "shift": position}
			refresh_mine_routes()
			return "الصومعة تستقبل %s." % ORE_NAMES[silo_material] if tool == "silo" else "انشالت الصومعة."
	return ""


func silo_ore(column: int) -> String:
	return silos.get(str(column), {}).get("ore", "")


func silo_level(column: int) -> int:
	return int(silos.get(str(column), {}).get("stock", 0))


func silo_shift(column: int) -> float:
	return float(silos.get(str(column), {}).get("shift", 0.0))


func refresh_mine_routes() -> void:
	rail_routes.clear()
	for worker: String in carts:
		var cart: Dictionary = carts[worker]
		var path: Array = cart.path
		if path.is_empty():
			continue
		var destination := cell_at(int(path[-1]))
		if silo_ore(destination.x) == ore_at(cell_at(int(worker))) \
				and destination.y == 0 and path.all(func(station: int) -> bool: return rails.has(str(station))):
			continue
		carts[worker] = parked_cart(int(cart.load))


func connected_rails(column: int) -> Dictionary:
	if rail_routes.has(column):
		return rail_routes[column]
	var found := {}
	var frontier: Array[Vector2i] = []
	var top := Vector2i(column, 0)
	if silos.has(str(column)) and rails.has(key(top)):
		found[key(top)] = key(top)
		frontier.append(top)
	var step := 0
	while step < frontier.size():
		var cell := frontier[step]
		step += 1
		for direction: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := cell + direction
			if inside(next) and rails.has(key(next)) and not found.has(key(next)):
				found[key(next)] = key(cell)
				frontier.append(next)
	rail_routes[column] = found
	return found


func mine_workers() -> Array[String]:
	refresh_excavation_access()
	var workers: Array[String] = []
	for id: String in excavation_access:
		if remaining_ore(cell_at(int(id))) > 0 or not cart_at(id).get("path", []).is_empty():
			workers.append(id)
	return workers


func refresh_excavation_access() -> void:
	if not access_dirty:
		return
	access_dirty = false
	excavation_access.clear()
	var pending: Array[Vector2i] = []
	for column in MINE_COLUMNS:
		if dug.has(str(column)):
			excavation_access[str(column)] = true
			pending.append(Vector2i(column, 0))
	var cursor := 0
	while cursor < pending.size():
		var cell := pending[cursor]
		cursor += 1
		for direction: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var near := cell + direction
			var id := key(near)
			if inside(near) and dug.has(id) and not excavation_access.has(id):
				excavation_access[id] = true
				pending.append(near)


func cart_at(worker: String) -> Dictionary:
	return carts.get(worker, {})


func parked_cart(load_amount := 0) -> Dictionary:
	return {"load": load_amount, "path": [], "progress": 0.0, "duration": 0}


func rail_path(worker: String, column: int) -> Array[int]:
	var stations := connected_rails(column)
	if not stations.has(worker):
		return []
	var path: Array[int] = [int(worker)]
	var current := worker
	while stations[current] != current:
		current = str(stations[current])
		path.append(int(current))
	return path


func cart_load_limit(worker: String) -> int:
	return mini(CART_CAPACITY, remaining_ore(cell_at(int(worker))))


func ore_stock(ore := "") -> int:
	var total := 0
	for kind: String in recovered_ore:
		if ore == "" or kind == ore:
			total += int(recovered_ore[kind])
	for storage: Dictionary in silos.values():
		if ore == "" or storage.ore == ore:
			total += int(storage.stock)
	return total


func ore_capacity() -> int:
	var capacity := silos.size() * ORE_CAPACITY
	for units: int in recovered_ore.values():
		capacity += units
	return capacity


func mine_step() -> void:
	if not leased("mine"):
		return
	var occupied_track := {}
	var workers := mine_workers()
	for worker: String in workers:
		var cart := cart_at(worker)
		if cart.is_empty():
			cart = parked_cart()
			carts[worker] = cart
		if cart.path.is_empty():
			cart.load = mini(cart_load_limit(worker), int(cart.load) + CART_LOADING_RATE)
		else:
			advance_cart(worker, cart)
			for track: int in cart.path:
				occupied_track[track] = true
	dispatch_carts(workers, occupied_track)


func advance_cart(worker: String, cart: Dictionary) -> void:
	var previous := float(cart.progress)
	var progress := previous + 1.0
	var duration := float(cart.duration)
	cart.progress = progress
	if previous < duration and progress >= duration:
		var source := cell_at(int(worker))
		var silo: Dictionary = silos[str(int(cart.path[-1]))]
		var stored := int(silo.stock)
		var delivered := mini(int(cart.load), mini(maxi(0, ORE_CAPACITY - stored), remaining_ore(source)))
		silo.stock = stored + delivered
		shipped[worker] = int(shipped.get(worker, 0)) + delivered
		cart.load -= delivered
	if progress >= duration * 2.0:
		cart.path = []
		cart.progress = 0.0
		cart.duration = 0
		if remaining_ore(cell_at(int(worker))) <= 0:
			carts.erase(worker)


func dispatch_carts(workers: Array[String], occupied_track: Dictionary) -> void:
	var grid_size := MINE_COLUMNS * MINE_ROWS
	var first := next_worker
	workers.sort_custom(func(a: String, b: String) -> bool:
		return posmod(int(a) - first, grid_size) < posmod(int(b) - first, grid_size))
	for worker: String in workers:
		var cart := cart_at(worker)
		if cart.is_empty() or not cart.path.is_empty():
			continue
		var target := cart_load_limit(worker)
		if target == 0 or int(cart.load) < target:
			continue
		var route := free_silo_route(worker, occupied_track)
		if route.is_empty():
			continue
		cart.path = route
		cart.progress = 0.0
		cart.duration = maxi(2, ceili(route.size() / CART_SPEED))
		for track: int in route:
			occupied_track[track] = true
		next_worker = posmod(int(worker) + 1, grid_size)


func free_silo_route(worker: String, occupied_track: Dictionary) -> Array[int]:
	var best: Array[int] = []
	var ore := ore_at(cell_at(int(worker)))
	for slot: String in silos:
		var column := int(slot)
		if silo_ore(column) != ore or silo_level(column) >= ORE_CAPACITY:
			continue
		var route := rail_path(worker, column)
		if route.is_empty() or (not best.is_empty() and route.size() >= best.size()):
			continue
		if not route.any(func(station: int) -> bool: return occupied_track.has(station)):
			best = route
	return best


func take_ore(ore: String, limit: int) -> int:
	var recovered := int(recovered_ore.get(ore, 0))
	var taken := mini(maxi(0, limit), recovered)
	recovered_ore[ore] = recovered - taken
	for storage: Dictionary in silos.values():
		if taken >= limit:
			break
		if storage.ore != ore:
			continue
		var amount := mini(limit - taken, int(storage.stock))
		storage.stock -= amount
		taken += amount
	return taken


func pocket_size_at(pocket: int, angle: float) -> float:
	return 1.0 + sin(angle * 3.0 + pocket) * .080 + cos(angle * 5.0 - pocket) * .042


func pocket_at(point: Vector2) -> int:
	var sector := floori(point.x)
	var band := maxi(0, floori(point.y / OIL_BAND_DEPTH))
	for index in OIL_POCKETS.size():
		var id := oil_pocket_id(sector, index, band)
		var pocket := oil_pocket_bounds(id)
		var local := (point - pocket.get_center()) / (pocket.size * .5)
		if local.length() <= pocket_size_at(id, local.angle()):
			return id
	return 0


func in_oil_field(point: Vector2) -> bool:
	return is_finite(point.y) and point.y >= 0.0 and point.x >= oil_sectors.x and point.x < oil_sectors.y


func oil_pocket_id(sector: int, index: int, band := 0) -> int:
	var code := sector * 2 if sector >= 0 else -sector * 2 - 1
	return band * OIL_DEPTH_STRIDE + code * OIL_POCKET_STRIDE + index + 1


func oil_pocket_bounds(pocket: int) -> Rect2:
	var key := (pocket - 1) % OIL_DEPTH_STRIDE
	var band := (pocket - 1) / OIL_DEPTH_STRIDE
	var index := key % OIL_POCKET_STRIDE
	var code := key / OIL_POCKET_STRIDE
	var sector := code / 2 if code % 2 == 0 else -(code + 1) / 2
	var bounds: Rect2 = OIL_POCKETS[index]
	if sector != 0 or band > 0:
		var variation := float(sector) * 1.618 + float(index) * 2.17 + float(band) * 4.63
		var drift := .13 if band == 0 else .31
		bounds.position.x = clampf(bounds.position.x + sin(variation) * drift, .04, .96 - bounds.size.x)
		var vertical_drift := .22 if band == 0 else .36
		bounds.position.y = clampf(bounds.position.y + cos(variation * 1.4) * vertical_drift, .09, OIL_BAND_DEPTH - bounds.size.y - .08)
	bounds.position += Vector2(sector, band * OIL_BAND_DEPTH)
	return bounds


func oil_survey_tile(at: Vector2) -> Vector2i:
	return Vector2i(floori(at.x), maxi(0, floori(at.y / OIL_BAND_DEPTH)))


func oil_covered_tiles(at: Vector2) -> Array[Vector2i]:
	var first := oil_survey_tile(at - OIL_SURVEY_RADIUS)
	var last := oil_survey_tile(at + OIL_SURVEY_RADIUS)
	var covered: Array[Vector2i] = []
	for depth in range(first.y, last.y + 1):
		for sector in range(first.x, last.x + 1):
			covered.append(Vector2i(sector, depth))
	return covered


func index_oil_survey(at: Vector2) -> void:
	for tile in oil_covered_tiles(at):
		if not oil_survey_tiles.has(tile):
			oil_survey_tiles[tile] = []
		oil_survey_tiles[tile].append(at)


func oil_well_position(well: int) -> Vector2:
	return Vector2(float(oil_well_x.get(str(well), (float(well) + .5) / COLUMNS)), 0)


func oil_point(id: int) -> Vector2:
	if id >= 0 and id < COLUMNS and wells.has(str(id)):
		return oil_well_position(id)
	var index := id - COLUMNS
	if index >= 0 and index < oil_spans.size():
		var span := oil_spans[index]
		return Vector2(span.x, span.y)
	return Vector2(-1, -1)


func oil_owner(id: int) -> int:
	return id if id < COLUMNS else int(oil_spans[id - COLUMNS].well)


func free_well_id() -> int:
	for id in COLUMNS:
		if not wells.has(str(id)):
			return id
	return -1


func oil_command_problem(command: String, point: Vector2, source: int, origin: Vector2) -> String:
	if not leased("oil"):
		return "اشترِ امتياز حقل النفط أولًا."
	if command not in OIL_COSTS:
		return "اختَر أداة من أدوات الحقل."
	if command == "pump":
		if not wells.has(str(source)) or int(wells[str(source)]) == 0:
			return "احفر من رأس البئر قبل تشغيله."
		if oil_pumping.has(str(source)):
			return "البئر مجهّز والصهريج يستلم منه الخام."
		return "وصّل الحفر إلى جيب نفط أولًا." if oil_intake(source) < 0 else ""
	if not in_oil_field(point):
		return "اختَر نقطة داخل الحقل."
	match command:
		"scan":
			for spot: Vector2 in oil_survey_tiles.get(oil_survey_tile(point), []):
				var offset := (point - spot) / OIL_SURVEY_RADIUS
				if offset.length_squared() < .20:
					return "هذي الرقعة ممسوحة. جرّب جنبها."
		"well":
			return oil_head_problem(point.x)
		"bore":
			var start := oil_point(source) if source >= 0 else origin
			if not in_oil_field(start):
				return "اسحب من السطح أو من وصلة محفورة."
			if source < 0:
				var reason := oil_head_problem(start.x)
				if reason != "":
					return reason
			if point.y < .026 or point.y + .003 < start.y:
				return "وجّه الحفر للأسفل أو على نفس العمق."
			if ((point - start) * Vector2(1.75, 1.0)).length() < .041:
				return "اسحب مسافة أطول حتى تمد الأنبوب."
			for span: Dictionary in oil_spans:
				var joint := Vector2(span.x, span.y)
				if joint.distance_squared_to(point) < .00013:
					return "اختَر نقطة ثانية بعيدًا عن الوصلة."
	return ""


func oil_head_problem(x: float) -> String:
	if free_well_id() < 0:
		return "الموقع يتحمل ستة آبار."
	for well in COLUMNS:
		if wells.has(str(well)) and absf(oil_well_position(well).x - x) < .068:
			return "اسحب من رأس البئر الموجود أو اختَر موقعًا أبعد."
	return ""


func oil_command_price(command: String, point: Vector2, source: int, origin: Vector2) -> int:
	if command == "scan":
		return int(OIL_COSTS.scan) + floori(point.y) * 6
	if command != "bore":
		return int(OIL_COSTS[command])
	var start := oil_point(source) if source >= 0 else origin
	var distance := ((point - start) * Vector2(1.75, 1.0)).length()
	var sections := maxi(1, ceili(distance / .26))
	var layer := floori((start.y + point.y) * .5)
	return sections * (int(OIL_COSTS.bore) + layer * 4) + (int(OIL_COSTS.well) if source < 0 else 0)


func oil_new_head(x: float) -> int:
	var well := free_well_id()
	wells[str(well)] = 0
	oil_well_x[str(well)] = x
	return well


func oil_add_span(source: int, point: Vector2, legacy_pocket := -1) -> int:
	var start := oil_point(source)
	var samples := maxi(8, ceili(start.distance_to(point) * 52.0))
	var hit := point
	var pocket := 0
	var starting_pocket := pocket_at(start)
	for step in range(1, samples + 1):
		hit = start.lerp(point, float(step) / samples)
		pocket = pocket_at(hit)
		if pocket > 0 and pocket != starting_pocket:
			break
		pocket = 0
	if legacy_pocket >= 0:
		pocket = legacy_pocket
		hit = point
	var well := oil_owner(source)
	oil_spans.append({"from": source, "well": well, "x": point.x, "y": point.y,
		"pocket": pocket, "hit_x": hit.x, "hit_y": hit.y})
	wells[str(well)] = int(wells[str(well)]) + 1
	return pocket


func oil_command_action(command: String, point: Vector2, source: int, origin: Vector2) -> String:
	match command:
		"scan":
			oil_surveys.append([point.x, point.y])
			index_oil_survey(point)
			return oil_survey_result(point)
		"well":
			oil_new_head(point.x)
			return "تثبّت رأس البئر."
		"bore":
			var parent := source if source >= 0 else oil_new_head(origin.x)
			var hit := oil_add_span(parent, point)
			return "الحفر وصل لجيب نفط." if hit > 0 else "تم تمديد الحفر."
		"pump":
			oil_pumping[str(source)] = true
			return "اشتغلت المضخة. الصهريج يجي من يتجمع الخام."
	return ""


func oil_survey_result(point: Vector2) -> String:
	var strongest := INF
	var nearby_pocket := 0
	var current := floori(point.x)
	var band := floori(point.y / OIL_BAND_DEPTH)
	for depth in range(maxi(0, band - 1), band + 2):
		for sector in range(maxi(current - 1, oil_sectors.x), mini(current + 2, oil_sectors.y)):
			for index in OIL_POCKETS.size():
				var id := oil_pocket_id(sector, index, depth)
				var pocket := oil_pocket_bounds(id)
				var distance := ((point - pocket.get_center()) / (pocket.size * .5 + OIL_SURVEY_RADIUS * .78)).length()
				if distance < strongest:
					strongest = distance
					nearby_pocket = id
	if strongest < 1.0:
		var volume := oil_remaining(nearby_pocket)
		return "إشارة نفط قوية · احتياطي مقدّر %d لتر" % volume if volume > 0 else "هذا الجيب مستنفد."
	if strongest < 1.8:
		return "إشارة ضعيفة. جرّب مسح رقعة مجاورة."
	return "انكشفت الرقعة. الجهاز ما التقط أثر نفط."


func oil_reserve(pocket: int) -> int:
	var index := ((pocket - 1) % OIL_DEPTH_STRIDE) % OIL_POCKET_STRIDE
	if pocket <= 0 or index >= OIL_POCKETS.size():
		return 0
	if pocket <= 4:
		return 280 + pocket * 65
	return roundi(360.0 + oil_pocket_bounds(pocket).get_center().y * 290.0)


func oil_remaining(pocket: int) -> int:
	return maxi(0, oil_reserve(pocket) - int(drained.get(str(pocket), 0)))


func oil_intake(well: int) -> int:
	for index in oil_spans.size():
		var span := oil_spans[index]
		if int(span.well) == well and oil_remaining(int(span.pocket)) > 0:
			return index
	return -1


func oil_step() -> void:
	for shaft: String in oil_pumping:
		var intake := oil_intake(int(shaft))
		if intake < 0:
			continue
		var pocket := int(oil_spans[intake].pocket)
		var rate := 3 + mini(5, floori(oil_pocket_bounds(pocket).get_center().y))
		var waiting := int(oil_well_stock.get(shaft, 0))
		var produced := mini(rate, mini(WELL_CRUDE_CAPACITY - waiting, oil_remaining(pocket)))
		if produced <= 0:
			continue
		oil_well_stock[shaft] = waiting + produced
		var id := str(pocket)
		drained[id] = int(drained.get(id, 0)) + produced


func parked_tanker() -> Dictionary:
	return {"phase": "parked", "well": -1, "x": OIL_TANKER_DEPOT_X, "cargo": 0, "facing": 1}


func oil_pickup_x(well: int) -> float:
	var x := oil_well_position(well).x
	return x + (.23 if x < OIL_TANKER_DEPOT_X else -.139)


func move_tanker_to(x: float, arrival: String) -> void:
	var previous := float(oil_tanker.x)
	if not is_equal_approx(previous, x):
		oil_tanker.facing = 1 if x > previous else -1
	oil_tanker.x = move_toward(previous, x, OIL_TANKER_SPEED)
	if is_equal_approx(oil_tanker.x, x):
		oil_tanker.phase = arrival


func oil_haul_step() -> void:
	var well := int(oil_tanker.well)
	var cargo := int(oil_tanker.cargo)
	match str(oil_tanker.phase):
		"parked":
			if crude >= CRUDE_CAPACITY:
				return
			for offset in COLUMNS:
				var candidate := posmod(next_oil_well + offset, COLUMNS)
				var waiting := int(oil_well_stock.get(str(candidate), 0))
				if waiting >= 12 or (waiting > 0 and oil_intake(candidate) < 0):
					oil_tanker.phase = "to_well"
					oil_tanker.well = candidate
					next_oil_well = (candidate + 1) % COLUMNS
					return
		"to_well":
			move_tanker_to(oil_pickup_x(well), "loading")
		"loading":
			var key := str(well)
			var waiting := int(oil_well_stock.get(key, 0))
			var amount := mini(OIL_TANKER_LOADING_RATE, mini(waiting, OIL_TANKER_CAPACITY - cargo))
			oil_well_stock[key] = waiting - amount
			oil_tanker.cargo = cargo + amount
			if amount == waiting or int(oil_tanker.cargo) >= OIL_TANKER_CAPACITY:
				oil_tanker.phase = "to_storage"
		"to_storage":
			move_tanker_to(OIL_TANKER_DEPOT_X, "unloading")
		"unloading":
			var amount := mini(OIL_TANKER_LOADING_RATE, mini(cargo, CRUDE_CAPACITY - crude))
			crude += amount
			oil_tanker.cargo = cargo - amount
			if int(oil_tanker.cargo) == 0:
				oil_tanker.phase = "parked"
				oil_tanker.well = -1


func oil_legacy_pocket(id: int) -> int:
	match id:
		8, 9, 15: return 1
		13, 19, 20: return 2
		16, 22, 23: return 3
	return 0


func oil_legacy_position(id: int) -> Vector2:
	return Vector2((float(id % COLUMNS) + .5) / COLUMNS, (float(id / COLUMNS) + .5) / ROWS)


func restore_oil_geometry(data: Dictionary) -> void:
	oil_well_x = data.get("oil_well_x", {}).duplicate()
	oil_spans.clear()
	oil_surveys = data.get("oil_surveys", []).duplicate(true)
	if data.has("oil_spans"):
		oil_spans.assign(data.oil_spans.duplicate(true))
		return
	var older: Dictionary = data.get("oil_branches", {}).duplicate()
	if not data.has("oil_branches"):
		for well in COLUMNS:
			for row in range(1, mini(ROWS - 1, int(wells.get(str(well), 0))) + 1):
				var id := row * COLUMNS + well
				older[str(id)] = id - COLUMNS
	for well in COLUMNS:
		if wells.has(str(well)):
			wells[str(well)] = 0
	var joints: Dictionary = {}
	for row in range(1, ROWS):
		for column in COLUMNS:
			var id := row * COLUMNS + column
			var parent := int(older.get(str(id), -1))
			if parent < 0:
				continue
			var source := parent if parent < COLUMNS else int(joints.get(parent, -1))
			if oil_point(source).y < 0.0:
				continue
			joints[id] = oil_spans.size() + COLUMNS
			oil_add_span(source, oil_legacy_position(id), oil_legacy_pocket(id))
	for key: String in data.get("drill_log", {}):
		var point := oil_legacy_position(int(key))
		oil_surveys.append([point.x, point.y])


func restore_oil_logistics(data: Dictionary) -> void:
	oil_sectors = Vector2i(0, 1)
	oil_survey_tiles.clear()
	for x: Variant in oil_well_x.values():
		include_saved_oil_sector(float(x))
	for span: Dictionary in oil_spans:
		include_saved_oil_sector(float(span.x))
	for spot: Array in oil_surveys:
		var point := Vector2(spot[0], spot[1])
		include_saved_oil_sector(point.x)
		index_oil_survey(point)
	oil_pumping = data.get("oil_pumping", data.get("pipes", {})).duplicate()
	oil_well_stock.clear()
	for well in COLUMNS:
		var key := str(well)
		var waiting := clampi(int(data.get("oil_well_stock", {}).get(key, 0)), 0, WELL_CRUDE_CAPACITY)
		if wells.has(key) and waiting > 0:
			oil_well_stock[key] = waiting
	next_oil_well = posmod(int(data.get("next_oil_well", 0)), COLUMNS)
	oil_tanker = parked_tanker()
	var saved_truck: Dictionary = data.get("oil_tanker", {})
	var phase := str(saved_truck.get("phase", "parked"))
	var well := int(saved_truck.get("well", -1))
	var cargo := clampi(int(saved_truck.get("cargo", 0)), 0, OIL_TANKER_CAPACITY)
	if phase in ["to_well", "loading"] and wells.has(str(well)):
		oil_tanker.phase = phase
		oil_tanker.well = well
	elif cargo > 0:
		oil_tanker.phase = "unloading" if phase == "unloading" else "to_storage"
	if oil_tanker.phase != "parked":
		oil_tanker.x = clampf(float(saved_truck.get("x", OIL_TANKER_DEPOT_X)), oil_sectors.x, oil_sectors.y + .25)
		oil_tanker.cargo = cargo
		oil_tanker.facing = -1 if int(saved_truck.get("facing", 1)) < 0 else 1


func include_saved_oil_sector(x: float) -> void:
	if is_finite(x):
		var sector := floori(x)
		oil_sectors.x = mini(oil_sectors.x, sector)
		oil_sectors.y = maxi(oil_sectors.y, sector + 1)


func save_data() -> Dictionary:
	return {"mine_site": mine_site, "oil_site": oil_site, "surveyed": surveyed, "dug": dug, "rails": rails,
		"mine_columns": MINE_COLUMNS, "mine_licensed": mine_licensed, "silos": silos, "recovered_ore": recovered_ore,
		"shipped": shipped, "carts": carts, "next_worker": next_worker, "wells": wells, "oil_well_x": oil_well_x,
		"oil_spans": oil_spans, "oil_surveys": oil_surveys, "oil_pumping": oil_pumping,
		"oil_well_stock": oil_well_stock, "oil_tanker": oil_tanker, "next_oil_well": next_oil_well,
		"drained": drained, "crude": crude, "refinery": refinery}


func restore(data: Dictionary) -> void:
	mine_layout_revision += 1
	mine_site = str(data.get("mine_site", ""))
	oil_site = str(data.get("oil_site", ""))
	var previous_width := maxi(1, int(data.get("mine_columns", COLUMNS)))
	surveyed = restore_mine_cells(data.get("surveyed", {}), previous_width)
	dug = restore_mine_cells(data.get("dug", {}), previous_width)
	rails = restore_mine_cells(data.get("rails", {}), previous_width)
	shipped = restore_mine_cells(data.get("shipped", {}), previous_width)
	carts = restore_mine_cells(data.get("carts", {}), previous_width)
	mine_licensed = bool(data.get("mine_licensed", dug.has("0")))
	access_dirty = true
	silos.clear()
	var recovered: Variant = data.get("recovered_ore", {})
	recovered_ore.clear()
	for ore: String in ORES:
		var amount := int(recovered.get(ore, 0)) if recovered is Dictionary else (int(recovered) if ore == "iron" else 0)
		if amount > 0:
			recovered_ore[ore] = amount
	var old_cargo: Dictionary = data.get("cargo", {})
	for slot: String in data.get("silos", {}):
		var column := int(slot)
		var stored: Variant = data.silos[slot]
		if stored is Dictionary and column >= 0 and column < MINE_COLUMNS and stored.get("ore", "") in ORES:
			silos[slot] = stored.duplicate()
		elif stored is bool and stored and column >= 0 and column < ORES.size():
			var ore: String = ORES[column]
			silos[slot] = {"ore": ore, "stock": int(old_cargo.get(ore, 0)), "shift": 0.0}
	for worker: String in carts:
		carts[worker].path = restored_cart_path(carts[worker].get("path", []), previous_width)
	next_worker = posmod(restored_mine_id(int(data.get("next_worker", 0)), previous_width), MINE_COLUMNS * MINE_ROWS)
	if not data.has("carts"):
		restore_previous_cart(data.get("cart", {}), previous_width)
	refresh_mine_routes()
	wells = data.get("wells", {}).duplicate()
	restore_oil_geometry(data)
	restore_oil_logistics(data)
	drained = data.get("drained", {}).duplicate()
	crude = clampi(int(data.get("crude", 0)), 0, CRUDE_CAPACITY)
	refinery = str(data.get("refinery", ""))


func restored_mine_id(previous: int, width: int) -> int:
	return previous / width * MINE_COLUMNS + previous % width


func restore_mine_cells(value: Dictionary, previous_width: int) -> Dictionary:
	var restored := {}
	var copy := value.duplicate(true)
	for id: String in copy:
		restored[str(restored_mine_id(int(id), previous_width))] = copy[id]
	return restored


func restored_cart_path(path: Array, previous_width: int) -> Array[int]:
	var restored: Array[int] = []
	for station: int in path:
		restored.append(restored_mine_id(station, previous_width))
	return restored


func restore_previous_cart(trip: Dictionary, previous_width: int) -> void:
	if trip.is_empty():
		return
	var worker := str(restored_mine_id(int(trip.get("source", -1)), previous_width))
	var route := restored_cart_path(trip.get("path", []), previous_width)
	var duration := float(trip.get("duration", 0.0))
	var progress := float(trip.get("progress", 0.0))
	if not dug.has(worker) or route.is_empty() or duration <= 0 or progress >= duration * 2.0:
		return
	var amount := cart_load_limit(worker) if progress < duration else 0
	carts[worker] = {"load": amount, "path": route, "progress": progress, "duration": duration}
