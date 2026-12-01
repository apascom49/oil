extends RefCounted

const PENS := {
	"cow_pen": ["Cow", "حظيرة الأبقار", 280, 2, 1.50, Color("#8c7954"), Color("#536b56")],
	"sheep_pen": ["Sheep", "مرعى الأغنام", 220, 3, 1.05, Color("#778959"), Color("#75614a")],
	"horse_pen": ["Horse", "إسطبل الخيول", 300, 2, 1.62, Color("#a68a61"), Color("#944e37")],
	"llama_pen": ["Llama", "مرعى اللاما", 250, 2, 1.38, Color("#868950"), Color("#8f6a45")],
	"zebra_pen": ["Zebra", "مرعى الحمار الوحشي", 300, 2, 1.48, Color("#a9985d"), Color("#72634f")],
	"chicken_pen": ["", "قنّ الدجاج", 160, 3, .56, Color("#c9a66d"), Color("#8a4636")],
}

const MODEL_PATH := "res://game/models/animals/%s.obj"
const KEEPER_MODEL := "res://Asset Sources/men/GLB/Farmer.glb"

const COAT_COLORS := {
	"Cow": {"white": "#f7f0df", "black": "#40332b", "pink": "#c98480"},
	"Sheep": {"white": "#f5e7ca", "black": "#695344"},
	"Horse": {"material.003": "#ad6c3e", "material.006": "#59382a"},
	"Llama": {"white": "#f3dfb4", "brown": "#bd9061", "grey": "#9b795c"},
	"Zebra": {"white": "#f4ead7", "black": "#4c4038"},
}

static var coat_materials: Dictionary = {}


static func coat_material(species: String, source: Material) -> Material:
	if source == null:
		return null
	var palette: Dictionary = COAT_COLORS.get(species, {})
	var name_value := source.resource_name.to_lower()
	for color_name: String in palette:
		if not name_value.begins_with(color_name):
			continue
		var key := species + "/" + color_name
		if not coat_materials.has(key):
			var material := StandardMaterial3D.new()
			material.albedo_color = Color(palette[color_name])
			material.roughness = .89
			coat_materials[key] = material
		return coat_materials[key]
	return source


static func match_coat_materials(model: Node3D, species: String) -> void:
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if part.mesh == null:
			continue
		for surface in part.mesh.get_surface_count():
			var source := part.get_active_material(surface)
			var adjusted := coat_material(species, source)
			if adjusted != source:
				part.set_surface_override_material(surface, adjusted)



static func build(site: Node3D, plot: Dictionary, details: bool, place_model: Callable, model_bounds: Callable) -> void:
	var kind: String = plot.kind
	var layout := Node3D.new()
	layout.name = "Enclosure"
	site.add_child(layout)
	if plot.has("pen_pieces"):
		build_custom_enclosure(layout, kind, plot.pen_pieces, place_model, site.get_meta("shared_fences", []))
		site.set_meta("herd_spots", BasinEconomy.pen_slots(plot))
	else:
		build_enclosure(layout, kind, place_model)
		layout.scale = Vector3(1.10, 1.0, 1.08)
	merge_enclosure(layout)
	build_herd(site, kind)
	update_herd(site, plot)
	if details:
		add_keeper(site, kind, place_model, model_bounds)
		add_roaming_animals(site, plot, place_model)


static func merge_enclosure(layout: Node3D) -> void:
	var surfaces: Dictionary = {}
	var local := layout.global_transform.affine_inverse()
	for child in layout.find_children("*", "MeshInstance3D", true, false):
		var part := child as MeshInstance3D
		var source := part.mesh as ArrayMesh
		if source == null:
			return
		for surface in source.get_surface_count():
			if source.surface_get_primitive_type(surface) != Mesh.PRIMITIVE_TRIANGLES:
				return
			var key := [part.get_active_material(surface), source.surface_get_format(surface)]
			var builder: SurfaceTool = surfaces.get(key)
			if builder == null:
				builder = SurfaceTool.new()
				builder.begin(Mesh.PRIMITIVE_TRIANGLES)
				surfaces[key] = builder
			builder.append_from(source, surface, local * part.global_transform)
	if surfaces.is_empty():
		return
	var combined := ArrayMesh.new()
	for key: Array in surfaces:
		var builder: SurfaceTool = surfaces[key]
		builder.set_material(key[0])
		builder.commit(combined)
	for child in layout.get_children():
		layout.remove_child(child)
		child.queue_free()
	var merged := MeshInstance3D.new()
	merged.mesh = combined
	layout.add_child(merged)


static func build_custom_enclosure(site: Node3D, kind: String, pieces: Array, place_model: Callable,
		shared_fences: Array) -> void:
	for piece: Array in pieces:
		if piece in shared_fences:
			continue
		var start := Vector3(piece[1], .05, piece[2])
		if piece[0] == "shelter":
			if kind != "chicken_pen":
				place_model.call(site, "res://game/models/farm/OpenBarn.fbx", start, 1.65)
			else:
				var coop := SurfaceTool.new()
				coop.begin(Mesh.PRIMITIVE_TRIANGLES)
				add_box(coop, Vector3(.90, .60, .76), start + Vector3(0, .32, 0))
				for side in [-1.0, 1.0]:
					add_box(coop, Vector3(.61, .09, .88), start + Vector3(side * .23, .68, 0), side * -.32)
				finish_group(site, coop, Color("#8a4636"))
			continue
		var end := Vector3(piece[3], .05, piece[4])
		var length := start.distance_to(end)
		if length < .1:
			continue
		var segment := Node3D.new()
		segment.position = start
		segment.rotation.y = atan2(start.z - end.z, end.x - start.x)
		site.add_child(segment)
		var rails := SurfaceTool.new()
		rails.begin(Mesh.PRIMITIVE_TRIANGLES)
		var is_gate: bool = piece[0] == "gate"
		var opening := minf(length, 1.55) if is_gate else length
		var setback := (length - opening) * .5
		for y in [.27, .58]:
			add_box(rails, Vector3(opening, .09, .08), Vector3(opening * .5, y, 0))
		var posts := 1 if is_gate else ceili(length / 1.15)
		var post_mesh := SurfaceTool.new()
		post_mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in posts + 1:
			add_box(post_mesh, Vector3(.13, .73, .13), Vector3(length * i / posts, .36, 0))
		if setback > .05:
			for x: float in [setback, length - setback]:
				add_box(post_mesh, Vector3(.13, .73, .13), Vector3(x, .36, 0))
			for y in [.27, .58]:
				add_box(post_mesh, Vector3(setback, .09, .08), Vector3(setback * .5, y, 0))
				add_box(post_mesh, Vector3(setback, .09, .08), Vector3(length - setback * .5, y, 0))
		finish_group(segment, post_mesh, Color("#866342"))
		if is_gate:
			add_box(rails, Vector3(.09, .62, .10), Vector3(opening * .5, .40, 0))
			var leaf := Node3D.new()
			leaf.position.x = setback
			segment.add_child(leaf)
			finish_group(leaf, rails, Color("#574835"))
			if not site.has_meta("sale_gate"):
				site.set_meta("sale_gate", [leaf, 0.0, (start + end) * .5])
		else:
			finish_group(segment, rails, Color("#9b764e"))


static func build_enclosure(site: Node3D, kind: String, place_model: Callable) -> void:
	var pen: Array = PENS[kind]
	var ground := SurfaceTool.new()
	ground.begin(Mesh.PRIMITIVE_TRIANGLES)
	add_box(ground, Vector3(5.8, .08, 5.2), Vector3(0, .034, 0))
	var grass := kind in ["cow_pen", "sheep_pen", "llama_pen"]
	var texture_path := "res://game/materials/ground/Grass001_1K-JPG_Color.jpg" if grass else "res://game/materials/ground/Ground102_1K-JPG_Color.jpg"
	finish_group(site, ground, Color("#c3d288") if grass else Color("#ddc095"), false, load(texture_path))
	var paving := SurfaceTool.new()
	paving.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in 4:
		add_box(paving, Vector3(.95, .05, .30), Vector3(0, .076, 1.86 + index * .32))
	add_box(paving, Vector3(1.56, .08, 1.30), Vector3(1.81, .08, -1.21))
	if kind == "cow_pen":
		add_box(paving, Vector3(1.61, .06, .84), Vector3(-1.87, .085, -1.80))
	elif kind == "horse_pen":
		add_box(paving, Vector3(1.0, .04, 2.22), Vector3(1.83, .084, .46))
	finish_group(site, paving, Color("#b6a58a"), false)

	var fence := SurfaceTool.new()
	fence.begin(Mesh.PRIMITIVE_TRIANGLES)
	for level in [.28, .60]:
		add_box(fence, Vector3(5.6, .10, .08), Vector3(0, level, -2.45))
		for side in [-1.0, 1.0]:
			add_box(fence, Vector3(.08, .10, 4.9), Vector3(side * 2.8, level, 0))
			add_box(fence, Vector3(2.26, .10, .08), Vector3(side * 1.67, level, 2.45))
	for x in [-2.8, -.54, .54, 2.8]:
		add_box(fence, Vector3(.14, .78, .14), Vector3(x, .44, 2.45))
	for x in [-2.8, 0.0, 2.8]:
		add_box(fence, Vector3(.14, .78, .14), Vector3(x, .44, -2.45))
	for x in [-2.8, 2.8]:
		add_box(fence, Vector3(.14, .78, .14), Vector3(x, .44, 0))
	var height := 1.15 if kind == "chicken_pen" else 1.75
	for x in [1.15, 2.48]:
		add_box(fence, Vector3(.13, height, .13), Vector3(x, height * .5 + .075, -1.78))
		add_box(fence, Vector3(.13, height, .13), Vector3(x, height * .5 + .075, -.65))
	for board in 5:
		add_box(fence, Vector3(1.48, .16, .10), Vector3(1.81, .22 + board * (height - .16) / 5.0, -1.83))
	add_box(fence, Vector3(1.42, .19, .46), Vector3(-1.87, .20, -1.80))
	add_box(fence, Vector3(.96, .09, .14), Vector3(0, .87, 2.45))
	match kind:
		"cow_pen":
			add_box(fence, Vector3(.56, .60, .58), Vector3(.63, .37, -1.66))
		"horse_pen":
			add_box(fence, Vector3(.08, .88, 1.28), Vector3(1.18, .50, -1.21))
			add_box(fence, Vector3(1.38, .08, .09), Vector3(1.82, .63, -.63))
		"sheep_pen":
			for index in 2:
				add_box(fence, Vector3(.62, .28, .39), Vector3(.52, .23 + index * .27, -2.05))
		"llama_pen":
			add_box(fence, Vector3(.84, .23, .69), Vector3(.41, .19, -1.74))
		"zebra_pen":
			add_box(fence, Vector3(1.45, .75, .08), Vector3(1.81, .47, -1.91))
		"chicken_pen":
			add_box(fence, Vector3(1.37, .56, 1.20), Vector3(1.81, .66, -1.21))
			add_box(fence, Vector3(.38, .09, 1.05), Vector3(1.59, .24, -.25))
			for x in [-2.7, -2.2, -1.7, -1.2, -.7, .7, 1.2, 1.7, 2.2, 2.7]:
				add_box(fence, Vector3(.026, .68, .028), Vector3(x, .36, 2.435))
	finish_group(site, fence, Color("#9b764e"))

	var roof := SurfaceTool.new()
	roof.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1.0, 1.0]:
		add_box(roof, Vector3(.96, .13, 1.54), Vector3(1.81 + side * .40, height + .20, -1.21), side * -.28)
	add_box(roof, Vector3(.11, .10, 1.58), Vector3(1.81, height + .34, -1.21))
	finish_group(site, roof, pen[6])
	if kind == "chicken_pen":
		var coop_trim := SurfaceTool.new()
		coop_trim.begin(Mesh.PRIMITIVE_TRIANGLES)
		add_box(coop_trim, Vector3(.34, .32, .03), Vector3(1.59, .59, -.594))
		add_box(coop_trim, Vector3(.30, .21, .03), Vector3(2.16, .76, -.594))
		finish_group(site, coop_trim, Color("#473a32"), false)
	var water := SurfaceTool.new()
	water.begin(Mesh.PRIMITIVE_TRIANGLES)
	add_box(water, Vector3(1.24, .016, .33), Vector3(-1.87, .298, -1.80))
	finish_group(site, water, Color("#5c98a5"), false)
	if kind != "chicken_pen":
		var barn_path := "res://game/models/farm/Barn.fbx" if kind in ["cow_pen", "horse_pen"] else "res://game/models/farm/OpenBarn.fbx"
		var barn := place_model.call(site, barn_path, Vector3(-1.35, .075, -.91), 2.55 if kind == "horse_pen" else 2.25) as Node3D
		if barn != null:
			barn.rotation.y = -PI * .5


static func add_keeper(site: Node3D, kind: String, place_model: Callable, model_bounds: Callable) -> void:
	var keeper := StreetMotion.new()
	keeper.name = "AnimalKeeper"
	site.add_child(keeper)
	var model := place_model.call(keeper, KEEPER_MODEL, Vector3.ZERO, 1.0) as Node3D
	if model == null:
		keeper.queue_free()
		return
	var bounds: AABB = model_bounds.call(model)
	model.scale = Vector3.ONE * (1.12 / maxf(.01, bounds.size.y))
	keeper.prepare_field_work(model)
	keeper.position = Vector3(0, .09, 2.16)
	keeper.rotation.y = PI
	var supplies := Node3D.new()
	supplies.name = "JobSupplies"
	site.add_child(supplies)
	var prop := SurfaceTool.new()
	prop.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tint := Color("#b3bac0") if kind == "cow_pen" else Color("#ad7951")
	if kind == "cow_pen":
		var pail := CylinderMesh.new()
		pail.top_radius = .105
		pail.bottom_radius = .075
		pail.height = .19
		pail.radial_segments = 8
		prop.append_from(pail, 0, Transform3D(Basis.IDENTITY, Vector3(0, .09, 0)))
	else:
		add_box(prop, Vector3(.24, .12, .18), Vector3(0, .06, 0))
	finish_group(supplies, prop, tint, false)
	supplies.hide()
	site.set_meta("animal_keeper", keeper)
	site.set_meta("animal_supplies", supplies)


static func animate_job(site: Node3D, plot: Dictionary, tick: int, fraction: float) -> void:
	var keeper := site.get_meta("animal_keeper") as StreetMotion if site.has_meta("animal_keeper") else null
	if keeper == null:
		return
	if site.has_meta("herd_loading"):
		return
	var supplies: Node3D = site.get_meta("animal_supplies")
	var remaining := int(plot.get("animal_work", 0))
	var entrance := Vector3(0, .09, 2.16)
	if remaining <= 0:
		if keeper.position == entrance and not supplies.visible:
			return
		supplies.hide()
		keeper.position = entrance
		keeper.rotation.y = PI
		keeper.field_work = 0.0
		keeper.field_carry = 0.0
		keeper.hand_load = null
		return
	if not keeper.pose_visibility.is_on_screen():
		return
	var recipe: Dictionary = BasinEconomy.ANIMAL_JOBS[plot.kind]
	var advancing := int(plot.get("animal_work_tick", -1)) == tick
	var phase := clampf((float(recipe.seconds) - remaining + (fraction if advancing else 0.0)) / float(recipe.seconds), 0.0, 1.0)
	var station := Vector3(-1.0, .09, 1.54)
	match plot.kind:
		"chicken_pen": station = Vector3(.52, .09, .36)
		"horse_pen", "zebra_pen": station.x = .99
		"sheep_pen", "llama_pen": station.x = -.97
	var journey := smoothstep(0.0, .27, phase) - smoothstep(.73, 1.0, phase)
	keeper.position = entrance.lerp(station, journey)
	var heading := station - entrance
	var working := phase >= .27 and phase < .73
	keeper.rotation.y = atan2(heading.x, heading.z)
	if working:
		keeper.rotation.y = PI * .5 if station.x > 0.0 else -PI * .5
	elif phase >= .73:
		keeper.rotation.y += PI
	var frequency := 32.0 if plot.kind in ["cow_pen", "sheep_pen", "llama_pen"] else 19.0
	var bend := .85 if plot.kind in ["cow_pen", "chicken_pen"] else .47
	keeper.field_work = bend * (.52 + .48 * sin(phase * frequency)) if working else 0.0
	keeper.field_carry = 1.0 if phase >= .73 and recipe.product != "" else 0.0
	if keeper.field_carry > 0.0:
		if supplies.get_parent() != keeper:
			supplies.reparent(keeper, false)
		keeper.hand_load = supplies
	elif working:
		keeper.hand_load = null
		if supplies.get_parent() != site:
			supplies.reparent(site, false)
		supplies.position = station + Vector3(signf(station.x) * .28, 0, .16)
	supplies.visible = working or keeper.field_carry > 0.0


static func add_chicken(site: Node3D, position: Vector3, index: int, animate: bool) -> Node3D:
	var bird := Node3D.new()
	bird.position = position
	bird.rotation.y = [.45, -1.25, 2.10][index]
	site.add_child(bird)
	var feather := Color("#e9dfc8") if index != 1 else Color("#bb8153")
	oval(bird, Vector3(.32, .30, .46), Vector3(0, .28, 0), feather)
	oval(bird, Vector3(.18, .28, .24), Vector3(0, .36, -.21), feather)
	var feet: Array[Node3D] = []
	for x in [-.066, .066]:
		var foot := Node3D.new()
		foot.position = Vector3(x, .145, 0)
		bird.add_child(foot)
		var leg := SurfaceTool.new()
		leg.begin(Mesh.PRIMITIVE_TRIANGLES)
		add_box(leg, Vector3(.028, .12, .029), Vector3(0, -.06, 0))
		add_box(leg, Vector3(.044, .025, .080), Vector3(0, -.122, .022))
		finish_group(foot, leg, Color("#bd7c3e"), false)
		feet.append(foot)
	bird.set_meta("feet", feet)
	var head := Node3D.new()
	head.position = Vector3(0, .38, .131)
	bird.add_child(head)
	oval(head, Vector3(.19, .19, .19), Vector3(0, .10, .034), feather)
	oval(head, Vector3(.07, .07, .125), Vector3(0, .08, .147), Color("#db9c42"))
	oval(head, Vector3(.055, .08, .115), Vector3(0, .199, .031), Color("#b74b39"))
	var eyes := SurfaceTool.new()
	eyes.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in [-.084, .084]:
		add_box(eyes, Vector3(.034, .035, .035), Vector3(x, .109, .087))
	finish_group(head, eyes, Color("#292020"), false)
	if animate:
		var motion := head.create_tween().set_loops()
		motion.tween_interval(.6 + index * .32)
		motion.tween_property(head, "rotation:x", .98, .20)
		motion.tween_property(head, "rotation:x", .02, .21)
		motion.tween_interval(.34)
		motion.tween_property(head, "rotation:x", 0.0, .14)
	return bird


static func oval(parent: Node3D, size: Vector3, at: Vector3, tint: Color) -> void:
	var mesh := SphereMesh.new()
	mesh.radial_segments = 8
	mesh.rings = 4
	var group := SurfaceTool.new()
	group.begin(Mesh.PRIMITIVE_TRIANGLES)
	group.append_from(mesh, 0, Transform3D(Basis.from_scale(size), at))
	finish_group(parent, group, tint, false)


static func build_herd(site: Node3D, kind: String) -> void:
	var parts: Array = []
	var pen: Array = PENS[kind]
	if kind == "chicken_pen":
		var template := Node3D.new()
		site.add_child(template)
		add_chicken(template, Vector3.ZERO, 0, false)
		template.get_child(0).rotation.y = 0.0
		for part: MeshInstance3D in template.find_children("*", "MeshInstance3D", true, false):
			var pose := part.transform
			var ancestor := part.get_parent() as Node3D
			while ancestor != template:
				pose = ancestor.transform * pose
				ancestor = ancestor.get_parent() as Node3D
			parts.append([part.mesh, pose])
		template.free()
	else:
		var model := load(MODEL_PATH % pen[0]) as Mesh
		if model == null:
			return
		if model is ArrayMesh:
			for surface in model.get_surface_count():
				model.surface_set_material(surface, coat_material(pen[0], model.surface_get_material(surface)))
		var bounds := model.get_aabb()
		var size := float(pen[4]) / maxf(.01, maxf(bounds.size.x, bounds.size.z))
		var center := bounds.get_center()
		center.y = bounds.position.y
		parts.append([model, Transform3D(Basis.from_scale(Vector3.ONE * size), -center * size)])
	var batches: Array = []
	for part: Array in parts:
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = part[0]
		batch.instance_count = maxi(1, herd_positions(site).size())
		batch.visible_instance_count = 0
		var herd := MultiMeshInstance3D.new()
		herd.multimesh = batch
		herd.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		site.add_child(herd)
		batches.append([batch, part[1]])
	site.set_meta("herd_batches", batches)


static func herd_positions(site: Node3D) -> Array:
	return site.get_meta("herd_spots", [Vector3(-1.80, .08, 1.48), Vector3(1.78, .08, 1.43),
		Vector3(-.63, .08, 1.87), Vector3(.58, .08, 1.83), Vector3(-.25, .08, .53),
		Vector3(2.33, .08, .35), Vector3(-2.16, .08, .44), Vector3(.88, .08, .52)])


static func add_roaming_animals(site: Node3D, plot: Dictionary, place_model: Callable) -> void:
	var spots := herd_positions(site)
	if spots.is_empty() or BasinEconomy.herd_ages(plot).is_empty():
		return
	spots = spots.slice(0, BasinEconomy.herd_ages(plot).size())
	var boundary := BasinEconomy.pen_boundary(plot) if plot.has("pen_pieces") else PackedVector2Array([
		Vector2(-2.8, -2.45), Vector2(2.8, -2.45), Vector2(2.8, 2.45), Vector2(-2.8, 2.45)])
	var roaming: Array = []
	var resting: Array[int] = []
	var chicken: bool = plot.kind == "chicken_pen"
	for index in mini(spots.size(), BasinEconomy.herd_ages(plot).size()):
		var start: Vector3 = spots[index]
		var end := roaming_endpoint(start, index, spots, boundary, plot.get("pen_pieces", []), chicken, roaming)
		if not end.is_finite():
			resting.append(index)
			continue
		var turn_radius := roaming_turn_radius(start, end, index, spots, boundary, plot.get("pen_pieces", []), chicken)
		if is_zero_approx(turn_radius):
			continue
		var walker: Node3D
		if chicken:
			walker = add_chicken(site, start, 0, true)
		else:
			var species: Array = PENS[plot.kind]
			walker = place_model.call(site, "res://game/models/animals/%s.fbx" % species[0], start, float(species[4])) as Node3D
		if walker != null:
			walker.hide()
			roaming.append([walker, start, end, walker.scale, index, find_roaming_clips(walker), turn_radius])
		if roaming.size() == 3:
			break
	for index: int in resting:
		if roaming.size() == 3:
			break
		var at: Vector3 = spots[index]
		var walker: Node3D
		if chicken:
			walker = add_chicken(site, at, 0, true)
		else:
			var species: Array = PENS[plot.kind]
			walker = place_model.call(site, "res://game/models/animals/%s.fbx" % species[0], at, float(species[4])) as Node3D
		if walker != null:
			walker.hide()
			roaming.append([walker, at, at, walker.scale, index, find_roaming_clips(walker), 0.0])
	site.set_meta("roaming_animals", roaming)


static func roaming_endpoint(start: Vector3, slot: int, spots: Array, boundary: PackedVector2Array,
		pieces: Array, chicken: bool, roaming: Array) -> Vector3:
	var distances := [.82, .52, .30] if chicken else [1.45, 1.0, .72]
	for distance: float in distances:
		for direction: Vector3 in [Vector3.RIGHT, Vector3.FORWARD, Vector3.LEFT, Vector3.BACK]:
			var end := start + direction * distance
			if roaming_route_clear(start, end, slot, spots, boundary, pieces, chicken) and (
					roaming_lanes_separate(start, end, roaming, .52 if chicken else 1.0)) and (
					not is_zero_approx(roaming_turn_radius(start, end, slot, spots, boundary, pieces, chicken))):
				return end
	return Vector3.INF


static func find_roaming_clips(walker: Node3D) -> Dictionary:
	var clips := {}
	for player: AnimationPlayer in walker.find_children("*", "AnimationPlayer", true, false):
		for clip: String in player.get_animation_list():
			var name_value := clip.get_slice("|", 1).to_lower()
			if name_value in ["walkslow", "walk", "idle"]:
				player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
				clips[name_value] = clip
				clips.player = player
	return clips


static func roaming_lanes_separate(start: Vector3, end: Vector3, roaming: Array, clearance: float) -> bool:
	for setup: Array in roaming:
		var other_start: Vector3 = setup[1]
		var other_end: Vector3 = setup[2]
		var a := Vector2(start.x, start.z)
		var b := Vector2(end.x, end.z)
		var c := Vector2(other_start.x, other_start.z)
		var d := Vector2(other_end.x, other_end.z)
		if Geometry2D.segment_intersects_segment(a, b, c, d) != null:
			return false
		if Geometry2D.get_closest_point_to_segment(d, a, b).distance_to(d) < clearance or (
				Geometry2D.get_closest_point_to_segment(b, c, d).distance_to(b) < clearance):
			return false
	return true


static func roaming_route_clear(start: Vector3, end: Vector3, slot: int, spots: Array,
		boundary: PackedVector2Array, pieces: Array, chicken := false) -> bool:
	var a := Vector2(start.x, start.z)
	var b := Vector2(end.x, end.z)
	if not Geometry2D.is_point_in_polygon(b, boundary):
		return false
	for i in boundary.size():
		var c := boundary[i]
		var d := boundary[(i + 1) % boundary.size()]
		if Geometry2D.segment_intersects_segment(a, b, c, d) != null:
			return false
		if Geometry2D.get_closest_point_to_segment(b, c, d).distance_to(b) < (.26 if chicken else .63):
			return false
	for i in spots.size():
		if i == slot:
			continue
		var other := Vector2(spots[i].x, spots[i].z)
		if Geometry2D.get_closest_point_to_segment(other, a, b).distance_to(other) < (.37 if chicken else .73):
			return false
	for piece: Array in pieces:
		if piece[0] == "shelter":
			var shelter := Vector2(piece[1], piece[2])
			if Geometry2D.get_closest_point_to_segment(shelter, a, b).distance_to(shelter) < (.8 if chicken else 1.12):
				return false
	return true


static func roaming_turn_radius(start: Vector3, end: Vector3, slot: int, spots: Array,
		boundary: PackedVector2Array, pieces: Array, chicken: bool) -> float:
	var radii := [.28, -.28, .19, -.19] if chicken else [.54, -.54, .40, -.40, .30, -.30]
	for radius: float in radii:
		var length := start.distance_to(end) * 2.0 + TAU * absf(radius)
		var previous := start
		var clear := true
		var samples := ceili(length / .12)
		for sample in range(1, samples + 1):
			var point := roaming_track_point(start, end, radius, length * float(sample) / samples)
			if not roaming_route_clear(previous, point, slot, spots, boundary, pieces, chicken):
				clear = false
				break
			previous = point
		if clear:
			return radius
	return 0.0


static func roaming_track_point(start: Vector3, end: Vector3, radius: float, distance: float) -> Vector3:
	var straight := start.distance_to(end)
	var forward := start.direction_to(end)
	var side := Vector3(-forward.z, 0.0, forward.x) * signf(radius)
	var r := absf(radius)
	var half_turn := PI * r
	var at := fposmod(distance, 2.0 * (straight + half_turn))
	if at < straight:
		return start + forward * at
	at -= straight
	if at < half_turn:
		var angle := at / r
		return end + forward * (sin(angle) * r) + side * ((1.0 - cos(angle)) * r)
	at -= half_turn
	if at < straight:
		return end - forward * at + side * (2.0 * r)
	var angle := (at - straight) / r
	return start - forward * (sin(angle) * r) + side * ((1.0 + cos(angle)) * r)


static func animate_roaming_animals(site: Node3D, plot: Dictionary, time: float, animate_steps: Callable) -> void:
	var keeper := site.get_meta("animal_keeper") as StreetMotion if site.has_meta("animal_keeper") else null
	var ages := BasinEconomy.herd_ages(plot)
	var loading: Dictionary = site.get_meta("herd_loading", {})
	var roaming: Array = site.get_meta("roaming_animals", [])
	for setup: Array in roaming:
		var walker: Node3D = setup[0]
		var slot: int = setup[4]
		walker.visible = slot < ages.size() and slot != int(loading.get("index", -1)) and keeper != null and keeper.pose_visibility.is_on_screen()
		if not walker.visible and not setup[5].is_empty():
			setup[5].player.pause()
	for setup: Array in roaming:
		var walker: Node3D = setup[0]
		var slot: int = setup[4]
		var elapsed := clampf(time - float(walker.get_meta("roam_update", time)), 0.0, .12)
		walker.set_meta("roam_update", time)
		if walker.visible:
			var clock := float(walker.get_meta("roam_clock", -slot * .7))
			var advance := roaming_advance(setup, clock, elapsed, roaming, ages, loading)
			walker.set_meta("roam_clock", clock + advance)
			animate_roaming_step(setup, ages[slot], clock + advance, elapsed, animate_steps)


static func roaming_advance(setup: Array, time: float, delta: float, roaming: Array,
		ages: Array, loading: Dictionary) -> float:
	var walker: Node3D = setup[0]
	var next := roaming_position_at(setup, time + delta)
	var ahead := roaming_position_at(setup, time + delta + .26)
	if next.is_equal_approx(walker.position):
		return delta
	var minimum := .32 if walker.has_meta("feet") else .85
	minimum *= animal_growth_scale(ages[setup[4]])
	for other: Array in roaming:
		if other == setup:
			continue
		var neighbor: Node3D = other[0]
		if not neighbor.visible:
			continue
		var gap := minimum * .5 * (1.0 + animal_growth_scale(ages[other[4]]))
		if closing_on_animal(walker.position, next, neighbor.position, gap):
			return 0.0
		# The lower numbered animal takes precedence at a crossing.
		if int(other[4]) < int(setup[4]):
			var future := roaming_position_at(other, float(neighbor.get_meta("roam_clock", 0.0)) + .26)
			if closing_on_animal(walker.position, ahead, future, gap + .12):
				return 0.0
	if loading.has("pose") and closing_on_animal(walker.position, next, loading.pose.origin, minimum):
		return 0.0
	return delta


static func closing_on_animal(origin: Vector3, next: Vector3, obstacle: Vector3, gap: float) -> bool:
	var next_gap := Vector2(next.x - obstacle.x, next.z - obstacle.z).length_squared()
	var current_gap := Vector2(origin.x - obstacle.x, origin.z - obstacle.z).length_squared()
	return next_gap < gap * gap and next_gap < current_gap - .000001


static func roaming_distance(setup: Array, time: float) -> float:
	var start: Vector3 = setup[1]
	var end: Vector3 = setup[2]
	var radius: float = setup[6]
	if time <= 0.0 or is_zero_approx(radius):
		return 0.0
	var straight := start.distance_to(end)
	var arc := PI * absf(radius)
	var speed := .62 if setup[0].has_meta("feet") else .49
	var turn_speed := minf(speed * .8, absf(radius) * 1.25)
	var straight_time := straight / speed
	var turn_time := arc / turn_speed
	var half_time := straight_time + turn_time
	var phase := fposmod(time, half_time * 2.0 + 1.1)
	var half := mini(2, floori(phase / half_time))
	var within := phase - half * half_time
	return minf(2.0 * (straight + arc), half * (straight + arc)
		+ minf(within, straight_time) * speed + maxf(0.0, within - straight_time) * turn_speed)


static func roaming_position_at(setup: Array, time: float) -> Vector3:
	var radius: float = setup[6]
	if is_zero_approx(radius):
		return setup[1]
	return roaming_track_point(setup[1], setup[2], radius, roaming_distance(setup, time))


static func animate_roaming_step(setup: Array, age: float, time: float, elapsed: float, animate_steps: Callable) -> void:
	var walker: Node3D = setup[0]
	var start: Vector3 = setup[1]
	var end: Vector3 = setup[2]
	var radius: float = setup[6]
	var distance := roaming_distance(setup, time)
	var at := roaming_position_at(setup, time)
	var stride := walker.position.distance_to(at)
	walker.position = at
	if is_zero_approx(radius):
		walker.rotation.y = .45 + int(setup[4]) * 2.4
	else:
		var before := roaming_track_point(start, end, radius, distance - .035)
		var after := roaming_track_point(start, end, radius, distance + .035)
		var direction := before.direction_to(after)
		walker.rotation.y = atan2(direction.x, direction.z)
	walker.scale = setup[3] * animal_growth_scale(age)
	if walker.has_meta("feet"):
		var feet: Array = walker.get_meta("feet")
		var weight := minf(1.0, stride / maxf(elapsed, .001) / .42)
		for i in feet.size():
			feet[i].rotation.x = sin(distance * TAU / .16 + PI * i) * .52 * weight
	else:
		var clips: Dictionary = setup[5]
		var walk: String = clips.get("walkslow", clips.get("walk", ""))
		if walk == "" and stride > .0001:
			if clips.has("player"):
				clips.player.stop()
			animate_steps.call(walker, stride)
		elif clips.has("player"):
			var player: AnimationPlayer = clips.player
			var target: String = walk if stride > .0001 else clips.get("idle", walk)
			if not player.is_playing() or player.assigned_animation != target:
				player.play(target, .15)
			player.speed_scale = clampf(stride / maxf(elapsed, .001) / .65, .23, 1.35) if target == walk else 1.0


static func animal_growth_scale(age: float) -> float:
	return lerpf(.56, 1.0, clampf(age / BasinEconomy.ANIMAL_GROWTH_TICKS, 0.0, 1.0))


static func update_herd(site: Node3D, plot: Dictionary) -> void:
	var ages := BasinEconomy.herd_ages(plot)
	var loading: Dictionary = site.get_meta("herd_loading", {})
	var roaming: Array[int] = []
	for setup: Array in site.get_meta("roaming_animals", []):
		if setup[0].visible:
			roaming.append(int(setup[4]))
	var signature := hash([ages, loading, roaming])
	if site.get_meta("herd_signature", -1) == signature or not site.has_meta("herd_batches"):
		return
	site.set_meta("herd_signature", signature)
	var positions := herd_positions(site)
	var count := mini(ages.size(), positions.size())
	for part: Array in site.get_meta("herd_batches"):
		var batch: MultiMesh = part[0]
		batch.visible_instance_count = count
		for i in count:
			var scale_value := animal_growth_scale(ages[i])
			var pose := Basis(Vector3.UP, .45 + i * 2.4).scaled(Vector3.ONE * scale_value)
			var spot: Vector3 = positions[i]
			var animal_pose := Transform3D(pose, spot)
			if int(loading.get("index", -1)) == i:
				animal_pose = loading.pose
				if loading.get("use_walking_model", false):
					animal_pose.basis = Basis.from_scale(Vector3.ONE * .0001)
			elif i in roaming:
				animal_pose.basis = Basis.from_scale(Vector3.ONE * .0001)
			batch.set_instance_transform(i, animal_pose * part[1])


static func add_box(group: SurfaceTool, size: Vector3, at: Vector3, roof_pitch := 0.0) -> void:
	var box := BoxMesh.new()
	box.size = size
	group.append_from(box, 0, Transform3D(Basis(Vector3.BACK, roof_pitch), at))


static func finish_group(site: Node3D, group: SurfaceTool, tint: Color, shadow := true, texture: Texture2D = null) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = .9
	if texture != null:
		material.albedo_texture = texture
		material.uv1_triplanar = true
		material.uv1_scale = Vector3(.85, .85, .85)
	group.set_material(material)
	var instance := MeshInstance3D.new()
	instance.mesh = group.commit()
	if not shadow:
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	site.add_child(instance)
