extends Node3D

const RESIDENTS := ["res://game/models/city_lod/men-casual.glb", "res://game/models/city_lod/women-casual.glb"]
const FarmWorkers = preload("res://game/farm_workers.gd")
const AnimalPens = preload("res://game/animal_pens.gd")
const FARM_TRUCK := "res://game/models/city_lod/Pickup Truck.glb"
const CAR_MODELS := [
	["res://game/models/city_lod/NormalCar1.glb", 1.62, .10],
	["res://game/models/city_lod/NormalCar2.glb", 1.49, .10],
	["res://game/models/city_lod/SUV.glb", 1.78, .14],
	["res://game/models/city_lod/Taxi.glb", 1.66, .11],
	[FARM_TRUCK, 1.81, .15],
]
const MINE_TRUCK := "res://game/models/traffic/ore-dump-truck.glb"
const CITY_OIL_TANKER := "res://game/models/traffic/city-oil-tanker.scn"
const FACTORY_TRUCK := "res://Asset Sources/Work Vehicles/Delivery Truck.glb"
const ORE_ROCK := "res://Asset Sources/nature/GLB/Rock2.glb"
const MINE_WHEELS: Array[String] = ["wheel_FL_mesh", "wheel_FR_mesh", "wheel_ML_mesh",
	"wheel_MR_mesh", "wheel_RL_mesh", "wheel_RR_mesh"]
const DESTINATIONS := ["market", "school", "hospital", "park", "field", "grain_silo", "hub"]
const CAR_TANK_LITRES := 24.0
const CAR_FUEL_PER_METRE := .035
const CAR_FUEL_RESERVE := 1.5
const CAR_REFUEL_SECONDS := 2.6
const LANE_OFFSET := .44
const WHEEL_HEIGHT := .045
const TURN_GRID_SPACING := 3.5
const TURN_CLEARANCE := 2.7
const YIELD_UPDATE := .18
const YIELD_CLEARANCE := 4.2
const DRIVEWAY_RADIUS := 3.75
const DRIVEWAY_DEPARTURE_LENGTH := 4.45
const DRIVEWAY_ARRIVAL_APPROACH := 6.2
const PICKUP_BED_FLOOR := .250
const LIVESTOCK_TRUCK_SCALE := .88
const LIVESTOCK_BED := Vector3(0, PICKUP_BED_FLOOR, -.39) * LIVESTOCK_TRUCK_SCALE
const LIVESTOCK_RAMP := Vector3(0, .06, -1.45) * LIVESTOCK_TRUCK_SCALE
const PARK_CELLS := [Vector2i(0, -1), Vector2i(1, -1), Vector2i(2, -1), Vector2i(2, 0)]
const PARK_ENTRANCES := [Vector2i(-1, -1), Vector2i(2, 1)]

var basin: Node3D
var last_city: BasinEconomy
var last_focus := Vector2i.MAX
var last_roads := {}
var last_lots := {}
var last_legacy := false
var walkers := {}
var park_visitors: Array[StreetMotion] = []
var park_layout: Array[Transform3D] = []
var vehicles := {}
var farm_workers := FarmWorkers.new()
var street_turns := {}
var traffic_yields: Dictionary = {}
var yield_update_left := 0.0
var grain_truck: StreetMotion
var truck_load: Node3D
var truck_bundles: Array = []
var displayed_load: Vector2i = Vector2i(-1, -1)
var truck_path: Curve3D
var truck_leg := ""
var truck_distance := 0.0
var truck_blocked := false
var pickup_on_road := false
var pickup_departure := BasinEconomy.NO_ROAD
var pickup_arrival := BasinEconomy.NO_ROAD
var departure_gate := false
var arrival_gate := false
var departure_clear := false
var arrival_clear := false
var freight_trucks: Dictionary = {}
var refinery_garages: Array[String] = []
var neighborhood_stations: Array[String] = []


func _ready() -> void:
	farm_workers.name = "FarmWorkers"
	farm_workers.basin = basin
	add_child(farm_workers)


func update_pedestrian_detail() -> void:
	var show_people: bool = basin.camera.size <= 38.0
	for entry: Array in walkers.values():
		var walker: StreetMotion = entry[1]
		walker.visible = show_people
		walker.set_process(show_people)
	for visitor: StreetMotion in park_visitors:
		visitor.visible = show_people
		visitor.set_process(show_people)


func sync(city: BasinEconomy, roads: Dictionary, lots: Dictionary) -> void:
	var focus: Vector3 = basin.ground_at(get_viewport().get_visible_rect().get_center())
	var sector := Vector2i(floori(focus.x / 21.0), floori(focus.z / 21.0))
	var legacy: bool = city.legacy_starter_road and not basin.reference_layout
	refinery_garages.clear()
	neighborhood_stations.clear()
	for id: String in basin.props:
		var model_state: Array = basin.props[id][0]
		if model_state[1] != 5:
			continue
		if model_state[0] == "refinery":
			refinery_garages.append(id)
		elif model_state[0] == "fuel_station":
			neighborhood_stations.append(id)
	if city == last_city and (sector == last_focus or basin.camera_is_moving) and roads == last_roads and lots == last_lots and legacy == last_legacy:
		return
	if city != last_city:
		truck_leg = ""
		prune(vehicles, [])
		for truck: Dictionary in freight_trucks.values():
			truck.driver.queue_free()
		freight_trucks.clear()
	last_city = city
	last_focus = sector
	last_roads = roads
	last_lots = lots
	last_legacy = legacy

	var homes: Array[String] = []
	var farms: Array[String] = []
	for id: String in lots:
		if lots[id][0] == "field":
			farms.append(id)
		elif lots[id][0] in ["house", "apartments"]:
			homes.append(id)
	farm_workers.sync(city, farms)
	homes.sort_custom(func(a: String, b: String) -> bool:
		return focus.distance_squared_to(lots[a][1]) < focus.distance_squared_to(lots[b][1]))
	var visible_lots := homes.slice(0, 7)
	sync_park_visitors(roads, focus, not homes.is_empty())
	prune(walkers, visible_lots)
	for id: String in visible_lots:
		if not walkers.has(id) or walkers[id][0] != lots[id]:
			remove_actor(walkers, id)
			add_walker(city, id, lots[id])

	var drivers: Array[String] = []
	# Keep each car with its home when the camera moves or a building changes.
	for id: String in vehicles:
		if id in homes:
			drivers.append(id)
	for id: String in homes:
		if drivers.size() >= 4:
			break
		if id not in drivers:
			drivers.append(id)
	prune(vehicles, drivers)
	if drivers.is_empty():
		return
	var streets := BasinEconomy.street_graph(roads, legacy)
	street_turns.clear()
	for cell: Vector2i in streets:
		var neighbors: Array = streets[cell]
		if neighbors.size() != 2 or neighbors[0] + neighbors[1] != cell * 2:
			street_turns[traffic_cell(street_point(cell))] = true
	var stops := {}
	var departures := {}
	for id: String in lots:
		var street := closest_street(streets, lots[id][1])
		departures[id] = street
		var priority := DESTINATIONS.find(lots[id][0])
		if street != BasinEconomy.NO_ROAD and priority >= 0:
			stops[street] = mini(priority, stops.get(street, DESTINATIONS.size()))
	var trips: Dictionary = {}
	for id: String in drivers:
		var start: Vector2i = departures[id]
		var trip := trip_cells(start, streets, stops)
		if trip.size() > 1:
			var destination := trip[-1]
			var onward := flat_direction(street_point(trip[-2]), street_point(destination))
			# Use the next connected stretch when the destination sits on a through road.
			# This keeps U-turns away from the driveway and the bridge approach.
			for exit_cell: Vector2i in streets[destination]:
				var exit_heading := flat_direction(street_point(destination), street_point(exit_cell))
				if exit_cell not in trip and onward.dot(exit_heading) > .98:
					trip.append(exit_cell)
					break
			street_turns[traffic_cell(street_point(trip[0]))] = true
			street_turns[traffic_cell(street_point(trip[-1]))] = true
		trips[id] = trip
	for id: String in drivers:
		update_vehicle(city, id, lots[id], trips[id])


func sync_park_visitors(roads: Dictionary, focus: Vector3, has_residents: bool) -> void:
	var gardens: Array[Node3D] = []
	var layout: Array[Transform3D] = []
	if has_residents and focus.distance_squared_to(street_point(PARK_CELLS[1])) < 56.0 * 56.0 \
			and roads.has(PARK_ENTRANCES[0]) and roads.has(PARK_ENTRANCES[1]):
		for cell: Vector2i in PARK_CELLS:
			var id: String = BasinEconomy.SITE_INDEX[cell]
			if not basin.props.has(id):
				break
			var site: Node3D = basin.props[id][1]
			if not site.has_meta("park_walk"):
				break
			gardens.append(site)
			layout.append(site.global_transform)
	if gardens.size() != PARK_CELLS.size():
		layout.clear()
	if layout == park_layout:
		return
	for visitor: StreetMotion in park_visitors:
		remove_child(visitor)
		visitor.queue_free()
	park_visitors.clear()
	park_layout = layout
	if layout.is_empty():
		return

	var route := Curve3D.new()
	append_park_lane(route, gardens, false)
	var far_entrance := route.get_baked_length()
	append_park_lane(route, gardens, true)
	route.add_point(route.get_point_position(0))
	for i in 2:
		var visitor: StreetMotion = basin.make_walker(self, RESIDENTS[i], route.get_point_position(0), .72)
		if visitor == null:
			continue
		visitor.name = "ParkVisitor%d" % (i + 1)
		visitor.drive(route, .87, Vector2(0.0, far_entrance), 0.0, true)
		visitor.wait_times = Vector2(1.2, 1.2)
		visitor.wait_remaining = 0.0
		visitor.route_distance = 1.1 if i == 0 else far_entrance * .68
		visitor.transform = visitor.sample_route_pose(visitor.route_distance)
		park_visitors.append(visitor)


func append_park_lane(route: Curve3D, gardens: Array[Node3D], returning: bool) -> void:
	for step in gardens.size():
		var index := gardens.size() - 1 - step if returning else step
		var site := gardens[index]
		var walk: Curve3D = site.get_meta("park_walk")
		var length := walk.get_baked_length()
		var samples := ceili(length / .28)
		for i in samples + 1:
			var distance := length * float(i) / samples
			if returning:
				distance = length - distance
			var point := walk.sample_baked(distance)
			var before := walk.sample_baked(maxf(0.0, distance - .12))
			var after := walk.sample_baked(minf(length, distance + .12))
			var tangent := (after - before).normalized()
			var side := -1.0 if returning else 1.0
			point += Vector3(-tangent.z, 0.0, tangent.x) * (.36 * side)
			if index == 1 and absf(point.x) < 2.15:
				# Follow opposite sides of the fountain on the paving.
				var rim := sqrt(maxf(0.0, 1.88 * 1.88 - point.x * point.x))
				var blend := smoothstep(1.8, 2.15, absf(point.x))
				point.z = lerpf(side * maxf(.44, rim), point.z, blend)
			point.y = .14
			route.add_point(to_local(site.to_global(point)))


func prune(actors: Dictionary, keep: Array) -> void:
	for id: String in actors.keys():
		if id not in keep:
			remove_actor(actors, id)


func remove_actor(actors: Dictionary, id: String) -> void:
	if not actors.has(id):
		return
	var actor: Node3D = actors[id][1]
	traffic_yields.erase(actor)
	remove_child(actor)
	actor.queue_free()
	actors.erase(id)


func add_walker(city: BasinEconomy, id: String, lot: Array) -> void:
	var at: Vector3 = lot[1]
	var facing: float = lot[2]
	var model: String = RESIDENTS[posmod(int(id), RESIDENTS.size())]
	var bounds: AABB = basin.placement_model_bounds(lot[0], int(lot[3]), at, int(lot[4]))
	var left := Vector3(bounds.position.x + .16, .055, bounds.end.z + .26)
	var right := Vector3(bounds.end.x - .16, .055, bounds.end.z + .26)
	var start := at + left.rotated(Vector3.UP, facing)
	var finish := at + right.rotated(Vector3.UP, facing)
	var camera_side: Vector3 = (basin.camera.position - at).rotated(Vector3.UP, -facing)
	if camera_side.z < 0.0:
		# Use the near side yard when the main door faces away from the camera.
		var side := bounds.end.x + .24 if camera_side.x >= 0.0 else bounds.position.x - .24
		var first := at + Vector3(side, .055, bounds.position.z + .16).rotated(Vector3.UP, facing)
		var last := at + Vector3(side, .055, bounds.end.z - .16).rotated(Vector3.UP, facing)
		var a := Vector2(first.x, first.z)
		var b := Vector2(last.x, last.z)
		var path := Rect2(a.min(b), (a - b).abs()).grow(.13)
		var obstacles: Dictionary = basin.placement_obstacles(city, basin.placement_cell(Vector2(at.x, at.z)))
		if not basin.placement_blocked(path, obstacles.buildings) and not basin.placement_blocked(path, obstacles.roads):
			start = first
			finish = last
	if int(id) % 2 != 0:
		var swap := start
		start = finish
		finish = swap
	var walker: StreetMotion = basin.patrol(self, model, start, finish, .72, start.distance_to(finish) / .77)
	if walker != null:
		walker.name = "Resident_" + id
		walkers[id] = [lot, walker]


func street_point(cell: Vector2i) -> Vector3:
	if cell.y == BasinEconomy.LEGACY_ROAD_ROW:
		return Vector3((cell.x - 1) * 7.0, .012, 0.0)
	return Vector3((cell.x - 1) * 7.0, WHEEL_HEIGHT, (cell.y - 1.5) * 7.0)


func closest_street(streets: Dictionary, point: Vector3) -> Vector2i:
	var nearest := BasinEconomy.NO_ROAD
	var best := 8.2 * 8.2
	var lot: Vector2i = basin.placement_cell(Vector2(point.x, point.z))
	for x in range(lot.x - 1, lot.x + 2):
		for y: int in [lot.y - 1, lot.y, lot.y + 1, BasinEconomy.LEGACY_ROAD_ROW]:
			var cell := Vector2i(x, y)
			if not streets.has(cell):
				continue
			var distance := point.distance_squared_to(street_point(cell))
			if distance < best:
				best = distance
				nearest = cell
	return nearest


func trip_cells(start: Vector2i, streets: Dictionary, stops: Dictionary) -> Array[Vector2i]:
	if start == BasinEconomy.NO_ROAD:
		return []
	var queue: Array[Vector2i] = [start]
	var parents := {start: start}
	var destination := BasinEconomy.NO_ROAD
	var best := DESTINATIONS.size()
	var cursor := 0
	while cursor < queue.size():
		var cell := queue[cursor]
		cursor += 1
		if cell != start and int(stops.get(cell, best)) < best:
			best = stops[cell]
			destination = cell
			if best == 0:
				break
		for neighbor: Vector2i in streets[cell]:
			if not parents.has(neighbor):
				parents[neighbor] = cell
				queue.append(neighbor)
	if destination == BasinEconomy.NO_ROAD:
		return []
	var path: Array[Vector2i] = [destination]
	while destination != start:
		destination = parents[destination]
		path.push_front(destination)
	return path


func trip_points(cells: Array[Vector2i]) -> PackedVector3Array:
	var points := PackedVector3Array([street_point(cells[0])])
	for index in range(1, cells.size()):
		var from := street_point(cells[index - 1])
		var to := street_point(cells[index])
		if absi(cells[index].y - cells[index - 1].y) == 2:
			var span_x: float = basin.bridge_x(cells[index].x)
			if not is_equal_approx(span_x, from.x):
				points.append(Vector3(span_x, from.y, from.z))
			var bank := signf(from.z - basin.RIVER_Z)
			var deck_y: float = WHEEL_HEIGHT + basin.BRIDGE_DECK_Y - basin.ROAD_BASE_Y
			points.append(Vector3(span_x, deck_y, basin.RIVER_Z + bank * basin.BRIDGE_DECK_HALF_LENGTH))
			points.append(Vector3(span_x, deck_y, basin.RIVER_Z - bank * basin.BRIDGE_DECK_HALF_LENGTH))
			if not is_equal_approx(span_x, to.x):
				points.append(Vector3(span_x, to.y, to.z))
		points.append(to)
	return points


func traffic_trip(centerline: PackedVector3Array) -> Dictionary:
	centerline[0] = centerline[0].move_toward(centerline[1], .67)
	centerline[-1] = centerline[-1].move_toward(centerline[-2], .67)
	var outbound := offset_lane(centerline)
	centerline.reverse()
	var return_lane := offset_lane(centerline)
	var layby := .58
	var home := return_lane[-1].move_toward(return_lane[-2], layby)
	var destination := outbound[-1].move_toward(outbound[-2], layby)
	outbound.append_array(return_lane)
	var path := street_curve(outbound, true)
	return {"path": path, "stops": Vector2(path.get_closest_offset(home), path.get_closest_offset(destination))}


func offset_lane(centerline: PackedVector3Array, spacing := LANE_OFFSET) -> PackedVector3Array:
	var result := PackedVector3Array()
	for index in range(centerline.size()):
		var point := centerline[index]
		var incoming := flat_direction(centerline[maxi(index - 1, 0)], point)
		var outgoing := flat_direction(point, centerline[mini(index + 1, centerline.size() - 1)])
		if incoming == Vector3.ZERO:
			incoming = outgoing
		if outgoing == Vector3.ZERO:
			outgoing = incoming
		var offset := Vector3.UP.cross(incoming + outgoing) * (spacing / maxf(.25, 1.0 + incoming.dot(outgoing)))
		result.append(point + offset)
	return result


func street_curve(lane: PackedVector3Array, closed: bool, rounding := .65) -> Curve3D:
	var path := Curve3D.new()
	path.bake_interval = .12
	if not closed:
		path.add_point(lane[0])
	for index in range(0 if closed else 1, lane.size() if closed else lane.size() - 1):
		var corner := lane[index]
		var before := lane[posmod(index - 1, lane.size())]
		var after := lane[(index + 1) % lane.size()]
		var distance := minf(rounding, minf(corner.distance_to(before), corner.distance_to(after)) * .47)
		var entry := corner.move_toward(before, distance)
		var exit := corner.move_toward(after, distance)
		path.add_point(entry, Vector3.ZERO, (corner - entry) * (2.0 / 3.0))
		path.add_point(exit, (corner - exit) * (2.0 / 3.0))
	path.add_point(path.get_point_position(0) if closed else lane[-1])
	return path


func flat_direction(from: Vector3, to: Vector3) -> Vector3:
	return (to - from).slide(Vector3.UP).normalized()


func parking_spot(city: BasinEconomy, lot: Array) -> Vector3:
	var at: Vector3 = lot[1]
	var facing: float = lot[2]
	var bounds: AABB = basin.placement_model_bounds(lot[0], int(lot[3]), at, int(lot[4]))
	var nearby: Dictionary = basin.placement_obstacles(city, basin.placement_cell(Vector2(at.x, at.z)))
	var quarter := posmod(roundi(facing / (PI * .5)), 2)
	var space := Vector2(.96, 1.90) if quarter == 0 else Vector2(1.90, .96)
	for side: float in [bounds.end.x + .58, bounds.position.x - .58]:
		var point := at + Vector3(side, .015, .42).rotated(Vector3.UP, facing)
		if absf(point.z - basin.RIVER_Z) < 5.1:
			continue
		var ground := Vector2(point.x, point.z)
		var id: String = basin.visual_index.get(basin.placement_cell(ground), "")
		var area := Rect2(ground - space * .5, space)
		if id != "" and city.plots[id].owned and not basin.placement_blocked(area, nearby.buildings) and not basin.placement_blocked(area, nearby.roads):
			return point
	return Vector3.INF


func traffic_cell(at: Vector3) -> Vector2i:
	return Vector2i(roundi(at.x / TURN_GRID_SPACING), roundi(at.z / TURN_GRID_SPACING))


func traffic_turn(at: Vector3) -> Vector2i:
	var center := traffic_cell(at)
	var point := Vector2(at.x, at.z)
	var nearest := BasinEconomy.NO_ROAD
	var distance := TURN_CLEARANCE * TURN_CLEARANCE
	# Block the approach before the nose of a waiting car reaches the turning car's sweep.
	for x in range(center.x - 1, center.x + 2):
		for z in range(center.y - 1, center.y + 2):
			var cell := Vector2i(x, z)
			if not street_turns.has(cell):
				continue
			var distance_squared := point.distance_squared_to(Vector2(cell) * TURN_GRID_SPACING)
			if distance_squared < distance:
				distance = distance_squared
				nearest = cell
	return nearest


func within_driveway(at: Vector3, cell: Vector2i) -> bool:
	return Vector2(at.x, at.z).distance_squared_to(Vector2(cell) * TURN_GRID_SPACING) < DRIVEWAY_RADIUS * DRIVEWAY_RADIUS


func driveway_reserved(at: Vector3) -> bool:
	return (departure_gate and within_driveway(at, pickup_departure)) or (arrival_gate and within_driveway(at, pickup_arrival))


func wait_for_driveway(length: float) -> bool:
	departure_gate = truck_distance < minf(DRIVEWAY_DEPARTURE_LENGTH, length)
	# Nearby driveways share one clearance when the two maneuvers overlap.
	arrival_gate = length <= DRIVEWAY_DEPARTURE_LENGTH + DRIVEWAY_ARRIVAL_APPROACH or length - truck_distance <= DRIVEWAY_ARRIVAL_APPROACH
	if (not departure_gate or departure_clear) and (not arrival_gate or arrival_clear):
		return false
	var departure_busy := false
	var arrival_busy := false
	for id: String in vehicles:
		var car: StreetMotion = vehicles[id][1]
		if not car.visible or car.route_length <= .01:
			continue
		var leaving_departure := departure_gate and not departure_clear and within_driveway(car.position, pickup_departure)
		var leaving_arrival := arrival_gate and not arrival_clear and within_driveway(car.position, pickup_arrival)
		if leaving_departure or leaving_arrival:
			car.wait_remaining = 0.0
			if car.blocked_by == grain_truck and car.blocked_seconds >= .58:
				yield_for(car, grain_truck)
		departure_busy = departure_busy or leaving_departure
		arrival_busy = arrival_busy or leaving_arrival
	if departure_busy or arrival_busy:
		return true
	departure_clear = departure_clear or departure_gate
	arrival_clear = arrival_clear or arrival_gate
	return false


func traffic_blocker(driver: StreetMotion, pose: Transform3D, reserve_turn: bool) -> StreetMotion:
	var leaving_driveway := driver != grain_truck and driveway_reserved(driver.position) and not driver.waiting_to_join
	if driver != grain_truck and not leaving_driveway and driveway_reserved(pose.origin):
		return grain_truck
	var zone := traffic_turn(pose.origin) if reserve_turn and not leaving_driveway else BasinEconomy.NO_ROAD
	var entering_turn := zone != BasinEconomy.NO_ROAD and (driver.waiting_to_join or traffic_turn(driver.position) != zone)
	var turn_owner: StreetMotion
	for id: String in vehicles:
		var other: StreetMotion = vehicles[id][1]
		if other == driver or not other.visible:
			continue
		if vehicle_overlap(pose, driver.vehicle_half_size, other.transform, other.vehicle_half_size):
			return other
		if entering_turn and other.route_length > .01 and not other.route_arrived and other.yielding_to != driver and traffic_turn(other.position) == zone:
			turn_owner = other
	if is_instance_valid(grain_truck) and grain_truck != driver and grain_truck.visible:
		if vehicle_overlap(pose, driver.vehicle_half_size, grain_truck.transform, grain_truck.vehicle_half_size):
			return grain_truck
		if entering_turn and pickup_on_road and not grain_truck.waiting_to_join and grain_truck.yielding_to != driver and not driveway_reserved(grain_truck.position) and traffic_turn(grain_truck.position) == zone:
			turn_owner = grain_truck
	for entry: Dictionary in freight_trucks.values():
		var other: StreetMotion = entry.driver
		if other == driver or not other.visible:
			continue
		if vehicle_overlap(pose, driver.vehicle_half_size, other.transform, other.vehicle_half_size):
			return other
		if entering_turn and entry.distance < entry.length and other.yielding_to != driver and traffic_turn(other.position) == zone:
			turn_owner = other
	return turn_owner


func traffic_clear(driver: StreetMotion, pose: Transform3D) -> bool:
	return traffic_blocker(driver, pose, true) == null


func resolve_traffic(delta: float) -> void:
	yield_update_left -= delta
	if yield_update_left > 0.0:
		return
	var interval := YIELD_UPDATE - yield_update_left
	yield_update_left = YIELD_UPDATE
	for driver: StreetMotion in traffic_yields.keys():
		var priority := driver.yielding_to
		var order: Dictionary = traffic_yields[driver]
		order.age += interval
		var pickup_finished: bool = priority == grain_truck and (not pickup_on_road or truck_leg != order.truck_leg)
		var cleared_forward := driver.yield_direction > 0.0 and driver.yield_distance_left <= .00001
		var freight_finished := is_instance_valid(priority) and priority != grain_truck and priority.route_length <= .01 and not priority.visible
		if not is_instance_valid(priority) or pickup_finished or freight_finished or cleared_forward or order.age >= 8.0 or yield_progress(priority, order.distance) >= YIELD_CLEARANCE:
			driver.yielding_to = null
			driver.note_traffic_block(null, 0.0)
			traffic_yields.erase(driver)
		elif driver.blocked_seconds >= .28:
			if driver.blocked_by == priority:
				# A car already turning may only be able to clear the pickup by completing its turn.
				var other_direction := -driver.yield_direction
				if gap_along_route(driver, priority, other_direction) > .12:
					driver.yield_direction = other_direction
					driver.yield_distance_left = YIELD_CLEARANCE
					driver.note_traffic_block(null, 0.0)
			else:
				yield_for(driver.blocked_by, priority)
	# A blocked cycle needs one vehicle to clear its path. Ordinary queues keep their order.
	var moving: Array[StreetMotion] = []
	for entry: Array in vehicles.values():
		moving.append(entry[1])
	for entry: Dictionary in freight_trucks.values():
		if entry.distance < entry.length:
			moving.append(entry.driver)
	if pickup_on_road and is_instance_valid(grain_truck):
		moving.append(grain_truck)
	for driver: StreetMotion in moving:
		if driver.blocked_seconds < .9 or is_instance_valid(driver.yielding_to):
			continue
		var blocked_by := driver.blocked_by
		for hop in moving.size():
			if not is_instance_valid(blocked_by) or is_instance_valid(blocked_by.yielding_to) or blocked_by.blocked_seconds < .9:
				break
			if blocked_by == driver:
				yield_for(driver.blocked_by, driver)
				break
			blocked_by = blocked_by.blocked_by


func yield_progress(priority: StreetMotion, start: float) -> float:
	if priority == grain_truck:
		return truck_distance - start
	if priority.route_length <= .01:
		return priority.route_distance - start
	var half_loop := priority.route_length * .5
	return fposmod(priority.route_distance - start + half_loop, priority.route_length) - half_loop


func yield_for(driver: StreetMotion, priority: StreetMotion) -> void:
	if not is_instance_valid(driver) or driver == priority or driver.waiting_to_join or is_instance_valid(driver.yielding_to) or is_instance_valid(priority.yielding_to):
		return
	var auxiliary: Curve3D = driver.get_meta("traffic_path", null) if driver.has_meta("traffic_path") else null
	if auxiliary == null and (driver.route_length < .01 or driver.route_arrived):
		return
	if auxiliary != null and driver.route_distance >= auxiliary.get_baked_length() - .035:
		return
	var behind := gap_along_route(driver, priority, -1.0)
	var ahead := gap_along_route(driver, priority, 1.0)
	if maxf(behind, ahead) < .12:
		return
	var distance := truck_distance if priority == grain_truck else priority.route_distance
	traffic_yields[driver] = {"age": 0.0, "distance": distance, "truck_leg": truck_leg}
	driver.yielding_to = priority
	driver.yield_direction = 1.0 if ahead > behind else -1.0
	driver.yield_distance_left = YIELD_CLEARANCE
	driver.wait_remaining = 0.0
	driver.note_traffic_block(null, 0.0)


func gap_along_route(driver: StreetMotion, priority: StreetMotion, direction: float) -> float:
	var auxiliary: Curve3D = driver.get_meta("traffic_path") if driver.has_meta("traffic_path") else null
	for step: float in [.12, .36, .72, 1.2, 1.8, 2.5, 3.3, YIELD_CLEARANCE]:
		var distance := driver.route_distance + step * direction
		if auxiliary != null and (distance < 0.0 or distance > auxiliary.get_baked_length()):
			return maxf(0.0, step - .12)
		var pose := delivery_pose(auxiliary, distance, driver.rotation.y) if auxiliary != null else driver.sample_route_pose(driver.route_offset(distance))
		if traffic_blocker(driver, pose, false) != null or vehicle_overlap(pose, driver.vehicle_half_size, priority.transform, priority.vehicle_half_size):
			return step - .12
	return YIELD_CLEARANCE


func clear_freight_path(driver: StreetMotion, path: Curve3D, distance: float, delta: float) -> float:
	var remaining := minf(driver.yield_distance_left, delta * 1.12)
	while remaining > .00001:
		var step := minf(.10, remaining)
		var next := clampf(distance + driver.yield_direction * step, 0.0, path.get_baked_length())
		if is_equal_approx(next, distance):
			driver.yield_distance_left = 0.0
			break
		var pose := delivery_pose(path, next, driver.rotation.y)
		var blocker := traffic_blocker(driver, pose, false)
		if blocker != null:
			driver.note_traffic_block(blocker, delta)
			return distance
		driver.transform = pose
		driver.yield_distance_left -= absf(next - distance)
		distance = next
		remaining -= step
	driver.note_traffic_block(null, 0.0)
	return distance


func vehicle_overlap(a: Transform3D, a_size: Vector2, b: Transform3D, b_size: Vector2) -> bool:
	var delta := b.origin - a.origin
	if absf(delta.y) > .7 or delta.length_squared() > 10.9:
		return false
	var offset := Vector2(delta.x, delta.z)
	var a_right := Vector2(a.basis.x.x, a.basis.x.z)
	var a_front := Vector2(a.basis.z.x, a.basis.z.z)
	var b_right := Vector2(b.basis.x.x, b.basis.x.z)
	var b_front := Vector2(b.basis.z.x, b.basis.z.z)
	for axis: Vector2 in [a_right, a_front, b_right, b_front]:
		var a_span := absf(axis.dot(a_right)) * a_size.x + absf(axis.dot(a_front)) * a_size.y
		var b_span := absf(axis.dot(b_right)) * b_size.x + absf(axis.dot(b_front)) * b_size.y
		if absf(axis.dot(offset)) >= a_span + b_span:
			return false
	return true


func update_vehicle(city: BasinEconomy, id: String, lot: Array, trip: Array[Vector2i]) -> void:
	var signature := [trip, lot]
	var entry: Array = vehicles.get(id, [])
	if not entry.is_empty() and entry[0] == signature:
		return
	if not entry.is_empty():
		var car: Dictionary = entry[2]
		car.park = parking_spot(city, lot)
		if car.trip != trip:
			car.pending_trip = trip.duplicate()
		else:
			car.erase("pending_trip")
		entry[0] = signature
		return
	var parked := parking_spot(city, lot)
	if trip.size() <= 1 and not parked.is_finite():
		remove_actor(vehicles, id)
		return
	var driver := StreetMotion.new()
	driver.name = "TownCar_" + id
	add_child(driver)
	var spec: Array = CAR_MODELS[posmod(int(id) * 13 + (int(id) >> 2), CAR_MODELS.size())]
	var asset: String = spec[0]
	var model: Node3D = basin.building_asset(driver, asset, Vector3.ZERO, float(spec[1]))
	if model == null:
		driver.queue_free()
		return
	remove_actor(vehicles, id)
	var bounds: AABB = model.transform * basin.model_bounds(model)
	driver.vehicle_half_size = Vector2(bounds.size.x, bounds.size.z) * .5 + Vector2(.018, .082)
	driver.route_blocker = traffic_blocker
	basin.night_lighting.install_vehicle(driver, model, false)
	if asset == FARM_TRUCK:
		driver.set_vehicle_wheels(model)
	else:
		var prefix := asset.get_file().get_basename()
		driver.set_vehicle_wheels(model,
			[prefix + "_BackWheels", prefix + "_FrontLeftWheel", prefix + "_FrontRightWheel"])
	driver.wheel_radius = float(spec[2])
	var phase := fposmod(float(int(id)) * .618, 1.0)
	var journey := {} if trip.size() <= 1 else traffic_trip(trip_points(trip))
	var fuel: float = clampf(float(city.car_fuel.get(id, 13.0 + phase * 7.0)), 0.0, CAR_TANK_LITRES)
	city.car_fuel[id] = fuel
	var car := {"mode": "parked", "phase": phase, "journey": journey, "trip": trip,
		"park": parked, "fuel_station": "", "odometer": 0.0, "wait": 0.0, "retry": 0.0}
	vehicles[id] = [signature, driver, car]
	if parked.is_finite():
		driver.position = parked
		driver.rotation.y = lot[2]
		if traffic_blocker(driver, driver.transform, false) != null:
			driver.hide()
	else:
		driver.drive(journey.path, 2.65, journey.stops, phase)
		car.mode = "commute"


func car_journey_pose(car: Dictionary) -> Transform3D:
	var path: Curve3D = car.journey.path
	var stops: Vector2 = car.journey.stops
	return delivery_pose(path, stops.x, 0.0)


func car_short_path(driver: StreetMotion, target: Transform3D) -> Curve3D:
	var path := Curve3D.new()
	path.bake_interval = .06
	var scale := minf(.7, driver.position.distance_to(target.origin) * .32)
	path.add_point(driver.position, Vector3.ZERO, driver.basis.z * scale)
	path.add_point(target.origin, -target.basis.z * scale)
	return path


func try_car_fuel_stop(city: BasinEconomy, id: String, driver: StreetMotion, car: Dictionary) -> bool:
	if neighborhood_stations.is_empty():
		return false
	var best := {}
	var shortest := INF
	var fuel := float(city.car_fuel[id])
	for station: String in neighborhood_stations:
		var available := city.fuel_station_stock(station)
		if available < 1 or not city.operating(station):
			continue
		var pump_taken := false
		for other: Array in vehicles.values():
			if other[2].fuel_station == station and other[2].mode in ["to_pump", "refueling", "from_pump"]:
				pump_taken = true
				break
		if pump_taken:
			continue
		var cells := city.freight_route(id, station)
		if cells.is_empty() or cells.size() * 7.0 > shortest + 14.0:
			continue
		var trip := {"from": id, "to": station, "cells": cells, "kind": "car_fuel"}
		var outbound := petroleum_road_path(city, trip, driver, driver.position)
		var distance := outbound.get_baked_length()
		var needed := distance * CAR_FUEL_PER_METRE
		if distance >= shortest or maxf(.55, needed + .18) > fuel or fuel + available < 2.0 * needed + 1.0:
			continue
		shortest = distance
		best = {"station": station, "outbound": outbound}
	if best.is_empty():
		return false
	car.fuel_station = best.station
	car.mode = "to_pump"
	driver.follow_path(best.outbound, 2.20)
	return true


func resume_car(driver: StreetMotion, car: Dictionary) -> void:
	traffic_yields.erase(driver)
	driver.drive(car.journey.path, 2.54 + car.phase * .28, car.journey.stops, car.phase, true)
	car.mode = "commute"


func settle_stopped_car(city: BasinEconomy, id: String, driver: StreetMotion, car: Dictionary, at_home: bool) -> void:
	if car.has("pending_trip"):
		var replacement: Array[Vector2i] = car.pending_trip
		car.erase("pending_trip")
		car.trip = replacement
		car.journey = traffic_trip(trip_points(replacement)) if replacement.size() > 1 else {}
		# Reconnect from the current pose before starting the new loop.
		driver.route_arrived = true
		driver.moving_speed = 0.0
		car.mode = "parked"
		at_home = false
	if car.journey.is_empty() or car.retry > 0.0:
		return
	var loop: Curve3D = car.journey.path
	var fuel := float(city.car_fuel[id])
	var next_trip := loop.get_baked_length() * CAR_FUEL_PER_METRE
	car.retry = 1.2
	if fuel < minf(CAR_TANK_LITRES - 2.0, next_trip + CAR_FUEL_RESERVE + 4.0) and try_car_fuel_stop(city, id, driver, car):
		return
	if Time.get_ticks_msec() >= int(car.get("next_shopping", 0)) and try_market_stop(city, id, driver, car, fuel):
		return
	if fuel >= next_trip + CAR_FUEL_RESERVE:
		if not at_home:
			var home := car_journey_pose(car)
			driver.follow_path(car_short_path(driver, home), 1.48)
			car.mode = "join_commute"
		return
	if not at_home:
		return
	var spot: Vector3 = car.park
	if not spot.is_finite():
		var cells: Array[Vector2i] = car.trip
		spot = freight_dock(city, id, cells[0], "car_fuel")
	if not spot.is_finite():
		driver.wait_remaining = 2.0
		return
	var arrival_yaw := loading_facing(city, id, car.trip[0], driver.rotation.y)
	var pose := Transform3D(Basis(Vector3.UP, arrival_yaw), spot)
	driver.follow_path(car_short_path(driver, pose), 1.28)
	car.mode = "park_home"


func try_market_stop(city: BasinEconomy, id: String, driver: StreetMotion, car: Dictionary, fuel: float) -> bool:
	car.next_shopping = Time.get_ticks_msec() + 45000
	for market: String in last_lots:
		if last_lots[market][0] != "market" or not city.operating(market):
			continue
		if not basin.petroleum_anchor(market, "MarketBay").is_finite():
			continue
		var occupied := false
		for other: Array in vehicles.values():
			if other[2].get("market", "") == market:
				occupied = true
				break
		if occupied:
			continue
		var cells := city.freight_route(id, market)
		if cells.is_empty():
			continue
		var trip := {"from": id, "to": market, "cells": cells, "kind": "shopping"}
		var path := petroleum_road_path(city, trip, driver, driver.position)
		if fuel < path.get_baked_length() * CAR_FUEL_PER_METRE * 2.0 + CAR_FUEL_RESERVE:
			continue
		car.market = market
		car.mode = "to_market"
		driver.follow_path(path, 2.15)
		return true
	return false


func update_car_fuel(city: BasinEconomy, delta: float) -> void:
	for id: String in vehicles:
		var driver: StreetMotion = vehicles[id][1]
		var car: Dictionary = vehicles[id][2]
		var distance := maxf(0.0, driver.odometer - float(car.odometer))
		car.odometer = driver.odometer
		var fuel := maxf(0.0, float(city.car_fuel[id]) - distance * CAR_FUEL_PER_METRE)
		if distance > 0.0:
			city.car_fuel[id] = fuel
		driver.movement_budget = fuel / CAR_FUEL_PER_METRE
		car.retry = maxf(0.0, float(car.retry) - delta)
		match car.mode:
			"commute":
				if not driver.waiting_to_join and driver.wait_remaining > 0.0 and driver.next_stop == 1:
					settle_stopped_car(city, id, driver, car, true)
			"parked":
				if not driver.visible and traffic_blocker(driver, driver.transform, false) == null:
					driver.show()
				if driver.visible:
					settle_stopped_car(city, id, driver, car, false)
			"to_pump":
				if driver.route_arrived:
					car.mode = "refueling"
					car.wait = CAR_REFUEL_SECONDS
			"to_market":
				if driver.route_arrived:
					car.mode = "shopping"
					car.wait = 8.0
			"shopping":
				car.wait -= delta
				if car.wait <= 0.0:
					var market: String = car.market
					var cells := city.freight_route(market, id)
					if cells.is_empty():
						car.wait = 2.0
						continue
					var trip := {"from": market, "to": id, "cells": cells, "kind": "shopping"}
					driver.follow_path(petroleum_road_path(city, trip, driver, driver.position, car_journey_pose(car).origin), 2.15)
					car.mode = "from_market"
			"from_market":
				if driver.route_arrived:
					car.erase("market")
					resume_car(driver, car)
			"refueling":
				car.wait -= delta
				if car.wait <= 0.0:
					var station: String = car.fuel_station
					var cells := city.freight_route(station, id)
					if cells.is_empty():
						car.wait = CAR_REFUEL_SECONDS
						continue
					var amount := city.take_station_gasoline(station, floori(CAR_TANK_LITRES - fuel))
					fuel += amount
					city.car_fuel[id] = fuel
					driver.movement_budget = fuel / CAR_FUEL_PER_METRE
					var trip := {"from": station, "to": id, "cells": cells, "kind": "car_fuel"}
					var homeward := petroleum_road_path(city, trip, driver, driver.position, car_journey_pose(car).origin)
					if fuel < homeward.get_baked_length() * CAR_FUEL_PER_METRE + .15:
						car.wait = CAR_REFUEL_SECONDS
						continue
					driver.follow_path(homeward, 2.20)
					car.mode = "from_pump"
			"from_pump", "join_commute":
				if driver.route_arrived:
					car.fuel_station = ""
					resume_car(driver, car)
			"park_home":
				if driver.route_arrived:
					car.mode = "parked"
		basin.night_lighting.set_vehicle_driving(driver, driver.visible and driver.moving_speed > .04)


func park_grain_truck(city: BasinEconomy) -> void:
	truck_leg = ""
	if is_instance_valid(grain_truck):
		grain_truck.remove_meta("traffic_path")
		grain_truck.yielding_to = null
		traffic_yields.erase(grain_truck)
	pickup_on_road = false
	departure_gate = false
	arrival_gate = false
	pickup_departure = BasinEconomy.NO_ROAD
	pickup_arrival = BasinEconomy.NO_ROAD
	var home := city.grain_stop if city.grain_cargo > 0 else city.grain_silo
	if not last_lots.has(home) or (city.grain_cargo == 0 and last_lots[home][0] != "grain_silo"):
		home = ""
		for id: String in last_lots:
			if last_lots[id][0] == "grain_silo":
				home = id
				break
	if home == "":
		if is_instance_valid(grain_truck):
			grain_truck.hide()
		return
	var at_last_stop := city.grain_stop == home and city.grain_road_stop != BasinEconomy.NO_ROAD
	var parked := loading_point(city, home, city.grain_road_stop) if at_last_stop else parking_spot(city, last_lots[home])
	var grain_bay: Vector3 = basin.petroleum_anchor(home, "GrainBay")
	if grain_bay.is_finite():
		parked = grain_bay
	if not parked.is_finite():
		if is_instance_valid(grain_truck):
			grain_truck.hide()
		return
	if ensure_grain_truck():
		grain_truck.note_traffic_block(null, 0.0)
		grain_truck.position = parked
		if grain_bay.is_finite():
			grain_truck.rotation.y = basin.building_facing(city, home) + PI * .5
		elif at_last_stop:
			grain_truck.rotation.y = loading_facing(city, home, city.grain_road_stop, grain_truck.rotation.y)
		grain_truck.show()
		basin.night_lighting.set_vehicle_driving(grain_truck, false)
		update_grain_load(city.grain_cargo, int(city.grain_manifest.get("cornfield", 0)))


func delay_pickup_if_needed(city: BasinEconomy) -> void:
	if city.grain_trip.is_empty() or truck_leg == "" or not pickup_on_road:
		return
	var incomplete := truck_path.get_baked_length() - truck_distance
	if city.tick + 1 >= city.grain_arrival_tick() and (incomplete > .12 or (truck_blocked and incomplete > .007)):
		city.delay_grain_arrival()


func animate_grain_truck(city: BasinEconomy, fraction: float, delta := 0.0) -> void:
	var trip := city.grain_trip
	if trip.is_empty():
		return
	if not ensure_grain_truck():
		return
	var key := "%s/%s/%d/%d" % [trip.from, trip.to, int(trip.depart), city.street_revision]
	var seconds := float(city.tick - int(trip.depart)) + fraction
	var nominal := float(trip.travel)
	if truck_leg != key:
		truck_path = delivery_path(city, trip, grain_truck)
		grain_truck.set_meta("traffic_path", truck_path)
		grain_truck.yielding_to = null
		traffic_yields.erase(grain_truck)
		truck_leg = key
		departure_gate = false
		arrival_gate = false
		departure_clear = false
		arrival_clear = false
		var resumed := pickup_progress(seconds / float(city.grain_arrival_tick() - int(trip.depart)))
		truck_distance = truck_path.get_baked_length() * resumed
		grain_truck.transform = pickup_pose(truck_distance)
		grain_truck.note_traffic_block(null, 0.0)
		grain_truck.waiting_to_join = delta > 0.0
		grain_truck.visible = delta <= 0.0 or truck_distance <= .01 or traffic_clear(grain_truck, grain_truck.transform)
	var length := truck_path.get_baked_length()
	var desired := length * pickup_progress(seconds / nominal)
	truck_blocked = false
	var blocker: StreetMotion
	if delta <= 0.0:
		truck_distance = desired
		grain_truck.transform = pickup_pose(truck_distance)
		grain_truck.show()
	elif is_instance_valid(grain_truck.yielding_to):
		truck_distance = clear_freight_path(grain_truck, truck_path, truck_distance, delta)
		blocker = grain_truck.blocked_by
		truck_blocked = true
	elif truck_distance < length - .004 and wait_for_driveway(length):
		truck_blocked = true
	elif grain_truck.visible or traffic_clear(grain_truck, grain_truck.transform):
		grain_truck.show()
		var remaining := minf(desired - truck_distance, delta * length / nominal * 1.24)
		while remaining > .00001:
			var step := minf(.15, remaining)
			var pose := pickup_pose(truck_distance + step)
			blocker = traffic_blocker(grain_truck, pose, true)
			if blocker != null:
				truck_blocked = true
				break
			grain_truck.transform = pose
			grain_truck.waiting_to_join = false
			truck_distance += step
			remaining -= step
	else:
		truck_blocked = true
		blocker = traffic_blocker(grain_truck, grain_truck.transform, true)
	if not is_instance_valid(grain_truck.yielding_to):
		grain_truck.note_traffic_block(blocker, delta)
	grain_truck.route_distance = truck_distance
	pickup_on_road = truck_distance < length - .004
	if not pickup_on_road:
		departure_gate = false
		arrival_gate = false
	basin.night_lighting.set_vehicle_driving(grain_truck, pickup_on_road)
	var amount := city.grain_cargo
	var corn := int(city.grain_manifest.get("cornfield", 0))
	if not pickup_on_road and trip.to == city.grain_silo:
		var arrival := city.grain_arrival_tick()
		var unload_time := maxf(1.0, int(trip.finish) - arrival)
		var remaining := clampf((int(trip.finish) - city.tick - fraction) / unload_time, 0.0, 1.0)
		amount = ceili(amount * remaining)
		corn = roundi(corn * remaining)
	update_grain_load(amount, corn)


func delivery_path(city: BasinEconomy, trip: Dictionary, driver: StreetMotion, lane_spacing := LANE_OFFSET,
		start_at := Vector3.INF) -> Curve3D:
	var cells: Array[Vector2i] = trip.cells
	var lanes := offset_lane(trip_points(cells), lane_spacing)
	var is_freight := trip.has("kind")
	var from := freight_dock(city, trip.from, cells[0], trip.kind) if is_freight else loading_point(city, trip.from, cells[0])
	if start_at.is_finite():
		from = start_at
	var to := freight_dock(city, trip.to, cells[-1], trip.kind) if is_freight else loading_point(city, trip.to, cells[-1])
	if driver == grain_truck:
		pickup_departure = traffic_cell(street_point(cells[0]))
		pickup_arrival = traffic_cell(street_point(cells[-1]))
	var departure := flat_direction(from, to)
	var approach := departure
	if lanes.size() > 1:
		departure = flat_direction(lanes[0], lanes[1])
		approach = flat_direction(lanes[-2], lanes[-1])
	var from_yaw := loading_facing(city, trip.from, cells[0], atan2(departure.x, departure.z))
	if driver.visible and driver.position.distance_squared_to(from) < .04:
		from_yaw = driver.rotation.y
	var to_yaw := loading_facing(city, trip.to, cells[-1], atan2(approach.x, approach.z))
	var curb_out := Vector3.BACK.rotated(Vector3.UP, from_yaw)
	var curb_in := Vector3.BACK.rotated(Vector3.UP, to_yaw)
	if lanes.size() == 1:
		var direct := Curve3D.new()
		direct.bake_interval = .08
		var handle := minf(1.2, from.distance_to(to) * .36)
		direct.add_point(from, Vector3.ZERO, curb_out * handle)
		direct.add_point(to, -curb_in * handle)
		return direct
	lanes[0] = lanes[0].move_toward(lanes[1], minf(1.48, lanes[0].distance_to(lanes[1]) * .30))
	lanes[-1] = lanes[-1].move_toward(lanes[-2], minf(1.52, lanes[-1].distance_to(lanes[-2]) * .30))
	var path := street_curve(lanes, false, .91)
	path.bake_interval = .08
	path.set_point_in(0, -departure * .84)
	path.set_point_out(path.get_point_count() - 1, approach * .85)
	path.add_point(from, Vector3.ZERO, curb_out * .98, 0)
	path.add_point(to, -curb_in * .91)
	return path


func petroleum_point(id: String, socket: String) -> Vector3:
	if not basin.has_method("petroleum_anchor"):
		return Vector3.INF
	return basin.petroleum_anchor(id, socket)


func petroleum_waypoints(id: String, sockets: Array[String]) -> PackedVector3Array:
	var points := PackedVector3Array()
	for socket: String in sockets:
		var point := petroleum_point(id, socket)
		if point.is_finite():
			points.append(point)
	return points


func driveway_streets(city: BasinEconomy, id: String, gate: Vector3) -> Array[Vector2i]:
	var candidates := city.access_streets(id, city.connected_road_cells())
	if not gate.is_finite() or candidates.is_empty():
		return candidates
	var best: Vector2i = candidates[0]
	for cell in candidates:
		if street_point(cell).distance_squared_to(gate) < street_point(best).distance_squared_to(gate):
			best = cell
	return [best]


func petroleum_road_path(city: BasinEconomy, trip: Dictionary, driver: StreetMotion,
		from_override := Vector3.INF, to_override := Vector3.INF) -> Curve3D:
	var cells: Array[Vector2i] = trip.cells
	var from: String = trip.from
	var to: String = trip.to
	var kind: String = trip.kind
	var passenger_trip := kind in ["car_fuel", "shopping"]
	var lane_space := LANE_OFFSET if passenger_trip else .63

	var origin := freight_dock(city, from, cells[0], kind)
	var terminal := freight_dock(city, to, cells[-1], kind)
	var exit := PackedVector3Array()
	var entrance := PackedVector3Array()
	var back_in := false
	match kind:
		"shopping":
			if city.plots[from].kind == "market":
				exit = petroleum_waypoints(from, ["MarketBay", "MarketAisle", "MarketAccess"])
			if city.plots[to].kind == "market":
				entrance = petroleum_waypoints(to, ["MarketAccess", "MarketAisle", "MarketBay"])
		"car_fuel":
			if city.plots[from].kind == "fuel_station":
				exit = petroleum_waypoints(from, ["CarPump", "CarDeparture", "CarExit"])
			if city.plots[to].kind == "fuel_station":
				entrance = petroleum_waypoints(to, ["CarAccess", "CarEntry", "CarPump"])
		"fuel":
			if city.plots[from].kind == "refinery":
				exit = petroleum_waypoints(from, ["FuelLoading", "FuelAccess"])
				entrance = petroleum_waypoints(to, ["CarAccess", "CarEntry", "CarDeparture", "DeliveryDock"])
			else:
				exit = petroleum_waypoints(from, ["DeliveryDock", "DeliveryAccess"])
				entrance = petroleum_waypoints(to, ["FuelAccess", "FuelGarage"])
			back_in = entrance.size() >= 2 and city.plots[to].kind != "fuel_station"
		"oil":
			if city.plots[from].kind == "tank":
				exit = petroleum_waypoints(from, ["TankerDock", "TankerAccess"])
			if city.plots[to].kind == "tank":
				entrance = petroleum_waypoints(to, ["TankerAccess", "TankerDock"])
				back_in = entrance.size() >= 2
	# Route to the street beside the actual driveway on multi-frontage lots.
	var exit_gate := exit[-1] if not exit.is_empty() else Vector3.INF
	var entry_gate := entrance[0] if not entrance.is_empty() else Vector3.INF
	var route := city.street_route(driveway_streets(city, from, exit_gate), driveway_streets(city, to, entry_gate))
	if not route.is_empty():
		cells = route
	var lanes := offset_lane(trip_points(cells), lane_space)
	if exit.is_empty():
		exit.append(origin)
	if entrance.is_empty():
		entrance.append(terminal)
	if from_override.is_finite():
		exit[0] = from_override
	if to_override.is_finite():
		entrance[-1] = to_override
	if lanes.size() > 1:
		lanes[0] = lanes[0].move_toward(lanes[1], minf(1.12, lanes[0].distance_to(lanes[1]) * .23))
		lanes[-1] = lanes[-1].move_toward(lanes[-2], minf(1.12, lanes[-1].distance_to(lanes[-2]) * .23))
	# Follow the traffic lane to the driveway mouth before starting the turn.
	if entrance.size() >= 2 and (city.plots[to].kind == "fuel_station" or kind == "shopping"):
		var outward := flat_direction(entrance[1], entry_gate)
		var street := street_point(cells[-1])
		var along := Vector3(outward.z, 0, -outward.x)
		lanes.append(street + along * (entry_gate - street).dot(along) - outward * lane_space)
	if exit.size() >= 2 and (city.plots[from].kind == "fuel_station" or kind == "shopping"):
		var outward := flat_direction(exit[-2], exit_gate)
		var street := street_point(cells[0])
		var along := Vector3(outward.z, 0, -outward.x)
		lanes.insert(0, street + along * (exit_gate - street).dot(along) - outward * lane_space)
	var reverse_to := Vector3.INF
	var reverse_heading := Vector3.ZERO
	if back_in:
		reverse_to = entrance[-1]
		entrance.remove_at(entrance.size() - 1)
		reverse_heading = flat_direction(reverse_to, entrance[-1])
		# Pull just past the driveway mouth before backing into the dedicated service bay.
		entrance[-1] += reverse_heading * .36
	var points := PackedVector3Array()
	for group: PackedVector3Array in [exit, lanes, entrance]:
		for point: Vector3 in group:
			if points.is_empty() or points[-1].distance_squared_to(point) > .012:
				points.append(point)
	if points.size() == 1:
		points.append(points[0] + driver.basis.z * .01)
	var path := street_curve(points, false, .63 if passenger_trip else .91)
	path.bake_interval = .065
	if driver.visible and driver.position.distance_squared_to(points[0]) < .02:
		path.set_point_out(0, driver.basis.z * minf(.72, points[0].distance_to(points[1]) * .35))
	if back_in:
		var final := path.get_point_count() - 1
		var straight := points[-1].distance_to(reverse_to)
		path.set_point_in(final, -reverse_heading * .62)
		path.set_point_out(final, -reverse_heading * straight * .33)
		path.add_point(reverse_to, reverse_heading * straight * .33)
		path.set_meta("reverse_length", straight)
	if to_override.is_finite() and passenger_trip:
		var home: Array = vehicles.get(to, [])
		if not home.is_empty():
			path.set_point_in(path.get_point_count() - 1, -car_journey_pose(home[2]).basis.z * .55)
	return path


func freight_reverse_start(path: Curve3D) -> float:
	var section := float(path.get_meta("reverse_length", 0.0))
	return path.get_baked_length() - section if section > 0.0 else INF 


func freight_dock(city: BasinEconomy, id: String, road: Vector2i, role: String) -> Vector3:
	var lot: Vector3 = basin.building_position(city, id)
	var street := street_point(road)
	var offset := lot - street
	var side := Vector3(signf(offset.x), 0, 0) if absf(offset.x) > absf(offset.z) else Vector3(0, 0, signf(offset.z))
	var tangent := Vector3.UP.cross(side)
	var front := clampf(offset.dot(tangent), -1.45, 1.45)
	if BasinEconomy.Industry.SILOS.has(city.plots[id].kind):
		front += -1.22 if role == "mine" else 1.22
	var dock: Vector3 = street + side * (basin.ROAD_HALF_WIDTH + 1.05) + tangent * front
	if role == "livestock" and city.plots[id].get("valley_ranch", false):
		dock = street + side * (basin.ROAD_HALF_WIDTH + .42) + tangent * front
	dock.y = WHEEL_HEIGHT
	return dock


func pickup_progress(time: float) -> float:
	var progress := clampf(time, 0.0, 1.0)
	var ramp := .14
	if progress < ramp:
		return progress * progress / (2.0 * ramp * (1.0 - ramp))
	if progress > 1.0 - ramp:
		var remaining := 1.0 - progress
		return 1.0 - remaining * remaining / (2.0 * ramp * (1.0 - ramp))
	return (progress - ramp * .5) / (1.0 - ramp)


func pickup_pose(distance: float) -> Transform3D:
	return delivery_pose(truck_path, distance, grain_truck.rotation.y)


func delivery_pose(path: Curve3D, distance: float, yaw_before: float) -> Transform3D:
	var at := path.sample_baked(distance)
	var reverse_at := freight_reverse_start(path)
	var reversing := distance > reverse_at
	var start := reverse_at if reversing else 0.0
	var end := path.get_baked_length() if reversing else minf(path.get_baked_length(), reverse_at)
	var lead := path.sample_baked(minf(end, distance + .075))
	var tail := path.sample_baked(maxf(start, distance - .075))
	var heading := (tail - lead) if reversing else (lead - tail)
	var yaw := atan2(heading.x, heading.z) if heading.length_squared() > .00001 else yaw_before
	return Transform3D(Basis(Vector3.UP, yaw), at)


func loading_point(city: BasinEconomy, id: String, road: Vector2i) -> Vector3:
	var grain_bay: Vector3 = basin.petroleum_anchor(id, "GrainBay")
	if grain_bay.is_finite():
		return grain_bay
	var plot: Vector3 = basin.building_position(city, id)
	var street := street_point(road)
	var toward := flat_direction(plot, street)
	var crop: bool = city.plots[id].kind in BasinEconomy.CROP_KINDS
	var yard: float = basin.FARM_FIELD_SIZE.x * .5 + .90 if crop else 3.44
	# The pickup waits beyond the swing of a car using the end of the street.
	var curb_offset: float = basin.ROAD_HALF_WIDTH + .92
	var cutoff := minf(yard, plot.distance_to(street) - curb_offset)
	return Vector3(plot.x, WHEEL_HEIGHT, plot.z) + toward * maxf(0.0, cutoff)


func loading_facing(city: BasinEconomy, id: String, road: Vector2i, nearest_yaw: float) -> float:
	var plot: Vector3 = basin.building_position(city, id)
	var offset := plot - street_point(road)
	var facing := PI * .5 if absf(offset.z) > absf(offset.x) else 0.0
	return facing if absf(angle_difference(facing, nearest_yaw)) <= PI * .5 else facing + PI


func delay_freight_if_needed(city: BasinEconomy) -> void:
	for key: String in city.industry.jobs:
		var trip: Dictionary = city.industry.jobs[key]
		var truck: Dictionary = freight_trucks.get(key, {})
		if truck.is_empty():
			continue
		if trip.get("phase", "") == "loading":
			if city.tick + 1 >= int(trip.depart) and (float(truck.length) - float(truck.distance) > .035 \
					or int(truck.get("loading_tick", city.tick)) >= city.tick):
				trip.depart += 1
				trip.arrival += 1
				trip.finish += 1
			continue
		if truck.leg == freight_leg(trip) and city.tick + 1 >= int(trip.arrival) \
				and float(truck.length) - float(truck.distance) > .035:
			trip.arrival += 1
			trip.finish += 1


func freight_leg(trip: Dictionary) -> String:
	return "%s/%s/%d" % [trip.from, trip.to, trip.depart]


func animate_freight(city: BasinEconomy, fraction: float, delta: float) -> void:
	update_car_fuel(city, delta)
	var jobs := city.industry.jobs
	for id: String in refinery_garages:
		var key := "fuel:" + id
		if not freight_trucks.has(key):
			create_freight_truck(key)
		if not jobs.has(key) and freight_trucks.has(key):
			park_fuel_tanker(id, freight_trucks[key])
	for key: String in freight_trucks.keys():
		if not jobs.has(key) or jobs[key].get("queued", false):
			if key.begins_with("fuel:") and key.get_slice(":", 1) in refinery_garages:
				continue
			var entry: Dictionary = freight_trucks[key]
			clear_livestock_loading(entry)
			var truck: StreetMotion = entry.driver
			if key not in ["mine", "oil"] and city.plots.get(key.get_slice(":", 1), {}).get("kind", "") != "workshop":
				truck.queue_free()
				freight_trucks.erase(key)
			else:
				truck.hide()
				truck.set_process(false)
				entry.leg = ""
	for key: String in jobs:
		var trip: Dictionary = jobs[key]
		if trip.get("queued", false):
			continue
		if trip.cells.is_empty():
			if freight_trucks.has(key):
				freight_trucks[key].driver.hide()
				freight_trucks[key].driver.set_process(false)
			continue
		if not freight_trucks.has(key):
			create_freight_truck(key)
		if freight_trucks.has(key):
			var truck: Dictionary = freight_trucks[key]
			if trip.get("phase", "") == "loading":
				move_fuel_loading(city, trip, truck, fraction, delta)
			else:
				move_freight_truck(city, trip, truck, fraction, delta)
				if trip.kind == "livestock":
					animate_livestock_load(city, trip, truck, fraction)


func create_freight_truck(key: String) -> void:
	var truck := StreetMotion.new()
	var mine_route := key == "mine"
	var oil_route := key == "oil" or key.begins_with("fuel:")
	var livestock := key.begins_with("livestock:")
	truck.name = "CityOilTanker" if key == "oil" else ("MineOreTruck" if mine_route else "Delivery_" + key.replace(":", "_"))
	add_child(truck)
	var asset := CITY_OIL_TANKER if oil_route else (MINE_TRUCK if mine_route else (FARM_TRUCK if livestock else FACTORY_TRUCK))
	var width := 3.18 if oil_route else (2.88 if mine_route else 2.26)
	if livestock:
		width *= LIVESTOCK_TRUCK_SCALE
	var model: Node3D = basin.building_asset(truck, asset, Vector3.ZERO, width)
	if model == null:
		truck.queue_free()
		return
	var bounds: AABB = model.transform * basin.model_bounds(model)
	truck.vehicle_half_size = Vector2(bounds.size.x, bounds.size.z) * .5 + Vector2(.008, .055)
	var rocks: Array[Node3D] = []
	if mine_route or oil_route:
		truck.set_vehicle_wheels(model, MINE_WHEELS)
		truck.wheel_radius = .18 if oil_route else .19
	else:
		truck.set_vehicle_wheels(model)
	if mine_route:
		var bed := model.find_child("bed", true, false) as Node3D
		if bed != null:
			for point: Vector3 in [Vector3(.17, .48, 1.55), Vector3(-.24, .49, 2.72), Vector3(.13, .54, 3.66)]:
				var rock: Node3D = basin.building_asset(bed, ORE_ROCK, point, 1.93)
				if rock != null:
					rock.hide()
					rocks.append(rock)
	else:
		basin.night_lighting.install_vehicle(truck, model, false)
	truck.hide()
	freight_trucks[key] = {"driver": truck, "leg": "", "distance": 0.0, "length": 0.0,
		"rocks": rocks, "load": -1, "ore": ""}
	if livestock:
		var cage := SurfaceTool.new()
		cage.begin(Mesh.PRIMITIVE_TRIANGLES)
		for x in [-.46, .46]:
			for z in [-.93, .15]:
				AnimalPens.add_box(cage, Vector3(.045, .74, .045), Vector3(x, .63, z))
			for y in [.48, .76, .99]:
				AnimalPens.add_box(cage, Vector3(.040, .045, 1.12), Vector3(x, y, -.39))
		for y in [.48, .76, .99]:
			AnimalPens.add_box(cage, Vector3(.94, .045, .045), Vector3(0, y, .15))
		var cage_mount := Node3D.new()
		truck.add_child(cage_mount)
		cage_mount.scale = Vector3.ONE * LIVESTOCK_TRUCK_SCALE
		AnimalPens.finish_group(cage_mount, cage, Color("#71807d"))
		var ramp := Node3D.new()
		truck.add_child(ramp)
		ramp.scale = cage_mount.scale
		var deck := SurfaceTool.new()
		deck.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 6:
			AnimalPens.add_box(deck, Vector3(.74, .043, .095),
				Vector3(0, .065 + i * .032, -1.47 + i * .094))
		AnimalPens.finish_group(ramp, deck, Color("#535e5b"), false)
		ramp.hide()
		freight_trucks[key].ramp = ramp


func clear_livestock_loading(truck: Dictionary) -> void:
	var incoming: Node3D = truck.get("incoming_animal")
	if is_instance_valid(incoming):
		incoming.queue_free()
	truck.erase("incoming_animal")
	var walking_model: Node3D = truck.get("walking_model")
	if is_instance_valid(walking_model):
		walking_model.queue_free()
	truck.erase("walking_model")
	var site: Node3D = truck.get("loading_site")
	if not is_instance_valid(site):
		return
	site.remove_meta("herd_loading")
	var keeper := site.get_meta("animal_keeper") as StreetMotion if site.has_meta("animal_keeper") else null
	if keeper != null:
		keeper.field_work = 0.0
		keeper.field_carry = 0.0
	var layout := site.get_node_or_null("Enclosure")
	if layout != null and layout.has_meta("sale_gate"):
		var gate: Array = layout.get_meta("sale_gate")
		gate[0].rotation.y = gate[1]
	truck.erase("loading_site")


func animate_livestock_load(city: BasinEconomy, trip: Dictionary, truck: Dictionary, fraction: float) -> void:
	var driver: StreetMotion = truck.driver
	truck.ramp.visible = trip.phase in ["pickup", "purchase"] and city.tick >= int(trip.arrival)
	if trip.phase == "purchase":
		animate_livestock_purchase(city, trip, truck, fraction)
		return
	if trip.phase == "purchase_return":
		clear_livestock_loading(truck)
		return
	if trip.phase == "delivery":
		clear_livestock_loading(truck)
		if not truck.has("livestock_cargo"):
			var cargo := Node3D.new()
			cargo.position = LIVESTOCK_BED
			driver.add_child(cargo)
			cargo.set_meta("herd_spots", [Vector3.ZERO])
			AnimalPens.build_herd(cargo, trip.species)
			AnimalPens.update_herd(cargo, {"herd_ages": [BasinEconomy.ANIMAL_GROWTH_TICKS]})
			truck.livestock_cargo = cargo
		return
	if city.tick < int(trip.arrival) or not basin.props.has(trip.home):
		clear_livestock_loading(truck)
		return
	var site: Node3D = basin.props[trip.home][1]
	var ages := BasinEconomy.herd_ages(city.plots[trip.home])
	var index := ages.rfind(BasinEconomy.ANIMAL_GROWTH_TICKS)
	var spots := AnimalPens.herd_positions(site)
	if index < 0 or index >= spots.size():
		return
	var gate_at := Vector3(0, .08, 2.65)
	var elapsed := maxf(0.0, float(city.tick - int(trip.arrival)) + fraction)
	var layout := site.get_node_or_null("Enclosure")
	if layout != null and layout.has_meta("sale_gate"):
		var gate: Array = layout.get_meta("sale_gate")
		gate_at = gate[2]
		var opening := smoothstep(5.0, 6.0, elapsed) * (1.0 - smoothstep(13.6, 15.5, elapsed))
		gate[0].rotation.y = float(gate[1]) + opening * PI * .5
	var ramp := site.to_local(driver.to_global(LIVESTOCK_RAMP))
	var bed := site.to_local(driver.to_global(LIVESTOCK_BED))
	var spot: Vector3 = spots[index]
	var heading := flat_direction(spot, gate_at)
	var approach := spot - heading * .34
	var outside := ramp - flat_direction(ramp, bed) * .26
	var position := spot
	var yaw := .45 + index * 2.4
	var keeper := site.get_meta("animal_keeper") as StreetMotion if site.has_meta("animal_keeper") else null
	var chicken: bool = trip.species == "chicken_pen"
	if keeper != null:
		var home := Vector3(0, .09, 2.16)
		var keeper_path := PackedVector3Array([home, approach, approach, gate_at, gate_at, outside,
			outside, gate_at, home])
		var keeper_times := PackedFloat32Array([0.0, 2.6, 3.8, 5.0, 6.0, 9.2, 10.7, 13.0, 16.0])
		place_loading_keeper(keeper, keeper_path, keeper_times, elapsed)
		keeper.field_work = .8 * smoothstep(2.6, 3.0, elapsed) * (1.0 - smoothstep(3.2, 3.8, elapsed)) if chicken else 0.0
		keeper.field_carry = smoothstep(3.15, 3.8, elapsed) * (1.0 - smoothstep(9.2, 10.7, elapsed)) if chicken else 0.0
	if chicken and keeper != null:
		var grip := site.to_local(keeper.carry_grip_world())
		position = spot.lerp(grip, smoothstep(3.15, 3.8, elapsed))
		position = position.lerp(bed, smoothstep(9.2, 10.7, elapsed))
		yaw = lerp_angle(yaw, keeper.rotation.y, smoothstep(3.15, 3.8, elapsed))
	else:
		var animal_path := PackedVector3Array([spot, gate_at, gate_at, ramp, bed])
		var animal_times := PackedFloat32Array([3.9, 5.75, 6.15, 9.45, 10.7])
		position = loading_path_at(animal_path, animal_times, elapsed)
		var tangent := flat_direction(loading_path_at(animal_path, animal_times, elapsed - .16),
			loading_path_at(animal_path, animal_times, elapsed + .16))
		if not tangent.is_zero_approx():
			yaw = atan2(tangent.x, tangent.z)
		else:
			yaw = float(truck.get("animal_yaw", yaw))
	var cargo_yaw := atan2(flat_direction(ramp, bed).x, flat_direction(ramp, bed).z)
	yaw = lerp_angle(yaw, cargo_yaw, smoothstep(9.2, 10.7, elapsed))
	truck.animal_yaw = yaw
	var pose := Transform3D(Basis(Vector3.UP, yaw), position)
	var use_walking_model := false
	if not chicken and elapsed >= 3.9:
		var walking_model: Node3D = truck.get("walking_model")
		if not is_instance_valid(walking_model):
			var species: Array = AnimalPens.PENS[trip.species]
			walking_model = basin.building_asset(site, "res://game/models/animals/%s.fbx" % species[0],
				position, float(species[4]))
			truck.walking_model = walking_model
			if walking_model != null:
				for player: AnimationPlayer in walking_model.find_children("*", "AnimationPlayer", true, false):
					for clip: String in player.get_animation_list():
						if clip.to_lower().get_slice("|", 1) == "walk":
							player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
							player.play(clip)
							truck.walking_player = player
							break
		if is_instance_valid(walking_model):
			var stride := walking_model.position.distance_to(position)
			walking_model.position = position
			# The imported quadruped rigs face local +Z.
			walking_model.rotation.y = yaw
			var player: AnimationPlayer = truck.get("walking_player")
			if is_instance_valid(player):
				player.speed_scale = 0.0 if elapsed >= 10.7 or (elapsed >= 5.75 and elapsed <= 6.15) else .8
			else:
				animate_quadruped_steps(walking_model, stride)
			use_walking_model = true
	site.set_meta("herd_loading", {"index": index, "pose": pose, "use_walking_model": use_walking_model})
	truck.loading_site = site


func animate_livestock_purchase(city: BasinEconomy, trip: Dictionary, truck: Dictionary, fraction: float) -> void:
	var driver: StreetMotion = truck.driver
	var bed := LIVESTOCK_BED
	if not is_instance_valid(truck.get("incoming_animal")):
		var animal: Node3D
		if trip.species == "chicken_pen":
			animal = AnimalPens.add_chicken(driver, bed, 0, false)
		else:
			var species: Array = AnimalPens.PENS[trip.species]
			animal = basin.building_asset(driver, "res://game/models/animals/%s.fbx" % species[0], bed, float(species[4]))
		if animal == null:
			return
		animal.rotation.y = PI
		truck.incoming_animal = animal
	if city.tick < int(trip.arrival) or not basin.props.has(trip.home):
		return
	var site: Node3D = basin.props[trip.home][1]
	var animal: Node3D = truck.incoming_animal
	var slots := AnimalPens.herd_positions(site)
	var count := BasinEconomy.herd_ages(city.plots[trip.home]).size()
	if count >= slots.size():
		return
	var keeper := site.get_meta("animal_keeper") as StreetMotion if site.has_meta("animal_keeper") else null
	var layout := site.get_node_or_null("Enclosure")
	var gate_at := Vector3(0, .08, 2.65)
	var elapsed := maxf(0.0, float(city.tick - int(trip.arrival)) + fraction)
	if layout != null and layout.has_meta("sale_gate"):
		var gate: Array = layout.get_meta("sale_gate")
		gate_at = gate[2]
		var opening := smoothstep(1.5, 2.7, elapsed) * (1.0 - smoothstep(8.0, 10.3, elapsed))
		gate[0].rotation.y = float(gate[1]) + opening * PI * .5
	var start := site.to_local(driver.to_global(bed))
	var ramp := site.to_local(driver.to_global(LIVESTOCK_RAMP))
	var end: Vector3 = slots[count]
	var points := PackedVector3Array([start, ramp, gate_at, end])
	var times := PackedFloat32Array([2.8, 4.0, 6.0, 8.0])
	var at := loading_path_at(points, times, elapsed)
	var heading := flat_direction(loading_path_at(points, times, elapsed - .12),
		loading_path_at(points, times, elapsed + .12))
	if animal.get_parent() != site:
		animal.reparent(site, true)
	var stride := animal.position.distance_to(at)
	animal.position = at
	if not heading.is_zero_approx():
		animal.rotation.y = lerp_angle(animal.rotation.y, atan2(heading.x, heading.z), .24)
	if animal.has_meta("feet"):
		var distance := float(animal.get_meta("purchase_stride", 0.0)) + stride
		animal.set_meta("purchase_stride", distance)
		var feet: Array = animal.get_meta("feet")
		for i in feet.size():
			feet[i].rotation.x = sin(distance * TAU / .16 + PI * i) * minf(.52, stride * 24.0)
	else:
		animate_quadruped_steps(animal, stride)
	if keeper != null:
		var home := Vector3(0, .09, 2.16)
		var outside := ramp.lerp(gate_at, .18)
		var keeper_path := PackedVector3Array([home, gate_at, gate_at, outside, gate_at, home])
		var keeper_times := PackedFloat32Array([0.0, 1.7, 2.6, 4.0, 5.5, 9.2])
		place_loading_keeper(keeper, keeper_path, keeper_times, elapsed)
	site.set_meta("herd_loading", {})
	truck.loading_site = site


func loading_path_at(points: PackedVector3Array, times: PackedFloat32Array, elapsed: float) -> Vector3:
	for i in range(1, times.size()):
		if elapsed <= times[i]:
			return points[i - 1].lerp(points[i], smoothstep(times[i - 1], times[i], elapsed))
	return points[-1]


func place_loading_keeper(keeper: StreetMotion, points: PackedVector3Array, times: PackedFloat32Array, elapsed: float) -> void:
	var at := loading_path_at(points, times, elapsed)
	var heading := flat_direction(loading_path_at(points, times, elapsed - .12),
		loading_path_at(points, times, elapsed + .12))
	keeper.position = at
	keeper.position.y = .09
	if not heading.is_zero_approx():
		keeper.rotation.y = lerp_angle(keeper.rotation.y, atan2(heading.x, heading.z), .24)


func animate_quadruped_steps(model: Node3D, stride: float) -> void:
	if not model.has_meta("walk_rig"):
		var rigs := model.find_children("*", "Skeleton3D", true, false)
		if rigs.is_empty():
			return
		var rig := rigs[0] as Skeleton3D
		var joints: Array = []
		for name_value: String in ["FrontUpLeg.L", "FrontUpLeg.R", "BackUpLeg.L", "BackUpLeg.R"]:
			var bone := rig.find_bone(name_value)
			if bone < 0:
				continue
			var relative := (model.global_transform.affine_inverse() * rig.global_transform
				* rig.get_bone_global_rest(bone)).basis.orthonormalized()
			var axis := (relative.inverse() * Vector3.RIGHT).normalized()
			joints.append([bone, rig.get_bone_pose_rotation(bone), axis, 1.0 if joints.size() in [0, 3] else -1.0])
		model.set_meta("walk_rig", [rig, joints])
	var setup: Array = model.get_meta("walk_rig")
	var skeleton: Skeleton3D = setup[0]
	var distance := float(model.get_meta("walk_distance", 0.0)) + stride
	model.set_meta("walk_distance", distance)
	for joint: Array in setup[1]:
		var angle := sin(distance * TAU / .72) * float(joint[3]) * minf(.30, stride * 22.0)
		skeleton.set_bone_pose_rotation(int(joint[0]), joint[1] * Quaternion(joint[2], angle))


func park_fuel_tanker(id: String, truck: Dictionary) -> void:
	var garage := petroleum_point(id, "FuelGarage")
	if not garage.is_finite():
		return
	var driver: StreetMotion = truck.driver
	if truck.leg == "garage" and driver.position.is_equal_approx(garage):
		return
	var exit := petroleum_point(id, "FuelLoading")
	var direction := flat_direction(garage, exit) if exit.is_finite() else Vector3.BACK
	driver.transform = Transform3D(Basis(Vector3.UP, atan2(direction.x, direction.z)), garage)
	driver.waiting_to_join = false
	driver.reversing_manually = false
	driver.show()
	driver.set_process(false)
	truck.leg = "garage"
	truck.length = 0.0
	truck.distance = 0.0
	basin.night_lighting.set_vehicle_driving(driver, false)


func move_fuel_loading(city: BasinEconomy, trip: Dictionary, truck: Dictionary, fraction: float, delta: float) -> void:
	var driver: StreetMotion = truck.driver
	var id: String = trip.from
	var time := float(city.tick - int(trip.started)) + fraction
	var key := "%s/loading/%d" % [id, trip.started]
	var loading_time := 1.9
	if truck.leg != key:
		var garage := petroleum_point(id, "FuelGarage")
		var dock := petroleum_point(id, "FuelLoading")
		if not garage.is_finite():
			garage = freight_dock(city, id, trip.cells[0], "fuel")
		if not dock.is_finite():
			dock = garage
		var route := Curve3D.new()
		route.bake_interval = .06
		route.add_point(garage)
		route.add_point(dock)
		start_freight_route(truck, route, key, time, loading_time)
		truck.loading_tick = city.tick if float(truck.length) - float(truck.distance) <= .035 else -1
	advance_freight(truck, time, loading_time, delta)
	if int(truck.loading_tick) < 0 and float(truck.length) - float(truck.distance) <= .035:
		truck.loading_tick = city.tick


func move_freight_truck(city: BasinEconomy, trip: Dictionary, truck: Dictionary, fraction: float, delta: float) -> void:
	var driver: StreetMotion = truck.driver
	var time := float(city.tick - int(trip.depart)) + fraction
	var nominal := maxf(1.0, float(trip.travel))
	var key := freight_leg(trip)
	if truck.leg != key:
		var route: Curve3D
		if trip.kind in ["fuel", "oil"]:
			route = petroleum_road_path(city, trip, driver)
		else:
			var start_at := Vector3.INF
			if trip.kind == "livestock" and trip.phase in ["delivery", "purchase_return"] and (
					truck.get("livestock_phase", "") in ["pickup", "purchase"]) and driver.visible:
				start_at = driver.position
			route = delivery_path(city, trip, driver, .63, start_at)
		start_freight_route(truck, route, key, time, maxf(nominal, int(trip.arrival) - int(trip.depart)))
		if trip.kind == "livestock":
			truck.livestock_phase = trip.phase
	advance_freight(truck, time, nominal, delta)
	if trip.kind == "mine":
		update_mine_truck_load(truck, trip.ore, int(trip.cargo.get(trip.ore, 0)))


func start_freight_route(truck: Dictionary, route: Curve3D, key: String, time: float, travel_time: float) -> void:
	var driver: StreetMotion = truck.driver
	var keep_pose := driver.visible and driver.position.distance_squared_to(route.get_point_position(0)) < .02
	truck.path = route
	truck.length = route.get_baked_length()
	truck.reverse_at = freight_reverse_start(route)
	truck.leg = key
	truck.distance = 0.0 if keep_pose else float(truck.length) * pickup_progress(time / travel_time)
	driver.route_distance = truck.distance
	driver.set_meta("traffic_path", route)
	driver.yielding_to = null
	traffic_yields.erase(driver)
	if keep_pose:
		driver.set_process(true)
		return
	driver.transform = delivery_pose(route, truck.distance, driver.rotation.y)
	driver.hide()
	driver.waiting_to_join = true


func advance_freight(truck: Dictionary, time: float, nominal: float, delta: float) -> void:
	var driver: StreetMotion = truck.driver
	var curve: Curve3D = truck.path
	var length := float(truck.length)
	var target := length * pickup_progress(time / nominal)
	var blocker: StreetMotion
	if is_instance_valid(driver.yielding_to):
		truck.distance = clear_freight_path(driver, curve, truck.distance, delta)
		driver.route_distance = truck.distance
		return
	if driver.visible or traffic_clear(driver, driver.transform):
		if not driver.visible:
			driver.initialized = false
			driver.show()
			driver.set_process(true)
		var reverse_at := float(truck.reverse_at)
		var speed := length / nominal * 1.35
		if float(truck.distance) >= reverse_at:
			speed = minf(speed, 1.12)
		var remaining := minf(target - float(truck.distance), delta * speed)
		var moved := remaining > .00001
		while remaining > .00001:
			var step := minf(.17, remaining)
			var pose := delivery_pose(curve, truck.distance + step, driver.rotation.y)
			blocker = traffic_blocker(driver, pose, true)
			if blocker != null:
				break
			driver.transform = pose
			driver.waiting_to_join = false
			truck.distance += step
			remaining -= step
		driver.reversing_manually = moved and float(truck.distance) > reverse_at
	else:
		blocker = traffic_blocker(driver, driver.transform, true)
	driver.route_distance = truck.distance
	driver.note_traffic_block(blocker, delta)
	basin.night_lighting.set_vehicle_driving(driver, driver.visible and truck.distance < length - .006)


func update_mine_truck_load(truck: Dictionary, ore: String, units: int) -> void:
	if truck.load == units and truck.ore == ore:
		return
	var changed_ore: bool = truck.ore != ore
	truck.load = units
	truck.ore = ore
	var rocks: Array[Node3D] = truck.rocks
	for index in rocks.size():
		var rock := rocks[index]
		rock.visible = units > index * 6
		if changed_ore:
			basin.tune_materials(rock, BasinEconomy.Industry.TINTS[ore])


func ensure_grain_truck() -> bool:
	if is_instance_valid(grain_truck):
		return true
	grain_truck = StreetMotion.new()
	grain_truck.name = "GrainPickup"
	add_child(grain_truck)
	var model: Node3D = basin.building_asset(grain_truck, FARM_TRUCK, Vector3.ZERO, 1.78)
	if model == null:
		grain_truck.queue_free()
		grain_truck = null
		return false
	var bounds: AABB = model.transform * basin.model_bounds(model)
	grain_truck.vehicle_half_size = Vector2(bounds.size.x, bounds.size.z) * .5 + Vector2(.018, .082)
	basin.tune_materials(model, Color("#c1bd9c"))
	grain_truck.set_vehicle_wheels(model)
	basin.night_lighting.install_vehicle(grain_truck, model, false)
	grain_truck.wheel_radius = .15
	truck_load = Node3D.new()
	grain_truck.add_child(truck_load)
	truck_bundles.clear()
	var wheat_gold := StandardMaterial3D.new()
	wheat_gold.albedo_color = Color("#e4b953")
	wheat_gold.roughness = .9
	# Inner bed on the imported pickup is x ±.307 and z -.828 to -.177.
	for z: float in [-.792, -.482]:
		for x: float in [-.178, 0.0, .178]:
			var sheaf := Node3D.new()
			truck_load.add_child(sheaf)
			for stem in range(5):
				var offset := (float(stem) - 2.0) * .025
				var lift := .036 if stem % 2 else .008
				var bunch := crop_in_truck(sheaf, FarmWorkers.WHEAT,
					Vector3(x + offset, PICKUP_BED_FLOOR + lift, z + lift * .55), .265, 1.03 + .045 * (stem % 3))
				if bunch != null:
					for child in bunch.find_children("*", "MeshInstance3D", true, false):
						(child as MeshInstance3D).material_override = wheat_gold
			var corn := crop_in_truck(truck_load, FarmWorkers.CORN, Vector3(x, PICKUP_BED_FLOOR + .04, z + .028), .28, 1.03)
			truck_bundles.append([sheaf, corn])
	displayed_load = Vector2i(-1, -1)
	update_grain_load(0, 0)
	return true


func crop_in_truck(parent: Node3D, path: String, at: Vector3, length: float, pitch: float) -> Node3D:
	var crop: Node3D = basin.building_asset(parent, path, at, 1.0)
	if crop != null:
		var bounds: AABB = basin.model_bounds(crop)
		crop.scale = Vector3.ONE * (length / maxf(bounds.size.y, .01))
		crop.rotation.x = pitch
		for part in crop.find_children("*", "MeshInstance3D", true, false):
			(part as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return crop


func update_grain_load(amount: int, corn_amount: int) -> void:
	var corn := clampi(corn_amount, 0, amount)
	var signature := Vector2i(amount, corn)
	if displayed_load == signature:
		return
	displayed_load = signature
	var minimum := 2 if corn > 0 and corn < amount else int(amount > 0)
	var visible_bundles := clampi(ceili(amount / 2.0), minimum, truck_bundles.size())
	var corn_bundles := 0
	if corn > 0:
		corn_bundles = visible_bundles if corn == amount else clampi(roundi(visible_bundles * float(corn) / amount), 1, visible_bundles - 1)
	for index in truck_bundles.size():
		var slot: Array = truck_bundles[index]
		var crop := 1 if index >= visible_bundles - corn_bundles else 0
		for variant in slot.size():
			if slot[variant] != null:
				slot[variant].visible = index < visible_bundles and variant == crop
