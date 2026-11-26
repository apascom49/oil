extends SceneTree

const Economy = preload("res://game/economy.gd")
const BasinView = preload("res://game/basin_view.gd")
const ClockScript = preload("res://offline_clock.gd")

func _initialize() -> void:
	call_deferred("_verify")

func check(met: bool, description: String) -> bool:
	if not met:
		push_error(description)
		quit(1)
	return met


func supply_project(city: BasinEconomy, kind: String) -> void:
	var bill := city.construction_supplies(kind)
	for item: String in bill:
		city.industry.add_product(city, item, int(bill[item]))

func _verify() -> void:
	var town := Economy.new()
	var starting_cash: int = town.stock.cash
	if not check(town.build("5", "house") == Economy.ROAD_ACCESS_NEEDED and town.stock.cash == starting_cash,
		"Construction needs a connected street before it can charge cash"):
		return
	town.lay_roads(["2", "5"])
	town.buy("1")
	town.survey("1")
	town.build("1", "pumpjack")
	town.build("8", "tank")
	town.connect_sites("1", "8", true)
	for step in range(30):
		town.simulate()
	if not check(town.active("1") and town.stock.oil == 0, "A disconnected pump must stay idle"):
		return
	town.connect_sites("4", "1", false)
	town.connect_sites("1", "8", false)
	town.simulate()
	if not check(town.stock.oil == 1 and town.served == 14, "Power and pipe should enable oil production"):
		return
	town.upgrade("1")
	town.simulate()
	if not check(town.stock.oil == 3, "Upgrade should increase extraction"):
		return
	town.sell("oil")
	if not check(town.stock.oil == 0, "Sale should debit inventory"):
		return
	var restored := Economy.new()
	restored.restore(JSON.parse_string(JSON.stringify(town.snapshot(100))))
	var report: Dictionary = await ClockScript.replay(self, 100, 120, restored.offline_step())
	if not check(report.simulated_seconds == 20 and restored.stock.oil == 40, "Offline replay should match live ticks"):
		return
	for step in range(20):
		town.simulate()
	if not check(town.stock == restored.stock, "Online and offline stocks should match"):
		return
	if not check(restored.plots.size() == 550 and restored.plots["4"].kind == "hub",
		"Legacy saves should keep the hub and gain new parcels"):
		return
	var start_city := Economy.new()
	start_city.lay_roads(["1", "7", "8", "11", "28", "25", "22"])
	var initial_fuel: int = start_city.stock.fuel
	for second in range(310):
		start_city.simulate()
	if not check(start_city.stock.fuel == initial_fuel, "An empty starting city must not consume generator fuel"):
		return
	start_city.build("5", "house")
	for second in range(70):
		start_city.simulate()
	if not check(start_city.stock.cash == 1400 - 175 - 150 and start_city.plots["5"].get("level", 0) == 0
		and not start_city.plots["5"].powered and start_city.stock.fuel == initial_fuel,
		"A house must wait for electricity before earning income or upgrading"):
		return
	var balance_before_link: int = start_city.stock.cash
	start_city.connect_sites("4", "not-a-plot", false)
	if not check(start_city.stock.cash == balance_before_link and start_city.grid.is_empty(),
		"A missing electrical endpoint must leave the balance and grid unchanged"):
		return
	start_city.connect_sites("4", "5", false)
	start_city.tick = 479
	start_city.simulate()
	if not check(start_city.plots["5"].powered and start_city.stock.fuel == initial_fuel - 1
		and start_city.stock.cash == 1067 and start_city.residents == 4,
		"Generator fuel must be spent when it serves a connected load"):
		return
	var street: Vector2i = start_city.power_route("4", "5")[0]
	var road_pole := start_city.road_pole_position(street)
	start_city.plots["6"].kind = "school"
	start_city.lay_roads(["3"])
	start_city.connect_power_tap("6", road_pole)
	start_city.refresh_service_connections()
	if not check(start_city.plots["6"].powered and start_city.power_layout().taps.get("6") == street,
		"A building beside a connected road should be able to attach to an existing roadside pole"):
		return
	start_city.demolish(Economy.SITE_INDEX[street])
	start_city.refresh_service_connections()
	if not check(not start_city.plots["6"].powered and not start_city.power_layout().taps.has("6")
		and start_city.power_taps.has("6"), "Removing a supporting road should disconnect its poles and preserve the saved link"):
		return
	start_city.lay_roads([Economy.SITE_INDEX[street]])
	start_city.refresh_service_connections()
	if not check(start_city.plots["6"].powered, "Restoring the street should restore the electrical connection"):
		return
	start_city.demolish("6")
	supply_project(start_city, "solar")
	start_city.build("10", "solar")
	start_city.connect_sites("4", "10", false)
	start_city.plots["10"].work = 0
	start_city.tick = 489
	start_city.simulate()
	if not check(start_city.plots["5"].powered and start_city.stock.fuel == initial_fuel - 1,
		"Daytime solar generation must supply the load before consuming generator fuel"):
		return
	var wire_test := Economy.new()
	wire_test.lay_roads(["3", "6", "7", "10", "11", "28", "25", "22"])
	wire_test.plots["5"].kind = "house"
	wire_test.plots["8"].kind = "solar"
	wire_test.plots["9"].kind = "field"
	wire_test.connect_sites("5", "9", false)
	wire_test.simulate()
	if not check(wire_test.plots["9"].powered and not wire_test.power_wire_live("5", "9"),
		"An isolated wire with a zero-demand endpoint must stay dark"):
		return
	wire_test.connect_sites("8", "9", false)
	if not check(wire_test.power_wire_live("9", "5") and wire_test.power_wire_live("8", "9"),
		"A solar source must energize every completed link in its component as soon as it is connected"):
		return
	wire_test.manage("8")
	if not check(not wire_test.power_wire_live("9", "5"), "A paused source must darken the circuit immediately"):
		return
	wire_test.manage("8")
	wire_test.tick = Economy.SOLAR_DAYLIGHT_TICKS
	if not check(not wire_test.power_wire_live("9", "5"), "An unbacked solar circuit must go dark after sunset"):
		return
	wire_test.stock.fuel = 0
	wire_test.connect_sites("4", "5", false)
	if not check(not wire_test.power_wire_live("4", "5"), "An empty generator must not energize the circuit"):
		return
	wire_test.stock.fuel = 5
	var restored_wire_test := Economy.new()
	restored_wire_test.restore(JSON.parse_string(JSON.stringify(wire_test.snapshot(120))))
	if not check(wire_test.power_wire_live("4", "5") and restored_wire_test.power_wire_live("9", "5"),
		"A refueled generator and a freshly restored active circuit must show live links"):
		return
	var expansion := Economy.new()
	expansion.stock.cash = 10000
	var south := str(Economy.SITE_INDEX[Vector2i(1, 5)])
	var remote := str(Economy.SITE_INDEX[Vector2i(10, 1)])
	var east := str(Economy.SITE_INDEX[Vector2i(5, 1)])
	expansion.buy(remote)
	if not check(not expansion.plots[remote].owned and expansion.stock.cash == 10000,
		"Non-adjacent districts should not be purchasable"):
		return
	expansion.buy(east)
	expansion.buy(remote)
	expansion.buy(south)
	if not check(expansion.plots["32"].owned and expansion.plots["33"].owned
		and expansion.plots[remote].owned and expansion.stock.cash == 10000 - 3 * Economy.DISTRICT_PRICE,
		"One payment per district unlocks all its plots and permits further adjacent expansion"):
		return
	var before_invalid: int = expansion.stock.cash
	expansion.plots["1"].owned = true
	expansion.build("1", "house")
	if not check(expansion.stock.cash == before_invalid and expansion.plots["1"].kind == "",
		"Extraction area must reject urban buildings without charging cash"):
		return
	expansion.plots["5"].owned = true
	expansion.lay_roads(["1", "3", "6", "9", "8", "11", "10", "28", "25", "22"])
	for service: String in ["hospital", "school", "market"]:
		supply_project(expansion, service)
	expansion.build("2", "hospital")
	expansion.build("5", "school")
	expansion.build("7", "market")
	var farm_id: String = Economy.SITE_INDEX[Vector2i(4, 2)]
	expansion.build(farm_id, "cornfield")
	expansion.build("32", "road")
	expansion.build("33", "road")
	if not check(expansion.plots["5"].kind == "school" and expansion.plots["2"].kind == "hospital"
		and expansion.plots[farm_id].kind == "cornfield" and expansion.active("32") and expansion.active("33"),
		"City services, crops and adjacent roads should be placeable"):
		return
	expansion.plots["7"].work = 0
	expansion.stock.crop = 10
	expansion.simulate()
	expansion.market_trade("7", "crop")
	if not check(expansion.stock.crop == 10, "An unpowered market cannot export"):
		return
	expansion.connect_sites("4", "7", false)
	expansion.simulate()
	expansion.market_trade("7", "crop")
	if not check(expansion.stock.crop == 0, "A powered market can export stock"):
		return
	var planning := Economy.new()
	if not check(not planning.legacy_starter_road and planning.connected_road_cells().is_empty()
		and not planning.road_access("5", {}), "A fresh city must start without built or virtual roads"):
		return
	var older_save := planning.snapshot(0)
	older_save.erase("legacy_starter_road")
	var migrated := Economy.new()
	migrated.restore(older_save)
	if not check(not migrated.legacy_starter_road, "An untouched legacy start should load without the starter street"):
		return
	planning.stock.cash = 5000
	var locked := str(Economy.SITE_INDEX[Vector2i(5, 0)])
	var selection: Array[String] = ["1", locked]
	planning.designate(selection, "housing")
	if not check(not planning.plots[locked].owned and not planning.plots[locked].has("zone"),
		"Zoning must not claim locked parcels"):
		return
	planning.buy("3")
	planning.buy("5")
	planning.buy("7")
	for step in range(25):
		planning.simulate()
	if not check(planning.plots["1"].kind == "", "Zoned lots without a road must remain vacant"):
		return
	planning.buy("0")
	var road_price: int = Economy.TYPES["road"][0]
	var road_budget: int = planning.stock.cash
	planning.lay_roads(["3", "4"])
	if not check(planning.stock.cash == road_budget and planning.plots["3"].kind == "",
		"An occupied road route must leave every plot and balance unchanged"):
		return
	planning.lay_roads(["0", "3", "6", "9", "10", "11", "8", "3"])
	if not check(planning.stock.cash == road_budget - 7 * road_price and planning.connected_road_cells().size() == 7,
		"First street must connect to the hub and charge once for each new road cell"):
		return
	var current_save := planning.snapshot(0)
	var current_roundtrip := Economy.new()
	current_roundtrip.restore(current_save)
	if not check(not current_roundtrip.legacy_starter_road and current_roundtrip.connected_road_cells().size() == 7,
		"A save reload must only reconnect the player's own roads"):
		return
	current_save.erase("legacy_starter_road")
	migrated.restore(current_save)
	if not check(migrated.legacy_starter_road, "A previously played legacy save must keep its starter frontage"):
		return
	planning.lay_roads(["3", "6", "9"])
	if not check(planning.stock.cash == road_budget - 7 * road_price,
		"Passing over existing streets must be free"):
		return
	var river := Economy.new()
	river.buy("31")
	river.lay_roads(["31", "9", "6", "3"])
	if not check(river.road_problem(Vector2i(0, 4)) == "" and river.road_problem(Vector2i(2, 4)) != ""
		and river.connected_road_cells().has(Vector2i(0, 5)),
		"A street at each end of a bridge must connect across the river"):
		return
	planning.lay_roads(["19", "22", "25", "28"])
	planning.designate(["2"], "industrial")
	planning.designate(["7"], "agricultural")
	planning.designate(["4"], "exploration")
	for step in range(45):
		planning.simulate()
	planning.connect_sites("4", "1", false)
	planning.connect_sites("4", "2", false)
	for step in range(65):
		planning.simulate()
	if not check(planning.plots["1"].kind == "house" and planning.plots["1"].level >= 1
		and planning.plots["2"].kind == "workshop" and planning.stock.goods == 0
		and planning.plots["7"].kind == "field" and planning.plots["4"].kind == "hub",
		"Zones must develop gradually; workshops wait for a recipe and exploration stays reserved"):
		return
	planning.plant("7", "cornfield")
	planning.simulate()
	if not check(planning.plots["7"].growth == 0, "A new crop must wait for water"):
		return
	supply_project(planning, "water_tank")
	planning.build("20", "water_tank")
	var intake := "27"
	planning.buy(intake)
	supply_project(planning, "intake")
	planning.build(intake, "intake")
	planning.connect_sites("4", "20", false)
	var balance: int = planning.stock.cash
	planning.connect_irrigation(intake, "7")
	planning.connect_irrigation("2", intake)
	if not check(planning.stock.cash == balance and planning.irrigation_pipes.is_empty(),
		"A direct pump-to-field or reversed flow cannot be built or charged"):
		return
	planning.connect_irrigation(intake, "20")
	planning.connect_irrigation("20", "7")
	planning.connect_irrigation(intake, "20")
	if not check(planning.stock.cash == balance - 2 * Economy.IRRIGATION_PIPE_PRICE and planning.irrigation_pipes.size() == 2,
		"Only new irrigation pipes cost cash"):
		return
	for step in range(35):
		planning.simulate()
	if not check(planning.water_tank_level("20") == 0 and planning.plots["7"].growth == 0,
		"An unpowered pump cannot fill a tank or grow crops"):
		return
	planning.connect_sites("4", intake, false)
	planning.simulate()
	if not check(planning.water_tank_level("20") == Economy.INTAKE_THROUGHPUT - 1
		and planning.plots["7"].growth == 2 and planning.irrigation_flowing(intake, "20")
		and planning.irrigation_flowing("20", "7"), "Powered pump should deliver water through both links"):
		return
	for step in range(65):
		planning.simulate()
	planning.harvest("7")
	if not check(planning.stock.crop == 0 and int(planning.waiting_grain.get("7", 0)) == 16
		and planning.plots["7"].planted and planning.plots["7"].growth >= 60,
		"A harvest order must leave the ripe crop standing until the truck loads it"):
		return
	var branching := Economy.new()
	branching.buy("27")
	branching.lay_roads(["3", "6", "8", "11", "25", "28", "27", "22", "19", "2", "1"])
	branching.plots["9"].kind = "intake"
	branching.plots["7"].kind = "water_tank"
	for target: String in ["5", "10"]:
		branching.plots[target].kind = "field"
		branching.plots[target].planted = true
	branching.connect_irrigation("9", "7")
	var branch_point := Vector3.ONE
	var cash_before_branches: int = branching.stock.cash
	branching.connect_irrigation_branch("9:7", "5", branch_point)
	branching.connect_irrigation_branch("7:5", "10", branch_point)
	branching.connect_irrigation_branch("7:5", "10", branch_point)
	branching.connect_irrigation_branch("missing", "10", branch_point)
	if not check(branching.stock.cash == cash_before_branches - 2 * Economy.IRRIGATION_PIPE_PRICE
		and branching.irrigation_junctions.size() == 2, "Only valid new branches must be charged"):
		return
	branching.connect_sites("4", "9", false)
	branching.connect_sites("4", "7", false)
	branching.simulate()
	if not check(branching.irrigation_flowing("7", "5") and branching.irrigation_flowing("7", "10"),
		"Both branch types must receive water from their shared reservoir"):
		return
	var branch_roundtrip := Economy.new()
	branch_roundtrip.restore(JSON.parse_string(JSON.stringify(branching.snapshot(120))))
	if not check(branch_roundtrip.irrigation_junctions["7:10"].parent == "7:5"
		and branch_roundtrip.irrigation_junctions["7:5"].point == [1.0, 1.0, 1.0],
		"Branch source and exact junction must survive the save"):
		return
	branch_roundtrip.demolish("5")
	if not check(branch_roundtrip.irrigation_pipes.has("9:7")
		and branch_roundtrip.irrigation_pipes.size() == 1 and branch_roundtrip.irrigation_junctions.is_empty(),
		"Removing a parent pipe must clear only its dependent branches"):
		return
	var irrigation_save: Dictionary = JSON.parse_string(JSON.stringify(planning.snapshot(120)))
	var restored_irrigation := Economy.new()
	restored_irrigation.restore(irrigation_save)
	if not check(restored_irrigation.water_tank_level("20") == Economy.WATER_TANK_CAPACITY
		and restored_irrigation.irrigation_pipes == planning.irrigation_pipes,
		"Irrigation storage and both physical links must survive a save"):
		return
	restored_irrigation.manage(intake)
	restored_irrigation.collect_field_grain("7")
	restored_irrigation.plant("7", "field")
	for second in Economy.FARM_BED_COUNT * Economy.SEED_BED_SECONDS:
		restored_irrigation.simulate()
	restored_irrigation.simulate()
	if not check(restored_irrigation.plots["7"].growth == 2
		and restored_irrigation.water_tank_level("20") == Economy.WATER_TANK_CAPACITY - 1,
		"A stopped pump must leave stored water usable by its linked field"):
		return
	restored_irrigation.demolish("20")
	if not check(restored_irrigation.water_tank_level("20") == 0 and restored_irrigation.irrigation_pipes.is_empty(),
		"Removing a water tank must remove linked pipes and stored water"):
		return
	var legacy_farm := Economy.new()
	legacy_farm.lay_roads(["3", "6"])
	legacy_farm.plots["7"].kind = "field"
	legacy_farm.stock.water = 2
	var legacy_farm_save := legacy_farm.snapshot(0)
	legacy_farm_save.erase("irrigation_pipes")
	var restored_legacy_farm := Economy.new()
	restored_legacy_farm.restore(legacy_farm_save)
	for step in range(3):
		restored_legacy_farm.simulate()
	if not check(restored_legacy_farm.stock.water == 0 and restored_legacy_farm.plots["7"].growth == 2,
		"Old farms keep their saved water and cannot refill it without irrigation"):
		return
	var offline_zoning := Economy.new()
	offline_zoning.lay_roads(["5", "8"])
	offline_zoning.designate(["7", "11"], "housing")
	var fast_city := Economy.new()
	fast_city.restore(JSON.parse_string(JSON.stringify(offline_zoning.snapshot(100))))
	var fast_step := fast_city.offline_step()
	for second in range(120):
		offline_zoning.simulate()
		fast_step.call()
	if not check(fast_city.stock == offline_zoning.stock and fast_city.plots == offline_zoning.plots,
		"Skipping unused parcels offline must preserve new construction, upgrades and income"):
		return
	planning.demolish("1")
	for step in range(35):
		planning.simulate()
	if not check(planning.plots["1"].kind == "" and planning.plots["1"].hold,
		"Demolished buildings must not immediately return"):
		return
	planning.manage("1")
	for step in range(30):
		planning.simulate()
	if not check(planning.plots["1"].kind == "house", "Resuming a planned parcel should rebuild"):
		return
	var visual := BasinView.new()
	root.add_child(visual)
	var view_city := Economy.new()
	view_city.lay_roads(["1", "5", "6", "11"])
	var kinds := ["house", "solar", "refinery", "field", "market", "intake", "drill", "workshop"]
	for i in range(kinds.size()):
		var location := str([0, 2, 3, 9, 7, 10, 12, 8][i])
		view_city.plots[location].kind = kinds[i]
	view_city.plots["25"].kind = "pumpjack"
	view_city.plots["25"].work = 20
	view_city.plots["30"].kind = "school"
	view_city.plots["31"].kind = "hospital"
	view_city.connect_sites("4", "2", false)
	view_city.refresh_service_connections()
	visual.redraw(view_city, "2")
	await process_frame
	if not check(visual.models.get_child_count() >= 12 and visual.links.get_child_count() > 0, "All parcels and grid geometry should instantiate"):
		return
	print("Passed: claim, survey, construction, pipe, grid, upgrade, sale, save round-trip, offline parity, zoning, locked purchase, housing upgrades, industry, irrigation, planting and removal.")
	quit()
