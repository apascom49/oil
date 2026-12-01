extends RefCounted

# West to east, from the northern works to the southern farm lane.
const ORIGIN := Vector2i(-4, -5)
const ROWS := [
	"ahMahsahmOTRD",
	"=============",
	"=ha=hah=aswSh",
	"=============",
	"=ha=ppp=haPFa",
	"=ah===p=ahMBh",
	"=====H=======",
	"=ha=hah=ahhih",
	"=============",
	".............",
	"=============",
	"=fc=fcf=cfgf=",
	"=============",
	"=gc=ftc=fgcc=",
	"=============",
]
const KINDS := {
	"=": "road", "H": "hub", "h": "house", "a": "apartments", "p": "park",
	"s": "school", "P": "hospital", "M": "market", "R": "refinery", "T": "tank",
	"O": "oilfield_site", "m": "mine_site", "w": "solar", "D": "diesel_generator",
	"B": "battery", "W": "wind_turbine", "S": "workshop", "i": "intake",
	"g": "grain_silo", "f": "field", "c": "cornfield", "t": "water_tank", "F": "fuel_station"
}

static func populate(town: BasinEconomy) -> void:
	var locations := {}
	for row in ROWS.size():
		for column in ROWS[row].length():
			var symbol: String = ROWS[row][column]
			var cell := ORIGIN + Vector2i(column, row)
			if symbol == ".":
				continue
			var id: String = BasinEconomy.SITE_INDEX[cell]
			var kind: String = KINDS[symbol]
			town.unlock_district(BasinEconomy.district_at(cell))
			var plot: Dictionary = town.plots[id]
			plot.kind = kind
			if kind in ["house", "apartments", "hospital", "school"]:
				plot.valley_frontage = true
			if kind == "park":
				plot.valley_plaza = true
			locations.get_or_add(kind, []).append(id)
			if kind in BasinEconomy.CROP_KINDS:
				plot.planted = true
				plot.growth = 60
			if kind == "house":
				plot.model_variant = posmod(column + row, 2)
				plot.level = 1 if row > 5 else 0
	town.street_revision += 1
	town.setup_extraction_sites()
	town.stock.cash = 50000
	town.stock.water = 160
	town.stock.fuel = 400
	town.seed_crude(260)
	var hub: String = locations.hub[0]
	for kind: String in locations:
		if kind in ["road", "hub"]:
			continue
		for id: String in locations[kind]:
			town.connect_sites(hub, id, false)
	town.connect_sites(locations.tank[0], locations.refinery[0], true)
	town.connect_irrigation(locations.intake[0], locations.water_tank[0])
	for kind in BasinEconomy.CROP_KINDS:
		for field: String in locations.get(kind, []):
			town.connect_irrigation(locations.water_tank[0], field)
	town.plots[hub].compact_neighborhoods = true
	town.plots[hub].frontage_landscaped = true
	add_solar_expansion(town)
	add_night_district(town)
	add_livestock_ranch(town)
	move_mine_to_northern_edge(town)
	town.tick = 48
	town.simulate()


static func move_mine_to_northern_edge(town: BasinEconomy) -> void:
	var old_id: String = town.extraction.mine_site
	if not town.plots.has(old_id):
		return
	var old_cell: Vector2i = BasinEconomy.SITES[int(old_id)]
	if old_cell.y == BasinEconomy.MAP_MIN.y:
		return
	var north := Vector2i(old_cell.x, BasinEconomy.MAP_MIN.y)
	var target: String = BasinEconomy.SITE_INDEX[north]
	var access: Array[String] = []
	for y in range(north.y, old_cell.y):
		var id: String = BasinEconomy.SITE_INDEX[Vector2i(north.x, y)]
		var plot: Dictionary = town.plots[id]
		if plot.kind not in ["", "road"] or plot.get("zone", "") != "" or (id == target and plot.kind != ""):
			return
		if id != target:
			access.append(id)
	town.plots[target] = town.plots[old_id].duplicate(true)
	town.plots[target].erase("placement_offset")
	town.plots[target].facing = 0
	town.plots[target].owned = true
	access.append(old_id)
	for id in access:
		town.unlock_district(BasinEconomy.district_at(BasinEconomy.SITES[int(id)]))
		town.plots[id].kind = "road"
		town.plots[id].owned = true
	town.unlock_district(BasinEconomy.district_at(north))
	town.extraction.mine_site = target
	for key: String in town.grid.keys():
		var edge: Array = town.grid[key]
		if old_id not in edge:
			continue
		town.grid.erase(key)
		var from: String = target if edge[0] == old_id else edge[0]
		var to: String = target if edge[1] == old_id else edge[1]
		town.grid[from + ":" + to] = [from, to]
	town.street_revision += 1
	town.invalidate_power_routes()
	for job: Dictionary in town.industry.jobs.values():
		if job.get("from") != old_id and job.get("to") != old_id:
			continue
		if job.from == old_id:
			job.from = target
		if job.to == old_id:
			job.to = target
		job.cells = town.freight_route(job.from, job.to)


static func add_livestock_ranch(town: BasinEconomy) -> void:
	var hub: String = BasinEconomy.SITE_INDEX[BasinEconomy.HUB_CELL]
	var anchor: Dictionary = town.plots[hub]
	if anchor.kind != "hub":
		return
	if anchor.get("livestock_ranch_added", false):
		for plot: Dictionary in town.plots.values():
			if plot.get("valley_ranch", false) and plot.get("pen_pieces", []) in [
					BasinEconomy.full_pen_pieces(), BasinEconomy.full_pen_pieces(3.5)]:
				plot.pen_pieces = BasinEconomy.valley_ranch_pieces()
				plot.erase("herd_capacity")
		return
	for left: int in [3, 0, 5, -2]:
		var road := Vector2i(left - 1, 9)
		if not town.connected_road_cells().has(road):
			continue
		var approaches: Array[Vector2i] = [road + Vector2i(0, 1), road + Vector2i(0, 2), road + Vector2i(0, 3)]
		var compartments: Array[Vector2i] = []
		for x in range(left, left + 3):
			approaches.append(Vector2i(x, 12))
			compartments.append(Vector2i(x, 10))
		for x in range(left, left + 3):
			compartments.append(Vector2i(x, 11))
		var available := true
		for cell: Vector2i in approaches + compartments:
			var plot: Dictionary = town.plots[BasinEconomy.SITE_INDEX[cell]]
			if plot.kind != "" or plot.get("zone", "") != "":
				available = false
				break
		if not available:
			continue
		for cell: Vector2i in approaches:
			town.unlock_district(BasinEconomy.district_at(cell))
			var plot: Dictionary = town.plots[BasinEconomy.SITE_INDEX[cell]]
			plot.owned = true
			plot.kind = "road"
			plot.work = 0
		town.street_revision += 1
		for i in compartments.size():
			var cell := compartments[i]
			town.unlock_district(BasinEconomy.district_at(cell))
			var plot: Dictionary = town.plots[BasinEconomy.SITE_INDEX[cell]]
			plot.owned = true
			plot.kind = BasinEconomy.ANIMAL_PENS[i]
			plot.work = 0
			plot.facing = 2 if cell.y == 10 else 0
			plot.pen_pieces = BasinEconomy.valley_ranch_pieces()
			plot.herd_ages = [180, 180, 180, 75]
			plot.next_birth = town.tick + BasinEconomy.ANIMAL_GROWTH_TICKS
			plot.valley_ranch = true
		anchor.livestock_ranch_added = true
		return


static func densify_neighborhoods(town: BasinEconomy) -> void:
	var hub: String = BasinEconomy.SITE_INDEX[Vector2i(1, 1)]
	var anchor: Dictionary = town.plots[hub]
	if anchor.kind != "hub":
		return
	if not anchor.get("frontage_landscaped", false):
		for cell: Vector2i in BasinEconomy.SITE_INDEX:
			if cell.x < -4 or cell.x > 7 or cell.y < -5 or cell.y > 3:
				continue
			var plot: Dictionary = town.plots[BasinEconomy.SITE_INDEX[cell]]
			if plot.kind in ["house", "apartments", "hospital", "school"]:
				plot.valley_frontage = true
		anchor.frontage_landscaped = true
	if anchor.get("compact_neighborhoods", false):
		return
	var infill := {
		Vector2i(-4, -4): "house", Vector2i(-4, -3): "apartments",
		Vector2i(-4, -2): "house", Vector2i(-4, -1): "house",
		Vector2i(-4, 0): "apartments", Vector2i(-4, 1): "house",
		Vector2i(-4, 2): "market", Vector2i(-4, 3): "house",
	}
	for cell: Vector2i in infill:
		var id: String = BasinEconomy.SITE_INDEX[cell]
		var plot: Dictionary = town.plots[id]
		if plot.kind != "" or plot.get("zone", "") != "" or town.power_route(hub, id).is_empty():
			continue
		town.unlock_district(BasinEconomy.district_at(cell))
		plot.kind = infill[cell]
		plot.work = 0
		plot.model_variant = posmod(cell.y, 3)
		plot.valley_frontage = true
		town.grid[hub + ":" + id] = [hub, id]
	anchor.compact_neighborhoods = true
	anchor.erase("solar_daytime_covered")
	town.invalidate_power_routes()


static func add_solar_expansion(town: BasinEconomy) -> void:
	var hub: String = BasinEconomy.SITE_INDEX[Vector2i(1, 1)]
	var service_hub: Dictionary = town.plots[hub]
	if service_hub.kind != "hub":
		return
	if not service_hub.get("solar_expansion_added", false):
		install_solar(town, hub, [Vector2i(7, 5), Vector2i(7, 7), Vector2i(7, 9)], 3)
		service_hub.solar_expansion_added = true
	if service_hub.get("solar_daytime_covered", false):
		return
	for component: Array in town.active_power_groups(town.completed_road_sites()):
		if not component.has(hub):
			continue
		var demand := 0
		var solar := 0
		for id: String in component:
			var kind: String = town.plots[id].kind
			demand += int(BasinEconomy.TYPES.get(kind, [0, 0])[1])
			if kind == "solar" and town.has_road_access(id):
				solar += BasinEconomy.SOLAR_CAPACITY
		var needed := maxi(0, ceili(float(demand - solar) / BasinEconomy.SOLAR_CAPACITY))
		var placed := install_solar(town, hub, [
			Vector2i(8, -3), Vector2i(8, -2), Vector2i(8, 1), Vector2i(8, 3),
			Vector2i(9, 5), Vector2i(9, 6), Vector2i(9, 7), Vector2i(9, 8), Vector2i(9, 9),
			Vector2i(-5, 5), Vector2i(-5, 6), Vector2i(-5, 7), Vector2i(-5, 8), Vector2i(-5, 9)
		], needed)
		if placed == needed:
			service_hub.solar_daytime_covered = true
		return


static func install_solar(town: BasinEconomy, hub: String, cells: Array[Vector2i], requested: int) -> int:
	var placed := 0
	for cell: Vector2i in cells:
		if placed == requested:
			break
		var id: String = BasinEconomy.SITE_INDEX[cell]
		var plot: Dictionary = town.plots[id]
		if plot.kind != "" or plot.get("zone", "") != "" or town.power_route(hub, id).is_empty():
			continue
		town.unlock_district(BasinEconomy.district_at(cell))
		plot.kind = "solar"
		plot.work = 0
		town.grid[hub + ":" + id] = [hub, id]
		placed += 1
	if placed > 0:
		town.invalidate_power_routes()
	return placed


static func add_night_district(town: BasinEconomy) -> void:
	var hub: String = BasinEconomy.SITE_INDEX[Vector2i(1, 1)]
	var anchor: Dictionary = town.plots[hub]
	if anchor.kind != "hub" or anchor.get("night_district_added", false):
		return
	var lane: Array[Vector2i] = [Vector2i(8, -4), Vector2i(8, 2)]
	for y in range(-9, 4):
		lane.append(Vector2i(9, y))
	var added_roads: Array[Vector2i] = []
	for cell: Vector2i in lane:
		var id: String = BasinEconomy.SITE_INDEX[cell]
		var plot: Dictionary = town.plots[id]
		if plot.kind == "" and plot.get("zone", "") == "":
			town.unlock_district(BasinEconomy.district_at(cell))
			plot.kind = "road"
			plot.work = 0
			added_roads.append(cell)
	town.street_revision += 1
	var connected := town.connected_road_cells()
	for cell: Vector2i in added_roads:
		if not connected.has(cell):
			town.plots[BasinEconomy.SITE_INDEX[cell]].kind = ""
	town.street_revision += 1
	for y in range(-9, -2):
		install_night_site(town, hub, Vector2i(8, y), "wind_turbine")
	for y in range(-9, -3):
		install_night_site(town, hub, Vector2i(10, y), "wind_turbine")
	var housing := 0
	for y in range(-3, 4):
		if install_night_site(town, hub, Vector2i(10, y), "apartments" if y % 3 == 0 else "house"):
			housing += 1
	town.invalidate_power_routes()
	var demand := 0
	var wind := 0
	for component: Array in town.active_power_groups(town.completed_road_sites()):
		if not component.has(hub):
			continue
		for id: String in component:
			var kind: String = town.plots[id].kind
			demand += int(BasinEconomy.TYPES.get(kind, [0, 0])[1])
			if kind == "wind_turbine" and town.has_road_access(id):
				wind += BasinEconomy.WIND_CAPACITY
		break
	var candidates: Array[Vector2i] = []
	for cell: Vector2i in town.connected_road_cells():
		for neighbor: Vector2i in BasinEconomy.road_neighbors(cell):
			if BasinEconomy.SITE_INDEX.has(neighbor) and neighbor not in candidates:
				candidates.append(neighbor)
	candidates.sort_custom(func(a: Vector2i, b: Vector2i):
		return Vector2(a - Vector2i(9, -6)).length_squared() < Vector2(b - Vector2i(9, -6)).length_squared())
	for cell: Vector2i in candidates:
		if housing >= 7:
			break
		if cell.y < -5 or cell.y > 3:
			continue
		var kind := "apartments" if housing % 3 == 0 else "house"
		if install_night_site(town, hub, cell, kind):
			housing += 1
			demand += int(BasinEconomy.TYPES[kind][1])
	for cell: Vector2i in candidates:
		if wind >= demand:
			break
		if install_night_site(town, hub, cell, "wind_turbine"):
			wind += BasinEconomy.WIND_CAPACITY
	town.invalidate_power_routes()
	anchor.night_district_added = wind >= demand


static func install_night_site(town: BasinEconomy, hub: String, cell: Vector2i, kind: String) -> bool:
	var id: String = BasinEconomy.SITE_INDEX[cell]
	var plot: Dictionary = town.plots[id]
	if plot.kind != "" or plot.get("zone", "") != "" or town.power_route(hub, id).is_empty():
		return false
	town.unlock_district(BasinEconomy.district_at(cell))
	plot.kind = kind
	plot.work = 0
	if kind in ["house", "apartments"]:
		plot.model_variant = posmod(cell.y, 3)
		plot.valley_frontage = true
	town.grid[hub + ":" + id] = [hub, id]
	return true
