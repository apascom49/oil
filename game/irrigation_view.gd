extends Node3D

const PIPE_PACKED := preload("res://game/models/props/pipe-segment.glb")
const FLOW_SHADER = preload("res://game/materials/flowing_irrigation_pipe.gdshader")
const TOWER := "res://game/models/farm/WaterTower.fbx"
const SHED := "res://game/models/farm/OpenBarn.fbx"
const PUMP := "res://game/models/props/generator.glb"
const FOOTING := "res://game/models/downtown/Sidewalk_Straight_3m.gltf"
const WATERLINE := 17.25
const PIPE_HEIGHT := .24
const PIPE_PORT_HEIGHT := .50
const ROAD_SHOULDER := 1.15
const PIPE_PICK_RADIUS := 12.0
const INTAKE_MODEL := "res://game/models/civic/building_13_water_pump.glb"
const INTAKE_WIDTH := 4.45
const INTAKE_BASE_Y := -.69
# Socket centers in the source mesh, before building_asset centers and scales it.
const INTAKE_MESH_ORIGIN := Vector3(.185, -1.58, .545)
const INTAKE_MESH_WIDTH := 9.07
const SUCTION_PORTS := [Vector3(-1.72, -1.58, 4.60), Vector3(-.02, -1.58, 4.60)]
const DISCHARGE_PORT := Vector3(4.50, -.85, -1.80)

var basin: Node3D
var pipe_mesh: Mesh
var network: Node3D
var preview: Node3D
var network_signature := ""
var preview_signature := ""
var installed: Dictionary = {}
var exposed_supply: Dictionary = {}
var preview_material: StandardMaterial3D
var tap_material: StandardMaterial3D
var inactive_material: StandardMaterial3D
var active_material: ShaderMaterial
var show_flow := false
var intake_pipes: Dictionary = {}
var pulling_intakes: Dictionary = {}


func _ready() -> void:
	var pipe_asset := PIPE_PACKED.instantiate()
	var source := pipe_asset.find_child("pipe-segment_body", true, false) as MeshInstance3D
	if source != null:
		pipe_mesh = source.mesh
		inactive_material = source.mesh.surface_get_material(0).duplicate() as StandardMaterial3D
		inactive_material.albedo_color = Color("#a4aeb6")
		inactive_material.roughness = .76
		inactive_material.metallic = .08
		inactive_material.roughness_texture = null
		inactive_material.metallic_texture = null
		active_material = ShaderMaterial.new()
		active_material.shader = FLOW_SHADER
		active_material.set_shader_parameter("pipe_albedo", inactive_material.albedo_texture)
		preview_material = inactive_material.duplicate() as StandardMaterial3D
		preview_material.albedo_color = Color("#b7edfcdb")
		preview_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		tap_material = inactive_material.duplicate() as StandardMaterial3D
		tap_material.albedo_color = Color("#f6d475")
	pipe_asset.free()
	network = Node3D.new()
	network.name = "UndergroundWaterPipes"
	add_child(network)
	network.hide()
	preview = Node3D.new()
	preview.name = "WaterLinkPreview"
	add_child(preview)
	preview.hide()


func build_intake(site: Node3D, details: bool) -> void:
	var z := site.global_position.z if site.is_inside_tree() else site.position.z
	var bank := 1.0 if z < WATERLINE else -1.0
	var works := Node3D.new()
	site.add_child(works)
	if details:
		works.global_rotation = Vector3.ZERO
	var pump: Node3D = basin.building_asset(works, INTAKE_MODEL, Vector3(0, INTAKE_BASE_Y, 0), INTAKE_WIDTH)
	if pump != null:
		pump.rotation.y = 0.0 if bank > 0.0 else PI
	if not details or pump == null:
		return
	var river_distance := absf(WATERLINE - works.global_position.z)
	var inlet_x := (intake_socket(SUCTION_PORTS[0], bank).x + intake_socket(SUCTION_PORTS[1], bank).x) * .5
	var midpoint := inlet_x
	for bridge_x: float in basin.bridge_positions():
		var from_bridge := works.global_position.x + inlet_x - bridge_x
		if absf(from_bridge) < 2.0:
			inlet_x += (2.0 if from_bridge >= 0.0 else -2.0) - from_bridge
			break
	var spout_z := (river_distance - .58) * bank
	var inlet_depth := -.98 - works.global_position.y
	var suction := PackedVector4Array()
	for port: Vector3 in SUCTION_PORTS:
		var socket := intake_socket(port, bank)
		var end_z := bank * maxf(spout_z * bank, socket.z * bank + .55)
		var points: Array[Vector3] = [
			Vector3(socket.x + inlet_x - midpoint, inlet_depth, end_z),
			Vector3(socket.x, socket.y - .20, socket.z),
			socket + Vector3.UP * .025,
		]
		collect_pipe(suction, round_corners(points), .31)
	var pickup := render_pipe(works, suction, inactive_material)
	register_intake_flow(site, pickup)


func intake_socket(port: Vector3, bank: float) -> Vector3:
	var local := (port - INTAKE_MESH_ORIGIN) * (INTAKE_WIDTH / INTAKE_MESH_WIDTH)
	return Vector3(local.x * bank, INTAKE_BASE_Y + local.y, local.z * bank)


func build_tank(site: Node3D) -> void:
	footing(site, Vector3.ZERO, Vector2(2.45, 2.45))
	var tower: Node3D = basin.building_asset(site, TOWER, Vector3(0, .105, 0), 1.34)
	if tower == null:
		return
	for node in tower.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		for index in range(mesh.mesh.get_surface_count()):
			var source := mesh.mesh.surface_get_material(index) as StandardMaterial3D
			if source == null:
				continue
			var material := source.duplicate() as StandardMaterial3D
			match source.resource_name:
				"Grey": material.albedo_color = Color("#729cae")
				"DarkGrey": material.albedo_color = Color("#4c6880")
			material.roughness = .77
			mesh.set_surface_override_material(index, material)


func footing(site: Node3D, at: Vector3, dimensions: Vector2) -> void:
	var slab: Node3D = basin.fit_tile(FOOTING, at, dimensions, false, false, site)
	basin.tune_materials(slab, Color("#bdc4b3"))


func redraw(data: BasinEconomy) -> void:
	var signature := PackedStringArray()
	for key: String in data.irrigation_pipes:
		var pair: Array = data.irrigation_pipes[key]
		signature.append("%s:%d:%s:%s" % [key, int(data.plots[pair[1]].get("facing", 0)),
			data.irrigation_junctions.get(key, {}), basin.building_position(data, pair[1])])
	if not data.irrigation_pipes.is_empty():
		for id: String in data.plots:
			if data.plots[id].kind == "road":
				signature.append("road:" + id)
	var value := ";".join(signature)
	if value != network_signature:
		network_signature = value
		clear_geometry(network)
		installed.clear()
		exposed_supply.clear()
		var used := {}
		for key: String in data.irrigation_pipes:
			var pair: Array = data.irrigation_pipes[key]
			var supply := PackedVector4Array()
			var junction: Dictionary = data.irrigation_junctions.get(key, {})
			var pipes := make_connection(data, pair[0], pair[1], used, junction, supply)
			var instance := render_pipe(network, pipes, inactive_material, true)
			if instance != null:
				installed[key] = instance
				exposed_supply[key] = supply
	refresh_flow(data)


func register_intake_flow(site: Node3D, pipe: Node3D) -> void:
	if pipe == null:
		return
	var at: Vector3 = basin.to_local(site.global_position)
	var cell := Vector2i(roundi(at.x / 7.0 + 1.0), roundi(at.z / 7.0 + 1.5))
	var id: String = basin.visual_index.get(cell, "")
	if id != "":
		intake_pipes[id] = pipe
		pipe.visible = show_flow
		set_pipe_material(pipe, active_material if pulling_intakes.has(id) else inactive_material)


func refresh_flow(data: BasinEconomy) -> void:
	network.visible = show_flow
	preview.visible = show_flow
	pulling_intakes.clear()
	for key: String in installed:
		if not data.irrigation_pipes.has(key):
			continue
		var pair: Array = data.irrigation_pipes[key]
		var flowing := show_flow and data.irrigation_flowing(pair[0], pair[1])
		set_pipe_material(installed[key], active_material if flowing else inactive_material)
		if flowing and data.plots[pair[0]].kind == "intake":
			pulling_intakes[pair[0]] = true
	for id: String in intake_pipes.keys():
		var node: Variant = intake_pipes[id]
		if not is_instance_valid(node):
			intake_pipes.erase(id)
			continue
		node.visible = show_flow
		set_pipe_material(node, active_material if pulling_intakes.has(id) else inactive_material)


func set_pipe_material(group: Node3D, material: Material) -> void:
	if group.get_meta("pipe_material") == material:
		return
	for child: MultiMeshInstance3D in group.get_children():
		child.material_override = material
	group.set_meta("pipe_material", material)


func pick_pipe(screen: Vector2) -> Dictionary:
	var camera: Camera3D = basin.camera
	var closest := PIPE_PICK_RADIUS * PIPE_PICK_RADIUS
	var result := {}
	for key: String in exposed_supply:
		var pieces: PackedVector4Array = exposed_supply[key]
		for index in range(0, pieces.size(), 2):
			var from := endpoint(pieces[index])
			var to := endpoint(pieces[index + 1])
			if camera.is_position_behind(from) or camera.is_position_behind(to):
				continue
			var a := camera.unproject_position(from)
			var delta := camera.unproject_position(to) - a
			var length_squared := delta.length_squared()
			if length_squared < .01:
				continue
			var along := clampf((screen - a).dot(delta) / length_squared, 0.0, 1.0)
			var distance := screen.distance_squared_to(a + delta * along)
			if distance >= closest:
				continue
			closest = distance
			result = {"key": key, "point": from.lerp(to, along)}
	return result


func endpoint(value: Vector4) -> Vector3:
	return Vector3(value.x, value.y, value.z)


func junction_position(junction: Dictionary) -> Vector3:
	var point: Variant = junction.get("point", Vector3.ZERO)
	if point is Vector3:
		return point
	if point is Array and point.size() == 3:
		return Vector3(float(point[0]), float(point[1]), float(point[2]))
	return Vector3.ZERO


func show_route(source: String, target: String, data: BasinEconomy, junction: Dictionary = {}) -> void:
	var has_target := not source.is_empty() and not target.is_empty() and source != target
	if not has_target and junction.is_empty():
		clear_preview()
		return
	var facing := int(data.plots[target].get("facing", 0)) if has_target else 0
	var signature := "%s:%s:%d:%s" % [source, target, facing, junction]
	if preview_signature == signature:
		return
	clear_preview()
	preview_signature = signature
	if has_target:
		render_pipe(preview, make_connection(data, source, target, {}, junction), preview_material)
	if not junction.is_empty():
		var point := junction_position(junction)
		var marker := PackedVector4Array()
		collect_pipe(marker, [point + Vector3.UP * .02, point + Vector3.UP * .39], .58)
		render_pipe(preview, marker, tap_material)


func clear_preview() -> void:
	if preview == null or preview_signature.is_empty():
		return
	clear_geometry(preview)
	preview_signature = ""


func clear_geometry(root: Node3D) -> void:
	for child in root.get_children():
		root.remove_child(child)
		child.queue_free()


func make_connection(data: BasinEconomy, source: String, target: String, used: Dictionary = {},
		junction: Dictionary = {}, supply: PackedVector4Array = PackedVector4Array()) -> PackedVector4Array:
	var origin: Vector3 = basin.building_position(data, source)
	var destination: Vector3 = basin.building_position(data, target)
	var source_is_pump: bool = data.plots[source].kind == "intake"
	var target_kind: String = data.plots[target].kind
	var target_is_field := target_kind in BasinEconomy.CROP_KINDS
	var field_edge: Vector2 = basin.farm_size(data, target) * .5
	var farmland_rotation := int(data.plots[target].get("facing", 0)) * PI * .5 if target_is_field else 0.0
	if posmod(roundi(farmland_rotation / (PI * .5)), 2) != 0:
		field_edge = Vector2(field_edge.y, field_edge.x)
	var bed_step: float = basin.FARM_BED_SPACING.x * (field_edge.x * 2.0 / basin.FARM_FIELD_SIZE.x)
	var bank := 1.0 if origin.z < WATERLINE else -1.0
	var port := origin + intake_socket(DISCHARGE_PORT, bank)
	var a := Vector3(port.x + bank * 1.02, PIPE_HEIGHT, port.z) if source_is_pump else origin + Vector3(.66, PIPE_HEIGHT, .40)
	var b := destination + Vector3(field_edge.x + .06, PIPE_HEIGHT, field_edge.y + .06).rotated(Vector3.UP, farmland_rotation) if target_is_field else destination + Vector3(-.66, PIPE_HEIGHT, -.40)
	var route := plot_edge_route(a, b, origin, destination, bank if source_is_pump else 1.0) if junction.is_empty() else branch_route(junction_position(junction), b, destination, data)
	var pipes := PackedVector4Array()
	if source_is_pump and junction.is_empty():
		var lead: Array[Vector3] = [port + Vector3.UP * .025, port - Vector3.UP * .23,
			Vector3(port.x + bank * .71, port.y - .23, port.z), a]
		collect_pipe(pipes, round_corners(lead), .22, used)
	collect_ground_route(pipes, round_corners(route), .22 if source_is_pump and junction.is_empty() else .36, data, used)
	supply.append_array(pipes)
	# A field has a compact manifold and a drip line down each pair of beds.
	if target_is_field:
		var manifold: Array[Vector3] = [b, destination + Vector3(-field_edge.x, PIPE_HEIGHT, field_edge.y + .06).rotated(Vector3.UP, farmland_rotation)]
		collect_pipe(pipes, manifold, .25, used)
		for x: float in [-bed_step, 0.0, bed_step]:
			var lateral: Array[Vector3] = [
				destination + Vector3(x, PIPE_HEIGHT, field_edge.y + .06).rotated(Vector3.UP, farmland_rotation),
				destination + Vector3(x, PIPE_HEIGHT - .07, -field_edge.y + .08).rotated(Vector3.UP, farmland_rotation)]
			collect_pipe(pipes, lateral, .13, used)
	elif target_kind == "water_tank":
		var fill_pipe: Array[Vector3] = [b, b + Vector3.UP * 3.30]
		collect_pipe(pipes, fill_pipe, .28, used)
	return pipes


func branch_route(a: Vector3, b: Vector3, target: Vector3, data: BasinEconomy) -> Array[Vector3]:
	var x_edge := target.x + (3.27 if b.x >= target.x else -3.27)
	var z_edge := target.z + (3.23 if b.z >= target.z else -3.23)
	var via_x := Vector3(x_edge, b.y, b.z)
	var via_z := Vector3(b.x, b.y, z_edge)
	if (a.z < WATERLINE) != (target.z < WATERLINE):
		var from_bank := WATERLINE - 4.18 if a.z < WATERLINE else WATERLINE + 4.18
		var to_bank := WATERLINE + 4.18 if a.z < WATERLINE else WATERLINE - 4.18
		var rack_x := bridge_rack_x(a.x, x_edge)
		return [a, Vector3(a.x, a.y, from_bank), Vector3(rack_x, a.y, from_bank),
			Vector3(rack_x, a.y, to_bank), Vector3(x_edge, b.y, to_bank), via_x, b]
	var best: Array[Vector3] = [a, Vector3(x_edge, a.y, a.z), via_x, b]
	var score := route_score(best, data)
	var along_z: Array[Vector3] = [a, Vector3(a.x, a.y, z_edge), via_z, b]
	var along_z_score := route_score(along_z, data)
	if along_z_score < score:
		best = along_z
		score = along_z_score
	var source_row := (roundf(a.z / 7.0 + 1.5) - 1.5) * 7.0
	for side: float in [-1.0, 1.0]:
		var row := source_row + side * 3.23
		var via_row: Array[Vector3] = [a, Vector3(a.x, a.y, row), Vector3(x_edge, b.y, row), via_x, b]
		var value := route_score(via_row, data)
		if value < score:
			best = via_row
			score = value
	return best


func bridge_rack_x(from_x: float, to_x: float) -> float:
	var span_x: float = basin.bridge_positions()[0]
	for bridge_x: float in basin.bridge_positions():
		if absf(from_x - bridge_x) + absf(to_x - bridge_x) < absf(from_x - span_x) + absf(to_x - span_x):
			span_x = bridge_x
	return span_x + 1.04


func plot_edge_route(a: Vector3, b: Vector3, origin: Vector3, target: Vector3, source_side := 1.0) -> Array[Vector3]:
	var from_edge := Vector3(origin.x + source_side * 3.27, a.y, a.z)
	var to_edge := Vector3(target.x + (3.27 if b.x >= target.x else -3.27), b.y, b.z)
	# Cross only on a bridge. Use its outer curb as a pipe rack over the water.
	if (origin.z < WATERLINE) != (target.z < WATERLINE):
		var rack_x := bridge_rack_x(from_edge.x, to_edge.x)
		var from_bank := WATERLINE - 4.18 if origin.z < WATERLINE else WATERLINE + 4.18
		var to_bank := WATERLINE + 4.18 if origin.z < WATERLINE else WATERLINE - 4.18
		return [a, from_edge, Vector3(from_edge.x, a.y, from_bank), Vector3(rack_x, a.y, from_bank),
			Vector3(rack_x, a.y, to_bank), Vector3(to_edge.x, b.y, to_bank), to_edge, b]
	var row := origin.z + (3.23 if target.z >= origin.z else -3.23)
	var alternate_row := origin.z - (3.23 if target.z >= origin.z else -3.23)
	var first: Array[Vector3] = [a, from_edge, Vector3(from_edge.x, a.y, row),
		Vector3(to_edge.x, b.y, row), to_edge, b]
	var second: Array[Vector3] = [a, from_edge, Vector3(from_edge.x, a.y, alternate_row),
		Vector3(to_edge.x, b.y, alternate_row), to_edge, b]
	return first if route_score(first) <= route_score(second) else second


func route_score(route: Array[Vector3], data: BasinEconomy = null) -> float:
	var score := 0.0
	for index in range(1, route.size()):
		var a := route[index - 1]
		var b := route[index]
		var length := a.distance_to(b)
		score += length
		for step in range(1, ceili(length)):
			var point := a.lerp(b, step / length)
			var cell := Vector2i(roundi(point.x / 7.0 + 1.0), roundi(point.z / 7.0 + 1.5))
			var id: String = basin.visual_index.get(cell, "")
			if id == "":
				score += 4.0
			elif data != null and data.plots[id].kind not in ["", "road"]:
				var local: Vector3 = point - basin.center(id)
				if absf(local.x) < 2.55 and absf(local.z) < 2.55:
					score += 6.0
	return score


func round_corners(route: Array[Vector3]) -> Array[Vector3]:
	var result: Array[Vector3] = [route[0]]
	for index in range(1, route.size() - 1):
		var current := route[index]
		var incoming := current - result[-1]
		var outgoing := route[index + 1] - current
		if outgoing.length_squared() < .01 or incoming.length_squared() < .01:
			continue
		if incoming.normalized().dot(outgoing.normalized()) > .90:
			continue
		var trim := minf(.25, minf(incoming.length(), outgoing.length()) * .23)
		result.append(current - incoming.normalized() * trim)
		result.append(current + outgoing.normalized() * trim)
	result.append(route[-1])
	return result


func collect_ground_route(out: PackedVector4Array, route: Array[Vector3], diameter: float,
		data: BasinEconomy, used: Dictionary) -> void:
	# The pipe is buried where it crosses a paved road and stays exposed on verges.
	var road_masks := {}
	for index in range(1, route.size()):
		var a := route[index - 1]
		var b := route[index]
		var steps := maxi(1, ceili(a.distance_to(b) / .22))
		var start := a
		var visible := true
		for step in range(steps):
			var crosses_road := under_road(a.lerp(b, (step + .5) / steps), data, road_masks)
			if crosses_road == not visible:
				continue
			var boundary := a.lerp(b, step / float(steps)) - Vector3.UP * .08
			if visible:
				collect_pipe(out, [start, boundary], diameter, used)
			start = boundary
			visible = not crosses_road
		if visible:
			collect_pipe(out, [start, b], diameter, used)


func under_road(point: Vector3, data: BasinEconomy, road_masks: Dictionary) -> bool:
	var cell := Vector2i(roundi(point.x / 7.0 + 1.0), roundi(point.z / 7.0 + 1.5))
	var id: String = basin.visual_index.get(cell, "")
	if id == "" or data.plots[id].kind != "road":
		return false
	if not road_masks.has(id):
		road_masks[id] = basin.road_connections(data, id)
	var mask: int = road_masks[id]
	var at: Vector3 = basin.center(id)
	var local := point - at
	var across_x := absf(local.x) <= ROAD_SHOULDER
	var across_z := absf(local.z) <= ROAD_SHOULDER
	return (across_x and across_z) or (across_z and bool(mask & (1 if local.x < 0.0 else 2))) or (across_x and bool(mask & (4 if local.z < 0.0 else 8)))


func collect_pipe(out: PackedVector4Array, points: Array[Vector3], diameter: float, used: Dictionary = {}) -> void:
	for index in range(1, points.size()):
		var a := points[index - 1]
		var b := points[index]
		var length := a.distance_to(b)
		if length < .04:
			continue
		var sections := maxi(1, ceili(length / 3.15))
		for segment in range(sections):
			var start := a.lerp(b, segment / float(sections))
			var finish := a.lerp(b, (segment + 1) / float(sections))
			var endpoints := [str(start.snappedf(.01)), str(finish.snappedf(.01))]
			endpoints.sort()
			var key := "%s:%s" % endpoints
			if used.has(key):
				continue
			used[key] = true
			out.append(Vector4(start.x, start.y, start.z, diameter))
			out.append(Vector4(finish.x, finish.y, finish.z, diameter))


func render_pipe(parent: Node3D, pieces: PackedVector4Array, material: Material, split_into_chunks := false) -> Node3D:
	if pieces.is_empty() or pipe_mesh == null:
		return null
	var group := Node3D.new()
	group.set_meta("pipe_material", material)
	var chunks: Dictionary = {}
	var travel := 0.0
	for index in range(pieces.size() >> 1):
		var start := Vector3(pieces[index * 2].x, pieces[index * 2].y, pieces[index * 2].z)
		var finish := Vector3(pieces[index * 2 + 1].x, pieces[index * 2 + 1].y, pieces[index * 2 + 1].z)
		var delta := finish - start
		var across := pieces[index * 2].w
		var length := delta.length()
		var flow := Color(fposmod(travel / 1.9, 1.0), length / 3.2, 0.0, 1.0)
		travel += length
		var up := Vector3.FORWARD if absf(delta.normalized().y) > .95 else Vector3.UP
		var direction := Basis.looking_at(delta, up)
		direction = direction.scaled_local(Vector3(across, across, length * .5 + .004))
		var middle := (start + finish) * .5
		var key: Vector2i = basin.landscape_chunk(middle) if split_into_chunks else Vector2i.ZERO
		var batch: Array = chunks.get_or_add(key, [])
		batch.append([Transform3D(direction, middle - direction.y * PIPE_PORT_HEIGHT), flow])
	for pieces_in_chunk: Array in chunks.values():
		var mesh := MultiMesh.new()
		mesh.transform_format = MultiMesh.TRANSFORM_3D
		mesh.mesh = pipe_mesh
		mesh.use_custom_data = true
		mesh.instance_count = pieces_in_chunk.size()
		for index in pieces_in_chunk.size():
			var piece: Array = pieces_in_chunk[index]
			mesh.set_instance_transform(index, piece[0])
			mesh.set_instance_custom_data(index, piece[1])
		var instance := MultiMeshInstance3D.new()
		instance.multimesh = mesh
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		instance.material_override = material
		group.add_child(instance)
	parent.add_child(group)
	return group
