extends RefCounted

# West to east, from the northern works to the southern farm lane.
const ORIGIN := Vector2i(-3, -5)
const ROWS := [
	"mahMahsOTRD",
	"===========",
	"=ha=hh=awS=",
	"===========",
	"=sh=pp=hP=F",
	"=hh=pp=ah=B",
	"====H======",
	"=ah=hM=hh=i",
	"===========",
	"...........",
	"==========.",
	"=cf=fc=fc=.",
	"==========.",
	"=gc=ft=cg=.",
	"==========.",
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
			if kind == "park":
				plot.garden_corner = [column - 4, row - 4]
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
		for field: String in locations[kind]:
			town.connect_irrigation(locations.water_tank[0], field)
	add_solar_expansion(town)
	town.tick = 48
	town.simulate()


static func add_solar_expansion(town: BasinEconomy) -> void:
	var hub: String = BasinEconomy.SITE_INDEX[Vector2i(1, 1)]
	if town.plots[hub].kind != "hub" or town.plots[hub].get("solar_expansion_added", false):
		return
	for cell: Vector2i in [Vector2i(7, 5), Vector2i(7, 7), Vector2i(7, 9)]:
		var id: String = BasinEconomy.SITE_INDEX[cell]
		var plot: Dictionary = town.plots[id]
		if plot.kind != "" or plot.get("zone", "") != "" or town.power_route(hub, id).is_empty():
			continue
		town.unlock_district(BasinEconomy.district_at(cell))
		plot.kind = "solar"
		plot.work = 0
		town.grid[hub + ":" + id] = [hub, id]
	town.plots[hub].solar_expansion_added = true
	town.invalidate_power_routes()
