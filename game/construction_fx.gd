extends Node3D

const PAVING_SHADER = preload("res://game/materials/road_paving.gdshader")
const EXCAVATOR := "res://game/models/props/excavator.glb"
const MIXER := "res://game/models/traffic/cement-mixer-truck.glb"
const ROLLER := "res://game/models/traffic/road-roller.glb"
const MIXER_WHEELS: Array[String] = ["wheel_FL_mesh", "wheel_FR_mesh", "wheel_ML_mesh",
	"wheel_MR_mesh", "wheel_RL_mesh", "wheel_RR_mesh"]
const HALF_CELL := 3.5
const DUST_TINT := Color("#cbb38e")

var road_tween: Tween
var road_machine: Node3D
var paving_machine: StreetMotion
var paving_dust: CPUParticles3D
static var dust_mesh: SphereMesh
static var dust_growth: Curve
static var dust_gradient: Gradient
var unfinished_roads: Array[Node3D] = []
var road_materials: Array[Dictionary] = []


static func pause_outside_view(node: Node3D, bounds: AABB) -> void:
	var visibility := VisibleOnScreenEnabler3D.new()
	visibility.aabb = bounds
	node.add_child(visibility)


static func add_dust(parent: Node3D, at: Vector3, strength := 1.0) -> CPUParticles3D:
	var dust := CPUParticles3D.new()
	dust.name = "WorkDust"
	dust.emitting = false
	dust.position = at
	dust.amount = clampi(roundi(13.0 * strength), 5, 24)
	dust.lifetime = .90
	dust.preprocess = .24
	dust.randomness = .5
	dust.direction = Vector3(.25, .8, .18).normalized()
	dust.spread = 58.0
	dust.initial_velocity_min = .30
	dust.initial_velocity_max = .88
	dust.gravity = Vector3(.52, -.24, .14)
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	dust.emission_sphere_radius = .37
	dust.scale_amount_min = .45
	dust.scale_amount_max = 1.22
	dust.angular_velocity_min = -65.0
	dust.angular_velocity_max = 65.0
	if dust_mesh == null:
		dust_growth = Curve.new()
		dust_growth.max_value = 1.25
		dust_growth.add_point(Vector2(0, .46))
		dust_growth.add_point(Vector2(.28, .87))
		dust_growth.add_point(Vector2(1, 1.22))
		dust_gradient = Gradient.new()
		dust_gradient.offsets = PackedFloat32Array([0, .14, .54, 1])
		dust_gradient.colors = PackedColorArray([Color(DUST_TINT, .06), Color(DUST_TINT, .42), Color(DUST_TINT, .24), Color(DUST_TINT, 0)])
		var appearance := StandardMaterial3D.new()
		appearance.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		appearance.vertex_color_use_as_albedo = true
		appearance.roughness = 1.0
		dust_mesh = SphereMesh.new()
		dust_mesh.radius = .33
		dust_mesh.height = dust_mesh.radius * 1.6
		dust_mesh.radial_segments = 6
		dust_mesh.rings = 3
		dust_mesh.material = appearance
	dust.scale_amount_curve = dust_growth
	dust.color_ramp = dust_gradient
	dust.mesh = dust_mesh
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(dust)
	pause_outside_view(dust, AABB(Vector3(-1.6, -.8, -1.6), Vector3(3.2, 2.9, 3.2)))
	return dust


func animate_roads(view: Node3D, cells: Array[String], route: Array[Vector2i] = []) -> void:
	clear_roads()
	if cells.is_empty():
		return
	var pieces := {}
	for id: String in cells:
		if view.props.has(id):
			var cell: Vector2i = view.visual_cell(id)
			var piece: Node3D = view.props[id][1]
			piece.hide()
			unfinished_roads.append(piece)
			pieces[cell] = piece
	if pieces.is_empty():
		return
	if route.is_empty():
		route = []
		for cell: Vector2i in pieces:
			route.append(cell)

	prepare_road_machine(view)
	road_machine = paving_machine
	paving_machine.initialized = false
	paving_machine.set_process(true)
	paving_machine.show()
	paving_dust.emitting = true
	road_tween = create_tween()
	var step_time := clampf(6.4 / route.size(), .18, .72)
	for index in range(route.size()):
		var cell := route[index]
		var center := global_center(view, cell)
		var previous := route[index - 1] if index > 0 else cell
		var next := route[index + 1] if index + 1 < route.size() else cell
		var before := horizontal_direction(previous, cell)
		var after := horizontal_direction(cell, next)
		if index == 0:
			before = after
		if index == route.size() - 1:
			after = before
		if before == Vector3.ZERO:
			before = Vector3.FORWARD
		if after == Vector3.ZERO:
			after = before
		var from := center - before * (1.1 if index == 0 else HALF_CELL)
		var to := center + after * (1.3 if index == route.size() - 1 else HALF_CELL)
		var road: Node3D = pieces.get(cell)
		if index == 0:
			road_machine.global_position = from
			road_machine.rotation.y = atan2(before.x, before.z)
		var piece_id := road.get_instance_id() if road != null else 0
		if piece_id != 0:
			road_tween.tween_callback(start_road_piece.bind(piece_id, from, before))
		road_tween.tween_method(advance_road_piece.bind(from, center, before, 0.0, .5), 0.0, 1.0, step_time * .5)
		road_tween.tween_method(advance_road_piece.bind(center, to, after, .5, 1.0), 0.0, 1.0, step_time * .5)
		if piece_id != 0:
			road_tween.tween_callback(finish_road_piece.bind(piece_id))
	road_tween.tween_callback(paving_dust.set_emitting.bind(false))
	road_tween.tween_interval(.31)
	road_tween.tween_callback(clear_roads)


func clear_roads() -> void:
	if road_tween != null:
		road_tween.kill()
		road_tween = null
	restore_road_materials()
	for piece: Node3D in unfinished_roads:
		if is_instance_valid(piece) and not piece.is_queued_for_deletion():
			piece.show()
	unfinished_roads.clear()
	if is_instance_valid(road_machine):
		paving_dust.emitting = false
		paving_machine.set_process(false)
		paving_machine.hide()
	road_machine = null


func prepare_road_machine(view: Node3D) -> void:
	if paving_machine != null:
		return
	paving_machine = StreetMotion.new()
	paving_machine.name = "PavingCrew"
	paving_machine.hide()
	add_child(paving_machine)
	paving_machine.set_process(false)
	var imported: Node3D = view.building_asset(paving_machine, ROLLER, Vector3.ZERO, 2.15)
	if imported != null:
		for name_value: String in ["drum_F", "drum_R"]:
			var drum := imported.find_child(name_value, true, false) as Node3D
			if drum != null:
				paving_machine.wheels.append(drum)
				paving_machine.wheel_axes.append(Vector3.RIGHT)
		paving_machine.wheel_radius = .244
	paving_dust = add_dust(paving_machine, Vector3(0, .14, -.43), 1.0)


func global_center(view: Node3D, cell: Vector2i) -> Vector3:
	if BasinEconomy.is_bridge_cell(cell):
		return view.to_global(Vector3(view.bridge_x(cell.x), .17, view.RIVER_Z))
	var id: String = view.visual_index.get(cell, "")
	if id != "":
		return view.to_global(view.center(id) + Vector3.UP * .095)
	return view.to_global(Vector3((cell.x - 1) * 7.0, .17, (cell.y - 1.5) * 7.0))


static func horizontal_direction(from: Vector2i, to: Vector2i) -> Vector3:
	var difference := to - from
	return Vector3(difference.x, 0, difference.y).normalized()


func start_road_piece(piece_id: int, from: Vector3, direction: Vector3) -> void:
	var road := instance_from_id(piece_id) as Node3D
	if road == null or road.is_queued_for_deletion():
		return
	var sweep_axis := Vector2(direction.x, direction.z)
	var center := Vector2(road.global_position.x, road.global_position.z)
	var origin := sweep_axis.dot(center) - HALF_CELL - .12
	var materials := {}
	for child in road.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		for surface in range(mesh.mesh.get_surface_count()):
			var original := mesh.get_active_material(surface) as StandardMaterial3D
			if original == null:
				continue
			var material: ShaderMaterial = materials.get(original)
			if material == null:
				material = ShaderMaterial.new()
				material.shader = PAVING_SHADER
				if original.albedo_texture != null:
					material.set_shader_parameter("paving_albedo", original.albedo_texture)
				material.set_shader_parameter("tint", original.albedo_color)
				material.set_shader_parameter("roughness", original.roughness)
				material.set_shader_parameter("texture_scale", Vector2(original.uv1_scale.x, original.uv1_scale.y))
				material.set_shader_parameter("texture_offset", Vector2(original.uv1_offset.x, original.uv1_offset.y))
				material.set_shader_parameter("cut_alpha", original.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED)
				material.set_shader_parameter("sweep_direction", sweep_axis)
				material.set_shader_parameter("sweep_front", minf(origin, sweep_axis.dot(Vector2(from.x, from.z))))
				materials[original] = material
			road_materials.append({"mesh": mesh, "surface": surface, "material": mesh.get_surface_override_material(surface), "fx": material, "origin": origin})
			mesh.set_surface_override_material(surface, material)
	road.show()


func advance_road_piece(time: float, from: Vector3, to: Vector3, direction: Vector3, a: float, b: float) -> void:
	road_machine.global_position = from.lerp(to, time)
	road_machine.rotation.y = lerp_angle(road_machine.rotation.y, atan2(direction.x, direction.z), .26)
	var progress := lerpf(a, b, time)
	for entry: Dictionary in road_materials:
		var material: ShaderMaterial = entry.fx
		material.set_shader_parameter("sweep_front", entry.origin + (HALF_CELL * 2.0 + .29) * progress)


func finish_road_piece(piece_id: int) -> void:
	restore_road_materials()
	var road := instance_from_id(piece_id) as Node3D
	if road != null:
		unfinished_roads.erase(road)


func restore_road_materials() -> void:
	for entry: Dictionary in road_materials:
		if is_instance_valid(entry.mesh):
			entry.mesh.set_surface_override_material(entry.surface, entry.material)
	road_materials.clear()
