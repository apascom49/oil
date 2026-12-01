extends RefCounted

const LIVESTOCK_LOAD_SECONDS := 16
const LIVESTOCK_UNLOAD_SECONDS := 11
const LIVESTOCK_PRICES := {"cow_pen": 95, "sheep_pen": 55, "horse_pen": 125,
	"llama_pen": 75, "zebra_pen": 110, "chicken_pen": 18}

const Data = preload("res://game/industry.gd")
const Extraction = preload("res://game/extraction_state.gd")

var products: Dictionary = {}
var recovered: Dictionary = {}
var recovered_fuel: Dictionary = {}
var jobs: Dictionary = {}
var next_ore := 0
var mine_truck_stop := "4"
var factory_retry_tick: Dictionary = {}
var mine_retry_tick := 0
var oil_retry_tick := 0
var fuel_retry_tick := 0
var road_version := -1


func product_amount(city, kind: String) -> int:
	return int(city.stock.fertilizer) if kind == "fertilizer" else int(products.get(kind, 0))


func add_product(city, kind: String, amount: int) -> void:
	if kind == "fertilizer":
		city.stock.fertilizer += amount
	else:
		products[kind] = product_amount(city, kind) + amount


func silo_stock(plot: Dictionary) -> int:
	return int(plot.get("ore_stock", 0))


func city_ore_totals(city) -> Dictionary:
	var counts := {}
	for plot: Dictionary in city.plots.values():
		var ore: String = Data.SILOS.get(plot.kind, "")
		if ore != "":
			counts[ore] = int(counts.get(ore, 0)) + silo_stock(plot)
	return counts


func factory_stock(plot: Dictionary, ore: String) -> int:
	return int(plot.get("factory_stock", {}).get(ore, 0))


func recipe_raw_ready(plot: Dictionary, recipe: Dictionary) -> bool:
	for ore: String in recipe.raw:
		if factory_stock(plot, ore) < int(recipe.raw[ore]):
			return false
	return true


func salvage(plot: Dictionary) -> void:
	if Data.SILOS.has(plot.kind):
		recover(Data.SILOS[plot.kind], silo_stock(plot))
	elif plot.kind == "workshop":
		for ore: String in Extraction.ORES:
			recover(ore, factory_stock(plot, ore))
	elif plot.kind == "refinery":
		for kind: String in Data.PETROLEUM_PRODUCTS:
			recover_fuel(kind, int(plot.get("petroleum", {}).get(kind, 0)))
	elif plot.kind == "fuel_station":
		recover_fuel("gasoline", int(plot.get("station_gasoline", 0)))


func recover(ore: String, units: int) -> void:
	if units > 0:
		recovered[ore] = int(recovered.get(ore, 0)) + units


func recover_fuel(kind: String, units: int) -> void:
	if units > 0:
		recovered_fuel[kind] = int(recovered_fuel.get(kind, 0)) + units


func advance(city, buildings: Array[String]) -> void:
	var silos := {}
	var factories: Array[String] = []
	var oil_tanks: Array[String] = []
	var refineries: Array[String] = []
	var stations: Array[String] = []
	for id: String in buildings:
		var plot: Dictionary = city.plots[id]
		if Data.SILOS.has(plot.kind):
			silos[id] = Data.SILOS[plot.kind]
		elif plot.kind == "workshop" and plot.get("powered", false):
			factories.append(id)
		elif plot.kind == "tank" and plot.get("powered", false):
			oil_tanks.append(id)
		elif plot.kind == "refinery" and plot.get("powered", false):
			refineries.append(id)
		elif plot.kind == "fuel_station" and plot.get("powered", false):
			stations.append(id)
	if road_version != city.street_revision:
		road_version = city.street_revision
		factory_retry_tick.clear()
		mine_retry_tick = 0
		oil_retry_tick = 0
		fuel_retry_tick = 0
	var livestock_dispatched := false
	for key: String in jobs.keys():
		if key == "oil":
			advance_oil_truck(city, jobs[key], oil_tanks)
		elif jobs[key].kind == "fuel":
			advance_fuel_truck(city, key, jobs[key])
		elif jobs[key].kind == "livestock":
			var order: Dictionary = jobs[key]
			if livestock_dispatched:
				order.queued = true
				continue
			livestock_dispatched = true
			if order.erase("queued"):
				order.road_version = -1
			advance_livestock_sale(city, key, order)
		else:
			advance_job(city, key, jobs[key])
	for id: String in refineries:
		store_recovered_fuel(city, id)
	if not stations.is_empty() and city.tick >= fuel_retry_tick and city.stock.fuel > 0:
		fuel_retry_tick = city.tick + 3
		var incoming := {}
		for job: Dictionary in jobs.values():
			if job.kind == "fuel" and job.phase != "returning":
				incoming[job.to] = true
		for id: String in refineries:
			if not jobs.has("fuel:" + id):
				send_fuel_truck(city, id, stations, incoming)
	if not jobs.has("oil") and not oil_tanks.is_empty() and city.tick >= oil_retry_tick:
		oil_retry_tick = city.tick + 3
		send_oil_truck(city, oil_tanks)
	for id: String in silos:
		var ore: String = silos[id]
		var plot: Dictionary = city.plots[id]
		var room := Data.SILO_CAPACITY - silo_stock(plot)
		if jobs.has("mine") and jobs.mine.home == id:
			room -= int(jobs.mine.amount)
		var amount := mini(maxi(0, room), int(recovered.get(ore, 0)))
		if amount > 0:
			plot.ore_stock = silo_stock(plot) + amount
			recovered[ore] -= amount
	if not jobs.has("mine") and not silos.is_empty() and city.tick >= mine_retry_tick:
		mine_retry_tick = city.tick + 3
		send_mine_truck(city, silos)

	var reserved := {}
	for job: Dictionary in jobs.values():
		if job.kind != "factory":
			continue
		for order: Dictionary in job.orders:
			reserved[order.site] = int(reserved.get(order.site, 0)) + int(order.amount)
	for id: String in factories:
		var plot: Dictionary = city.plots[id]
		var recipe: Dictionary = Data.RECIPES.get(plot.get("recipe", ""), {})
		if recipe.is_empty():
			continue
		produce(city, id, plot, recipe)
		var key := "factory:" + id
		if not jobs.has(key) and city.tick >= int(factory_retry_tick.get(id, 0)):
			factory_retry_tick[id] = city.tick + 3
			send_factory_truck(city, id, recipe, silos, reserved)


func produce(city, id: String, plot: Dictionary, recipe: Dictionary) -> void:
	var kind: String = plot.recipe
	var output := int(recipe.output)
	var residue := int(recipe.get("residue", 0))
	if product_amount(city, kind) + output > Data.PRODUCT_CAPACITY or not recipe_raw_ready(plot, recipe) or int(city.stock.crop_residue) < residue:
		return
	var oil := int(recipe.oil)
	var oil_source: String = city.factory_oil_source(id, oil) if oil > 0 else ""
	if oil > 0 and oil_source.is_empty():
		return
	plot.production = int(plot.get("production", 0)) + 1
	if plot.production < int(recipe.seconds):
		return
	if oil > 0:
		city.take_tank_oil(oil_source, oil)
	city.stock.crop_residue -= residue
	for ore: String in recipe.raw:
		plot.factory_stock[ore] -= int(recipe.raw[ore])
	add_product(city, kind, output)
	plot.production = 0


func oil_tank_route(city, from: String, tanks: Array[String]) -> Dictionary:
	var destination := ""
	var shortest: Array[Vector2i] = []
	var feeds_refinery := false
	for tank: String in tanks:
		if city.oil_tank_room(tank) == 0:
			continue
		var supplies_refinery: bool = city.oil_tank_feeds_refinery(tank)
		if feeds_refinery and not supplies_refinery:
			continue
		var path: Array[Vector2i] = city.freight_route(from, tank)
		if not path.is_empty() and (shortest.is_empty() or (supplies_refinery and not feeds_refinery) or path.size() < shortest.size()):
			destination = tank
			shortest = path
			feeds_refinery = supplies_refinery
	return {"tank": destination, "path": shortest}


func send_oil_truck(city, tanks: Array[String]) -> void:
	var oil: BasinExtraction = city.extraction
	if not oil.leased("oil") or oil.crude <= 0 or not city.operating(oil.oil_site):
		return
	var route := oil_tank_route(city, oil.oil_site, tanks)
	var home: String = route.tank
	if home == "":
		return
	var approach: Array[Vector2i] = city.freight_route(home, oil.oil_site)
	if approach.is_empty():
		return
	var trip := {"kind": "oil", "home": home, "orders": [], "cargo": {"oil": 0}}
	start_leg(city, trip, home, oil.oil_site, approach)
	jobs["oil"] = trip


func advance_oil_truck(city, job: Dictionary, tanks: Array[String]) -> void:
	var oil: BasinExtraction = city.extraction
	var cargo := int(job.cargo.oil)
	refresh_freight_route(city, job)
	if job.cells.is_empty() or city.tick < int(job.finish):
		return
	var room: int = city.oil_tank_room(job.home)
	if job.to == oil.oil_site:
		if not city.operating(oil.oil_site):
			return
		if not job.home in tanks or room == 0:
			var replacement := oil_tank_route(city, oil.oil_site, tanks)
			if replacement.tank == "":
				return
			job.home = replacement.tank
			room = city.oil_tank_room(job.home)
		var amount := mini(oil.crude, mini(Data.CITY_TANKER_CAPACITY, room))
		if amount == 0:
			return
		oil.crude -= amount
		job.cargo.oil = amount
		start_leg(city, job, oil.oil_site, job.home, city.freight_route(oil.oil_site, job.home))
	else:
		var delivered: int = city.store_tank_oil(job.home, cargo) if job.home in tanks else 0
		if delivered > 0:
			job.cargo.oil = cargo - delivered
			city.migrate_field_oil_connections(job.home)
		if int(job.cargo.oil) == 0:
			jobs.erase("oil")
		else:
			var replacement := oil_tank_route(city, job.home, tanks)
			if replacement.tank != "":
				var at: String = job.home
				job.home = replacement.tank
				start_leg(city, job, at, job.home, replacement.path)


func store_recovered_fuel(city, id: String) -> void:
	for kind: String in recovered_fuel.keys():
		var amount: int = recovered_fuel[kind]
		var stored := mini(amount, Data.PETROLEUM_CAPACITY - int(city.refinery_product_amount(id, kind)))
		if stored <= 0:
			continue
		city.refinery_products(id)[kind] = int(city.refinery_product_amount(id, kind)) + stored
		if stored == amount:
			recovered_fuel.erase(kind)
		else:
			recovered_fuel[kind] = amount - stored


func send_fuel_truck(city, id: String, stations: Array[String], incoming: Dictionary) -> void:
	if city.refinery_product_amount(id, "gasoline") < Data.CITY_FUEL_TRUCK_MIN_LOAD:
		return
	var destination := ""
	var shortest: Array[Vector2i] = []
	var lowest := Data.FUEL_STATION_REORDER
	for station: String in stations:
		var available: int = city.fuel_station_stock(station)
		if available > lowest or available >= Data.FUEL_STATION_REORDER or incoming.has(station):
			continue
		var route: Array[Vector2i] = city.freight_route(id, station)
		if route.is_empty() or (available == lowest and route.size() >= shortest.size()):
			continue
		destination = station
		shortest = route
		lowest = available
	if destination.is_empty():
		return
	var trip := {"kind": "fuel", "home": id, "orders": [], "cargo": {"gasoline": 0}, "phase": "loading"}
	start_leg(city, trip, id, destination, shortest)
	schedule_fuel_loading(trip)
	jobs["fuel:" + id] = trip
	incoming[destination] = true


func schedule_fuel_loading(job: Dictionary) -> void:
	job.started = job.depart
	job.depart += 3
	job.arrival += 3
	job.finish += 3


func advance_fuel_truck(city, key: String, job: Dictionary) -> void:
	var home: String = job.home
	var cargo := int(job.cargo.get("gasoline", 0))
	if city.plots.get(home, {}).get("kind", "") != "refinery":
		recover_fuel("gasoline", cargo)
		jobs.erase(key)
		return
	refresh_freight_route(city, job)
	var station: Dictionary = city.plots.get(job.to, {})
	match job.phase:
		"loading":
			if job.cells.is_empty() or station.get("kind", "") != "fuel_station" or not city.operating(job.to) or not city.operating(home) or city.stock.fuel < 1:
				jobs.erase(key)
				return
			if city.tick < int(job.depart):
				return
			var available: int = city.refinery_product_amount(home, "gasoline")
			var litres := mini(available, mini(Data.CITY_FUEL_TRUCK_CAPACITY, Data.FUEL_STATION_CAPACITY - city.fuel_station_stock(job.to)))
			if litres == 0:
				jobs.erase(key)
				return
			city.refinery_products(home).gasoline = available - litres
			city.stock.fuel -= 1
			job.cargo.gasoline = litres
			job.phase = "delivering"
		"delivering":
			if job.cells.is_empty() or city.tick < int(job.finish):
				return
			var stop: String = job.to
			if station.get("kind", "") == "fuel_station" and city.operating(stop):
				var available: int = city.fuel_station_stock(stop)
				var litres := mini(cargo, Data.FUEL_STATION_CAPACITY - available)
				station.station_gasoline = available + litres
				job.cargo.gasoline = cargo - litres
			job.phase = "returning"
			job.started = city.tick
			start_leg(city, job, stop, home, city.freight_route(stop, home))
		"returning":
			if job.cells.is_empty() or city.tick < int(job.finish):
				return
			var available: int = city.refinery_product_amount(home, "gasoline")
			var stored := mini(cargo, Data.PETROLEUM_CAPACITY - available)
			city.refinery_products(home).gasoline = available + stored
			recover_fuel("gasoline", cargo - stored)
			jobs.erase(key)


func send_mine_truck(city, silos: Dictionary) -> void:
	var mine: BasinExtraction = city.extraction
	if not mine.leased("mine") or not city.operating(mine.mine_site):
		return
	var approach: Array[Vector2i] = city.freight_route(mine_truck_stop, mine.mine_site)
	if approach.is_empty():
		return
	for offset in Extraction.ORES.size():
		var index := posmod(next_ore + offset, Extraction.ORES.size())
		var ore: String = Extraction.ORES[index]
		var amount := mine.ore_stock(ore)
		if amount <= 0:
			continue
		var destination := ""
		var path: Array[Vector2i] = []
		for silo: String in silos:
			if silos[silo] != ore or silo_stock(city.plots[silo]) >= Data.SILO_CAPACITY:
				continue
			var test: Array[Vector2i] = city.freight_route(silo, mine.mine_site)
			if not test.is_empty() and (path.is_empty() or test.size() < path.size()):
				path = test
				destination = silo
		if destination == "":
			continue
		amount = mini(amount, mini(Data.MINE_TRUCK_CAPACITY, Data.SILO_CAPACITY - silo_stock(city.plots[destination])))
		var trip := {"kind": "mine", "home": destination, "ore": ore, "amount": amount, "orders": [], "cargo": {}}
		start_leg(city, trip, mine_truck_stop, mine.mine_site, approach)
		jobs["mine"] = trip
		next_ore = (index + 1) % Extraction.ORES.size()
		return


func send_factory_truck(city, id: String, recipe: Dictionary, silos: Dictionary, reserved: Dictionary) -> void:
	var plot: Dictionary = city.plots[id]
	if product_amount(city, plot.recipe) + int(recipe.output) > Data.PRODUCT_CAPACITY or silos.is_empty():
		return
	var orders: Array[Dictionary] = []
	var current_stop := id
	for ore: String in recipe.raw:
		var units := int(recipe.raw[ore])
		var present := factory_stock(plot, ore)
		if present >= units * 2:
			continue
		var desired := mini(Data.FACTORY_CAPACITY, units * 4) - present
		var collected := 0
		while collected < desired:
			var nearest := ""
			var shortest: Array[Vector2i] = []
			for source: String in silos:
				if silos[source] != ore or orders.any(func(order: Dictionary) -> bool: return order.site == source):
					continue
				if silo_stock(city.plots[source]) <= int(reserved.get(source, 0)):
					continue
				var path: Array[Vector2i] = city.freight_route(current_stop, source)
				if not path.is_empty() and (shortest.is_empty() or path.size() < shortest.size()):
					nearest = source
					shortest = path
			if nearest == "":
				break
			var amount := mini(desired - collected, silo_stock(city.plots[nearest]) - int(reserved.get(nearest, 0)))
			orders.append({"site": nearest, "ore": ore, "amount": amount})
			collected += amount
			current_stop = nearest
		if present + collected < units:
			return
	if orders.is_empty():
		return
	var stop: String = orders[0].site
	var trip := {"kind": "factory", "home": id, "orders": orders, "cargo": {}}
	start_leg(city, trip, id, stop, city.freight_route(id, stop))
	jobs["factory:" + id] = trip
	for order: Dictionary in orders:
		reserved[order.site] = int(reserved.get(order.site, 0)) + int(order.amount)


func start_leg(city, job: Dictionary, from: String, to: String, path: Array[Vector2i]) -> void:
	var travel := 0
	if not path.is_empty():
		var distance := 5.0
		for index in range(1, path.size()):
			var first: Vector3 = city.street_center(path[index - 1])
			var second: Vector3 = city.street_center(path[index])
			distance += first.distance_to(second)
		travel = maxi(3, ceili(distance / Data.TRUCK_SPEED))
	job.from = from
	job.to = to
	job.cells = path
	job.road_version = city.street_revision
	job.depart = city.tick
	job.travel = travel
	job.arrival = city.tick + travel
	job.finish = int(job.arrival) + 2


func schedule_livestock_sale(city, pen_id: String, purchase := false) -> String:
	var key := "livestock:" + pen_id
	if jobs.has(key):
		return "شاحنة المواشي بهذا الطلب."
	var pen: Dictionary = city.plots[pen_id]
	if not city.operating(pen_id) or (pen.has("pen_pieces") and city.pen_boundary(pen).is_empty()):
		return "جهّز الحظيرة ووصلها بالطريق."
	if int(pen.get("animal_work", 0)) > 0:
		return "خلّي الراعي يكمّل شغله قبل التحميل."
	if purchase and city.herd_ages(pen).size() >= city.herd_capacity(pen):
		return "الحظيرة وصلت سعتها."
	if not purchase and city.herd_ages(pen).count(city.ANIMAL_GROWTH_TICKS) < 3:
		return "تحتاج ثلاثة حيوانات بالغة حتى تبيع واحد وتبقي زوج للتكاثر."
	for id: String in city.plots:
		if city.plots[id].kind != "market" or not city.operating(id):
			continue
		var route: Array[Vector2i] = city.freight_route(id, pen_id)
		if route.is_empty():
			continue
		var price := livestock_purchase_price(pen.kind) if purchase else 0
		if purchase and not city.pay(price):
			return "الرصيد ما يكفي لشراء الحيوان."
		var job := {"kind": "livestock", "home": pen_id, "buyer": id, "species": pen.kind,
			"phase": "purchase" if purchase else "pickup", "cargo": {}, "orders": [], "price": price}
		for existing: Dictionary in jobs.values():
			if existing.kind == "livestock":
				job.queued = true
				break
		start_leg(city, job, id, pen_id, route)
		job.finish = int(job.arrival) + (LIVESTOCK_UNLOAD_SECONDS if purchase else LIVESTOCK_LOAD_SECONDS)
		jobs[key] = job
		if job.get("queued", false):
			return "انضاف الطلب للدور. الشاحنة تطلع بعد ما تكمّل الرحلة الحالية."
		return "شاحنة السوق جايبة الحيوان للحظيرة." if purchase else "طلعت شاحنة المواشي من السوق."
	return "ماكو سوق شغّال واصل للحظيرة."


static func livestock_purchase_price(kind: String) -> int:
	return ceili(int(LIVESTOCK_PRICES[kind]) * 1.25)


func advance_livestock_sale(city, key: String, job: Dictionary) -> void:
	var pen: Dictionary = city.plots[job.home]
	if job.phase in ["pickup", "purchase"] and (pen.kind != job.species
			or (pen.has("pen_pieces") and city.pen_boundary(pen).is_empty())):
		city.stock.cash += int(job.get("price", 0))
		jobs.erase(key)
		return
	if job.phase == "purchase" and not city.operating(job.home):
		return
	if job.phase == "pickup" and not city.operating(job.home):
		jobs.erase(key)
		return
	if int(job.road_version) != city.street_revision or job.cells.is_empty():
		var route: Array[Vector2i] = city.freight_route(job.from, job.to)
		if route.is_empty():
			job.cells = route
			return
		start_leg(city, job, job.from, job.to, route)
		if job.phase == "pickup":
			job.finish = int(job.arrival) + LIVESTOCK_LOAD_SECONDS
		elif job.phase == "purchase":
			job.finish = int(job.arrival) + LIVESTOCK_UNLOAD_SECONDS
	if city.tick < int(job.finish):
		return
	if job.phase == "purchase_return":
		jobs.erase(key)
		return
	if job.phase == "purchase":
		var ages: Array = city.herd_ages(pen)
		if ages.size() < city.herd_capacity(pen):
			ages.append(city.ANIMAL_GROWTH_TICKS)
			pen.herd_ages = ages
			if ages.size() == 2:
				pen.next_birth = city.tick + city.ANIMAL_GROWTH_TICKS
		else:
			city.stock.cash += int(job.price)
		job.phase = "purchase_return"
		start_leg(city, job, job.home, job.buyer, city.freight_route(job.home, job.buyer))
		return
	if job.phase == "pickup":
		var ages: Array = city.herd_ages(pen)
		var adult := ages.rfind(city.ANIMAL_GROWTH_TICKS)
		if adult < 0:
			jobs.erase(key)
			return
		ages.remove_at(adult)
		pen.herd_ages = ages
		job.phase = "delivery"
		start_leg(city, job, job.home, job.buyer, city.freight_route(job.home, job.buyer))
		return
	if city.plots[job.buyer].kind != "market" or not city.operating(job.buyer):
		return
	city.stock.cash += int(LIVESTOCK_PRICES[job.species])
	jobs.erase(key)


func advance_job(city, key: String, job: Dictionary) -> void:
	var home: Dictionary = city.plots.get(job.home, {})
	var proper_home: bool = home.get("kind", "") == "workshop" if job.kind == "factory" else Data.SILOS.get(home.get("kind", ""), "") == job.ore
	if not proper_home:
		for ore: String in job.cargo:
			recover(ore, int(job.cargo[ore]))
		if job.kind == "mine":
			mine_truck_stop = job.from if city.has_road_access(job.from) else "4"
		jobs.erase(key)
		return
	if job.kind == "factory" and job.to != job.home:
		while not job.orders.is_empty():
			var order: Dictionary = job.orders[0]
			if Data.SILOS.get(city.plots[order.site].kind, "") == order.ore:
				break
			job.orders.pop_front()
		var next_stop: String = job.home if job.orders.is_empty() else job.orders[0].site
		if job.to != next_stop:
			start_leg(city, job, job.from, next_stop, city.freight_route(job.from, next_stop))
	refresh_freight_route(city, job)
	if job.cells.is_empty() or city.tick < int(job.finish):
		return
	if job.to == job.home:
		store_cargo(job, home)
		if job.kind == "mine":
			mine_truck_stop = job.home
		jobs.erase(key)
		return
	var at: String = job.to
	if job.kind == "mine":
		var ore: String = job.ore
		job.cargo[ore] = city.extraction.take_ore(ore, int(job.amount))
	else:
		var order: Dictionary = job.orders.pop_front()
		var plot: Dictionary = city.plots[at]
		var amount := mini(silo_stock(plot), int(order.amount))
		plot.ore_stock = silo_stock(plot) - amount
		job.cargo[order.ore] = int(job.cargo.get(order.ore, 0)) + amount
	var next_stop: String = job.home if job.orders.is_empty() else job.orders[0].site
	start_leg(city, job, at, next_stop, city.freight_route(at, next_stop))


func refresh_freight_route(city, job: Dictionary) -> void:
	if int(job.road_version) == int(city.street_revision):
		return
	var path: Array[Vector2i] = city.freight_route(job.from, job.to)
	if path != job.cells:
		start_leg(city, job, job.from, job.to, path)
		if job.get("phase", "") == "loading":
			schedule_fuel_loading(job)
	else:
		job.road_version = city.street_revision


func store_cargo(job: Dictionary, home: Dictionary) -> void:
	if job.kind == "mine":
		var ore: String = job.ore
		var amount := int(job.cargo.get(ore, 0))
		var stored := mini(amount, Data.SILO_CAPACITY - silo_stock(home))
		home.ore_stock = silo_stock(home) + stored
		recover(ore, amount - stored)
		return
	if not home.has("factory_stock"):
		home.factory_stock = {}
	for ore: String in job.cargo:
		var amount := int(job.cargo[ore])
		var current := factory_stock(home, ore)
		var stored := mini(amount, Data.FACTORY_CAPACITY - current)
		home.factory_stock[ore] = current + stored
		recover(ore, amount - stored)


func save_data() -> Dictionary:
	var saved_jobs := {}
	for key: String in jobs:
		var job: Dictionary = jobs[key].duplicate()
		var positions: Array = []
		for cell: Vector2i in job.cells:
			positions.append([cell.x, cell.y])
		job.cells = positions
		saved_jobs[key] = job
	return {"products": products, "recovered": recovered, "recovered_fuel": recovered_fuel,
		"jobs": saved_jobs, "next_ore": next_ore, "mine_stop": mine_truck_stop}


func restore(data: Dictionary, plots: Dictionary) -> void:
	products.clear()
	for item: String in data.get("products", {}):
		if Data.RECIPES.has(item):
			products[item] = maxi(0, int(data.products[item]))
	recovered.clear()
	for ore: String in data.get("recovered", {}):
		if ore in Extraction.ORES:
			recovered[ore] = maxi(0, int(data.recovered[ore]))
	recovered_fuel.clear()
	for kind: String in data.get("recovered_fuel", {}):
		if Data.PETROLEUM_PRODUCTS.has(kind):
			recover_fuel(kind, maxi(0, int(data.recovered_fuel[kind])))
	next_ore = posmod(int(data.get("next_ore", 0)), Extraction.ORES.size())
	mine_truck_stop = str(data.get("mine_stop", "4"))
	if not plots.has(mine_truck_stop):
		mine_truck_stop = "4"
	jobs.clear()
	factory_retry_tick.clear()
	mine_retry_tick = 0
	oil_retry_tick = 0
	fuel_retry_tick = 0
	road_version = -1
	for key: String in data.get("jobs", {}):
		var job: Dictionary = data.jobs[key].duplicate(true)
		if not plots.has(job.get("home", "")) or not plots.has(job.get("from", "")) or not plots.has(job.get("to", "")):
			if job.get("kind", "") == "fuel":
				recover_fuel("gasoline", int(job.get("cargo", {}).get("gasoline", 0)))
			continue
		var path: Array[Vector2i] = []
		for cell: Array in job.cells:
			path.append(Vector2i(int(cell[0]), int(cell[1])))
		job.cells = path
		for ore: String in job.cargo:
			job.cargo[ore] = int(job.cargo[ore])
		for order: Dictionary in job.orders:
			order.amount = int(order.amount)
		for field: String in ["started", "depart", "arrival", "finish", "travel", "amount"]:
			if job.has(field):
				job[field] = int(job[field])
		job.road_version = -1
		jobs[key] = job
