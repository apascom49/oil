extends Node3D

const FARMER := "res://Asset Sources/men/GLB/Farmer.glb"
const WHEAT := "res://game/models/farm/quaternius_crops/Wheat_4.glb"
const WHEAT_SHEAF = preload("res://game/models/props/wheat-stalk.glb")
const CORN := "res://game/models/farm/quaternius_crops/Corn Ears.glb"
const BEDS := BasinEconomy.FARM_BED_COUNT
const CUT_TIME := .56

var basin: Node3D
var city: BasinEconomy
var fields: Array[String] = []
var visible_fields: Array[String] = []
var farmers: Dictionary = {}
var next_scan := 0
var last_harvest := ""
var harvest_path_key: Array = []
var harvest_walk := PackedVector3Array()


func sync(data: BasinEconomy, sites: Array[String]) -> void:
	if data == city and fields == sites:
		return
	for id: String in farmers.keys():
		if data != city or id not in sites:
			farmers[id].hide()
			farmers[id].queue_free()
			farmers.erase(id)
	if data != city:
		last_harvest = ""
		harvest_path_key.clear()
	city = data
	fields = sites
	next_scan = 0


func animate(data: BasinEconomy, fraction: float, delta: float, truck: StreetMotion) -> void:
	var job := data.grain_trip
	var work_time := data.tick + fraction - data.grain_arrival_tick() if job.has("bed_start") else -1.0
	var harvesting: String = job.to if job.has("bed_start") and work_time >= 0 else ""
	if not data.standing_grain.has(harvesting):
		harvesting = ""
	if last_harvest != harvesting and data.standing_grain.has(last_harvest):
		basin.show_crop_beds(last_harvest, BEDS - int(data.standing_grain[last_harvest].loaded_beds))
	last_harvest = harvesting

	var harvest_bed := 0
	var phase := 0.0
	if harvesting != "":
		var progress := work_time / BasinEconomy.HARVEST_BED_SECONDS
		harvest_bed = mini(BEDS - 1, int(job.bed_start) + floori(progress))
		phase = fposmod(progress, 1.0)
		basin.show_crop_beds(harvesting, BEDS - harvest_bed - int(phase >= CUT_TIME))

	var now := Time.get_ticks_msec()
	if now >= next_scan:
		update_visible_fields()
		next_scan = now + 150
	var can_spawn: bool = not basin.camera_is_moving and basin.camera.size <= 38.0
	for id: String in visible_fields:
		if not basin.props.has(id):
			continue
		var site: Node3D = basin.props[id][1]
		var farmer := farmers.get(id) as StreetMotion
		if farmer == null and can_spawn:
			farmer = add_farmer(id, site)
			can_spawn = false
		if farmer == null:
			var field: Dictionary = data.plots[id]
			if data.is_seeding(field):
				var progress := (float(field.seed_bed_seconds) + fraction) / BasinEconomy.SEED_BED_SECONDS
				basin.show_crop_beds(id, mini(BEDS, floori(progress) + int(fposmod(progress, 1.0) >= .79)))
			elif field.has("seed_bed_seconds") and int(field.get("growth", 0)) < 60:
				basin.show_crop_beds(id, BEDS)
			continue
		farmer.visible = basin.camera.size <= 38.0
		farmer.set_process(farmer.visible)
		var plot: Dictionary = data.plots[id]
		var motions := Vector2.ZERO
		farmer.field_drop = 0.0
		if id == harvesting and is_instance_valid(truck):
			motions = harvest_bed_motion(farmer, site, truck, id, harvest_bed, phase, delta)
		elif data.is_seeding(plot):
			var sowing := (float(plot.seed_bed_seconds) + fraction) / BasinEconomy.SEED_BED_SECONDS
			var bed := mini(BEDS - 1, floori(sowing))
			var seed_phase := fposmod(sowing, 1.0)
			basin.show_crop_beds(id, bed + int(seed_phase >= .79))
			motions.x = seed_bed_motion(farmer, site, bed, seed_phase, delta)
		else:
			if plot.has("seed_bed_seconds") and int(plot.get("growth", 0)) < 60:
				basin.show_crop_beds(id, BEDS)
			var at := home(site)
			move_worker(farmer, farmer.position.move_toward(at, delta * 1.38), at, delta)
		farmer.field_work = motions.x
		farmer.field_carry = motions.y
		show_hand_load(farmer, motions.y > .5, plot.kind == "cornfield")


func update_visible_fields() -> void:
	visible_fields.clear()
	var camera: Camera3D = basin.camera
	var show_workers := camera.size <= 38.0
	var area := get_viewport().get_visible_rect().grow(115.0)
	for id: String in fields:
		if basin.props.has(id):
			var site: Node3D = basin.props[id][1]
			if area.has_point(camera.unproject_position(site.global_position)):
				visible_fields.append(id)
	for id: String in farmers:
		var worker: StreetMotion = farmers[id]
		var on_screen := show_workers and id in visible_fields
		worker.visible = on_screen
		worker.set_process(on_screen)


func add_farmer(id: String, site: Node3D) -> StreetMotion:
	var worker := StreetMotion.new()
	worker.name = "Farmer_" + id
	add_child(worker)
	var model: Node3D = basin.building_asset(worker, FARMER, Vector3.ZERO, 1.0)
	if model == null:
		worker.queue_free()
		return null
	var bounds: AABB = basin.model_bounds(model)
	model.scale = Vector3.ONE * (1.12 / maxf(.01, bounds.size.y))
	worker.prepare_field_work(model)
	worker.position = home(site)
	farmers[id] = worker
	return worker


func home(site: Node3D) -> Vector3:
	return site.to_global(Vector3(-3.12, .075, 0))


func stance(site: Node3D, index: int) -> Vector3:
	var bed: Vector2 = basin.farm_bed_at(index)
	return site.to_global(Vector3(bed.x, .075, signf(bed.y) * .24))


func toward_crop(site: Node3D, index: int) -> Vector3:
	var bed: Vector2 = basin.farm_bed_at(index)
	return site.to_global(Vector3(bed.x, .075, bed.y))


func seed_bed_motion(farmer: StreetMotion, site: Node3D, index: int, phase: float, delta: float) -> float:
	var start := home(site) if index == 0 else stance(site, index - 1)
	var stop := stance(site, index)
	if phase < .43:
		move_worker(farmer, start.lerp(stop, phase / .43), stop, delta)
		return 0.0
	move_worker(farmer, stop, toward_crop(site, index), delta)
	return sin(clampf((phase - .43) / .57, 0, 1) * PI)


func harvest_bed_motion(farmer: StreetMotion, site: Node3D, truck: StreetMotion, id: String, index: int, phase: float, delta: float) -> Vector2:
	var target := stance(site, index)
	var side := signf(truck.basis.x.dot(site.position - truck.position))
	var loading := truck.to_global(Vector3((side if side != 0 else 1.0) * .57, .06, -.62))
	var key := [id, index, loading, target]
	if harvest_path_key != key:
		harvest_path_key = key
		var parked := site.to_local(loading)
		var bed: Vector2 = basin.farm_bed_at(index)
		var gate := 1.09 * signf(parked.x + .01)
		if absf(parked.x) > 2.8:
			gate = parked.x
		elif absf(parked.z) < 1.1:
			gate = bed.x
		harvest_walk = PackedVector3Array([loading, site.to_global(Vector3(gate, .075, parked.z)),
			site.to_global(Vector3(gate, .075, 0)), site.to_global(Vector3(bed.x, .075, 0)), target])
	if phase < .39:
		var progress := phase / .39
		move_worker(farmer, walk_point(progress), walk_point(minf(1.0, progress + .08)), delta)
		return Vector2.ZERO
	if phase < .63:
		move_worker(farmer, target, toward_crop(site, index), delta)
		return Vector2(sin((phase - .39) / .24 * PI), float(phase >= CUT_TIME))
	if phase < .94:
		var progress := 1.0 - (phase - .63) / .31
		move_worker(farmer, walk_point(progress), walk_point(maxf(0.0, progress - .08)), delta)
		return Vector2(0.0, 1.0)
	move_worker(farmer, loading, truck.to_global(Vector3(0, .06, -.62)), delta)
	farmer.field_drop = smoothstep(.94, 1.0, phase)
	farmer.field_drop_position = truck.to_global(Vector3(0, .42, -.62))
	return Vector2((phase - .94) * 6.0, 1.0)


func walk_point(progress: float) -> Vector3:
	var length := 0.0
	for index in range(1, harvest_walk.size()):
		length += harvest_walk[index - 1].distance_to(harvest_walk[index])
	var remaining := length * progress
	for index in range(1, harvest_walk.size()):
		var start := harvest_walk[index - 1]
		var end := harvest_walk[index]
		var leg := start.distance_to(end)
		if remaining <= leg:
			return start.move_toward(end, remaining)
		remaining -= leg
	return harvest_walk[-1]


func move_worker(farmer: StreetMotion, at: Vector3, toward: Vector3, delta: float) -> void:
	farmer.position = at
	var heading := toward - at
	if heading.length_squared() > .001:
		farmer.rotation.y = lerp_angle(farmer.rotation.y, atan2(heading.x, heading.z), minf(1.0, delta * 16.0))


func show_hand_load(farmer: StreetMotion, visible_load: bool, corn: bool) -> void:
	var name_value := "CornInHands" if corn else "WheatInHands"
	var other := farmer.get_node_or_null("WheatInHands" if corn else "CornInHands") as Node3D
	if other != null:
		other.hide()
	var load_in_hands := farmer.get_node_or_null(name_value) as Node3D
	if visible_load and load_in_hands == null:
		load_in_hands = Node3D.new()
		load_in_hands.name = name_value
		farmer.add_child(load_in_hands)
		load_in_hands.position = Vector3(0, .71, .36)
		var crop: Node3D = basin.building_asset(load_in_hands, CORN if corn else WHEAT_SHEAF.resource_path, Vector3.ZERO, 1.0)
		if crop != null:
			var bounds: AABB = basin.model_bounds(crop)
			var length := .34 if corn else .54
			var spread := 1.0 if corn else .79
			var across_arms := Vector3(.97, .26, .14).normalized()
			var axis := Basis(Quaternion(Vector3.UP, across_arms))
			var dimensions := Vector3(spread, 1.0, spread) * length / maxf(.01, bounds.size.y)
			crop.basis = axis.scaled_local(dimensions)
			crop.position = across_arms * (-length * .5) + Vector3(0, .035, .027)
			if not corn:
				basin.tune_materials(crop, Color(1.20, 1.14, .86))
			for part in crop.find_children("*", "MeshInstance3D", true, false):
				(part as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if load_in_hands != null:
		load_in_hands.visible = visible_load
	farmer.hand_load = load_in_hands if visible_load else null
