extends Node3D

const STREET_LIGHT_PATH := "res://game/models/city_lod/street-light.glb"
const LAMP_HALO := preload("res://game/materials/lamp_halo.tres")
const EMISSION := {
	"lantern": [Color("#ffd49e"), 2.65],
	"warm_window": [Color("#ffbc72"), .84],
	"soft_window": [Color("#ffdb9d"), .68],
	"headlight": [Color("#ffe0b1"), 2.3],
	"taillight": [Color("#f64028"), 1.7],
}
const STREET_VERGE := 1.29
var amount := 0.0
var static_budget := 7
var vehicle_budget := 3
var lamp_scene: PackedScene
var lamp_parts: Array = []
var lamp_chunks: Dictionary = {}
var street_lamps: Dictionary = {}
var materials: Dictionary = {}
var fixed_lights: Array[OmniLight3D] = []
var headlights: Array[SpotLight3D] = []
var street_cells: Dictionary = {}
var legacy_street := false
var time_to_select := 0.0


func _ready() -> void:
	set_process(false)


func set_quality(quality: int) -> void:
	# Compatibility allows up to eight spotlights on a mesh, or four pairs.
	static_budget = [5, 7, 8][quality]
	vehicle_budget = [2, 3, 4][quality]
	time_to_select = 0.0


func set_night(night: float) -> void:
	var was_dark := amount > 0.0
	amount = smoothstep(.12, .9, night)
	for channel: String in materials:
		for material: StandardMaterial3D in materials[channel].values():
			material.emission_energy_multiplier = float(EMISSION[channel][1]) * amount
	for light in fixed_lights:
		set_light_active(light, light.visible and amount > 0.0)
	for light in headlights:
		set_light_active(light, light.visible and amount > 0.0)
	if amount == 0.0:
		set_process(false)
	elif not was_dark:
		time_to_select = 0.0
		set_process(true)


func _process(delta: float) -> void:
	time_to_select -= delta
	if time_to_select > 0.0:
		return
	time_to_select = .24
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	select_lights(fixed_lights, camera, static_budget)
	select_lights(headlights, camera, vehicle_budget)


func select_lights(lights: Array, camera: Camera3D, limit: int) -> void:
	# Compatibility limits the number of lights that can strike the same mesh.
	# Keep the asphalt and the large terrain mesh within that limit.
	var viewport := get_viewport().get_visible_rect()
	var margin := viewport.grow(72.0)
	var mid := viewport.get_center()
	var screen_scale := maxf(1.0, viewport.size.y * viewport.size.y)
	var closest: Array[Light3D] = []
	var scores: Dictionary = {}
	for light: Light3D in lights:
		if not light.get_parent_node_3d().is_visible_in_tree():
			continue
		var point := camera.unproject_position(light.global_position)
		if margin.has_point(point) and not camera.is_position_behind(light.global_position):
			var keep_visible := .016 if light.visible else 0.0
			scores[light] = point.distance_squared_to(mid) / screen_scale - float(light.get_meta("priority", 0.0)) - keep_visible
			closest.append(light)
	if closest.size() > limit:
		closest.sort_custom(func(a: Light3D, b: Light3D) -> bool: return scores[a] < scores[b])
		closest.resize(limit)
	for light: Light3D in lights:
		var selected := light in closest
		if selected != light.visible:
			set_light_active(light, selected)


func add_bridge_lamp(at: Vector3, toward: Vector3) -> void:
	add_lamp(at, toward, .265, true)


func sync_streets(roads: Dictionary, legacy: bool) -> void:
	if street_cells == roads and legacy_street == legacy:
		return
	street_cells = roads.duplicate()
	legacy_street = legacy
	var placements: Dictionary = {}
	for cell: Vector2i in roads:
		var west := roads.has(cell + Vector2i.LEFT)
		var east := roads.has(cell + Vector2i.RIGHT)
		var north := roads.has(cell + Vector2i.UP) or BasinEconomy.is_bridge_cell(cell + Vector2i.UP)
		var south := roads.has(cell + Vector2i.DOWN) or BasinEconomy.is_bridge_cell(cell + Vector2i.DOWN)
		var horizontal := west or east
		var vertical := north or south
		var straight := (west and east and not vertical) or (north and south and not horizontal)
		horizontal = horizontal or (not vertical and cell.x not in BasinEconomy.BRIDGE_COLUMNS)
		if straight and posmod(cell.x if horizontal else cell.y, 2) != 0:
			continue
		var side := Vector2i.DOWN if horizontal else Vector2i.RIGHT
		var verge_has_road := south if horizontal else east
		var other_verge_has_road := north if horizontal else west
		if verge_has_road and not other_verge_has_road:
			side = -side
		var at := Vector3((cell.x - 1) * 7.0, .055, (cell.y - 1.5) * 7.0)
		var offset := Vector3(side.x, 0, side.y)
		var along := Vector3.RIGHT if horizontal else Vector3.BACK
		var previous := west if horizontal else north
		var next := east if horizontal else south
		var stagger := -.97 if previous else .77 if next else 0.0
		if verge_has_road and other_verge_has_road:
			# Leave both crossing lanes clear at a four-way junction.
			stagger = -1.38
		placements[cell] = [at + offset * STREET_VERGE + along * stagger, -offset]
	if legacy:
		for x: float in [-12.3, -6.7, 5.2]:
			placements[x] = [Vector3(x, .055, -STREET_VERGE), Vector3.BACK]

	for key: Variant in street_lamps.keys():
		if not placements.has(key) or street_lamps[key][0] != placements[key]:
			street_lamps[key][1].hide()
			street_lamps[key][1].queue_free()
			street_lamps.erase(key)
	for key: Variant in placements:
		if street_lamps.has(key):
			continue
		var placement: Array = placements[key]
		var fixture := add_lamp(placement[0], placement[1], .35, false, false)
		if fixture != null:
			street_lamps[key] = [placement, fixture]
	sync_lamp_chunks(placements)


func ensure_lamp_parts() -> void:
	if not lamp_parts.is_empty():
		return
	if lamp_scene == null:
		lamp_scene = load(STREET_LIGHT_PATH) as PackedScene
	if lamp_scene == null:
		return
	var probe := Node3D.new()
	add_child(probe)
	var pole := lamp_scene.instantiate() as Node3D
	probe.add_child(pole)
	pole.scale = Vector3.ONE * .35
	var inverse := probe.global_transform.affine_inverse()
	for child in probe.find_children("*", "MeshInstance3D", true, false):
		var part := child as MeshInstance3D
		if part.mesh == null:
			continue
		var mesh := part.mesh.duplicate() as Mesh
		for index in mesh.get_surface_count():
			var glass := part.get_active_material(index) as StandardMaterial3D
			if glass != null and glass.resource_name == "Light":
				mesh.surface_set_material(index, emissive_variant(glass, "lantern"))
			elif glass != null:
				mesh.surface_set_material(index, glass)
		lamp_parts.append([mesh, inverse * part.global_transform])
	probe.free()


func sync_lamp_chunks(placements: Dictionary) -> void:
	ensure_lamp_parts()
	for chunk_node: Node3D in lamp_chunks.values():
		chunk_node.hide()
		chunk_node.queue_free()
	lamp_chunks.clear()
	if lamp_parts.is_empty() or placements.is_empty():
		return
	var groups: Dictionary = {}
	for placement: Array in placements.values():
		var at: Vector3 = placement[0]
		var toward: Vector3 = placement[1]
		var chunk := Vector2i(floori(at.x / 56.0), floori(at.z / 56.0))
		var list: Array = groups.get_or_add(chunk, [])
		list.append(Transform3D(Basis(Vector3.UP, atan2(toward.x, toward.z)), at))
	for chunk: Vector2i in groups:
		var holder := Node3D.new()
		holder.name = "LampChunk_%d_%d" % [chunk.x, chunk.y]
		add_child(holder)
		lamp_chunks[chunk] = holder
		var xforms: Array = groups[chunk]
		for part_info: Array in lamp_parts:
			var local: Transform3D = part_info[1]
			var batch := MultiMesh.new()
			batch.transform_format = MultiMesh.TRANSFORM_3D
			batch.mesh = part_info[0]
			batch.instance_count = xforms.size()
			for i in xforms.size():
				batch.set_instance_transform(i, (xforms[i] as Transform3D) * local)
			var inst := MultiMeshInstance3D.new()
			inst.multimesh = batch
			holder.add_child(inst)


func add_lamp(at: Vector3, toward: Vector3, scale_factor: float, bridge: bool, include_mesh := true) -> Node3D:
	if include_mesh:
		if lamp_scene == null:
			lamp_scene = load(STREET_LIGHT_PATH) as PackedScene
		if lamp_scene == null:
			return null
	var fixture := Node3D.new()
	fixture.name = "BridgeLamp" if bridge else "StreetLamp"
	add_child(fixture)
	fixture.position = at
	fixture.rotation.y = atan2(toward.x, toward.z)
	if include_mesh:
		var pole := lamp_scene.instantiate() as Node3D
		fixture.add_child(pole)
		pole.scale = Vector3.ONE * scale_factor
		for child in fixture.find_children("*", "MeshInstance3D", true, false):
			var mesh := child as MeshInstance3D
			for index in mesh.mesh.get_surface_count():
				var glass := mesh.get_active_material(index) as StandardMaterial3D
				if glass != null and glass.resource_name == "Light":
					mesh.set_surface_override_material(index, emissive_variant(glass, "lantern"))
	# The arm and the lamp lens of this asset point along its local +Z axis.
	var position := Vector3(0, 6.28, 2.35) * scale_factor
	var pool := add_pool(fixture, position, Color("#ffbc80") if bridge else Color("#ffd19b"),
		5.0 if bridge else 4.6, 3.20 if bridge else 2.75, .14 if bridge else .046)
	add_halo(pool, Vector3(0, .11, 0), 1.20 if bridge else .92, Color("#ffd5aa"))
	return fixture


func light_building(site: Node3D, model: Node3D, footprint: AABB, dark_glass: bool, soft: bool) -> void:
	var has_windows := false
	var channel := "soft_window" if soft else "warm_window"
	for child in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		for index in mesh.mesh.get_surface_count():
			var glass := mesh.get_active_material(index) as StandardMaterial3D
			if glass == null:
				continue
			var label := glass.resource_name.to_lower()
			if "window_glass" in label or label in ["mi_fakeinterior_1", "mi_fakeinterior_3"] or (dark_glass and label == "darkgrey"):
				mesh.set_surface_override_material(index, emissive_variant(glass, channel))
				has_windows = true
	if has_windows:
		var doorstep := Vector3(footprint.get_center().x, .83, footprint.end.z + .32)
		add_pool(site, doorstep, Color("#ffba75"), 2.45, .94, 0.0)


func emissive_variant(original: StandardMaterial3D, channel: String) -> StandardMaterial3D:
	var texture_id := original.albedo_texture.get_instance_id() if original.albedo_texture else 0
	var key := [original.resource_name, original.albedo_color, texture_id]
	if not materials.has(channel):
		materials[channel] = {}
	var variants: Dictionary = materials[channel]
	if not variants.has(key):
		var glowing := original.duplicate() as StandardMaterial3D
		glowing.emission_enabled = true
		glowing.emission = EMISSION[channel][0]
		glowing.emission_energy_multiplier = float(EMISSION[channel][1]) * amount
		variants[key] = glowing
	return variants[key]


func add_pool(owner: Node3D, at: Vector3, color: Color, radius: float, energy: float, priority: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.name = "NightPool"
	light.position = at
	light.light_color = color
	light.light_specular = .28
	light.omni_range = radius
	light.omni_attenuation = 1.45
	light.set_meta("energy", energy)
	light.set_meta("priority", priority)
	light.hide()
	fade_light(light)
	owner.add_child(light)
	fixed_lights.append(light)
	light.tree_exiting.connect(forget_light.bind(fixed_lights, light), CONNECT_ONE_SHOT)
	time_to_select = 0.0
	return light


func install_vehicle(driver: Node3D, model: Node3D, driving: bool) -> void:
	var lenses: Array = []
	var origins := PackedVector3Array()
	var inverse := driver.global_transform.affine_inverse()
	for child in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		for index in mesh.mesh.get_surface_count():
			var glass := mesh.get_active_material(index) as StandardMaterial3D
			if glass == null:
				continue
			var label := glass.resource_name.to_lower()
			if label not in ["headlights", "taillights", "brakelight"]:
				continue
			var channel := "headlight" if label == "headlights" else "taillight"
			lenses.append([mesh, index, mesh.get_surface_override_material(index), emissive_variant(glass, channel)])
			if channel == "headlight":
				var vertices: PackedVector3Array = mesh.mesh.surface_get_arrays(index)[Mesh.ARRAY_VERTEX]
				origins = headlight_origins(vertices, inverse * mesh.global_transform)
	if origins.size() != 2:
		return
	var mount := Node3D.new()
	mount.name = "VehicleLighting"
	driver.add_child(mount)
	var left := add_headlight(mount, origins[0], -.042)
	var right := add_headlight(mount, origins[1], .042)
	left.set_meta("pair", right)
	headlights.append(left)
	left.tree_exiting.connect(forget_light.bind(headlights, left), CONNECT_ONE_SHOT)
	driver.set_meta("vehicle_lights", [mount, lenses])
	set_vehicle_driving(driver, driving)


func headlight_origins(vertices: PackedVector3Array, to_driver: Transform3D) -> PackedVector3Array:
	if vertices.is_empty():
		return PackedVector3Array()
	var all_lenses := AABB(to_driver * vertices[0], Vector3.ZERO)
	for point in vertices:
		all_lenses = all_lenses.expand(to_driver * point)
	var center_x := all_lenses.get_center().x
	var halves: Dictionary = {}
	for vertex in vertices:
		var point := to_driver * vertex
		var side := int(point.x >= center_x)
		var bounds: AABB = halves.get(side, AABB(point, Vector3.ZERO))
		halves[side] = bounds.expand(point)
	var center := all_lenses.get_center()
	var left: AABB = halves.get(0, AABB(center, Vector3.ZERO))
	var right: AABB = halves.get(1, AABB(center, Vector3.ZERO))
	return PackedVector3Array([left.get_center(), right.get_center()])


func add_headlight(mount: Node3D, origin: Vector3, outward: float) -> SpotLight3D:
	var beam := SpotLight3D.new()
	beam.name = "HeadlightBeam"
	beam.position = origin + Vector3(0, .029, .052)
	beam.basis = Basis.looking_at(Vector3(outward, -.16, 1), Vector3.UP)
	beam.light_color = Color("#ffe4c4")
	beam.light_specular = .30
	beam.spot_range = 7.1
	beam.spot_angle = 22.0
	beam.spot_attenuation = .72
	beam.spot_angle_attenuation = .75
	beam.set_meta("energy", 8.8)
	beam.hide()
	fade_light(beam)
	mount.add_child(beam)
	add_halo(beam, Vector3.ZERO, .43, Color("#ffe5ba"))
	return beam


func set_vehicle_driving(driver: Node3D, driving: bool) -> void:
	if not driver.has_meta("vehicle_lights") or driver.get_meta("lights_driving", not driving) == driving:
		return
	driver.set_meta("lights_driving", driving)
	var lighting: Array = driver.get_meta("vehicle_lights")
	lighting[0].visible = driving
	for lens: Array in lighting[1]:
		lens[0].set_surface_override_material(lens[1], lens[3] if driving else lens[2])
	time_to_select = 0.0


func set_light_active(light: Light3D, active: bool) -> void:
	light.visible = active
	if active:
		fade_light(light)
	if light.has_meta("pair"):
		var partner: SpotLight3D = light.get_meta("pair")
		partner.visible = active
		if active:
			fade_light(partner)


func fade_light(light: Light3D) -> void:
	light.light_energy = float(light.get_meta("energy")) * amount
	var halo := light.get_node_or_null("LensGlow") as Sprite3D
	if halo != null:
		halo.modulate.a = .84 * amount


func add_halo(light: Light3D, at: Vector3, width: float, color: Color) -> void:
	var halo := Sprite3D.new()
	halo.name = "LensGlow"
	halo.texture = LAMP_HALO
	halo.position = at
	halo.pixel_size = width / LAMP_HALO.get_width()
	halo.modulate = Color(color, .84 * amount)
	halo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	light.add_child(halo)


func forget_light(list: Array, light: Light3D) -> void:
	list.erase(light)
