extends Node3D

const WorkFx = preload("res://game/construction_fx.gd")
var work_fx := WorkFx.new()

const Motion = preload("res://game/street_motion.gd")
const TownLife = preload("res://game/town_life.gd")
const NightLighting = preload("res://game/night_lighting.gd")
const Irrigation = preload("res://game/irrigation_view.gd")
const CAIRO = preload("res://game/fonts/Cairo.ttf")
const CONSTRUCTION_SHADER = preload("res://game/materials/building_stage.gdshader")

const CITY = "res://Asset Sources/buildings/GLB/"
const CIVIC := "res://game/models/civic/"
var civic_palette: Dictionary = {}
const HOUSE_MODELS := [CIVIC + "building_04_modern_villa.glb"]
const APARTMENT_MODELS := [
	CIVIC + "building_02_modern_apartments.glb",
	CIVIC + "building_03_glass_office_tower.glb",
]
const FARM = "res://game/models/farm/"
const AnimalPens = preload("res://game/animal_pens.gd")
const NATURE = "res://game/models/nature/"
const PROPS = "res://game/models/props/"
const PAINTED_NATURE := "res://game/models/nature/painted_nature.png"
const LANDSCAPE_SPRITES := [
	Rect2i(69, 118, 373, 375), Rect2i(576, 41, 386, 459), Rect2i(1157, 118, 260, 374),
	Rect2i(73, 662, 350, 252), Rect2i(659, 710, 209, 169), Rect2i(1137, 690, 301, 207)
]
const MEADOW_KIT := NATURE + "megakit/"
const NATURE_PACK := "res://Asset Sources/nature/GLB/"
const LAND = NATURE + "ground_grass.glb"
const SOIL = PROPS + "tilled-soil-tile.glb"
const STAGED_CROPS := "res://game/models/farm/quaternius_crops/"
const CROP_BED_SHEET := "res://game/models/farm/Crop Wind Frames.png"
const CROP_BED_SHADER = preload("res://game/materials/crop_wind_preview.gdshader")
const CROP_DISPLAY_SCALE := .88
const FARM_BEDS := BasinEconomy.FARM_BED_GRID
const FARM_FIELD_SIZE := Vector2(6.52, 6.52)
const FARM_BED_SIZE := Vector2(1.98, 3.06)
const FARM_BED_SPACING := Vector2(2.19, 3.24)
const FARM_CURB_GAP := .24
const SILO_CURB_GAP := .56
const PIPE = PROPS + "pipe-segment.glb"
const INFRA = "res://game/models/infrastructure/"
const REFINERY_MODEL := INFRA + "refinery-unit.glb"
const REFINERY_FLAME = preload("res://game/ui/refinery_flame.gdshader")
const MATERIAL_SILO := INFRA + "industrial-silo.glb"
const INDUSTRIAL_ROOF := INFRA + "industrial-canopy-roof.tscn"
const FUEL_DISPENSER := INFRA + "power-service-meter.glb"
const PETROLEUM_SITES := ["refinery", "tank", "fuel_station"]
const PETROLEUM_APRON_DEPTH := 3.24
const PETROLEUM_APRON_Y := .075
const ORE_YARD_ROCK := "res://Asset Sources/nature/GLB/Rock2.glb"
const WORKSHOP_MODEL := INFRA + "kenney-industrial/building-m.glb"
const POWER_CABLE := INFRA + "power-cable.glb"
const STREET = "res://game/models/downtown/Street_Asphalt_6x6.gltf"
const SIDEWALK = "res://game/models/downtown/Sidewalk_Straight_3m.gltf"
const BRIDGE = NATURE + "boris-suspension-bridge.glb"
const ROAD_DIRECTIONS := [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]
const ROAD_HALF_WIDTH := .89
const ROAD_HALF_TILE := 3.5
const CURB_WIDTH := .26
const ROAD_BASE_Y := .115
const BRIDGE_DECK_Y := .13
const BRIDGE_DECK_HALF_LENGTH := 4.05
const BUILDING_CLEARANCE := .28
const BUILDING_SNAP_DISTANCE := 1.05
const AVENUES := [-17.5, -3.5, 10.5, 17.5, 31.5]
const CROSS_STREETS := [-28.0, -14.0, 0.0]
const RIVER_Z := 17.25
const CAMERA_MIN_SIZE := 16.0
const CAMERA_MAX_SIZE := 38.0
const DASH = "res://game/models/downtown/Decal_BrokenLine_Straight.gltf"
const CORNER = "res://game/models/downtown/Street_Curve_2Lane.gltf"
const INTERSECTION = "res://game/models/downtown/Street_4WayIntersection.gltf"
const FLAT_STREET_ASSETS := [STREET, SIDEWALK, DASH, CORNER, INTERSECTION]
const LANDSCAPE_CHUNK_SIZE := 56.0
const WORKER = "res://Asset Sources/men/GLB/Worker.glb"
const SECOND_WORKER = "res://Asset Sources/women/GLB/Worker.glb"
const WORKER_MODELS := [WORKER, SECOND_WORKER]
const MINE_ENTRANCE := CIVIC + "building_15_ore_mine_ridge.glb"
const CREW_TRAVEL := .21
const SHELL_START := .72
const AMBER := Color("#d4a04c")
const STEEL := Color("#394950")
const POLE_HEIGHT := 2.85
const NO_ROAD := Vector2i(100, 100)
const WIRE_COLOR := Color("#3c3934")
const POWER_SERVICE_COLOR := Color("#b89b51")
const POWER_SERVICE_DEPTH := -.24
const POWER_DIAGRAM_HEIGHT := .155
const LIVE_WIRE_SHADER = preload("res://game/materials/live_power_wire.gdshader")
const PIPE_COLOR := Color("#a86233")
var camera: Camera3D
var camera_is_moving := false
var daylight: DirectionalLight3D
var day_environment: Environment
var shown_night := -1.0
var graphics_quality := 1
var night_lighting := NightLighting.new()
var night_glow := true
var river_material: ShaderMaterial
var reference_layout := false
var models: Node3D
var placement_preview: Node3D
var preview_kind := ""
var preview_materials: Dictionary = {}
var preview_valid := false
var construction_sites: Dictionary = {}
var animated_animal_pens: Dictionary = {}
var warmup: Node3D
var prepared_crew: Dictionary = {}
var starter_road: Node3D
var starter_junctions := ""
var road_preview: Node3D
var road_preview_key := ""
var road_preview_cells: Dictionary = {}
var road_preview_tiles: Dictionary = {}
var road_preview_materials := {true: {}, false: {}}
var road_mesh_cache: Dictionary = {}
var road_chunks := {}
var road_chunk_sources := {}
var sites := {}
var props := {}
var building_batches: Array[MultiMeshInstance3D] = []
var batched_building_sources: Array[MeshInstance3D] = []
var building_mesh_variants: Dictionary = {}
var vertex_color_material: StandardMaterial3D
var drawn_city: BasinEconomy
var drawn_selection := ""
var drawn_legacy_road := false
var drawn_building_states: Dictionary = {}
var links: Node3D
var oil_pipe_network: Node3D
var refinery_feed_pipes: Node3D
var irrigation_view: Node3D
var installed_poles := {}
var power_pole_points: Dictionary = {}
var network_initialized := false
var wire_meshes: Array[Dictionary] = []
var wire_dimensions := Vector3.ONE
var wire_materials: Dictionary = {}
var live_wire_material: ShaderMaterial
var power_wire_groups: Array[Dictionary] = []
var power_service_states: Dictionary = {}
var network_effects_enabled := false
var electrical_view := false
var buried_power: Node3D
var utility_alerts: Dictionary = {}
var utility_icon_textures: Array[Texture2D] = []
var utility_badge_style: StyleBoxFlat
var utility_alerts_layer: Control
var utility_camera_projection: Array = []
var town_life := TownLife.new()
var power_preview: Node3D
var drawn_network_city: BasinEconomy
var drawn_network_revision: Array = []
var parcel_tints := {}
var plot_image := Image.create(
	BasinEconomy.MAP_MAX.x - BasinEconomy.MAP_MIN.x + 1,
	BasinEconomy.MAP_MAX.y - BasinEconomy.MAP_MIN.y + 1, false, Image.FORMAT_RGBA8)
var visual_index := {}
var plot_texture: ImageTexture
var district_image := Image.create(5, 5, false, Image.FORMAT_RGBA8)
var district_texture: ImageTexture
var district_signature := ""
var relief := preload("res://game/meadow_relief.gd").new()
var basin_material: ShaderMaterial
var imported_ground_finish: ShaderMaterial
var farm_walkway_finish: ShaderMaterial
var imported_water_material: StandardMaterial3D
var zone_fences: Node3D
var fence_signature := ""
var ground_materials := {}
var street_surface: ShaderMaterial
var asset_scenes: Dictionary = {}
var asset_bounds: Dictionary = {}
var building_bounds: Dictionary = {}
var placement_area_key: Array = []
var placement_area: Dictionary = {}
var zone_hover: Array[String] = []
var hover_zone := ""
var invalid_hover := {}
var meadow_details: Array = []
var meadow_batches: Array[Dictionary] = []
var crop_templates: Dictionary = {}
var crop_bed_materials: Dictionary = {}
var farm_sites: Dictionary = {}
var farm_layout_key: Dictionary = {}
var farm_layout_city: BasinEconomy
var farm_paths := Node3D.new()
var farm_bed_mesh: ArrayMesh
var farm_bed_transform: Transform3D
var nature_atlas: Texture2D
const ZONE_COLORS := {
	"housing": Color("#90ad76"), "industrial": Color("#b0896e"),
	"agricultural": Color("#b9a356"), "exploration": Color("#908193")
}
const LOCKED_LAND := Color("#272b2b")
const GROUND_MAPS := {
	"grass": "Grass001",
	"soil": "Ground102",
	"concrete": "Concrete034"
}



func _ready() -> void:
	add_child(work_fx)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = Color("#28383a")
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color("#e1ebef")
	environment.environment.ambient_light_energy = .43
	environment.environment.adjustment_enabled = true
	environment.environment.adjustment_saturation = 1.13
	environment.environment.adjustment_contrast = 1.035
	add_child(environment)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-37, 58, 0)
	sun.shadow_enabled = true
	sun.light_color = Color("#ffe5c3")
	sun.light_energy = 1.10
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 92.0
	sun.directional_shadow_fade_start = .96
	sun.shadow_bias = .045
	sun.shadow_normal_bias = .18
	add_child(sun)
	daylight = sun
	day_environment = environment.environment
	night_lighting.name = "NightLighting"
	add_child(night_lighting)
	add_child(relief)
	apply_basin_ground()
	var imported_world := place_imported_world()
	place_northern_ridge()
	if not imported_world and basin_material != null:
		relief.initialize(basin_material)
	place_streets(imported_world)
	if not imported_world:
		place_river()
	models = Node3D.new()
	add_child(models)
	farm_paths.name = "FarmPaths"
	models.add_child(farm_paths)
	links = Node3D.new()
	add_child(links)
	buried_power = Node3D.new()
	buried_power.name = "UndergroundBuildingPower"
	add_child(buried_power)
	buried_power.hide()
	oil_pipe_network = Node3D.new()
	oil_pipe_network.name = "UndergroundOilPipes"
	add_child(oil_pipe_network)
	oil_pipe_network.hide()
	refinery_feed_pipes = Node3D.new()
	refinery_feed_pipes.name = "ExposedRefineryFeedPipes"
	add_child(refinery_feed_pipes)
	irrigation_view = Irrigation.new()
	irrigation_view.basin = self
	add_child(irrigation_view)
	camera = Camera3D.new()
	add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.far = 124.0
	camera.size = 36
	camera.position = Vector3(14.5, 44.5, 39.0)
	camera.look_at(Vector3(4.2, 0, 8.0))
	camera.current = true
	if reference_layout:
		camera.size = CAMERA_MAX_SIZE
		camera.position = Vector3(4.6, 37, 44)
		camera.look_at(Vector3(-2.4, 0, 8))
	update_camera_clip()
	town_life.name = "TownLife"
	town_life.basin = self
	add_child(town_life)
	for i in range(BasinEconomy.SITES.size()):
		sites[str(i)] = true
		visual_index[visual_cell(str(i))] = str(i)
	zone_fences = Node3D.new()
	zone_fences.name = "ExplorationBoundary"
	add_child(zone_fences)
	nature_atlas = load(PAINTED_NATURE) as Texture2D
	if reference_layout:
		place_extraction_fence()


func update_day_night(tick: int, fraction: float = 0.0) -> void:
	var time := fposmod(float(tick) + fraction, BasinEconomy.SOLAR_CYCLE_TICKS)
	var dusk := smoothstep(BasinEconomy.SOLAR_DAYLIGHT_TICKS - 17.0, BasinEconomy.SOLAR_DAYLIGHT_TICKS + 8.0, time)
	var morning := smoothstep(BasinEconomy.SOLAR_CYCLE_TICKS - 18.0, BasinEconomy.SOLAR_CYCLE_TICKS, time)
	var night := dusk * (1.0 - morning)
	if shown_night == night or (night > 0.0 and night < 1.0 and absf(shown_night - night) < .004):
		return
	shown_night = night
	daylight.rotation_degrees.x = lerpf(-27.0, -37.0, night)
	day_environment.background_color = Color("#28383a").lerp(Color("#101a2a"), night)
	day_environment.ambient_light_color = Color("#ebe4da").lerp(Color("#9cb6dc"), night)
	day_environment.ambient_light_energy = lerpf(.33, .41, night)
	day_environment.adjustment_saturation = lerpf(1.02, 1.04, night)
	day_environment.adjustment_contrast = lerpf(1.075, 1.035, night)
	day_environment.glow_enabled = night_glow and night > .35
	day_environment.glow_intensity = .34 * night
	day_environment.glow_bloom = .04
	daylight.light_color = Color("#ffdbad").lerp(Color("#9bbaff"), night)
	daylight.light_energy = lerpf(1.12, .31, night)
	if basin_material != null:
		basin_material.set_shader_parameter("night_amount", night)
	if river_material != null:
		river_material.set_shader_parameter("night_amount", night)
	for crop_material: ShaderMaterial in crop_bed_materials.values():
		crop_material.set_shader_parameter("night_amount", night)
	night_lighting.set_night(night)


func set_lighting_quality(quality: int) -> void:
	graphics_quality = quality
	night_glow = quality == 2
	day_environment.glow_enabled = night_glow and shown_night > .35
	night_lighting.set_quality(quality)
	if basin_material != null:
		basin_material.set_shader_parameter("detailed_ground", quality == 2)
	RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 4096][quality], true)
	RenderingServer.directional_soft_shadow_filter_set_quality([
		RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW,
		RenderingServer.SHADOW_QUALITY_SOFT_LOW][quality])
	for edge: Sprite3D in get_tree().get_nodes_in_group(&"ScenerySpriteEdge"):
		if is_ancestor_of(edge):
			edge.visible = quality == 2
	for shadow: Node3D in get_tree().get_nodes_in_group(&"SmallSceneryShadow"):
		if is_ancestor_of(shadow):
			shadow.visible = quality > 0
	update_camera_clip()


func bridge_positions() -> Array[float]:
	if reference_layout:
		return [-3.5, 17.5]
	var positions: Array[float] = []
	for column: int in BasinEconomy.BRIDGE_COLUMNS:
		positions.append((column - 1) * 7.0)
	return positions


func road_cell_at(at: Vector3) -> Vector2i:
	if absf(at.z - RIVER_Z) <= BRIDGE_DECK_HALF_LENGTH:
		var spans := bridge_positions()
		for index in range(spans.size()):
			if absf(at.x - spans[index]) <= 2.1:
				return Vector2i(BasinEconomy.BRIDGE_COLUMNS[index], BasinEconomy.BRIDGE_ROW)
	return placement_cell(placement_ground(at))


func bridge_x(column: int) -> float:
	return bridge_positions()[BasinEconomy.BRIDGE_COLUMNS.find(column)]


func near_bridge(x: float, radius: float) -> bool:
	for bridge_x: float in bridge_positions():
		if absf(x - bridge_x) < radius:
			return true
	return false


func place_northern_ridge() -> void:
	var edge := BasinEconomy.street_center(BasinEconomy.MAP_MIN).z
	var ridge := Node3D.new()
	ridge.name = "NorthernRidge"
	add_child(ridge)
	for row in range(2):
		for index in range(24):
			var x := -160.0 + index * 14.0 + row * 7.0
			var height := .93 + row * .16 + .12 * sin(index * 2.1)
			var depth := edge - 16.5 - row * 13.0 - 1.8 * sin(index * 1.7)
			add_mine_rock(ridge, Vector3(x, -.30, depth),
				Vector3(1.05, height, 1.05), index * 2.39 + row)
	merge_static_subtree(ridge)
	var stones: Array[Vector3] = []
	var scatter := RandomNumberGenerator.new()
	scatter.seed = 416
	for index in range(36):
		var x := -151.0 + index * 8.6 + scatter.randf_range(-3.1, 3.1)
		var z := edge - scatter.randf_range(.7, 3.0)
		for stone_index in scatter.randi_range(2, 5):
			stones.append(Vector3(x + scatter.randf_range(-1.45, 1.45), .04, z + scatter.randf_range(-.8, .55)))
	place_gravel_stones(ridge, stones, 415)


func place_gravel_stones(parent: Node3D, points: Array[Vector3], seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var rock_scene := preload("res://game/models/city_lod/Rock_Medium_2.glb")
	var sample := rock_scene.instantiate()
	var source := sample.find_child("Rock_Medium_2", true, false) as MeshInstance3D
	if source == null:
		sample.free()
		return
	var pebble := source.mesh.duplicate() as ArrayMesh
	sample.free()
	var stone := StandardMaterial3D.new()
	stone.vertex_color_use_as_albedo = true
	stone.roughness = .95
	pebble.surface_set_material(0, stone)
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = pebble
	batch.instance_count = points.size()
	for index in points.size():
		var size := rng.randf_range(.14, .35) if index % 5 != 0 else rng.randf_range(.72, 1.30)
		var shape := Basis(Vector3.UP, rng.randf_range(0.0, TAU))
		shape = shape.scaled_local(Vector3(size / 3.05, size * rng.randf_range(.28, .46), size / 2.5))
		batch.set_instance_transform(index, Transform3D(shape, points[index]))
		batch.set_instance_color(index, Color("#83715b").lerp(Color("#af9879"), rng.randf()))
	var gravel := MultiMeshInstance3D.new()
	gravel.multimesh = batch
	parent.add_child(gravel)


var mine_rock_mesh: ArrayMesh


func add_mine_rock(parent: Node3D, at: Vector3, dimensions: Vector3, yaw: float) -> void:
	if mine_rock_mesh == null:
		var packed := load(MINE_ENTRANCE) as PackedScene
		if packed == null:
			return
		var sample := packed.instantiate() as Node3D
		grade_civic_model(sample)
		var facility := sample.find_child("Mine_Facility", true, false) as MeshInstance3D
		if facility != null:
			mine_rock_mesh = ArrayMesh.new()
			for index in facility.mesh.get_surface_count():
				var material := facility.get_active_material(index)
				if material == null or not (material.resource_name.begins_with("Mine_Cliff") or material.resource_name == "Mine_Mountain_Peak"):
					continue
				var arrays := facility.mesh.surface_get_arrays(index)
				mine_rock_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
				mine_rock_mesh.surface_set_material(mine_rock_mesh.get_surface_count() - 1, material)
		sample.free()
	if mine_rock_mesh == null or mine_rock_mesh.get_surface_count() == 0:
		return
	var rock := MeshInstance3D.new()
	rock.mesh = mine_rock_mesh
	parent.add_child(rock)
	rock.position = at
	rock.rotation.y = yaw
	rock.scale = dimensions


func place_imported_world() -> bool:
	var packed := load(NATURE + "world_terrain_river_bridges.glb") as PackedScene
	if packed == null:
		return false
	var world := packed.instantiate() as Node3D
	add_child(world)
	var terrain := world.find_child("Terrain_Ground", true, false) as MeshInstance3D
	if terrain != null and terrain.mesh != null:
		imported_ground_finish = ShaderMaterial.new()
		imported_ground_finish.shader = preload("res://game/materials/low_poly_terrain.gdshader")
		imported_ground_finish.set_shader_parameter("ridge_edge", BasinEconomy.street_center(BasinEconomy.MAP_MIN).z + 2.5)
		for surface in terrain.mesh.get_surface_count():
			var original_ground := terrain.get_active_material(surface)
			if original_ground != null and original_ground.resource_name.begins_with("Terrain_Meadow_Grass"):
				terrain.set_surface_override_material(surface, imported_ground_finish)
				extend_southern_ground(terrain)
				break
	var crossings := bridge_positions()
	for index in crossings.size():
		var bridge := world.find_child(["Bridge_West", "Bridge_East"][index], true, false) as Node3D
		if bridge != null:
			bridge.position = Vector3(crossings[index], BRIDGE_DECK_Y - .22 * .43, RIVER_Z)
			bridge.scale = Vector3(1.78 / 6.0, .43, BRIDGE_DECK_HALF_LENGTH / 9.2)
	var water := world.find_child("River_Water", true, false) as MeshInstance3D
	if water != null:
		water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var original := water.get_active_material(0) as StandardMaterial3D
		if original != null:
			imported_water_material = original.duplicate() as StandardMaterial3D
			imported_water_material.texture_repeat = true
			water.material_override = imported_water_material
	set_process(imported_water_material != null)
	return true


func extend_southern_ground(terrain: MeshInstance3D) -> void:
	var bounds := terrain.global_transform * terrain.get_aabb()
	var extension := PlaneMesh.new()
	extension.size = Vector2(bounds.size.x, CAMERA_MAX_SIZE * 4.0)
	var ground := MeshInstance3D.new()
	ground.name = "SouthernGroundExtension"
	ground.mesh = extension
	ground.material_override = imported_ground_finish
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ground)
	ground.global_position = Vector3(bounds.get_center().x, bounds.end.y - .001, bounds.end.z + extension.size.y * .5 - .04)


func _process(delta: float) -> void:
	if imported_water_material != null:
		var offset := imported_water_material.uv1_offset
		offset.x = fposmod(offset.x + delta * .012, 1.0)
		imported_water_material.uv1_offset = offset


func place_streets(imported_world := false) -> void:
	if reference_layout:
		place_reference_streets()
	else:
		starter_road = Node3D.new()
		add_child(starter_road)
	var static_streets := Node3D.new()
	static_streets.name = "BridgeStreets"
	add_child(static_streets)
	for x: float in bridge_positions():
		if not imported_world:
			var bridge := fit_tile(BRIDGE, Vector3(x,-.67,RIVER_Z), Vector2(2.7,8.45), false, true)
			if bridge != null:
				bridge.scale.y = .08
			road_section(Vector3(x, BRIDGE_DECK_Y, RIVER_Z), BRIDGE_DECK_HALF_LENGTH * 2.0, false, static_streets, false)
		for end: float in [-1.0, 1.0]:
			night_lighting.add_bridge_lamp(Vector3(x + 1.27 * end, BRIDGE_DECK_Y, RIVER_Z + 3.45 * end),
				Vector3(-end, 0.0, 0.0))
		if reference_layout:
			road_section(Vector3(x,.012,12.1), 3.5, false, static_streets)
			road_section(Vector3(x,.012,23.0), 3.4, false, static_streets)
	var merged_streets := merge_static_mesh_parts(static_streets)
	if merged_streets != null:
		replace_road_parts(static_streets, merged_streets)


func place_reference_streets() -> void:
	road_between(0.0, -7.56, 7.56, true)
	road_between(7.0, -7.56, -4.70, true)
	fit_tile(INTERSECTION, Vector3(-3.5,.015,7), Vector2(2.4, 2.4))
	road_between(7.0, -2.30, 7.56, true)
	var invisible := StandardMaterial3D.new()
	invisible.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	invisible.albedo_color = Color.TRANSPARENT
	var curb_concrete := StandardMaterial3D.new()
	curb_concrete.albedo_color = Color("#aaada1")
	curb_concrete.roughness = .95
	var corner_asphalt := StandardMaterial3D.new()
	corner_asphalt.albedo_color = Color("#555552")
	corner_asphalt.roughness = .96
	for x: float in [-10.5, 10.5]:
		road_between(x, 2.94, 4.06, false)
		for z: float in [0.0, 7.0]:
			var at := Vector3(x - signf(x) * .74, .014, z + (.74 if z == 0.0 else -.74))
			var corner := fit_tile(CORNER, at, Vector2(4.4,4.4))
			if corner == null:
				continue
			var quadrant := (1 if x > 0 else 0) + (2 if z > 0 else 0)
			corner.rotation.y = [PI, PI * .5, -PI * .5, 0.0][quadrant]
			for child in corner.find_children("*", "MeshInstance3D", true, false):
				var mesh := child as MeshInstance3D
				for index in range(mesh.mesh.get_surface_count()):
					var original := mesh.mesh.surface_get_material(index)
					if original == null:
						continue
					var material_name := original.resource_name.to_lower()
					if "decal" in material_name:
						mesh.set_surface_override_material(index, invisible)
					elif "asphalt" in material_name:
						mesh.set_surface_override_material(index, corner_asphalt)
					elif "trim" in material_name:
						mesh.set_surface_override_material(index, curb_concrete)
	road_between(-3.5, 8.20, 10.35, false)


func place_extraction_fence() -> void:
	if reference_layout:
		for x in range(-11, 5, 2):
			for z: float in [-14.1, -6.9]:
				fit_tile(FARM + "Fence2.fbx", Vector3(x,.07,z), Vector2(2.02,.16), true, true)
		for z: float in [-13.1, -11.1, -9.1, -7.9]:
			for x: float in [-12.0, 4.0]:
				fit_tile(FARM + "Fence2.fbx", Vector3(x,.07,z), Vector2(.16,2.02), false, true)
		return
	for index in range(BasinEconomy.SITES.size()):
		var id := str(index)
		if not BasinEconomy.extraction_site(id):
			continue
		var cell: Vector2i = BasinEconomy.SITES[index]
		for direction: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var neighbor := BasinEconomy.SITES.find(cell + direction)
			if neighbor >= 0 and BasinEconomy.extraction_site(str(neighbor)):
				continue
			var at := center(id) + Vector3(direction.x, 0, direction.y) * 3.48
			# Leave the gate next to the hub and across its starter street.
			if absf(at.z) < .1 and at.x > -16 and at.x < 7:
				continue
			for piece: float in [-2.32, 0.0, 2.32]:
				var along := Vector3(direction.y, 0, direction.x)
				var scale_value := Vector2(2.31,.17) if direction.y != 0 else Vector2(.17,2.31)
				var fence := fit_tile(FARM + "Fence2.fbx", at + along * piece, scale_value, direction.y != 0, true)
				if fence != null:
					fence.scale.y = .65


func road_between(fixed_axis: float, start: float, finish: float, horizontal: bool) -> void:
	var length := finish - start
	if length <= .02:
		return
	var pieces := ceili(length / 6.0)
	var part := length / pieces
	for index in range(pieces):
		var midpoint := start + (index + .5) * part
		var location := Vector3(midpoint, .012, fixed_axis) if horizontal else Vector3(fixed_axis, .012, midpoint)
		road_section(location, part, horizontal)


func place_riverside_trees() -> void:
	var landscape := Node3D.new()
	landscape.name = "RiverLandscape"
	add_child(landscape)
	var rng := RandomNumberGenerator.new()
	rng.seed = 423
	var scatter := {}
	var tree_groups := {}
	for bank: float in [-1.0, 1.0]:
		var x := -145.0
		while x < 150.0:
			x += rng.randf_range(1.0, 3.2)
			if near_bridge(x, 2.45):
				continue
			# Track the same tile shape as the imported shoreline.
			var tile_x := x - roundf(x / 6.0) * 6.0
			var inset := (.47 if absf(tile_x) < .76 else .0) * bank
			var z := RIVER_Z + bank * (2.12 + inset)
			if rng.randf() < .40:
				add_landscape_piece(scatter, MEADOW_KIT + "Rock_Medium_2.gltf",
					Vector3(x,.02,z + bank * rng.randf_range(.43,.72)), rng.randf_range(.42, .83), rng)
			for tuft in range(rng.randi_range(2, 5)):
				var at := Vector3(x + rng.randf_range(-.8,.8), .025, z + bank * rng.randf_range(.12,.86))
				var variant := "Grass_Wispy_Tall.gltf" if tuft % 2 == 0 else "Grass_Common_Short.gltf"
				add_landscape_piece(scatter, MEADOW_KIT + variant, at, rng.randf_range(.34,.67), rng)
			if rng.randf() < .26:
				var at := Vector3(x, .04, RIVER_Z + bank * rng.randf_range(3.25,3.48))
				var width := rng.randf_range(1.45, 2.35)
				queue_meadow_tree(tree_groups, MEADOW_KIT + "CommonTree_1.gltf", at, Vector3.ONE * width, 0.0)
	for path: String in scatter:
		batch_landscape(landscape, path, scatter[path])
	# Leave clearings between copses; each tree is cleared with its building plot.
	for row in range(-4, 5):
		for column in range(-5, 6):
			var center := Vector3(column * 14 + rng.randf_range(-4, 4), 0, row * 14 + rng.randf_range(-4, 4))
			for tree_index in range(rng.randi_range(2, 5)):
				var at := center + Vector3(rng.randf_range(-3, 3), 0, rng.randf_range(-3, 3))
				if absf(at.z - RIVER_Z) < 5.5:
					continue
				var width := rng.randf_range(2.0, 3.6)
				var angle := rng.randf_range(0, TAU)
				if tree_index < 2:
					continue
				var species := MEADOW_KIT + ("TwistedTree_1.gltf" if posmod(column + row, 7) == 0 else "CommonTree_3.gltf")
				queue_meadow_tree(tree_groups, species, at, Vector3(width, width * .94, width), angle)
	batch_meadow_trees(landscape, tree_groups)
	var meadow := {}
	for at: Vector3 in [Vector3(-11.8,0,-3.5), Vector3(-4.5,0,-8.2), Vector3(3.4,0,-9.2),
			Vector3(12.6,0,-4.2), Vector3(8.1,0,5.7), Vector3(-15.6,0,7.8),
			Vector3(-9.4,0,10.9), Vector3(4.2,0,12.1), Vector3(-6.5,0,24.7), Vector3(8.7,0,24.1)]:
		for index in range(4):
			var variant := "Grass_Common_Short.gltf" if index % 2 == 0 else "Grass_Wispy_Tall.gltf"
			var offset := Vector3(rng.randf_range(-.6, .6), 0.0, rng.randf_range(-.64, .64))
			queue_meadow_tuft(meadow, variant, at, offset, rng.randf_range(.27, .52), 0.0, Color("#909c64"))
	place_meadow_tufts(meadow, rng)
	batch_meadow_tufts(landscape, meadow)


func place_meadow_tufts(meadow: Dictionary, rng: RandomNumberGenerator) -> void:
	for i in range(110):
		var at := Vector3(rng.randf_range(-38, 45), .024, rng.randf_range(-24, 38))
		if absf(at.z - RIVER_Z) < 3.9:
			continue
		if at.z > 9 and near_bridge(at.x, 1.5):
			continue
		for tuft in range(2):
			var patch := "Grass_Common_Short.gltf" if tuft == 0 else ("Flower_3_Group.gltf" if i % 3 == 0 else "Grass_Wispy_Tall.gltf")
			var offset := Vector3(rng.randf_range(-.35, .35), 0, rng.randf_range(-.35, .35))
			queue_meadow_tuft(meadow, patch, at, offset, rng.randf_range(.29, .57),
				rng.randf_range(0, TAU), Color("#9eac68"))


func queue_meadow_tuft(groups: Dictionary, variant: String, at: Vector3, offset: Vector3, width: float, angle: float, color: Color) -> void:
	var key := "%s-%s" % [variant, color.to_html()]
	if not groups.has(key):
		groups[key] = {"path": MEADOW_KIT + variant, "color": color, "chunks": {}}
	var chunk := landscape_chunk(at)
	var cell := Vector2i(roundi(at.x / 7.0 + 1.0), roundi(at.z / 7.0 + 1.5))
	var basis := Basis(Vector3.UP, angle).scaled(Vector3.ONE * width)
	var chunks: Dictionary = groups[key].chunks
	if not chunks.has(chunk):
		chunks[chunk] = []
	chunks[chunk].append([str(visual_index.get(cell, "")), Transform3D(basis, at + offset + Vector3.UP * relief.elevation(Vector2(at.x + offset.x, at.z + offset.z)))])


func batch_meadow_tufts(landscape: Node3D, groups: Dictionary) -> void:
	for group: Dictionary in groups.values():
		var source := building_asset(landscape, group.path, Vector3.ZERO, 1.0)
		if source == null:
			continue
		tune_materials(source, group.color)
		var inverse := landscape.global_transform.affine_inverse()
		for child in source.find_children("*", "MeshInstance3D", true, false):
			var model := child as MeshInstance3D
			var local := inverse * model.global_transform
			var mesh := model.mesh.duplicate() as Mesh
			for surface in range(mesh.get_surface_count()):
				mesh.surface_set_material(surface, model.get_active_material(surface))
			for entries: Array in group.chunks.values():
				var batch := MultiMesh.new()
				batch.transform_format = MultiMesh.TRANSFORM_3D
				batch.mesh = mesh
				batch.instance_count = entries.size()
				var instance := MultiMeshInstance3D.new()
				instance.multimesh = batch
				instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				landscape.add_child(instance)
				var ids := PackedStringArray()
				var transforms: Array[Transform3D] = []
				for i in entries.size():
					var entry: Array = entries[i]
					ids.append(entry[0])
					transforms.append(entry[1] * local)
					batch.set_instance_transform(i, transforms[i])
				meadow_batches.append({"mesh": batch, "ids": ids, "transforms": transforms, "occupied": []})
		source.hide()
		source.queue_free()


func queue_meadow_tree(groups: Dictionary, path: String, at: Vector3, tree_scale: Vector3, angle: float) -> void:
	var chunks: Dictionary = groups.get_or_add(path, {})
	var chunk := landscape_chunk(at)
	var cell := Vector2i(roundi(at.x / 7.0 + 1.0), roundi(at.z / 7.0 + 1.5))
	var basis := Basis(Vector3.UP, angle).scaled(tree_scale)
	var list: Array = chunks.get_or_add(chunk, [])
	list.append([str(visual_index.get(cell, "")), Transform3D(basis, at), Vector2(at.x, at.z), at.y])


func batch_meadow_trees(landscape: Node3D, groups: Dictionary) -> void:
	var inverse := landscape.global_transform.affine_inverse()
	for path: String in groups:
		var source := building_asset(landscape, path, Vector3.ZERO, 1.0)
		if source == null:
			continue
		var chunks: Dictionary = groups[path]
		for child in source.find_children("*", "MeshInstance3D", true, false):
			var model := child as MeshInstance3D
			var local := inverse * model.global_transform
			var mesh := model.mesh
			for entries: Array in chunks.values():
				var batch := MultiMesh.new()
				batch.transform_format = MultiMesh.TRANSFORM_3D
				batch.mesh = mesh
				batch.instance_count = entries.size()
				var instance := MultiMeshInstance3D.new()
				instance.name = "MeadowTreeChunk"
				instance.multimesh = batch
				landscape.add_child(instance)
				var ids := PackedStringArray()
				var transforms: Array[Transform3D] = []
				var coords := PackedVector2Array()
				var base_y := PackedFloat32Array()
				for i in entries.size():
					var entry: Array = entries[i]
					ids.append(entry[0])
					var xf: Transform3D = entry[1] * local
					xf.origin.y += relief.elevation(entry[2])
					transforms.append(xf)
					coords.append(entry[2])
					base_y.append(float(entry[3]) + (entry[1] * local).origin.y - float(entry[1].origin.y))
					batch.set_instance_transform(i, xf)
				meadow_batches.append({
					"mesh": batch, "ids": ids, "transforms": transforms, "occupied": [],
					"coords": coords, "base_y": base_y, "track_elevation": true,
				})
		source.hide()
		source.queue_free()


func update_meadow_tufts(data: BasinEconomy) -> void:
	for entry: Dictionary in meadow_batches:
		var blocked: Array[int] = []
		var ids: PackedStringArray = entry.ids
		for index in ids.size():
			if ids[index] != "" and (data.plots[ids[index]].kind != "" or road_preview_cells.has(ids[index])):
				blocked.append(index)
		var track_y := bool(entry.get("track_elevation", false))
		if blocked == entry.occupied and not track_y:
			continue
		entry.occupied = blocked
		var batch: MultiMesh = entry.mesh
		var transforms: Array[Transform3D] = entry.transforms
		var visible_count := 0
		if track_y:
			var coords: PackedVector2Array = entry.coords
			var base_y: PackedFloat32Array = entry.base_y
			for index in transforms.size():
				if index not in blocked:
					var xf := transforms[index]
					xf.origin.y = base_y[index] + relief.elevation(coords[index])
					transforms[index] = xf
					batch.set_instance_transform(visible_count, xf)
					visible_count += 1
		else:
			for index in transforms.size():
				if index not in blocked:
					batch.set_instance_transform(visible_count, transforms[index])
					visible_count += 1
		batch.visible_instance_count = visible_count


func update_meadow_details(data: BasinEconomy) -> void:
	var graded := {}
	for id: String in data.plots:
		if data.plots[id].kind != "" or road_preview_cells.has(id):
			graded[visual_cell(id)] = true
	if data.legacy_starter_road or reference_layout:
		for id: String in data.plots:
			if BasinEconomy.starter_frontage(visual_cell(id)):
				graded[visual_cell(id)] = true
	relief.grade(graded)
	for entry: Array in meadow_details:
		var detail: Node3D = entry[0]
		var id: String = visual_index.get(entry[1], "")
		detail.position.y = entry[2] + relief.elevation(Vector2(detail.position.x, detail.position.z))
		detail.visible = id == "" or (data.plots[id].kind == "" and not road_preview_cells.has(id))


func painted_prop(parent: Node3D, index: int, at: Vector3, height: float) -> Node3D:
	if index < 3:
		var asset: String = ["tree_oak.glb", "tree_oak_dark.glb", "tree_pineRoundB.glb"][index]
		var tree := building_asset(parent, NATURE + asset, at, 1.0)
		if tree != null:
			tree.scale = Vector3.ONE
			tree.scale *= height / maxf(model_bounds(tree).size.y, .01)
			tree.rotation.y = fposmod(at.x * 1.87 + at.z * 2.19, TAU)
			shade_tree(tree, [Color("#597337"), Color("#465f32"), Color("#345c39")][index])
			return tree
	var sprite := Sprite3D.new()
	var region: Rect2i = LANDSCAPE_SPRITES[index]
	sprite.texture = nature_atlas
	sprite.region_enabled = true
	sprite.region_rect = Rect2(region)
	sprite.pixel_size = height / float(region.size.y)
	sprite.offset.y = float(region.size.y) * .48
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.alpha_scissor_threshold = .56
	sprite.shaded = true
	sprite.double_sided = true
	var foliage_colors := [Color("#a3aa91"), Color("#b4b59d"), Color("#a2a695")]
	sprite.modulate = foliage_colors[index] if index < 3 else (
		Color("#afb299") if index == 5 else Color(.79, .83, .88))
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(sprite)
	sprite.position = at + Vector3.UP * .035
	sprite.global_basis = camera.global_basis
	var edge := Sprite3D.new()
	edge.texture = nature_atlas
	edge.region_enabled = true
	edge.region_rect = sprite.region_rect
	edge.pixel_size = sprite.pixel_size
	edge.offset = sprite.offset
	edge.alpha_cut = sprite.alpha_cut
	edge.alpha_scissor_threshold = sprite.alpha_scissor_threshold
	edge.shaded = true
	edge.modulate = sprite.modulate.darkened(.18)
	edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sprite.add_child(edge)
	edge.add_to_group(&"ScenerySpriteEdge")
	edge.visible = graphics_quality == 2
	edge.position = Vector3(height * .010, -height * .006, -.045)
	# A solid silhouette casts a ground shadow shaped by the same sun as the buildings.
	var shadow_asset: String = ["Tree2.glb", "Tree2.glb", "Tree3.glb", "Rock1.glb", "Rock3.glb", "Bush2.glb"][index]
	var shadow := building_asset(sprite, NATURE_PACK + shadow_asset, Vector3.ZERO, height * (.71 if index < 3 else 1.0))
	if shadow != null:
		shadow.global_basis = Basis.IDENTITY.scaled(shadow.scale)
		shadow.add_to_group(&"SmallSceneryShadow")
		shadow.visible = graphics_quality > 0
		for child in shadow.find_children("*", "MeshInstance3D", true, false):
			(child as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	return sprite


func track_meadow_detail(detail: Node3D, at: Vector3) -> void:
	if detail == null:
		return
	var cell := Vector2i(roundi(at.x / 7.0 + 1.0), roundi(at.z / 7.0 + 1.5))
	meadow_details.append([detail, cell, at.y])
	detail.position.y = at.y + relief.elevation(Vector2(at.x, at.z))


func add_landscape_piece(groups: Dictionary, path: String, at: Vector3, width: float, rng: RandomNumberGenerator) -> void:
	if not groups.has(path):
		groups[path] = []
	var facing := Basis(Vector3.UP, rng.randf_range(0, TAU))
	groups[path].append(Transform3D(facing.scaled(Vector3.ONE * width), at))


func landscape_chunk(at: Vector3) -> Vector2i:
	return Vector2i(floori(at.x / LANDSCAPE_CHUNK_SIZE), floori(at.z / LANDSCAPE_CHUNK_SIZE))


func batch_landscape(parent: Node3D, path: String, placements: Array) -> void:
	var source := building_asset(parent, path, Vector3.ZERO, 1.0)
	if source == null:
		return
	var chunks: Dictionary = {}
	for placement: Transform3D in placements:
		var chunk: Array = chunks.get_or_add(landscape_chunk(placement.origin), [])
		chunk.append(placement)
	var inverse := parent.global_transform.affine_inverse()
	for child in source.find_children("*", "MeshInstance3D", true, false):
		var model := child as MeshInstance3D
		var local := inverse * model.global_transform
		var mesh := model.mesh
		if ("Tree" in path or "Grass" in path) and model.mesh is ArrayMesh:
			var foliage := model.mesh.duplicate() as ArrayMesh
			for index in range(foliage.get_surface_count()):
				var original := foliage.surface_get_material(index) as StandardMaterial3D
				if original == null:
					continue
				var material := original.duplicate() as StandardMaterial3D
				material.albedo_color *= Color("#7c9862")
				material.metallic = 0.0
				material.roughness = .88
				foliage.surface_set_material(index, material)
			mesh = foliage
		for chunk: Array in chunks.values():
			var batch := MultiMesh.new()
			batch.transform_format = MultiMesh.TRANSFORM_3D
			batch.mesh = mesh
			batch.instance_count = chunk.size()
			for index in chunk.size():
				batch.set_instance_transform(index, chunk[index] * local)
			var pieces := MultiMeshInstance3D.new()
			pieces.name = "ShoreDetailChunk"
			pieces.multimesh = batch
			if "Grass" in path:
				pieces.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			parent.add_child(pieces)
	source.hide()
	source.queue_free()


func road_section(at: Vector3, length: float, horizontal: bool, parent: Node3D = null, curbs := true, paint := true) -> void:
	var along := Vector3.RIGHT if horizontal else Vector3.BACK
	var across := Vector3.BACK if horizontal else Vector3.RIGHT
	fit_tile(STREET, at, Vector2(length, 1.78) if horizontal else Vector2(1.78, length), false, false, parent)
	if curbs:
		for side: float in [-1.0, 1.0]:
			var curb := at + across * (.99 * side)
			fit_tile(SIDEWALK, curb, Vector2(length, .26) if horizontal else Vector2(.26, length), horizontal, true, parent)
	if not paint:
		return
	# Anchor paint to the road grid so neighboring pieces have consistent spacing.
	const DASH_INTERVAL := 1.75
	const DASH_OFFSET := DASH_INTERVAL * .5
	const END_CLEARANCE := .40
	var middle := at.dot(along)
	var first := ceili((middle - length * .5 + END_CLEARANCE - DASH_OFFSET) / DASH_INTERVAL)
	var last := floori((middle + length * .5 - END_CLEARANCE - DASH_OFFSET) / DASH_INTERVAL)
	for mark in range(first, last + 1):
		var distance := mark * DASH_INTERVAL + DASH_OFFSET - middle
		var centerline := at + along * distance + Vector3.UP * .055
		fit_tile(DASH, centerline, Vector2(.64, .068) if horizontal else Vector2(.068, .64), horizontal, true, parent)


func place_river() -> void:
	river_material = ShaderMaterial.new()
	river_material.shader = preload("res://game/materials/river_water.gdshader")
	var bridges := bridge_positions()
	river_material.set_shader_parameter("bridge_lights", Vector2(bridges[0], bridges[1]))
	var river := Node3D.new()
	river.name = "River"
	add_child(river)
	var tile := fit_tile(NATURE + "ground_riverStraight.glb", Vector3(0, .025, RIVER_Z), Vector2(6.0, 7.6), true, false, river)
	if tile == null:
		return
	tile.scale.y *= .78
	var inverse := river.global_transform.affine_inverse()
	for child in tile.find_children("*", "MeshInstance3D", true, false):
		var part := child as MeshInstance3D
		var mesh := part.mesh.duplicate() as ArrayMesh
		for index in mesh.get_surface_count():
			var original := mesh.surface_get_material(index) as StandardMaterial3D
			if original == null:
				continue
			match original.resource_name.to_lower().get_slice(".", 0):
				"water":
					mesh.surface_set_material(index, river_material)
				"grass":
					if basin_material != null:
						mesh.surface_set_material(index, basin_material)
					else:
						var grass := original.duplicate() as StandardMaterial3D
						grass.albedo_color = Color("#73844a")
						grass.roughness = .96
						mesh.surface_set_material(index, grass)
				"dirt", "dirtdark":
					var deep_bank := original.resource_name.to_lower().begins_with("dirtdark")
					var key := "deep_riverbank" if deep_bank else "riverbank"
					var tint := Color("#b3a193") if deep_bank else Color("#e0d0a6")
					mesh.surface_set_material(index, parcel_material("soil", key, tint))
		var local := inverse * part.global_transform
		var local_offset := local.basis.inverse() * Vector3(6.0, 0.0, 0.0)
		# Each stretch of bank is culled separately when the camera leaves it.
		for first in range(-26, 27, 9):
			var batch := MultiMesh.new()
			batch.transform_format = MultiMesh.TRANSFORM_3D
			batch.mesh = mesh
			batch.instance_count = mini(9, 27 - first)
			for index in batch.instance_count:
				batch.set_instance_transform(index, Transform3D(Basis.IDENTITY, local_offset * (first + index)))
			var reach := MultiMeshInstance3D.new()
			reach.multimesh = batch
			reach.transform = local
			reach.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			river.add_child(reach)
	tile.free()



func fit_tile(path: String, at: Vector3, dimensions: Vector2, horizontal := false, street := false, parent: Node3D = null) -> Node3D:
	var tile := building_asset(parent if parent != null else self, path, at, 1.0)
	if tile == null:
		return null
	tile.scale = Vector3.ONE
	var bounds := model_bounds(tile)
	if street and (bounds.size.x > bounds.size.z) != horizontal or not street and horizontal:
		tile.rotation.y = PI * .5
		bounds.size = Vector3(bounds.size.z, bounds.size.y, bounds.size.x)
	if bounds.size.x > .001 and bounds.size.z > .001:
		var x := dimensions.x / bounds.size.x
		var z := dimensions.y / bounds.size.z
		var rotated := absf(tile.rotation.y) > .1
		tile.scale = Vector3(z if rotated else x, .18 if street else .52, x if rotated else z)
	if path in FLAT_STREET_ASSETS or path == SOIL or "Bush_Common" in path:
		for child in tile.find_children("*", "MeshInstance3D", true, false):
			(child as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if path == STREET:
		if street_surface == null:
			street_surface = ShaderMaterial.new()
			street_surface.shader = preload("res://game/materials/road_asphalt.gdshader")
			street_surface.set_shader_parameter("aggregate", preload("res://game/models/downtown/T_Concrete_Asphalt_BaseColor.png"))
		set_ground_material(tile, street_surface)
	return tile


func visual_cell(id: String) -> Vector2i:
	var parcel: Vector2i = BasinEconomy.SITES[int(id)]
	if reference_layout:
		match id:
			"0": parcel = BasinEconomy.SITES[1]
			"1": parcel = BasinEconomy.SITES[0]
			"4": parcel = BasinEconomy.SITES[7]
			"7": parcel = BasinEconomy.SITES[4]
	return parcel


func center(id: String) -> Vector3:
	var parcel := visual_cell(id)
	return Vector3((parcel.x - 1) * 7, .04, (parcel.y - 1.5) * 7)


func pick(screen: Vector2, margin := 3.3) -> String:
	var hit := ground_at(screen)
	var cell := Vector2i(roundi(hit.x / 7.0 + 1.0), roundi(hit.z / 7.0 + 1.5))
	var id: String = visual_index.get(cell, "")
	if id == "":
		return ""
	var position_value := center(id)
	return id if absf(hit.x - position_value.x) <= margin and absf(hit.z - position_value.z) <= margin else ""


func pick_building(screen: Vector2) -> String:
	var ground := ground_at(screen)
	var cell := Vector2i(roundi(ground.x / 7.0 + 1.0), roundi(ground.z / 7.0 + 1.5))
	var best_id := ""
	var nearest := INF
	for row in range(cell.y - 2, cell.y + 3):
		for column in range(cell.x - 2, cell.x + 3):
			var id: String = visual_index.get(Vector2i(column, row), "")
			if not props.has(id):
				continue
			var site: Node3D = props[id][1]
			if not site.has_meta("pick_bounds"):
				continue
			var distance := hit_distance(site, screen)
			if distance < nearest:
				nearest = distance
				best_id = id
	return best_id if best_id != "" else pick(screen)


func placement_hit(screen: Vector2) -> bool:
	return is_instance_valid(placement_preview) and hit_distance(placement_preview, screen) < INF


func hit_distance(site: Node3D, screen: Vector2) -> float:
	var bounds: AABB = site.get_meta("pick_bounds")
	var origin := camera.project_ray_origin(screen)
	var inverse := site.global_transform.affine_inverse()
	var direction := inverse.basis * camera.project_ray_normal(screen)
	var intersection: Variant = bounds.intersects_ray(inverse * origin, direction)
	return INF if intersection == null else origin.distance_to(site.global_transform * (intersection as Vector3))


func ground_at(screen: Vector2) -> Vector3:
	var start := camera.project_ray_origin(screen)
	var ray := camera.project_ray_normal(screen)
	return start - ray * (start.y / ray.y)


func pan(offset: Vector2) -> void:
	var midpoint := get_viewport().get_visible_rect().get_center()
	var current := ground_at(midpoint)
	var shift := current - ground_at(midpoint + offset)
	var target := current + shift
	var lower := BasinEconomy.street_center(BasinEconomy.MAP_MIN)
	var upper := BasinEconomy.street_center(BasinEconomy.MAP_MAX)
	target.x = clampf(target.x, lower.x, upper.x)
	target.z = clampf(target.z, lower.z, upper.z)
	camera.global_position += target - current


func zoom(multiplier: float) -> void:
	camera.size = clampf(camera.size * multiplier, CAMERA_MIN_SIZE, CAMERA_MAX_SIZE)
	update_camera_clip()


func update_camera_clip() -> void:
	# Bound the camera around the visible depth of the ground and leave room for roofs and the bridge.
	var overview := smoothstep(25.0, CAMERA_MAX_SIZE, camera.size)
	var near_lod := float([5.0, 3.0, 1.0][graphics_quality])
	var far_lod := float([10.0, 7.0, 4.0][graphics_quality])
	get_viewport().mesh_lod_threshold = lerpf(near_lod, far_lod, overview)
	var pitch := camera.global_basis.z.y
	var middle := camera.global_position.y / pitch
	var extent := camera.size * .5 * sqrt(1.0 - pitch * pitch) / pitch
	camera.near = maxf(.05, middle - extent - 16.0)
	camera.far = middle + extent + 7.0
	# Orthographic zoom changes the visible area without moving the camera.
	var cutoff := float([32.0, 40.0, 48.0][graphics_quality])
	var weight := 1.0 - smoothstep(cutoff - 6.0, cutoff, camera.size)
	daylight.shadow_opacity = weight
	daylight.shadow_enabled = weight > .001
	daylight.directional_shadow_max_distance = minf(camera.far, middle + extent * .55 + 1.0)
	daylight.directional_shadow_fade_start = .86


func clamp_camera() -> void:
	var middle := ground_at(get_viewport().get_visible_rect().get_center())
	var lower := BasinEconomy.street_center(BasinEconomy.MAP_MIN)
	var upper := BasinEconomy.street_center(BasinEconomy.MAP_MAX)
	camera.global_position.x += clampf(middle.x, lower.x, upper.x) - middle.x
	camera.global_position.z += clampf(middle.z, lower.z, upper.z) - middle.z


func costume_land(tile: Node3D, color: Color) -> void:
	if tile == null:
		return
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = .92
	for child in tile.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		mesh.material_override = material
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func ground_texture(finish: String, channel: String) -> Texture2D:
	return load("res://game/materials/ground/%s_1K-JPG_%s.jpg" % [GROUND_MAPS[finish], channel]) as Texture2D


func apply_basin_ground() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var material := ShaderMaterial.new()
	basin_material = material
	material.shader = preload("res://game/materials/basin_ground.gdshader")
	plot_image.fill(Color.TRANSPARENT)
	plot_texture = ImageTexture.create_from_image(plot_image)
	material.set_shader_parameter("grass_albedo", preload("res://game/materials/ground/olive_meadow.png"))
	material.set_shader_parameter("meadow_normal", ground_texture("grass", "NormalGL"))
	material.set_shader_parameter("short_grass", ground_texture("grass", "Color"))
	material.set_shader_parameter("soil_albedo", ground_texture("soil", "Color"))
	material.set_shader_parameter("grass_normal", ground_texture("grass", "NormalGL"))
	material.set_shader_parameter("plot_mask", plot_texture)
	district_texture = ImageTexture.create_from_image(district_image)
	material.set_shader_parameter("district_mask", district_texture)


func parcel_material(finish: String, key: String, tint: Color) -> StandardMaterial3D:
	if ground_materials.has(key):
		return ground_materials[key]
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.albedo_texture = ground_texture(finish, "Color")
	material.normal_enabled = true
	material.normal_texture = ground_texture(finish, "NormalGL")
	material.normal_scale = .34
	material.roughness = .94
	material.uv1_triplanar = true
	material.uv1_world_triplanar = true
	material.uv1_scale = Vector3.ONE * .33
	ground_materials[key] = material
	return material


func set_ground_material(tile: Node3D, material: Material) -> void:
	if tile == null:
		return
	for child in tile.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		mesh.material_override = material
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func place_linear(parent: Node3D, path: String, a: Vector3, b: Vector3, width: float, tint := Color.TRANSPARENT) -> void:
	var length := a.distance_to(b)
	if length < .02:
		return
	var link := building_asset(parent, path, (a + b) * .5, 1.0)
	if link == null:
		return
	link.scale = Vector3.ONE
	var bounds := model_bounds(link)
	var content := link.get_child(0) as Node3D
	content.position.y -= bounds.size.y * .5
	if bounds.size.x > bounds.size.z:
		content.rotate_y(PI * .5)
		var old_width := bounds.size.x
		bounds.size.x = bounds.size.z
		bounds.size.z = old_width
	link.scale = Vector3(width / maxf(bounds.size.x,.001), width / maxf(bounds.size.y,.001), length / maxf(bounds.size.z,.001))
	link.look_at(parent.to_global(b), Vector3.UP)
	var material: StandardMaterial3D
	if tint.a > 0.0:
		material = StandardMaterial3D.new()
		material.albedo_color = tint
		material.roughness = .85
	for child in link.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if material != null:
			mesh.material_override = material


func asset(parent: Node3D, path: String, at: Vector3, size: float) -> bool:
	var scene := load(path) as PackedScene
	if scene == null:
		return false
	var instance := scene.instantiate() as Node3D
	if instance == null:
		return false
	parent.add_child(instance)
	instance.position = at
	instance.scale = Vector3.ONE * size
	return true


func building_asset(parent: Node3D, path: String, at: Vector3, width: float) -> Node3D:
	if path.get_file().contains("Tree") or path.get_file().begins_with("Pine"):
		return null
	var packed: PackedScene = asset_scenes.get(path)
	if packed == null:
		var city_model := "res://game/models/city_lod/" + path.get_file()
		var meadow_tree := path.begins_with(MEADOW_KIT) and (
			path.get_file().contains("Tree") or path.get_file().begins_with("Pine"))
		# Godot's imported mesh LODs retain the original canopy for close views.
		var optimized := (path.begins_with(MEADOW_KIT) and not meadow_tree) or path.begins_with(CITY) or path.begins_with("res://game/models/downtown/") or path in [
			PROPS + "school.glb",
			PROPS + "fuel-tank.glb", PROPS + "generator.glb",
			PROPS + "hospital.glb", PROPS + "excavator.glb",
			SIDEWALK, SOIL, POWER_CABLE, BRIDGE]
		if optimized:
			var safe_extension := ".gltf" if path.begins_with("res://game/models/downtown/") else ".glb"
			var safe_model := city_model.get_basename() + "_safe" + safe_extension
			if ResourceLoader.exists(safe_model):
				city_model = safe_model
			elif path.get_file() in ["Building_Large_2.gltf", "Building_Medium_2_001.gltf"]:
				city_model = path
		if path == MEADOW_KIT + "Rock_Medium_2.gltf":
			city_model = "res://game/models/city_lod/Rock_Medium_2.glb"
		packed = load(city_model if optimized and ResourceLoader.exists(city_model) else path) as PackedScene
		if packed == null:
			return null
		asset_scenes[path] = packed
	var anchor := Node3D.new()
	parent.add_child(anchor)
	var model := packed.instantiate() as Node3D
	anchor.add_child(model)
	if path.begins_with(CIVIC):
		grade_civic_model(model, path.ends_with("building_11_supermarket.glb"))
	if not asset_bounds.has(path):
		asset_bounds[path] = model_bounds(anchor)
	var bounds: AABB = asset_bounds[path]
	var footprint := maxf(bounds.size.x, bounds.size.z)
	if footprint < .001:
		anchor.queue_free()
		return null
	var centerpoint := bounds.get_center()
	model.position -= Vector3(centerpoint.x, bounds.position.y, centerpoint.z)
	anchor.position = at
	anchor.scale = Vector3.ONE * (width / footprint)
	if path.get_base_dir() == "res://game/models/animals":
		AnimalPens.match_coat_materials(anchor, path.get_file().get_basename())
	if "Bush_Common" in path:
		for child in anchor.find_children("*", "MeshInstance3D", true, false):
			(child as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return anchor


func model_bounds(anchor: Node3D) -> AABB:
	var bounds := AABB()
	var found := false
	var attached := anchor.is_inside_tree()
	var inverse := anchor.global_transform.affine_inverse() if attached else Transform3D.IDENTITY
	for child in anchor.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		if mesh.mesh == null:
			continue
		var mesh_to_anchor := Transform3D.IDENTITY
		if attached:
			mesh_to_anchor = inverse * mesh.global_transform
		else:
			var part: Node = mesh
			while part != anchor:
				if part is Node3D:
					mesh_to_anchor = part.transform * mesh_to_anchor
				part = part.get_parent()
		var local_bounds := mesh_to_anchor * mesh.get_aabb()
		bounds = bounds.merge(local_bounds) if found else local_bounds
		found = true
	return bounds


func show_build_grid(visible_grid: bool, show_expansion: bool, inspect_plot: bool, selection_only := false) -> void:
	if basin_material != null:
		basin_material.set_shader_parameter("build_grid", visible_grid and placement_preview == null)
		basin_material.set_shader_parameter("selection_only", selection_only)
		basin_material.set_shader_parameter("expansion_grid", show_expansion)
		basin_material.set_shader_parameter("inspect_plot", inspect_plot)


func residential_road(data: BasinEconomy, id: String) -> Vector3:
	var cell := visual_cell(id)
	for direction: Vector2i in [Vector2i.DOWN, Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT]:
		if road_at(data, cell + direction):
			return Vector3(direction.x, 0, direction.y) * 7.0
	if data.legacy_starter_road and BasinEconomy.starter_frontage(cell):
		return (Vector3.BACK if cell.y == 1 else Vector3.FORWARD) * 3.5
	return Vector3.ZERO


func hub_road(data: BasinEconomy, id: String) -> Vector3:
	var cell := visual_cell(id)
	if data.legacy_starter_road and BasinEconomy.starter_frontage(cell):
		return (Vector3.BACK if cell.y == 1 else Vector3.FORWARD) * ROAD_HALF_TILE
	return residential_road(data, id)


func farm_position(data: BasinEconomy, id: String) -> Vector3:
	if data == farm_layout_city and farm_sites.has(id):
		return farm_sites[id]
	return desired_farm_position(data, id)


func farm_size(data: BasinEconomy, id: String) -> Vector2:
	var cell := visual_cell(id)
	if data.legacy_starter_road and BasinEconomy.starter_frontage(cell):
		return Vector2(FARM_FIELD_SIZE.x, 5.30)
	return FARM_FIELD_SIZE


func redraw_farm_layout(data: BasinEconomy) -> void:
	var key := {"legacy": data.legacy_starter_road}
	var crops: Array[String] = []
	var finished := {}
	for id: String in data.plots:
		var plot: Dictionary = data.plots[id]
		if plot.kind in BasinEconomy.CROP_KINDS:
			key[id] = 2 if plot.work == 0 else 1
			crops.append(id)
			if plot.work == 0:
				finished[id] = true
		elif plot.kind == "road":
			key[id] = 3
		elif plot.kind == "" and plot.get("zone", "") == "agricultural":
			key[id] = 4
	if farm_layout_city == data and farm_layout_key == key:
		return
	farm_layout_city = data
	farm_layout_key = key
	farm_sites.clear()
	var original := {}
	var sizes := {}
	for id in crops:
		original[id] = farm_clearance(data, id, center(id))
		farm_sites[id] = desired_farm_position(data, id)
		sizes[id] = farm_size(data, id)
	# If two rows converge at a junction, keep their original clearances.
	var changed := true
	while changed:
		changed = false
		for id in crops:
			var cell := visual_cell(id)
			for x in range(cell.x, cell.x + 2):
				for z in range(cell.y - 1, cell.y + 2):
					if x == cell.x and z <= cell.y:
						continue
					var other: String = visual_index.get(Vector2i(x, z), "")
					if not farm_sites.has(other):
						continue
					var delta: Vector3 = (farm_sites[id] - farm_sites[other]).abs()
					var clearance: Vector2 = (sizes[id] + sizes[other]) * .5 + Vector2.ONE * .025
					if delta.x >= clearance.x or delta.z >= clearance.y:
						continue
					if farm_sites[id] != original[id] or farm_sites[other] != original[other]:
						farm_sites[id] = original[id]
						farm_sites[other] = original[other]
						changed = true
	for path in farm_paths.get_children():
		path.hide()
		path.queue_free()
	for id: String in finished:
		var cell := visual_cell(id)
		for direction: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
			var neighbor: String = visual_index.get(cell + direction, "")
			if not finished.has(neighbor):
				continue
			var a: Vector3 = farm_sites[id]
			var b: Vector3 = farm_sites[neighbor]
			var limits: Vector2 = (sizes[id] + sizes[neighbor]) * .5
			var delta := b - a
			var aligned := absf(delta.z) < .20 if direction.x != 0 else absf(delta.x) < .20
			var width := delta.x - limits.x if direction.x != 0 else delta.z - limits.y
			if not aligned or width <= .05 or width > .85:
				continue
			var shape := Vector2(width, limits.y - .15) if direction.x != 0 else Vector2(limits.x - .15, width)
			var path := fit_tile(SOIL, (a + b) * .5 + Vector3.UP * .024, shape, false, false, farm_paths)
			if path != null:
				path.scale.y *= .10
				set_ground_material(path, parcel_material("soil", "field_path", Color("#c3a47b")))


func desired_farm_position(data: BasinEconomy, id: String) -> Vector3:
	var at := center(id)
	var cell := visual_cell(id)
	var frontage := Vector2i.ZERO
	var distance_to_road := 5
	for direction: Vector2i in BasinEconomy.CARDINAL:
		for distance in range(1, distance_to_road):
			var neighbor: String = visual_index.get(cell + direction * distance, "")
			if neighbor == "":
				break
			var plot: Dictionary = data.plots[neighbor]
			if plot.kind == "road":
				frontage = direction
				distance_to_road = distance
				break
			if plot.kind not in BasinEconomy.CROP_KINDS and (plot.kind != "" or plot.get("zone", "") != "agricultural"):
				break
	# Adjacent fields in the same row use the same setback, including their inner beds.
	var setback := FARM_FIELD_SIZE.x * .5 + ROAD_HALF_WIDTH + CURB_WIDTH + FARM_CURB_GAP
	at += Vector3(frontage.x, 0.0, frontage.y) * (7.0 - setback)
	return farm_clearance(data, id, at)


func farm_clearance(data: BasinEconomy, id: String, at: Vector3) -> Vector3:
	var cell := visual_cell(id)
	var depth := farm_size(data, id).y
	var curb_setback := depth * .5 + ROAD_HALF_WIDTH + CURB_WIDTH + FARM_CURB_GAP
	if data.legacy_starter_road and at.x > -16.0 and at.x < 8.15 and absf(at.z) < curb_setback:
		at.z = -curb_setback if cell.y < 2 else curb_setback
	var bank_clearance := 3.82 + depth * .5
	if cell.y < BasinEconomy.BRIDGE_ROW:
		at.z = minf(at.z, RIVER_Z - bank_clearance)
	else:
		at.z = maxf(at.z, RIVER_Z + bank_clearance)
	return at


func building_position(data: BasinEconomy, id: String, kind := "", quarter_turns := -1) -> Vector3:
	var plot: Dictionary = data.plots[id]
	var at := center(id)
	if kind == "":
		kind = str(plot.kind)
	if kind == plot.kind:
		var offset := BasinEconomy.placement_offset_for(plot)
		if offset.is_finite():
			at += Vector3(offset.x, 0.0, offset.y)
			if kind in PETROLEUM_SITES:
				# Older saves may place the smaller compound against the curb.
				var turns := int(plot.get("facing", 0))
				var toward := petroleum_road(data, id, at, turns)
				if not toward.is_zero_approx():
					var front := Vector3.BACK.rotated(Vector3.UP, petroleum_facing(data, id, at, turns))
					var minimum := PETROLEUM_APRON_DEPTH + ROAD_HALF_WIDTH + CURB_WIDTH + BUILDING_CLEARANCE
					at -= front * maxf(0.0, minimum - toward.dot(front))
			return at
	if kind in BasinEconomy.CROP_KINDS:
		return farm_position(data, id)
	if kind == "grain_silo":
		var street := residential_road(data, id)
		if street.is_zero_approx():
			return at
		var turns := int(plot.get("facing", 0)) if quarter_turns < 0 else quarter_turns
		var rotation_y := residential_facing(street) + turns * PI * .5
		var shape := placement_rectangle(placement_model_bounds(kind, 0, at), rotation_y)
		var direction := street.normalized()
		var toward := placement_ground(direction)
		var edge := shape.get_center().dot(toward) + (shape.size * .5).dot(toward.abs())
		var offset := street.length() - edge - ROAD_HALF_WIDTH - CURB_WIDTH - SILO_CURB_GAP
		return at + direction * clampf(offset, -1.0, 4.5)
	if kind == "hub":
		var access := hub_road(data, id)
		return at + access.normalized() * (2.85 if access.length_squared() > 16.0 else 0.0)
	if kind in ["school", "hospital", "market", "workshop", "water_tank", "solar", "battery",
			"silo_iron", "silo_copper", "silo_gold", "silo_coal"] and kind == plot.kind:
		var hub: String = BasinEconomy.SITE_INDEX[Vector2i(1, 1)]
		if data.plots[hub].get("compact_neighborhoods", false):
			var street := residential_road(data, id)
			var setback := 1.45 if kind in ["hospital", "school", "workshop"] else 2.0
			return at + street.normalized() * setback if street.length_squared() > 16.0 else at
	if kind not in ["house", "apartments"]:
		return at
	var road := residential_road(data, id)
	var offset := 3.60 if kind == "house" else 3.20
	return at + road.normalized() * (offset if road.length_squared() > 16.0 else .20)


func residential_facing(road: Vector3) -> float:
	return atan2(road.x, road.z) if not road.is_zero_approx() else 0.0


func petroleum_road(data: BasinEconomy, id: String, at: Vector3, quarter_turns: int) -> Vector3:
	var offset := placement_ground(at - center(id))
	var streets := data.access_streets(id, data.connected_road_cells(), offset)
	var requested := Vector3.BACK.rotated(Vector3.UP, quarter_turns * PI * .5)
	var nearest := Vector3.ZERO
	var rank := -INF
	for street: Vector2i in streets:
		var toward := (BasinEconomy.street_center(street) - at).slide(Vector3.UP)
		if toward.length_squared() < .001:
			continue
		var alignment := requested.dot(toward.normalized())
		var score := roundf(alignment * 2.0) * 10.0 - toward.length()
		if score > rank:
			nearest = toward
			rank = score
	return nearest


func petroleum_facing(data: BasinEconomy, id: String, at: Vector3, quarter_turns: int) -> float:
	var toward := petroleum_road(data, id, at, quarter_turns)
	if toward.is_zero_approx():
		return quarter_turns * PI * .5
	if absf(toward.x) > absf(toward.z):
		return signf(toward.x) * PI * .5
	return PI if toward.z < 0.0 else 0.0


func placement_cell(point: Vector2) -> Vector2i:
	return Vector2i(roundi(point.x / 7.0 + 1.0), roundi(point.y / 7.0 + 1.5))


func placement_ground(at: Vector3) -> Vector2:
	return Vector2(at.x, at.z)


func residential_seed(kind: String, at: Vector3) -> int:
	if kind == "apartments":
		return posmod(roundi(at.x / 7.0), APARTMENT_MODELS.size())
	var cell := placement_cell(placement_ground(at))
	# Vary neighbours in both directions without reshuffling an existing parcel.
	return posmod(cell.x * 43 + cell.y * 17, HOUSE_MODELS.size())


func residential_model(kind: String, _level: int, at: Vector3, variant := -1) -> String:
	var seed := residential_seed(kind, at) if variant < 0 else variant
	if kind == "apartments":
		return APARTMENT_MODELS[posmod(seed, APARTMENT_MODELS.size())]
	return HOUSE_MODELS[posmod(seed, HOUSE_MODELS.size())]


func building_model_key(kind: String, level: int, at: Vector3, variant := -1) -> String:
	if kind in ["house", "apartments"]:
		return "%s/%d/%s" % [kind, level, residential_model(kind, level, at, variant)]
	return kind


func placement_model_bounds(kind: String, level: int, at: Vector3, variant := -1) -> AABB:
	var key := building_model_key(kind, level, at, variant)
	if not building_bounds.has(key):
		var sample := Node3D.new()
		sample.position = at
		structure(sample, {"kind": kind, "level": level, "model_variant": variant}, false)
		var bounds := model_bounds(sample)
		free_building_sample(sample)
		if kind == "battery":
			bounds = bounds.merge(AABB(Vector3(-2.06, 0, -1.10), Vector3(4.12, .12, 2.2)))
		elif kind == "grain_silo":
			bounds = bounds.merge(AABB(Vector3(-1.10, 0, 1.56), Vector3(2.70, .15, 1.02)))
		building_bounds[key] = bounds
	return building_bounds[key]


func free_building_sample(sample: Node3D) -> void:
	# Keep overrides alive while the renderer detaches the temporary mesh instances.
	var materials: Array[Material] = []
	for child in sample.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		if mesh.material_override != null:
			materials.append(mesh.material_override)
		for index in mesh.get_surface_override_material_count():
			var material := mesh.get_surface_override_material(index)
			if material != null:
				materials.append(material)
	sample.free()


func placement_rectangle(bounds: AABB, rotation_y: float) -> Rect2:
	var rotated := Transform3D(Basis(Vector3.UP, rotation_y), Vector3.ZERO) * bounds
	return Rect2(placement_ground(rotated.position), placement_ground(rotated.size))


func placement_clearance_bounds(kind: String, level: int, at: Vector3, variant := -1) -> AABB:
	var bounds := placement_model_bounds(kind, level, at, variant)
	if kind == "house":
		# A house upgrades in place. Leave enough room for the bigger models from the start.
		for future_level in range(level + 1, 4):
			bounds = bounds.merge(placement_model_bounds(kind, future_level, at, variant))
	return bounds


func placement_obstacles(data: BasinEconomy, cell: Vector2i) -> Dictionary:
	var roads: Array[Rect2] = []
	var buildings: Array[Rect2] = []
	var half_width := ROAD_HALF_WIDTH + CURB_WIDTH
	if data.legacy_starter_road:
		var east := 8.15 if road_at(data, Vector2i(2, 1)) or road_at(data, Vector2i(2, 2)) else 7.0
		roads.append(Rect2(-16.0, -half_width, east + 16.0, half_width * 2.0))
	for z in range(cell.y - 2, cell.y + 3):
		for x in range(cell.x - 2, cell.x + 3):
			var local_cell := Vector2i(x, z)
			var id: String = visual_index.get(local_cell, "")
			if id == "":
				continue
			var plot: Dictionary = data.plots[id]
			var kind: String = plot.kind
			if kind == "":
				continue
			var at := building_position(data, id)
			var origin := placement_ground(at)
			if kind != "road":
				var rotation_y := building_facing(data, id)
				var shape := placement_rectangle(placement_clearance_bounds(kind, int(plot.get("level", 0)), at, int(plot.get("model_variant", -1))), rotation_y)
				buildings.append(Rect2(origin + shape.position, shape.size))
				continue
			add_road_placement_obstacles(roads, origin, local_cell, road_connections(data, id), data.legacy_starter_road)
	return {"roads": roads, "buildings": buildings}


func add_road_placement_obstacles(roads: Array[Rect2], origin: Vector2, cell: Vector2i,
		mask: int, legacy: bool) -> void:
	var half_width := ROAD_HALF_WIDTH + CURB_WIDTH
	roads.append(Rect2(origin - Vector2.ONE * half_width, Vector2.ONE * half_width * 2.0))
	for arm in ROAD_DIRECTIONS.size():
		if not (mask & (1 << arm)):
			continue
		var direction := placement_ground(ROAD_DIRECTIONS[arm])
		var outer := road_arm_length(cell, arm, legacy)
		if outer <= half_width:
			continue
		var size := Vector2(outer, half_width * 2.0) if arm < 2 else Vector2(half_width * 2.0, outer)
		roads.append(Rect2(origin + direction * outer * .5 - size * .5, size))


func road_crosses_manual_building(data: BasinEconomy, route: Array[Vector2i]) -> bool:
	var draft: Dictionary = {}
	var changed: Dictionary = {}
	for cell: Vector2i in route:
		var id: String = visual_index.get(cell, "")
		if id != "" and data.plots[id].kind == "" and data.road_problem(BasinEconomy.SITES[int(id)]) == "":
			draft[cell] = true
			changed[cell] = id
	for cell: Vector2i in draft:
		for direction: Vector2i in BasinEconomy.CARDINAL:
			var neighbor := cell + direction
			if road_at(data, neighbor):
				changed[neighbor] = visual_index[neighbor]
	for cell: Vector2i in changed:
		var id: String = changed[cell]
		var roads: Array[Rect2] = []
		add_road_placement_obstacles(roads, placement_ground(center(id)), cell,
			road_connections(data, id, draft), data.legacy_starter_road)
		for z in range(cell.y - 2, cell.y + 3):
			for x in range(cell.x - 2, cell.x + 3):
				var neighbor: String = visual_index.get(Vector2i(x, z), "")
				if neighbor == "":
					continue
				var plot: Dictionary = data.plots[neighbor]
				if not BasinEconomy.placement_offset_for(plot).is_finite():
					continue
				var at := building_position(data, neighbor)
				var model := placement_clearance_bounds(plot.kind, int(plot.get("level", 0)), at, int(plot.get("model_variant", -1)))
				var footprint := placement_rectangle(model, building_facing(data, neighbor))
				footprint.position += placement_ground(at)
				if placement_blocked(footprint.grow(BUILDING_CLEARANCE - .015), roads):
					return true
	return false


func move_preview_to_frontage(data: BasinEconomy, id: String, kind: String, facing: int, variant: int, at: Vector3) -> Vector3:
	var street := data.access_street(id, data.connected_road_cells())
	var toward := (BasinEconomy.street_center(street) - at).slide(Vector3.UP)
	if street == NO_ROAD or toward.length_squared() <= .001:
		return at
	var rotation_y := petroleum_facing(data, id, at, facing) if kind in PETROLEUM_SITES else facing * PI * .5
	var area := placement_rectangle(placement_clearance_bounds(kind, 0, at, variant), rotation_y)
	var direction := toward.normalized()
	var axis := placement_ground(direction)
	var edge := area.get_center().dot(axis) + (area.size * .5).dot(axis.abs())
	var shift := maxf(0.0, toward.length() - ROAD_HALF_WIDTH - CURB_WIDTH - edge - .50)
	var near := at + direction * shift
	var proposed := manual_placement(data, id, kind, facing, near, variant)
	if proposed.valid and data.has_road_access(proposed.id, proposed.offset):
		return near
	return at


func manual_placement(data: BasinEconomy, preferred_id: String, kind: String, quarter_turns: int,
		ground: Vector3, variant := -1) -> Dictionary:
	var point := placement_ground(ground)
	var cell := placement_cell(point)
	var area_key := [data, cell, kind, data.street_revision, data.stock.cash >= BasinEconomy.TYPES[kind][0]]
	if placement_area_key != area_key:
		placement_area_key = area_key
		placement_area = placement_obstacles(data, cell)
		placement_area.blockers = placement_area.roads.duplicate()
		placement_area.blockers.append_array(placement_area.buildings)
		var available: Array[String] = []
		for z in range(cell.y - 1, cell.y + 2):
			for x in range(cell.x - 1, cell.x + 2):
				var id: String = visual_index.get(Vector2i(x, z), "")
				if id != "" and data.build_problem(id, kind, Vector2.INF, false) == "":
					available.append(id)
		placement_area.eligible = available
	var obstacles := placement_area
	var facing := quarter_turns
	var blockers: Array[Rect2] = obstacles.blockers
	var bounds := placement_clearance_bounds(kind, 0, ground, variant)
	var rotation_y := petroleum_facing(data, preferred_id, ground, facing) if kind in PETROLEUM_SITES and not preferred_id.is_empty() else facing * PI * .5
	var footprint := placement_rectangle(bounds, rotation_y)
	var x_options: Array[float] = [point.x]
	var z_options: Array[float] = [point.y]
	for blocker: Rect2 in blockers:
		if point.y + footprint.end.y > blocker.position.y and point.y + footprint.position.y < blocker.end.y:
			for x: float in [blocker.position.x - footprint.end.x - BUILDING_CLEARANCE,
					blocker.end.x - footprint.position.x + BUILDING_CLEARANCE]:
				if absf(x - point.x) <= BUILDING_SNAP_DISTANCE and x not in x_options:
					x_options.append(x)
		if point.x + footprint.end.x > blocker.position.x and point.x + footprint.position.x < blocker.end.x:
			for z: float in [blocker.position.y - footprint.end.y - BUILDING_CLEARANCE,
					blocker.end.y - footprint.position.y + BUILDING_CLEARANCE]:
				if absf(z - point.y) <= BUILDING_SNAP_DISTANCE and z not in z_options:
					z_options.append(z)
	var eligible: Array[String] = obstacles.eligible
	var best_id: String = visual_index.get(cell, preferred_id)
	var best_point := point
	var best_score := INF
	for x: float in x_options:
		for z: float in z_options:
			var snapped := Vector2(x, z)
			var movement := snapped.distance_squared_to(point)
			var axes := int(not is_equal_approx(x, point.x)) + int(not is_equal_approx(z, point.y))
			var score := movement - axes * BUILDING_SNAP_DISTANCE * BUILDING_SNAP_DISTANCE
			if score >= best_score:
				continue
			var area := Rect2(footprint.position + snapped, footprint.size)
			if placement_blocked(area.grow(BUILDING_CLEARANCE - .015), blockers):
				continue
			var id := placement_parcel(data, eligible, preferred_id, snapped, area)
			if id != "" and kind in PETROLEUM_SITES:
				var snapped_ground := Vector3(snapped.x, ground.y, snapped.y)
				var snapped_rotation := petroleum_facing(data, id, snapped_ground, facing)
				if not is_equal_approx(snapped_rotation, rotation_y):
					area = placement_rectangle(bounds, snapped_rotation)
					area.position += snapped
					if placement_blocked(area.grow(BUILDING_CLEARANCE - .015), blockers) or placement_parcel(data, [id] as Array[String], id, snapped, area) != id:
						continue
			if id != "":
				best_id = id
				best_point = snapped
				best_score = score
	var offset := Vector2.ZERO if best_id == "" else best_point - placement_ground(center(best_id))
	if best_id == "":
		best_id = preferred_id
		offset = point - placement_ground(center(best_id))
	return {"id": best_id, "offset": offset, "facing": facing, "valid": best_score != INF}


func placement_blocked(area: Rect2, blockers: Array[Rect2]) -> bool:
	for blocker: Rect2 in blockers:
		if area.intersects(blocker):
			return true
	return false


func placement_parcel(data: BasinEconomy, eligible: Array[String], preferred: String, point: Vector2,
		area: Rect2) -> String:
	var first := placement_cell(area.position + Vector2.ONE * .02)
	var last := placement_cell(area.end - Vector2.ONE * .02)
	var free_tiles: Dictionary = {}
	for z in range(first.y, last.y + 1):
		for x in range(first.x, last.x + 1):
			var tile := Vector2i(x, z)
			var support: String = visual_index.get(tile, "")
			if support == "" or not data.plots[support].owned:
				return ""
			if data.plots[support].kind == "":
				var tile_area := Rect2(placement_ground(center(support)) - Vector2.ONE * ROAD_HALF_TILE, Vector2.ONE * 7.0)
				free_tiles[tile] = area.intersection(tile_area).size
	var result := ""
	var best := INF
	for id: String in eligible:
		var delta := point - placement_ground(center(id))
		if not BasinEconomy.valid_manual_offset(delta):
			continue
		var anchor_cell := visual_cell(id)
		var shares_reserved_ground := false
		for tile: Vector2i in free_tiles:
			var overlap: Vector2 = free_tiles[tile]
			# Leave the middle of other vacant parcels clear for their own buildings and streets.
			if (tile.x != anchor_cell.x and overlap.x > 1.35) or (tile.y != anchor_cell.y and overlap.y > 1.35):
				shares_reserved_ground = true
				break
		var distance := delta.length_squared() - (.05 if id == preferred else 0.0)
		if not data.has_road_access(id, delta):
			distance += 1000.0
		if not shares_reserved_ground and distance < best:
			result = id
			best = distance
	return result


func building_facing(data: BasinEconomy, id: String) -> float:
	var plot: Dictionary = data.plots[id]
	var facing := int(plot.get("facing", 0)) * PI * .5
	if plot.kind in PETROLEUM_SITES:
		return petroleum_facing(data, id, building_position(data, id), int(plot.get("facing", 0)))
	if plot.kind in ["market", "fire_station"]:
		return petroleum_facing(data, id, building_position(data, id), int(plot.get("facing", 0)))
	if plot.kind in ["house", "apartments"] and not BasinEconomy.placement_offset_for(plot).is_finite():
		facing += residential_facing(residential_road(data, id))
	elif plot.kind == "grain_silo":
		facing += residential_facing(residential_road(data, id))
	elif plot.get("valley_frontage", false) and plot.kind in ["school", "hospital"] and not BasinEconomy.placement_offset_for(plot).is_finite():
		facing += residential_facing(residential_road(data, id))
	elif plot.kind == "hub":
		facing = residential_facing(hub_road(data, id))
	return facing


func show_placement(id: String, kind: String, facing: int, valid: bool, data: BasinEconomy = null,
		offset: Vector2 = Vector2.INF, variant := -1) -> void:
	if id.is_empty() or kind.is_empty():
		hide_placement()
		return
	var free_placement := offset.is_finite()
	var preview_at := center(id) + Vector3(offset.x, 0.0, offset.y) if free_placement else building_position(data, id, kind, facing) if data != null else center(id)
	var preview_key := building_model_key(kind, 0, preview_at, variant)
	var street := residential_road(data, id) if not free_placement and data != null and kind in ["house", "apartments", "grain_silo"] else Vector3.ZERO
	if placement_preview == null or preview_kind != preview_key:
		hide_placement()
		placement_preview = Node3D.new()
		models.add_child(placement_preview)
		placement_preview.position = preview_at
		structure(placement_preview, {"kind": kind, "model_variant": variant}, false)
		var bounds := model_bounds(placement_preview)
		placement_preview.set_meta("pick_bounds", bounds)
		preview_valid = not valid
		for child in placement_preview.find_children("*", "MeshInstance3D", true, false):
			var mesh := child as MeshInstance3D
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		preview_kind = preview_key
	if preview_valid != valid:
		preview_valid = valid
		for mesh: MeshInstance3D in placement_preview.find_children("*", "MeshInstance3D", true, false):
			mesh.material_override = ghost_material(valid)
	placement_preview.position = preview_at
	placement_preview.rotation.y = residential_facing(street) + facing * PI * .5
	if data != null and kind in PETROLEUM_SITES:
		placement_preview.rotation.y = petroleum_facing(data, id, preview_at, facing)


func hide_placement() -> void:
	if placement_preview != null:
		for child in placement_preview.find_children("*", "MeshInstance3D", true, false):
			var mesh := child as MeshInstance3D
			mesh.material_override = null
			if mesh.mesh != null:
				for surface in range(mesh.mesh.get_surface_count()):
					mesh.set_surface_override_material(surface, null)
		placement_preview.hide()
		placement_preview.queue_free()
		placement_preview = null
	preview_kind = ""


func ghost_material(valid: bool) -> StandardMaterial3D:
	if not preview_materials.has(valid):
		var material := StandardMaterial3D.new()
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.roughness = .9
		material.albedo_color = Color("#82d28992") if valid else Color("#e2807592")
		preview_materials[valid] = material
	return preview_materials[valid]


func building_visual_state(data: BasinEconomy, id: String, plot: Dictionary) -> Dictionary:
	var crop_growth := int(plot.get("growth", 0))
	var growth := 1 + mini(4, floori(crop_growth / 15.0)) if crop_growth > 0 else 0
	if plot.has("seed_bed_seconds"):
		growth = maxi(1, growth)
	var powered: bool = plot.get("powered", false) and not plot.get("paused", false)
	if plot.kind in ["hub", "diesel_generator"]:
		powered = data.source_capacity(id) > 0
	return {
		"kind": plot.kind, "stage": stage_index(plot), "growth": growth, "powered": powered,
		"level": int(plot.get("level", 0)), "paused": plot.get("paused", false),
		"facing": plot.get("facing", 0), "offset": BasinEconomy.placement_offset_for(plot),
		"variant": int(plot.get("model_variant", -1)), "ready": data.operating(id),
		"ore_fill": ore_yard_fill(plot) if BasinEconomy.Industry.SILOS.has(plot.kind) else 0,
		"herd_size": BasinEconomy.herd_ages(plot).size() if plot.kind in BasinEconomy.ANIMAL_PENS else 0,
	}


func refresh_city_tick(data: BasinEconomy, selected: String) -> void:
	if drawn_city != data or drawn_selection != selected or drawn_legacy_road != data.legacy_starter_road:
		redraw(data, selected)
		return
	for id: String in sites:
		var plot: Dictionary = data.plots[id]
		if plot.kind == "":
			if not drawn_building_states.has(id):
				continue
		else:
			var state := building_visual_state(data, id, plot)
			var old: Dictionary = drawn_building_states.get(id, {})
			if state == old:
				continue
			if construction_sites.has(id) and state.stage < 5 and not old.is_empty():
				var previous_stage: int = old.stage
				old.stage = state.stage
				if old == state:
					var activity: Dictionary = construction_sites[id]
					change_construction_stage(activity, state.stage)
					props[id][0][1] = state.stage
					drawn_building_states[id] = state
					continue
				old.stage = previous_stage
		redraw(data, selected)
		return
	# Routes, truck parking and network flow still follow the live simulation.
	sync_city_motion(data, town_life.last_roads, town_life.last_lots)
	if network_effects_enabled:
		irrigation_view.refresh_flow(data)
	sync_utility_alerts(data)


func begin_build_visual(data: BasinEconomy, id: String) -> void:
	var plot: Dictionary = data.plots[id]
	var site := Node3D.new()
	models.add_child(site)
	var at := building_position(data, id)
	site.position = at
	var facing := building_facing(data, id)
	var state := building_visual_state(data, id, plot)
	var stage: int = state.stage
	construction_sites[id] = construction(site, data, id, plot, stage, facing)
	var bounds := placement_model_bounds(plot.kind, state.level, at, state.variant)
	var shape := placement_rectangle(bounds, facing)
	site.set_meta("pick_bounds", AABB(Vector3(shape.position.x, 0, shape.position.y),
		Vector3(shape.size.x, 1.15, shape.size.y)))
	drawn_building_states[id] = state
	var street := site_frontage(data, id, at, facing, state.offset.is_finite())
	var depth := farm_size(data, id).y if plot.kind in BasinEconomy.CROP_KINDS else 0.0
	props[id] = [[plot.kind, stage, state.powered, state.growth, 0, state.level, facing, street, at, depth, state.variant], site]
	update_construction(construction_sites[id], plot, 0.0, false)
	placement_area_key.clear()
	drawn_selection = id
	update_meadow_tufts(data)
	update_meadow_details(data)


func redraw(data: BasinEconomy, selected: String) -> void:
	placement_area_key.clear()
	drawn_city = data
	drawn_selection = selected
	drawn_legacy_road = data.legacy_starter_road
	drawn_building_states.clear()
	redraw_farm_layout(data)
	irrigation_view.redraw(data)
	redraw_starter_road(data)
	update_meadow_tufts(data)
	var selected_district := BasinEconomy.district_at(visual_cell(selected)) if selected != "" else Vector2i(-1, -1)
	var current_districts := "%s/%s" % [data.owned_districts, selected_district]
	if district_texture != null and district_signature != current_districts:
		district_signature = current_districts
		for y in range(district_image.get_height()):
			for x in range(district_image.get_width()):
				var district := Vector2i(x, y)
				var state := data.district_state(district)
				district_image.set_pixel(x, y, Color(float(state == 2), float(state == 1), float(district == selected_district), 1.0))
		district_texture.update(district_image)
	update_meadow_details(data)
	var overlay_dirty := false
	var service_changed := false
	var exploration := PackedStringArray()
	var roads: Dictionary = {}
	var occupied_lots: Dictionary = {}
	var hovered: Dictionary = {}
	for id: String in zone_hover:
		hovered[id] = true
	for id: String in sites:
		var p: Dictionary = data.plots[id]
		if p.kind == "road":
			roads[visual_cell(id)] = true
		var zone: String = p.get("zone", "")
		if zone == "exploration" and p.owned:
			exploration.append(id)
		var color := Color.TRANSPARENT
		if p.owned and zone != "":
			color = ZONE_COLORS[zone]
			color.a = .16
		if id == selected and p.owned:
			color = Color("#d4c78d", .22)
		if hovered.has(id):
			color = ZONE_COLORS.get(hover_zone, Color("#d0bd91"))
			if hover_zone == "wire":
				color = Color("#ffd25c")
			elif hover_zone == "pipe":
				color = Color("#60cbe9")
			elif hover_zone == "road":
				color = Color("#86ba71")
			color.a = .85
		elif invalid_hover.has(id):
			color = Color("#db6850", .85)
		if parcel_tints.get(id) != color:
			var cell := visual_cell(id)
			plot_image.set_pixelv(cell - BasinEconomy.MAP_MIN, color)
			parcel_tints[id] = color
			overlay_dirty = true
		if p.kind == "":
			if props.has(id):
				service_changed = service_changed or props[id][0][0] in PETROLEUM_SITES
				props[id][1].hide()
				props[id][1].queue_free()
				props.erase(id)
				construction_sites.erase(id)
			continue
		var state := building_visual_state(data, id, p)
		drawn_building_states[id] = state
		var stage: int = state.stage
		var growth: int = state.growth
		var road_mask := road_connections(data, id) if p.kind == "road" else 0
		var level: int = state.level
		var manual: bool = state.offset.is_finite()
		var variant: int = state.variant
		var at := building_position(data, id)
		var facing := building_facing(data, id)
		var street := site_frontage(data, id, at, facing, manual)
		if stage == 5 and state.ready:
			if p.kind in BasinEconomy.CROP_KINDS:
				occupied_lots[id] = ["field", at, 0.0, 0]
			elif p.kind in ["house", "apartments"] or p.kind in TownLife.DESTINATIONS:
				occupied_lots[id] = [p.kind, at, facing, level, variant]
		var depth := farm_size(data, id).y if p.kind in BasinEconomy.CROP_KINDS else 0.0
		if power_service_states.has(id):
			service_changed = service_changed or power_service_states[id] != power_service_state(data, id)
		var powered: bool = state.powered
		var signature := [p.kind, stage, powered, growth, road_mask, level, facing, street, at, depth, variant, state.ore_fill]
		var shared_fences: Array = []
		if p.kind in BasinEconomy.ANIMAL_PENS:
			signature.append(hash(p.pen_pieces) if p.has("pen_pieces") else -1)
			signature.append(state.herd_size)
			if p.get("valley_ranch", false):
				shared_fences = overlapping_ranch_fences(data, id, at, facing)
				signature.append(shared_fences)
		if props.has(id) and props[id][0] == signature:
			continue
		if p.kind in PETROLEUM_SITES and stage == 5:
			service_changed = true
		if construction_sites.has(id) and stage < 5:
			var activity: Dictionary = construction_sites[id]
			if activity.city == data and activity.kind == p.kind and activity.site.position == at and activity.facing == facing:
				props[id][0] = signature
				change_construction_stage(activity, stage)
				update_construction(activity, p, 0.0, not data.has_road_access(id))
				continue
		if props.has(id):
			props[id][1].hide()
			props[id][1].queue_free()
			construction_sites.erase(id)
		var site := Node3D.new()
		models.add_child(site)
		site.position = at
		if not shared_fences.is_empty():
			site.set_meta("shared_fences", shared_fences)
		site.set_meta("frontage", street if manual else street - (at - center(id)))
		props[id] = [signature, site]
		if p.kind == "road":
			draw_road_tile(site, road_mask, visual_cell(id), data.legacy_starter_road)
		elif stage < 5:
			var activity := construction(site, data, id, p, stage, facing)
			construction_sites[id] = activity
			update_construction(activity, p, 0.0, not data.has_road_access(id))
			if manual or p.kind == "grain_silo":
				var shape := placement_rectangle(placement_model_bounds(p.kind, level, at, variant), facing)
				site.set_meta("pick_bounds", AABB(Vector3(shape.position.x, 0, shape.position.y),
					Vector3(shape.size.x, 1.15, shape.size.y)))
			elif p.kind in ["house", "apartments"]:
				site.set_meta("pick_bounds", AABB(Vector3(-1.9, 0, -1.9), Vector3(3.8, 1.15, 3.8)))
		else:
			site.rotation.y = facing
			if p.kind in BasinEconomy.CROP_KINDS:
				var compression := depth / FARM_FIELD_SIZE.y
				if posmod(roundi(facing / (PI * .5)), 2) == 0:
					site.scale.z = compression
				else:
					site.scale.x = compression
			structure(site, p, true, powered)
			if p.get("valley_ranch", false) and p.kind in BasinEconomy.ANIMAL_PENS:
				site.set_meta("pick_bounds", AABB(Vector3(-3.5, 0, -3.5),
					Vector3(7, .12, 3.5 + BasinEconomy.VALLEY_RANCH_FRONT)))
			if p.kind in BasinEconomy.CROP_KINDS:
				var visible_beds := BasinEconomy.FARM_BED_COUNT
				if data.standing_grain.has(id):
					visible_beds -= int(data.standing_grain[id].loaded_beds)
				elif data.is_seeding(p):
					visible_beds = floori(int(p.seed_bed_seconds) / float(BasinEconomy.SEED_BED_SECONDS))
				show_crop_beds(id, visible_beds)
			if manual or p.kind == "grain_silo":
				site.set_meta("pick_bounds", placement_model_bounds(p.kind, level, at, variant))
			elif p.kind in BasinEconomy.CROP_KINDS:
				var half := FARM_FIELD_SIZE * .5
				var height := .76 if p.kind == "field" else 1.1
				site.set_meta("pick_bounds", AABB(Vector3(-half.x, 0, -half.y), Vector3(FARM_FIELD_SIZE.x, height, FARM_FIELD_SIZE.y)))

	if overlay_dirty and plot_texture != null:
		plot_texture.update(plot_image)
	if basin_material != null and selected != "" and data.plots[selected].kind in BasinEconomy.CROP_KINDS:
		var field := building_position(data, selected)
		var half := farm_size(data, selected) * .5
		basin_material.set_shader_parameter("field_outline", Vector4(field.x, field.z, half.x, half.y))
	var key := ",".join(exploration)
	if fence_signature != key:
		fence_signature = key
		redraw_exploration_fence(exploration)
	if service_changed or drawn_network_city != data or drawn_network_revision != network_revision(data):
		redraw_links(data)
	sync_road_chunks(roads)
	sync_building_batches()
	night_lighting.sync_streets(roads, data.legacy_starter_road and not reference_layout)
	sync_city_motion(data, roads, occupied_lots)
	sync_utility_alerts(data)


func sync_city_motion(data: BasinEconomy, roads: Dictionary, occupied_lots: Dictionary) -> void:
	town_life.sync(data, roads, occupied_lots)
	if data.grain_trip.is_empty():
		town_life.park_grain_truck(data)
	refresh_wire_glow(data)


func site_frontage(data: BasinEconomy, id: String, at: Vector3, facing: float, manual: bool) -> Vector3:
	var kind: String = data.plots[id].kind
	if kind == "hub":
		return hub_road(data, id)
	if kind in PETROLEUM_SITES or kind in ["market", "fire_station"]:
		var turns := int(data.plots[id].get("facing", 0))
		var toward := petroleum_road(data, id, at, turns)
		# Redraw consumes frontage in the original parcel coordinates for non-manual lots.
		return toward if manual else toward + at - center(id)
	if kind not in ["house", "apartments", "grain_silo"] and not (kind in ["school", "hospital"] and data.plots[id].get("valley_frontage", false)):
		return Vector3.ZERO
	if not manual:
		return residential_road(data, id)
	var road := data.access_street(id, data.connected_road_cells())
	if road == NO_ROAD:
		return Vector3.ZERO
	var toward := (BasinEconomy.street_center(road) - at).slide(Vector3.UP)
	var front := Vector3.BACK.rotated(Vector3.UP, facing)
	return toward if toward.length() <= 4.1 and front.dot(toward.normalized()) >= .8 else Vector3.ZERO


func make_utility_alerts(parent: Control, road_icon: Texture2D, electricity_icon: Texture2D) -> void:
	utility_alerts_layer = Control.new()
	utility_alerts_layer.name = "BuildingServiceAlerts"
	utility_alerts_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(utility_alerts_layer)
	utility_alerts_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	utility_icon_textures.assign([road_icon, electricity_icon])
	utility_badge_style = StyleBoxFlat.new()
	utility_badge_style.bg_color = Color("#f4e7c7")
	utility_badge_style.border_color = Color("#b78d4a")
	utility_badge_style.set_border_width_all(1)
	utility_badge_style.set_corner_radius_all(7)
	utility_badge_style.shadow_color = Color("#2026288c")
	utility_badge_style.shadow_size = 2
	utility_badge_style.shadow_offset = Vector2(0, 1)


func sync_utility_alerts(data: BasinEconomy) -> void:
	if not is_instance_valid(utility_alerts_layer):
		return
	var roads := data.connected_road_cells()
	var current := {}
	for id: String in drawn_building_states:
		var plot: Dictionary = data.plots[id]
		if plot.kind in ["", "road"]:
			continue
		var needs_road := not data.road_access(id, roads)
		var demand := int(BasinEconomy.TYPES.get(plot.kind, [0, 0])[1])
		var needs_power: bool = demand > 0 and data.active(id) and not plot.get("paused", false) and not plot.get("powered", false)
		var warning := int(needs_road) | (2 if needs_power else 0)
		if warning == 0:
			continue
		current[id] = true
		var existing: Dictionary = utility_alerts.get(id, {})
		if existing.get("warning", 0) == warning and existing.get("site") == props[id][1]:
			continue
		if not existing.is_empty():
			existing.badges.hide()
			existing.badges.queue_free()
		var badges := HBoxContainer.new()
		badges.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badges.add_theme_constant_override("separation", 2)
		utility_alerts_layer.add_child(badges)
		for index in utility_icon_textures.size():
			if not (warning & (1 << index)):
				continue
			var badge := PanelContainer.new()
			badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
			badge.custom_minimum_size = Vector2(24, 22)
			badge.add_theme_stylebox_override("panel", utility_badge_style)
			badges.add_child(badge)
			var icon := TextureRect.new()
			icon.texture = utility_icon_textures[index]
			icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			badge.add_child(icon)
		var site: Node3D = props[id][1]
		var bounds: AABB = site.get_meta("pick_bounds", AABB(Vector3.ZERO, Vector3(0, 1.4, 0)))
		var anchor := site.to_global(Vector3(bounds.get_center().x, maxf(1.0, bounds.end.y) + .48, bounds.get_center().z))
		if construction_sites.has(id):
			anchor.y += 1.9
		utility_alerts[id] = {"warning": warning, "site": site, "badges": badges, "anchor": anchor}
	for id: String in utility_alerts.keys():
		if not current.has(id):
			utility_alerts[id].badges.hide()
			utility_alerts[id].badges.queue_free()
			utility_alerts.erase(id)
	place_utility_alerts(true)


func place_utility_alerts(force := false) -> void:
	if utility_alerts.is_empty() or not utility_alerts_layer.is_visible_in_tree():
		return
	var area := get_viewport().get_visible_rect().grow(-14.0)
	var projection := [camera.global_transform, camera.size, area.size]
	if not force and utility_camera_projection == projection:
		return
	utility_camera_projection = projection
	for item: Dictionary in utility_alerts.values():
		var badges: HBoxContainer = item.badges
		var point := camera.unproject_position(item.anchor)
		var on_screen := area.has_point(point)
		if badges.visible != on_screen:
			badges.visible = on_screen
		if on_screen:
			badges.position = point - Vector2(badges.size.x * .5, badges.size.y)


func network_revision(data: BasinEconomy) -> Array:
	return [data.street_revision, data.power_revision, data.oil_pipe_revision, data.legacy_starter_road]


func redraw_exploration_fence(ids: PackedStringArray) -> void:
	for fence in zone_fences.get_children():
		zone_fences.remove_child(fence)
		fence.queue_free()
	var occupied := {}
	for id in ids:
		occupied[visual_cell(id)] = true
	for cell: Vector2i in occupied:
		var at := Vector3((cell.x - 1) * 7, .04, (cell.y - 1.5) * 7)
		for direction: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if occupied.has(cell + direction):
				continue
			var horizontal := direction.y != 0
			var side := at + Vector3(direction.x, 0, direction.y) * 3.48
			for piece: float in [-2.32, 0.0, 2.32]:
				var along := Vector3(direction.y, 0, direction.x)
				var size := Vector2(2.31,.17) if horizontal else Vector2(.17,2.31)
				var fence := fit_tile(FARM + "Fence2.fbx", side + along * piece, size, horizontal, true, zone_fences)
				if fence != null:
					fence.scale.y = .65


func redraw_starter_road(data: BasinEconomy) -> void:
	if starter_road == null:
		return
	starter_road.visible = data.legacy_starter_road
	if not data.legacy_starter_road:
		return
	var openings := {-1: [], 1: []}
	for column in range(-1, 3):
		for row in [1, 2]:
			var id: String = BasinEconomy.SITE_INDEX.get(Vector2i(column, row), "")
			if id != "" and data.plots[id].kind == "road":
				openings[-1 if row == 1 else 1].append(center(id).x)
	var signature := str(openings)
	if signature == starter_junctions:
		return
	starter_junctions = signature
	for piece in starter_road.get_children():
		starter_road.remove_child(piece)
		piece.queue_free()
	var west := -16.0
	var east := 8.15 if 7.0 in openings[-1] or 7.0 in openings[1] else 7.0
	road_section(Vector3((west + east) * .5, .075, 0), east - west, true, starter_road, false)
	for side in [-1, 1]:
		var start := west
		for opening: float in openings[side]:
			starter_curb(start, opening - 1.13, side)
			start = opening + 1.13
		starter_curb(start, east, side)
	var mesh := merge_static_mesh_parts(starter_road)
	if mesh != null:
		replace_road_parts(starter_road, mesh)


func starter_curb(start: float, end: float, side: int) -> void:
	if end - start > .02:
		fit_tile(SIDEWALK, Vector3((start + end) * .5, .075, .99 * side),
			Vector2(end - start, .26), true, true, starter_road)


func road_at(data: BasinEconomy, cell: Vector2i) -> bool:
	var id: String = visual_index.get(cell, "")
	return id != "" and data.plots[id].kind == "road"


func road_connections(data: BasinEconomy, id: String, draft: Dictionary = {}) -> int:
	var cell := visual_cell(id)
	var mask := 0
	for index in range(BasinEconomy.CARDINAL.size()):
		var next: Vector2i = cell + BasinEconomy.CARDINAL[index]
		if draft.has(next) or road_at(data, next):
			mask |= 1 << index
	if (data.legacy_starter_road or reference_layout) and BasinEconomy.starter_frontage(cell):
		mask |= 1 << (3 if cell.y == 1 else 2)
	if cell.x in BasinEconomy.BRIDGE_COLUMNS and absi(cell.y - BasinEconomy.BRIDGE_ROW) == 1:
		mask |= 1 << (1 if reference_layout else (3 if cell.y < BasinEconomy.BRIDGE_ROW else 2))
	return mask


func draw_road_tile(site: Node3D, mask: int, cell: Vector2i, legacy: bool) -> void:
	var shifted_bridge := reference_layout and cell.x in BasinEconomy.BRIDGE_COLUMNS and absi(cell.y - BasinEconomy.BRIDGE_ROW) == 1
	var lengths := PackedFloat32Array()
	for arm in ROAD_DIRECTIONS.size():
		lengths.append(road_arm_length(cell, arm, legacy) if mask & (1 << arm) else 0.0)
	var key := [mask, shifted_bridge, lengths]
	var mesh: ArrayMesh = road_mesh_cache.get(key)
	if mesh == null:
		player_road(site, mask, cell, legacy)
		mesh = merge_static_mesh_parts(site)
		if mesh == null:
			return
		road_mesh_cache[key] = mesh
	replace_road_parts(site, mesh)


func get_vertex_color_material() -> StandardMaterial3D:
	if vertex_color_material == null:
		vertex_color_material = StandardMaterial3D.new()
		vertex_color_material.vertex_color_use_as_albedo = true
		vertex_color_material.roughness = .88
	return vertex_color_material


func bake_solid_surfaces(source: ArrayMesh, part: MeshInstance3D = null, keep_windows := false) -> ArrayMesh:
	if source == null or source.get_surface_count() <= 1:
		return source
	var solid_st := SurfaceTool.new()
	solid_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var has_solid := false
	var kept := []
	for s in source.get_surface_count():
		if source.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
			return source
		var mat: Material = (part.material_override if part.material_override != null else part.get_active_material(s)) if part != null else source.surface_get_material(s)
		var std := mat as StandardMaterial3D
		var lname := std.resource_name.to_lower() if std != null else ""
		var is_window := keep_windows and ("window" in lname or lname in ["darkgrey", "mi_fakeinterior_1", "mi_fakeinterior_3"])
		if std != null and std.albedo_texture == null and not std.emission_enabled and std.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and std.metallic < .35 and not is_window:
			has_solid = true
			var arrays := source.surface_get_arrays(s)
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var normals: Variant = arrays[Mesh.ARRAY_NORMAL]
			var indices: Variant = arrays[Mesh.ARRAY_INDEX]
			var col := std.albedo_color
			if indices != null and (indices as PackedInt32Array).size() > 0:
				var idx: PackedInt32Array = indices
				for vi in idx:
					if normals != null:
						solid_st.set_normal((normals as PackedVector3Array)[vi])
					solid_st.set_color(col)
					solid_st.add_vertex(verts[vi])
			else:
				for vi in verts.size():
					if normals != null:
						solid_st.set_normal((normals as PackedVector3Array)[vi])
					solid_st.set_color(col)
					solid_st.add_vertex(verts[vi])
		else:
			kept.append([s, mat])
	if not has_solid:
		return source
	var out := ArrayMesh.new()
	solid_st.set_material(get_vertex_color_material())
	solid_st.commit(out)
	for item: Array in kept:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.append_from(source, item[0], Transform3D.IDENTITY)
		if item[1] != null:
			st.set_material(item[1])
		st.commit(out)
	return out


func optimize_pumpjack(jack: Node3D) -> void:
	var anim_roots: Array[Node] = []
	for name_key: String in ["crank", "beam", "pitman", "bridle"]:
		var n := jack.find_child(name_key, true, false)
		if n != null:
			anim_roots.append(n)
	for pivot: Node in anim_roots:
		var p3 := pivot as Node3D
		if p3 != null:
			merge_owner_meshes(p3, anim_roots)
	merge_owner_meshes(jack, anim_roots)


func merge_owner_meshes(root: Node3D, skip_roots: Array[Node]) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var has_tris := false
	var inv := root.global_transform.affine_inverse()
	var to_free: Array[MeshInstance3D] = []
	var stack: Array[Node] = []
	for c in root.get_children():
		stack.append(c)
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur in skip_roots and cur != root:
			continue
		if cur is MeshInstance3D:
			var part := cur as MeshInstance3D
			var src := part.mesh as ArrayMesh
			if src != null:
				var xf := inv * part.global_transform
				var nxf := xf.basis.inverse().transposed()
				for s in src.get_surface_count():
					if src.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
						continue
					var mat := part.get_active_material(s) as StandardMaterial3D
					var col := mat.albedo_color if mat != null else Color.WHITE
					var arrays := src.surface_get_arrays(s)
					var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
					var norms: Variant = arrays[Mesh.ARRAY_NORMAL]
					var indices: Variant = arrays[Mesh.ARRAY_INDEX]
					has_tris = true
					if indices != null and (indices as PackedInt32Array).size() > 0:
						for vi in (indices as PackedInt32Array):
							if norms != null:
								st.set_normal((nxf * (norms as PackedVector3Array)[vi]).normalized())
							st.set_color(col)
							st.add_vertex(xf * verts[vi])
					else:
						for vi in verts.size():
							if norms != null:
								st.set_normal((nxf * (norms as PackedVector3Array)[vi]).normalized())
							st.set_color(col)
							st.add_vertex(xf * verts[vi])
				to_free.append(part)
		for c in cur.get_children():
			stack.append(c)
	if not has_tris:
		return
	for part in to_free:
		part.hide()
		part.queue_free()
	var merged := MeshInstance3D.new()
	st.set_material(get_vertex_color_material())
	merged.mesh = st.commit()
	root.add_child(merged)


func sync_building_batches() -> void:
	for part: MeshInstance3D in batched_building_sources:
		if is_instance_valid(part):
			part.show()
	batched_building_sources.clear()
	for inst: MultiMeshInstance3D in building_batches:
		if is_instance_valid(inst):
			inst.hide()
			inst.queue_free()
	building_batches.clear()
	var groups: Dictionary = {}
	for id: String in props:
		if construction_sites.has(id):
			continue
		var entry: Array = props[id]
		var kind: String = entry[0][0]
		if kind not in ["house", "apartments", "solar", "wind_turbine"]:
			continue
		var site: Node3D = entry[1]
		if not is_instance_valid(site) or not site.visible:
			continue
		var rotor := site.find_child("rotor", true, false) if kind == "wind_turbine" else null
		for child in site.find_children("*", "MeshInstance3D", true, false):
			var part := child as MeshInstance3D
			if not part.visible or part.mesh == null:
				continue
			if rotor != null and (part == rotor or rotor.is_ancestor_of(part)):
				continue
			var mats: Array = []
			var has_override := part.material_override != null
			for s in part.mesh.get_surface_count():
				var m := part.material_override if part.material_override != null else part.get_active_material(s)
				mats.append(m.get_instance_id() if m != null else 0)
				if part.get_surface_override_material(s) != null:
					has_override = true
			var mesh_key: Array = [part.mesh.get_instance_id(), mats]
			var batched_mesh: Mesh = building_mesh_variants.get(mesh_key)
			if batched_mesh == null:
				if kind in ["house", "wind_turbine"] and part.mesh is ArrayMesh:
					batched_mesh = bake_solid_surfaces(part.mesh as ArrayMesh, part, kind == "house")
				elif has_override:
					batched_mesh = part.mesh.duplicate() as Mesh
					for s in batched_mesh.get_surface_count():
						var m := part.material_override if part.material_override != null else part.get_active_material(s)
						if m != null:
							batched_mesh.surface_set_material(s, m)
				else:
					batched_mesh = part.mesh
				building_mesh_variants[mesh_key] = batched_mesh
			var xf := part.global_transform
			var chunk := landscape_chunk(xf.origin)
			var group_key := [batched_mesh.get_instance_id(), chunk, part.cast_shadow]
			if not groups.has(group_key):
				groups[group_key] = {"mesh": batched_mesh, "shadow": part.cast_shadow, "xforms": []}
			groups[group_key].xforms.append(xf)
			batched_building_sources.append(part)
			part.hide()
	for g: Dictionary in groups.values():
		var xforms: Array = g.xforms
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = g.mesh
		batch.instance_count = xforms.size()
		for i in xforms.size():
			batch.set_instance_transform(i, xforms[i])
		var inst := MultiMeshInstance3D.new()
		inst.name = "BuildingBatch"
		inst.multimesh = batch
		inst.cast_shadow = g.shadow
		models.add_child(inst)
		building_batches.append(inst)


func sync_road_chunks(roads: Dictionary) -> void:
	var groups := {}
	for cell: Vector2i in roads:
		var site: Node3D = props[visual_index[cell]][1]
		var part := site.get_child(0) as MeshInstance3D
		if part == null:
			continue
		var chunk := Vector2i((Vector2(cell) / 5.0).floor())
		groups.get_or_add(chunk, {}).set(cell, [part.mesh, part.global_transform])
		part.hide()
	for chunk: Vector2i in road_chunks.keys():
		if not groups.has(chunk):
			road_chunks[chunk].hide()
			road_chunks[chunk].queue_free()
			road_chunks.erase(chunk)
			road_chunk_sources.erase(chunk)
	for chunk: Vector2i in groups:
		if groups[chunk] == road_chunk_sources.get(chunk, {}):
			continue
		var staging := Node3D.new()
		add_child(staging)
		for entry: Array in groups[chunk].values():
			var piece := MeshInstance3D.new()
			piece.mesh = entry[0]
			staging.add_child(piece)
			piece.global_transform = entry[1]
		var combined := merge_static_mesh_parts(staging)
		staging.free()
		if not road_chunks.has(chunk):
			var region := MeshInstance3D.new()
			region.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(region)
			road_chunks[chunk] = region
		road_chunks[chunk].mesh = combined
		road_chunk_sources[chunk] = groups[chunk]


func merge_static_mesh_parts(site: Node3D) -> ArrayMesh:
	var surfaces: Dictionary = {}
	var local := site.global_transform.affine_inverse()
	for child in site.find_children("*", "MeshInstance3D", true, false):
		var part := child as MeshInstance3D
		var source := part.mesh as ArrayMesh
		if source == null:
			return null
		for surface in source.get_surface_count():
			if source.surface_get_primitive_type(surface) != Mesh.PRIMITIVE_TRIANGLES:
				return null
			var key := [part.get_active_material(surface), source.surface_get_format(surface)]
			var builder: SurfaceTool = surfaces.get(key)
			if builder == null:
				builder = SurfaceTool.new()
				builder.begin(Mesh.PRIMITIVE_TRIANGLES)
				surfaces[key] = builder
			builder.append_from(source, surface, local * part.global_transform)
	if surfaces.is_empty():
		return null
	var combined := ArrayMesh.new()
	for key: Array in surfaces:
		var builder: SurfaceTool = surfaces[key]
		builder.set_material(key[0])
		builder.commit(combined)
	return combined


func merge_static_subtree(root: Node3D, cast_shadows := true) -> void:
	var combined := merge_static_mesh_parts(root)
	if combined == null:
		return
	for child in root.get_children():
		root.remove_child(child)
		child.queue_free()
	var merged := MeshInstance3D.new()
	merged.mesh = combined
	if not cast_shadows:
		merged.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(merged)


func replace_road_parts(site: Node3D, mesh: ArrayMesh) -> void:
	for child in site.get_children():
		site.remove_child(child)
		child.queue_free()
	var road := MeshInstance3D.new()
	road.mesh = mesh
	road.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	site.add_child(road)


const ROAD_KIT := "res://game/models/roads/"
const ROAD_TILE_MODELS := {
	12: ["road_01_straight.glb", 0], 3: ["road_01_straight.glb", 1],
	10: ["road_02_corner.glb", 0], 6: ["road_02_corner.glb", 1],
	5: ["road_02_corner.glb", 2], 9: ["road_02_corner.glb", 3],
	11: ["road_03_t_junction.glb", 0], 14: ["road_03_t_junction.glb", 1],
	7: ["road_03_t_junction.glb", 2], 13: ["road_03_t_junction.glb", 3],
	15: ["road_04_crossroad.glb", 0],
}


func place_kit_road(site: Node3D, mask: int, cell: Vector2i, legacy: bool) -> bool:
	if not ROAD_TILE_MODELS.has(mask):
		return false
	if reference_layout and cell.x in BasinEconomy.BRIDGE_COLUMNS and absi(cell.y - BasinEconomy.BRIDGE_ROW) == 1:
		return false
	for arm in ROAD_DIRECTIONS.size():
		if mask & (1 << arm) and not is_equal_approx(road_arm_length(cell, arm, legacy), ROAD_HALF_TILE):
			return false
	var tile: Array = ROAD_TILE_MODELS[mask]
	var road := building_asset(site, ROAD_KIT + str(tile[0]), Vector3(0, ROAD_BASE_Y - .130, 0), ROAD_HALF_TILE * 2.0)
	if road == null:
		return false
	road.rotation.y = int(tile[1]) * PI * .5
	for child in road.find_children("*", "MeshInstance3D", true, false):
		var part := child as MeshInstance3D
		var source := part.mesh as ArrayMesh
		if source == null:
			continue
		var markings := ArrayMesh.new()
		for surface in source.get_surface_count():
			var material := part.get_active_material(surface)
			if material == null or not (material.resource_name.begins_with("Road_Marking") or material.resource_name.begins_with("Road_Line")):
				continue
			markings.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, source.surface_get_arrays(surface))
			markings.surface_set_material(markings.get_surface_count() - 1, material)
		part.mesh = markings
	return true


func player_road(site: Node3D, mask: int, cell: Vector2i, legacy: bool) -> void:
	var kit_paint := place_kit_road(site, mask, cell, legacy)
	var level := Vector3.UP * (ROAD_BASE_Y - .04)
	if reference_layout and cell.x in BasinEconomy.BRIDGE_COLUMNS and absi(cell.y - BasinEconomy.BRIDGE_ROW) == 1:
		# The original river layout has bridge decks half a cell east of the grid.
		road_section(level + Vector3(ROAD_HALF_TILE, .012, 0), 1.76, true, site, false)
	if mask in [3, 12]:
		# Shared ends meet on the centerline of the grid boundary.
		var horizontal := mask == 3
		var negative := road_arm_length(cell, 0 if horizontal else 2, legacy)
		var positive := road_arm_length(cell, 1 if horizontal else 3, legacy)
		var direction := Vector3.RIGHT if horizontal else Vector3.BACK
		road_section(level + direction * (positive - negative) * .5, negative + positive, horizontal, site, true, not kit_paint)
		return
	var core_width := ROAD_HALF_WIDTH * 2.0
	fit_tile(STREET, level, Vector2(core_width, core_width), false, false, site)
	for index in range(4):
		var direction: Vector3 = ROAD_DIRECTIONS[index]
		if mask & (1 << index):
			var outer := road_arm_length(cell, index, legacy)
			road_section(level + direction * ((outer + ROAD_HALF_WIDTH) * .5),
				outer - ROAD_HALF_WIDTH, index < 2, site, true, not kit_paint)
		else:
			# Curbs wrap exposed sides, leaving every connected branch clear.
			var across := core_width + CURB_WIDTH * .75
			var shape := Vector2(CURB_WIDTH, across) if index < 2 else Vector2(across, CURB_WIDTH)
			var at := level + direction * (ROAD_HALF_WIDTH + CURB_WIDTH * .5)
			fit_tile(SIDEWALK, at, shape, index >= 2, true, site)


func road_arm_length(cell: Vector2i, arm: int, legacy: bool) -> float:
	if (legacy or reference_layout) and BasinEconomy.starter_frontage(cell):
		if (arm == 3 and cell.y == 1) or (arm == 2 and cell.y == 2):
			return 2.63
	if not reference_layout and cell.x in BasinEconomy.BRIDGE_COLUMNS:
		if arm == 3 and cell.y == BasinEconomy.BRIDGE_ROW - 1:
			return RIVER_Z - BRIDGE_DECK_HALF_LENGTH - 10.5
		if arm == 2 and cell.y == BasinEconomy.BRIDGE_ROW + 1:
			return 24.5 - RIVER_Z - BRIDGE_DECK_HALF_LENGTH
	return ROAD_HALF_TILE


func show_road_preview(data: BasinEconomy, route_cells: Array[Vector2i], valid: bool) -> void:
	var draft := {}
	var changed := {}
	for cell in route_cells:
		var id: String = visual_index.get(cell, "")
		if BasinEconomy.is_bridge_cell(cell):
			changed[cell] = ""
		if id == "":
			continue
		draft[cell] = true
		if data.plots[id].kind != "road":
			changed[cell] = id
	for cell: Vector2i in draft:
		for direction: Vector2i in BasinEconomy.CARDINAL:
			var neighbor := cell + direction
			if road_at(data, neighbor):
				var id: String = visual_index[neighbor]
				if road_connections(data, id, draft) != road_connections(data, id):
					changed[neighbor] = id
	var key := str([valid, changed, draft])
	if road_preview_key == key:
		return
	road_preview_key = key
	road_preview_cells.clear()
	if valid:
		for id: String in changed.values():
			if id != "":
				road_preview_cells[id] = true
	update_meadow_tufts(data)
	update_meadow_details(data)
	if changed.is_empty():
		clear_road_preview()
		return
	if road_preview == null:
		road_preview = Node3D.new()
		road_preview.name = "RoadPreview"
		models.add_child(road_preview)
	for cell: Vector2i in road_preview_tiles.keys():
		if not changed.has(cell):
			remove_preview_tile(cell)
	for cell: Vector2i in changed:
		var id: String = changed[cell]
		var mask := road_connections(data, id, draft) if id != "" else 0
		var signature := [mask, valid, data.legacy_starter_road]
		if road_preview_tiles.has(cell) and road_preview_tiles[cell][0] == signature:
			continue
		remove_preview_tile(cell)
		var tile := Node3D.new()
		road_preview.add_child(tile)
		if id == "":
			tile.position = Vector3(bridge_x(cell.x), BRIDGE_DECK_Y + .015, RIVER_Z)
			road_section(Vector3.ZERO, BRIDGE_DECK_HALF_LENGTH * 2.0, false, tile, false)
		else:
			tile.position = center(id) + Vector3.UP * .014
			draw_road_tile(tile, mask, cell, data.legacy_starter_road)
		tint_road_preview(tile, valid)
		road_preview_tiles[cell] = [signature, tile]


func remove_preview_tile(cell: Vector2i) -> void:
	if not road_preview_tiles.has(cell):
		return
	var tile: Node3D = road_preview_tiles[cell][1]
	tile.hide()
	tile.queue_free()
	road_preview_tiles.erase(cell)


func tint_road_preview(tile: Node3D, valid: bool) -> void:
	var tint := Color("#8abd7e") if valid else Color("#f28777")
	var materials: Dictionary = road_preview_materials[valid]
	for child in tile.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for surface in range(mesh.mesh.get_surface_count()):
			var original := mesh.get_active_material(surface) as StandardMaterial3D
			if original == null:
				continue
			if not materials.has(original):
				var tinted := original.duplicate() as StandardMaterial3D
				tinted.albedo_color *= tint
				tinted.emission_enabled = true
				tinted.emission = tint
				tinted.emission_energy_multiplier = .12
				materials[original] = tinted
			mesh.set_surface_override_material(surface, materials[original])


func clear_road_preview() -> void:
	if road_preview != null:
		road_preview.hide()
		road_preview.queue_free()
		road_preview = null
	road_preview_key = ""
	road_preview_cells.clear()
	road_preview_tiles.clear()


func stage_index(p: Dictionary) -> int:
	if p.work == 0 or not BasinEconomy.TYPES.has(p.kind):
		return 5
	var total: int = BasinEconomy.TYPES[p.kind][2]
	var progress := float(total - p.work) / float(total)
	if progress < CREW_TRAVEL:
		return 0
	if progress < .34:
		return 1
	if progress < .52:
		return 2
	if progress < SHELL_START:
		return 3
	return 4


func construction(site: Node3D, data: BasinEconomy, id: String, p: Dictionary, stage: int, facing: float) -> Dictionary:
	var kind: String = p.kind
	var decorations_only := kind == "park" or kind in BasinEconomy.CROP_KINDS
	var wide := kind in ["school", "hospital", "market", "refinery", "workshop", "diesel_generator"]
	var foundation_size := Vector2(5.45, 4.85) if wide else Vector2(4.45, 3.85)
	if kind in ["house", "apartments"]:
		foundation_size = Vector2(3.85, 3.50)
	elif kind in BasinEconomy.CROP_KINDS:
		foundation_size = FARM_FIELD_SIZE - Vector2.ONE * .35
	var manual := BasinEconomy.placement_offset_for(p).is_finite()
	if manual or kind in ["house", "apartments"] or kind in PETROLEUM_SITES:
		var bounds := placement_model_bounds(kind, int(p.get("level", 0)), site.position, int(p.get("model_variant", -1)))
		var half_width := maxf(absf(bounds.position.x), absf(bounds.end.x))
		var half_depth := maxf(absf(bounds.position.z), absf(bounds.end.z))
		foundation_size = Vector2(half_width * 2.0 + .06, half_depth * 2.0 + .06)
	var site_dimensions := foundation_size if posmod(roundi(facing / (PI * .5)), 2) == 0 else Vector2(foundation_size.y, foundation_size.x)
	var arrival := crew_route(data, id, site.position)
	var activity := {"site": site, "city": data, "id": id, "kind": kind, "facing": facing, "plot": p, "stage": -1,
		"path": arrival, "distance": path_length(arrival), "street_revision": data.street_revision,
		"dimensions": site_dimensions, "foundation_size": foundation_size, "only_ground": decorations_only,
		"shell_top": .2, "reveal_materials": [], "notice": construction_notice(site), "access": data.has_road_access(id)}
	change_construction_stage(activity, stage)
	return activity


func change_construction_stage(activity: Dictionary, stage: int) -> void:
	if stage == activity.stage:
		return
	activity.stage = stage
	var site: Node3D = activity.site
	var dimensions: Vector2 = activity.dimensions
	var foundation_size: Vector2 = activity.foundation_size
	if stage <= 3 and not activity.has("truck"):
		activity.truck = take_crew_actor(site, WorkFx.MIXER)
	if activity.has("truck"):
		activity.truck.visible = stage <= 3
	if not activity.has("workers"):
		var workers: Array[StreetMotion] = []
		for model: String in WORKER_MODELS:
			workers.append(take_crew_actor(site, model))
		var facing: float = activity.facing
		var crew_front := Vector3.BACK.rotated(Vector3.UP, facing)
		var half_front := foundation_size.y * .5
		var city: BasinEconomy = activity.city
		var road := city.access_street(activity.id, city.connected_road_cells())
		var toward := BasinEconomy.street_center(road) - site.position
		if road != NO_ROAD and absf(toward.dot(crew_front) - (half_front + .52)) < ROAD_HALF_WIDTH + CURB_WIDTH + .26:
			facing += PI
		activity.worker_facing = facing
		activity.workers = workers
	if stage == 0:
		for person: StreetMotion in activity.workers:
			person.hide()
			person.set_process(false)
	if not activity.has("dust"):
		var ground := fit_tile(SOIL, Vector3(0, .033, 0), dimensions + Vector2.ONE * .15, false, false, site)
		if ground != null:
			ground.scale.y *= .22
			set_ground_material(ground, parcel_material("soil", "construction_soil", Color("#c09671")))
		activity.ground = ground
		activity.dust = WorkFx.add_dust(site, Vector3(.44, .22, .04), .78)
	if activity.ground != null:
		activity.ground.visible = stage >= 1
	if stage <= 1 and not activity.has("excavator"):
		var excavator := building_asset(site, WorkFx.EXCAVATOR, Vector3(-.66, .08, -.38), 2.25)
		if excavator != null:
			excavator.rotation.y = PI * .4
			activity.excavator = excavator
			activity.excavator_upper = excavator.find_child("excavator_upper", true, false)
	if activity.has("excavator"):
		activity.excavator.visible = stage == 1
	if activity.only_ground:
		return
	if not activity.has("foundation"):
		var slab := fit_tile(SIDEWALK, Vector3(0, .078, 0), dimensions, false, false, site)
		if slab != null:
			slab.scale.y = .72
			set_ground_material(slab, parcel_material("concrete", "construction_slab", Color("#aeb3b0")))
			activity.foundation = slab
	if activity.has("foundation"):
		activity.foundation.visible = stage >= 2
	if stage >= 3 and not activity.has("frames"):
		var frames := Node3D.new()
		frames.rotation.y = activity.facing
		site.add_child(frames)
		activity.frames = frames
		for side in [-1.0, 1.0]:
			var scaffold := building_asset(frames, PROPS + "scaffolding.glb",
				Vector3(0,.16,side * (foundation_size.y * .5 + .12)), foundation_size.x)
			if scaffold != null:
				scaffold.scale.y *= .64
				tune_materials(scaffold, Color("#d2b691"))
	if stage == 4:
		var shell := Node3D.new()
		site.add_child(shell)
		shell.rotation.y = activity.facing
		structure(shell, activity.plot, false)
		var bounds := model_bounds(shell)
		activity.shell_top = bounds.end.y
		activity.reveal_materials = install_construction_materials(shell)


func install_construction_materials(shell: Node3D) -> Array[ShaderMaterial]:
	var materials: Array[ShaderMaterial] = []
	for mesh: MeshInstance3D in shell.find_children("*", "MeshInstance3D", true, false):
		for surface in range(mesh.mesh.get_surface_count()):
			var original := mesh.get_active_material(surface) as StandardMaterial3D
			if original == null:
				continue
			var cut := ShaderMaterial.new()
			cut.shader = CONSTRUCTION_SHADER
			if original.albedo_texture != null:
				cut.set_shader_parameter("building_albedo", original.albedo_texture)
			cut.set_shader_parameter("tint", original.albedo_color)
			cut.set_shader_parameter("roughness", original.roughness)
			mesh.set_surface_override_material(surface, cut)
			materials.append(cut)
	return materials


func build_mixer(truck: StreetMotion) -> void:
	var mixer := building_asset(truck, WorkFx.MIXER, Vector3.ZERO, 2.7)
	if mixer == null:
		return
	truck.set_vehicle_wheels(mixer, WorkFx.MIXER_WHEELS)
	truck.wheel_radius = .145
	var drum := mixer.find_child("drum", true, false) as Node3D
	if drum != null:
		truck.set_meta("drum", drum)


func crew_route(data: BasinEconomy, id: String, at: Vector3 = Vector3.INF) -> PackedVector3Array:
	var site := at if at.is_finite() else center(id)
	var road_z := 7.0 if reference_layout and site.z > 3.5 else 0.0
	var legacy := data.legacy_starter_road or reference_layout
	if legacy and absf(site.z - road_z) <= 3.51 and site.x >= -14.01 and site.x <= 7.01:
		return access_route(site, road_z, [Vector3(site.x, .04, road_z)])

	var cells := data.power_route("4", id)
	if cells.is_empty():
		return PackedVector3Array()
	var points: Array[Vector3] = []
	for index in cells.size():
		var street := BasinEconomy.street_center(cells[index])
		street.y = .17
		if index > 0 and cells[index].x in BasinEconomy.BRIDGE_COLUMNS \
			and mini(cells[index].y, cells[index - 1].y) == BasinEconomy.BRIDGE_ROW - 1 \
			and maxi(cells[index].y, cells[index - 1].y) == BasinEconomy.BRIDGE_ROW + 1:
			points.append(Vector3(bridge_x(cells[index].x), .17, RIVER_Z))
		points.append(street)
	var origin := building_position(data, "4")
	var departure := origin.move_toward(points[0], 2.5)
	return finish_crew_route(site, departure, points)


func access_route(site: Vector3, road_z: float, points: Array[Vector3]) -> PackedVector3Array:
	var origin := center("4")
	var entry_x := clampf(origin.x, -9.5 if reference_layout else -14.0, 7.0)
	if absf(entry_x - points[0].x) < 1.2:
		entry_x = clampf(points[0].x + (3.0 if points[0].x < 2.5 else -3.0), -12.0, 7.0)
	return finish_crew_route(site, Vector3(entry_x, .055, road_z), points)


func finish_crew_route(site: Vector3, departure: Vector3, points: Array[Vector3]) -> PackedVector3Array:
	var route := PackedVector3Array([departure - site])
	for point in points:
		route.append(point + Vector3.UP * .015 - site)
	var driveway := route[-1].slide(Vector3.UP).normalized() * 2.9
	driveway.y = .014
	var curb := driveway.normalized().cross(Vector3.UP) * .45
	route[-1] += curb
	route.append(driveway + curb)
	var driveway_heading := atan2(driveway.x, driveway.z)
	var shoulder_offset := Vector3(cos(driveway_heading), 0, -sin(driveway_heading)) * 1.3
	route.append(driveway + shoulder_offset)
	return route


func take_crew_actor(parent: Node3D, model: String) -> StreetMotion:
	var prepared: StreetMotion = prepared_crew.get(model)
	if is_instance_valid(prepared):
		prepared_crew.erase(model)
		prepared.reparent(parent, false)
		prepared.show()
		prepared.set_process(true)
		return prepared
	return create_crew_actor(parent, model)


func create_crew_actor(parent: Node3D, model: String) -> StreetMotion:
	var person := Motion.new()
	person.name = "ConcreteDelivery" if model == WorkFx.MIXER else "ConstructionWorker"
	parent.add_child(person)
	if model == WorkFx.MIXER:
		build_mixer(person)
		return person
	var character := building_asset(person, model, Vector3.ZERO, 1.0)
	if character != null:
		character.scale = Vector3.ONE * (1.06 / maxf(model_bounds(character).size.y, .001))
		person.prepare_field_work(character)
	return person


func prepare_building_art() -> void:
	if DisplayServer.get_name() == "headless":
		return
	warmup = Node3D.new()
	warmup.hide()
	add_child(warmup)
	work_fx.prepare_road_machine(self)
	for path: String in [WorkFx.EXCAVATOR, PROPS + "scaffolding.glb"]:
		building_asset(warmup, path, Vector3.ZERO, 1.0)
	for variant in HOUSE_MODELS.size():
		placement_clearance_bounds("house", 0, Vector3.ZERO, variant)
		var shell := Node3D.new()
		var preview := Node3D.new()
		warmup.add_child(shell)
		warmup.add_child(preview)
		var plot := {"kind": "house", "model_variant": variant}
		structure(shell, plot, false)
		structure(preview, plot, false)
		install_construction_materials(shell)
		for mesh: MeshInstance3D in preview.find_children("*", "MeshInstance3D", true, false):
			mesh.material_override = ghost_material(true)
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	WorkFx.add_dust(warmup, Vector3.ZERO)
	var construction_reserve := Node3D.new()
	construction_reserve.name = "ConstructionReserve"
	construction_reserve.hide()
	add_child(construction_reserve)
	for model: String in [WorkFx.MIXER, WORKER, SECOND_WORKER]:
		var actor := create_crew_actor(construction_reserve, model)
		actor.set_process(false)
		prepared_crew[model] = actor
	var patch := fit_tile(SOIL, Vector3.ZERO, Vector2(4, 4), false, false, construction_reserve)
	set_ground_material(patch, parcel_material("soil", "construction_soil", Color("#c09671")))
	var slab := fit_tile(SIDEWALK, Vector3.ZERO, Vector2(4, 4), false, false, construction_reserve)
	set_ground_material(slab, parcel_material("concrete", "construction_slab", Color("#aeb3b0")))


func release_building_art() -> void:
	if is_instance_valid(warmup):
		warmup.queue_free()
	warmup = null


func construction_notice(site: Node3D) -> Dictionary:
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var surface := StyleBoxFlat.new()
	surface.bg_color = Color("#26363a")
	surface.border_color = Color("#d6b480")
	surface.set_border_width_all(1)
	surface.set_corner_radius_all(7)
	surface.content_margin_left = 7
	surface.content_margin_top = 3
	surface.content_margin_right = 7
	surface.content_margin_bottom = 4
	card.add_theme_stylebox_override("panel", surface)
	site.add_child(card)
	var rows := VBoxContainer.new()
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_theme_constant_override("separation", 2)
	card.add_child(rows)
	var headings := HBoxContainer.new()
	headings.mouse_filter = Control.MOUSE_FILTER_IGNORE
	headings.add_theme_constant_override("separation", 7)
	rows.add_child(headings)
	var percent := construction_caption("0%")
	percent.text_direction = Control.TEXT_DIRECTION_LTR
	headings.add_child(percent)
	var title := construction_caption("قيد البناء")
	headings.add_child(title)
	var meter := ProgressBar.new()
	meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meter.custom_minimum_size = Vector2(58, 7)
	meter.show_percentage = false
	for key in ["background", "fill"]:
		var shape := StyleBoxFlat.new()
		shape.bg_color = Color("#efe0b9") if key == "background" else Color("#9ec765")
		shape.set_corner_radius_all(3)
		meter.add_theme_stylebox_override(key, shape)
	rows.add_child(meter)
	return {"card": card, "percent": percent, "meter": meter, "title": title}


func construction_caption(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", CAIRO)
	label.add_theme_font_size_override("font_size", 11)
	label.add_theme_color_override("font_color", Color("#f7e8c5"))
	return label


func update_construction(activity: Dictionary, p: Dictionary, fraction: float, disconnected: bool) -> void:
	var site: Node3D = activity.site
	var stage: int = activity.stage
	var notice: Dictionary = activity.notice
	var card: PanelContainer = notice.card
	var viewport_rect := get_viewport().get_visible_rect().grow(-10.0)
	var ground_point := camera.unproject_position(site.global_position)
	var site_near_view := viewport_rect.grow(110.0).has_point(ground_point)
	card.visible = viewport_rect.has_point(ground_point)
	var stopped: bool = disconnected or p.get("paused", false)
	var dust: CPUParticles3D = activity.get("dust")
	if is_instance_valid(dust):
		dust.emitting = site_near_view and not stopped and stage != 0
	# A crew on its way can still cross the view before reaching an offscreen site.
	if not site_near_view and stage != 0:
		return
	var path: PackedVector3Array = activity.path
	var total: int = BasinEconomy.TYPES[p.kind][2]
	var time := float(total - p.work) + (0.0 if stopped else fraction)
	var progress := clampf(time / total, 0, 1)
	var truck: StreetMotion = activity.get("truck")
	if truck != null:
		truck.visible = stage <= 3 and not path.is_empty()
		if truck.visible:
			var exit_progress := smoothstep(.52, SHELL_START, progress)
			var travelled := float(activity.distance) * (minf(progress / CREW_TRAVEL, 1.0) - exit_progress)
			for index in range(1, path.size()):
				var direction := path[index] - path[index - 1]
				var distance := direction.length()
				if travelled <= distance or index == path.size() - 1:
					truck.position = path[index - 1].move_toward(path[index], travelled)
					if distance > .01:
						var heading := atan2(direction.x, direction.z) + (PI if exit_progress > 0.0 else 0.0)
						truck.rotation.y = lerp_angle(truck.rotation.y, heading, .25)
					break
				travelled -= distance
			var drum: Node3D = truck.get_meta("drum", null) if truck.has_meta("drum") else null
			if drum != null:
				drum.rotation.z = fposmod(time * 2.3, TAU)
	var upper: Node3D = activity.get("excavator_upper")
	if upper != null and stage == 1:
		upper.rotation.y = sin(time * 2.7) * .36
	animate_build_workers(activity, time, stopped)
	if stage == 4:
		var reveal := smoothstep(SHELL_START, 1.0, progress)
		for material: ShaderMaterial in activity.reveal_materials:
			material.set_shader_parameter("constructed_height", site.position.y + lerpf(.15, activity.shell_top, .42 + reveal * .58))
	if not card.visible:
		return
	var percent: Label = notice.percent
	var meter: ProgressBar = notice.meter
	var title: Label = notice.title
	var title_text := "بانتظار الطريق" if disconnected else ("متوقف" if stopped else "قيد البناء")
	if title.text != title_text:
		title.text = title_text
	var point := camera.unproject_position(site.global_position + Vector3.UP * maxf(2.4, activity.shell_top + .35))
	point.y -= 10
	if point.y - card.size.y < viewport_rect.position.y + 46:
		point.y = ground_point.y + card.size.y + 18.0
	card.position = (point - Vector2(card.size.x * .5, card.size.y)).clamp(viewport_rect.position, viewport_rect.end - card.size)
	var percentage := floori(progress * 100.0)
	var caption := "%d%%" % percentage
	if percent.text != caption:
		percent.text = caption
	meter.value = percentage


func animate_build_workers(activity: Dictionary, time: float, stopped: bool) -> void:
	if not activity.has("workers"):
		return
	var dimensions: Vector2 = activity.foundation_size
	var facing: float = activity.worker_facing
	for index in activity.workers.size():
		var person: StreetMotion = activity.workers[index]
		var show_worker: bool = int(activity.stage) >= 1
		if person.visible != show_worker:
			person.visible = show_worker
			person.set_process(show_worker)
		if not show_worker:
			continue
		var side := -1.0 if index == 0 else 1.0
		var cycle := fposmod(time * .54 + index * .38, 1.0)
		var stride := smoothstep(0.0, .33, cycle) - smoothstep(.52, .84, cycle)
		person.position = Vector3(side * lerpf(dimensions.x * .34, dimensions.x * .20, stride), .07,
			dimensions.y * .5 + .54 - stride * .38).rotated(Vector3.UP, facing)
		person.rotation.y = facing + (PI if cycle < .52 else 0.0)
		person.field_work = 0.0 if stopped else (maxf(0, sin(time * 14.0)) * .85 if cycle > .33 and cycle < .52 else 0.0)


func path_length(path: PackedVector3Array) -> float:
	var length := 0.0
	for index in range(1, path.size()):
		length += path[index - 1].distance_to(path[index])
	return length


func animate_construction(data: BasinEconomy, fraction: float) -> void:
	for id: String in construction_sites:
		var activity: Dictionary = construction_sites[id]
		if activity.street_revision != data.street_revision:
			var site: Node3D = activity.site
			var path := crew_route(data, id, site.position)
			activity.path = path
			activity.distance = path_length(path)
			activity.street_revision = data.street_revision
			activity.access = data.has_road_access(id)
		update_construction(activity, data.plots[id], fraction, not activity.access)
	for pen: Node3D in animated_animal_pens:
		AnimalPens.animate_job(pen, animated_animal_pens[pen], data.tick, fraction)
		AnimalPens.animate_roaming_animals(pen, animated_animal_pens[pen], data.tick + fraction, town_life.animate_quadruped_steps)
		AnimalPens.update_herd(pen, animated_animal_pens[pen])


func overlapping_ranch_fences(data: BasinEconomy, id: String, at: Vector3, facing: float) -> Array:
	var earlier := {}
	for cell: Vector2i in BasinEconomy.road_neighbors(visual_cell(id)):
		var neighbor: String = visual_index.get(cell, "")
		if neighbor == "" or int(neighbor) >= int(id):
			continue
		var plot: Dictionary = data.plots[neighbor]
		if not plot.get("valley_ranch", false) or not plot.kind in BasinEconomy.ANIMAL_PENS or not data.active(neighbor):
			continue
		var origin := building_position(data, neighbor)
		var yaw := building_facing(data, neighbor)
		for piece: Array in plot.get("pen_pieces", []):
			if piece[0] == "fence":
				earlier[ranch_fence_key(piece, origin, yaw)] = true
	var repeated: Array = []
	for piece: Array in data.plots[id].get("pen_pieces", []):
		if piece[0] == "fence" and earlier.has(ranch_fence_key(piece, at, facing)):
			repeated.append(piece)
	return repeated


func ranch_fence_key(piece: Array, at: Vector3, yaw: float) -> Array:
	var a := at + Vector3(piece[1], 0, piece[2]).rotated(Vector3.UP, yaw)
	var b := at + Vector3(piece[3], 0, piece[4]).rotated(Vector3.UP, yaw)
	var start := Vector2(a.x, a.z).snapped(Vector2(.01, .01))
	var end := Vector2(b.x, b.z).snapped(Vector2(.01, .01))
	return [start, end] if start < end else [end, start]


func structure(site: Node3D, p: Dictionary, details := true, powered := false) -> void:
	if p.kind in BasinEconomy.ANIMAL_PENS:
		AnimalPens.build(site, p, details, building_asset, model_bounds)
		if details and site.has_meta("animal_keeper"):
			animated_animal_pens[site] = p
			site.tree_exiting.connect(func(): animated_animal_pens.erase(site))
		return
	var lightable: Node3D
	var position_in_world := site.global_position if site.is_inside_tree() else site.position
	match p.kind:
		"pumpjack":
			var jack := building_asset(site, INFRA + "PumpJack.glb", Vector3(0,.12,0), 4.45)
			if jack != null:
				for player in jack.find_children("*", "AnimationPlayer", true, false):
					var animation := player as AnimationPlayer
					if p.get("powered", false) and animation.has_animation("Loop"):
						animation.get_animation("Loop").loop_mode = Animation.LOOP_LINEAR
						animation.play("Loop")
					else:
						animation.stop()
				if details and p.get("powered", false):
					WorkFx.pause_outside_view(jack, model_bounds(jack).grow(.25))
		"mine_site":
			if details and imported_ground_finish != null and site.is_inside_tree():
				var yard := site.to_global(Vector3(0, 0, 1.65))
				imported_ground_finish.set_shader_parameter("mine_center", Vector2(yard.x, yard.z))
				var stones: Array[Vector3] = []
				var scatter := RandomNumberGenerator.new()
				scatter.seed = 618
				for cluster: Vector2 in [Vector2(-3.55, -.45), Vector2(3.35, -.85), Vector2(-4.12, -1.55)]:
					for index in scatter.randi_range(2, 5):
						stones.append(Vector3(cluster.x + scatter.randf_range(-.55, .55), .055, cluster.y + scatter.randf_range(-.45, .45)))
				place_gravel_stones(site, stones, 614)
			var entrance := building_asset(site, MINE_ENTRANCE, Vector3(0, .025, -2.65), 10.2)
			if entrance != null:
				entrance.scale.x *= .69
			if details:
				store_pick_bounds(site, entrance)
				add_mine_rock(site, Vector3(-3.1, -.22, -6.6), Vector3(.31, .37, .34), -.35)
				add_mine_rock(site, Vector3(3.4, -.22, -7.0), Vector3(.34, .43, .37), .55)
			if details and powered:
				night_lighting.add_pool(site, Vector3(.83, 2.08, 1.86), Color("#ffc28b"), 2.25, .71, 0.0)
		"oilfield_site":
			var pad := fit_tile(SOIL, Vector3(0, .035, 0), Vector2(5.25, 4.25), false, false, site)
			set_ground_material(pad, parcel_material("soil", "oilfield_soil", Color("#7e7058")))
			var jack := building_asset(site, INFRA + "PumpJack.glb", Vector3(-.4, .12, -.10), 3.25)
			if jack != null and details:
				site.set_meta("pick_bounds", model_bounds(site))
				for animation: AnimationPlayer in jack.find_children("*", "AnimationPlayer", true, false):
					if powered and animation.has_animation("Loop"):
						animation.get_animation("Loop").loop_mode = Animation.LOOP_LINEAR
						animation.play("Loop")
					else:
						animation.stop()
			var tank := building_asset(site, PROPS + "fuel-tank.glb", Vector3(1.43, .07, 1.17), 1.40)
			tune_materials(tank, Color("#a59a80"))
			if details and powered:
				night_lighting.add_pool(site, Vector3(1.05, .64, .96), Color("#ffd09c"), 2.1, .64, 0.0)
		"tunnel":
			building_asset(site, NATURE + "cliff_cave_rock.glb", Vector3(0,.09,0), 5.1)
		"tank":
			build_city_crude_tank(site, details)
		"solar":
			building_asset(site, PROPS + "solar-panel-array.glb", Vector3(0,.12,0), 4.5)
		"diesel_generator":
			lightable = building_asset(site, PROPS + "power-station.glb", Vector3(0, .035, 0), 5.8)
			tune_materials(lightable, Color("#e4dfd8"))
		"wind_turbine":
			var turbine := building_asset(site, PROPS + "wind-turbine.glb", Vector3(0,.08,0), 4.75)
			if details and turbine != null:
				var blades := turbine.find_child("rotor", true, false) as Node3D
				if blades != null:
					merge_static_subtree(blades)
				var blade_parent := blades.get_parent() if blades != null else null
				var blade_xf := turbine.global_transform.affine_inverse() * blades.global_transform if blades != null else Transform3D.IDENTITY
				if blade_parent != null:
					blade_parent.remove_child(blades)
				merge_static_subtree(turbine, true)
				if blade_parent != null and blades != null:
					turbine.add_child(blades)
					blades.transform = blade_xf
					if not p.get("paused", false):
						var start := blades.rotation.z
						blades.create_tween().set_loops().tween_property(blades, "rotation:z", start + TAU, 8.0).from(start)
		"battery":
			var storage := building_asset(site, PROPS + "battery-storage.glb", Vector3(0, .12, 0), 3.8)
			tune_materials(storage, Color("#c9c6b9"))
			if details:
				energy_equipment_pad(site, Vector2(4.12, 2.2))
		"house":
			var level := clampi(int(p.get("level", 0)), 0, 3)
			var house_path := residential_model(p.kind, level, position_in_world, int(p.get("model_variant", -1)))
			var house := building_asset(site, house_path, Vector3(0,.12,0), 3.25 + level * .16)
			if house != null:
				# Normalize residential variants uniformly, with room for frontage on wide models.
				var dimensions := model_bounds(house).size
				var target_height := 3.10 + level * .16
				var footprint_limit := 3.75 + level * .12
				if dimensions.y > .001:
					var height_scale := target_height / dimensions.y
					var footprint_scale := footprint_limit / maxf(dimensions.x, dimensions.z)
					house.scale = Vector3.ONE * minf(height_scale, footprint_scale)
			lightable = house
			if details:
				store_pick_bounds(site, house)
				residential_garden(site)
		"field", "cornfield", "potato", "tomato", "carrot", "cabbage", "sunflower", "cucumber", "apple", "orange":
			var growth := int(p.get("growth", 0))
			var corn: bool = p.kind == "cornfield"
			var field_base := fit_tile(SOIL, Vector3(0, .075, 0), FARM_FIELD_SIZE, false, false, site)
			if field_base != null:
				field_base.scale.y *= .08
				if farm_walkway_finish == null:
					farm_walkway_finish = ShaderMaterial.new()
					farm_walkway_finish.shader = preload("res://game/materials/low_poly_terrain.gdshader")
					farm_walkway_finish.set_shader_parameter("grass", Color("#87804e"))
				set_ground_material(field_base, farm_walkway_finish)
			add_farm_beds(site)
			if (growth > 0 or p.has("seed_bed_seconds")) and add_crop_block_models(site, p.kind, growth):
				return
			var legacy_art: bool = p.kind in ["field", "cornfield"]
			if not legacy_art:
				if growth > 0 or p.has("seed_bed_seconds"):
					add_crop_bed_images(site, p.kind, growth)
				return
			if growth >= 60 and add_crop_bed_images(site, p.kind, growth):
				return
			if growth > 0 or p.has("seed_bed_seconds"):
				crop_rows(site, corn, maxi(1, growth))

		"hub":
			var depot := building_asset(site, CIVIC + "building_05_classic_townhall.glb", Vector3(0,.12,0), 3.55)
			building_asset(site, PROPS + "generator.glb", Vector3(1.95,.12,-1.5), 1.0)
			lightable = depot
			if details:
				store_pick_bounds(site, depot)
				residential_garden(site, true)
		"apartments":
			var tower := building_asset(site, residential_model(p.kind, 0, position_in_world, int(p.get("model_variant", -1))), Vector3(0,.12,0), 3.75)
			lightable = tower
			if details:
				store_pick_bounds(site, tower)
				residential_garden(site)
		"park":
			if p.get("valley_plaza", false):
				build_valley_garden(site, placement_cell(placement_ground(position_in_world)))
				return
			if p.has("garden_corner"):
				var corner: Array = p.garden_corner
				var inward := Vector3(1 - 2 * clampi(int(corner[0]), 0, 1), 0, 1 - 2 * clampi(int(corner[1]), 0, 1))
				var garden := Node3D.new()
				site.add_child(garden)
				garden.global_basis = Basis.IDENTITY
				var cell := placement_cell(placement_ground(position_in_world))
				garden.global_position = Vector3((cell.x - 1) * 7, .06, (cell.y - 1.5) * 7)
				var crossroad := inward * 3.18
				frontage_path(garden, crossroad, crossroad - Vector3.RIGHT * inward.x * 6.68, .64)
				frontage_path(garden, crossroad, crossroad - Vector3.BACK * inward.z * 6.68, .64)
				var plaza := fit_tile(SIDEWALK, inward * 2.65 + Vector3.UP * .08,
					Vector2(1.7, 1.7), false, false, garden)
				set_ground_material(plaza, parcel_material("concrete", "park_paving", Color("#dfccac")))
				building_asset(garden, MEADOW_KIT + ("TwistedTree_1.gltf" if corner[1] == 0 else "CommonTree_3.gltf"), -inward * .76, 2.25)
				for j in range(3):
					var at := Vector3(-inward.x * 2.45, 0, inward.z * (-1.72 + j * 1.24))
					building_asset(garden, MEADOW_KIT + "Bush_Common_Flowers.gltf", at, .66)
				return
			var promenade := fit_tile(SIDEWALK, Vector3(0,.06,0), Vector2(.70,4.8), false, false, site)
			if promenade != null:
				promenade.scale.y *= .3
			var style := posmod(placement_cell(placement_ground(position_in_world)).x, 3)
			var accent := ["TwistedTree_1.gltf", "CommonTree_3.gltf", "CommonTree_1.gltf"]
			building_asset(site, MEADOW_KIT + accent[style], Vector3(-1.36,.055,-.8), 2.38)
			if details:
				frontage_path(site, Vector3(0,0,.45), Vector3(1.82,0,.45), .58)
				building_asset(site, MEADOW_KIT + "CommonTree_1.gltf", Vector3(1.46,.055,-1.36), 1.63)
				for n in range(5):
					var at := Vector3(-1.04 + .32 * sin(n * 1.6),.04,.48 + n * .30)
					building_asset(site, MEADOW_KIT + "Bush_Common.gltf", at, .53 + .08 * cos(n))
		"school", "hospital":
			var is_school: bool = p.kind == "school"
			var service_asset := CIVIC + ("building_14_city_school.glb" if is_school else "building_06_city_hospital.glb")
			var facility := building_asset(site, service_asset, Vector3(0, .045 if is_school else .12, 0), 5.65 if is_school else 5.1)
			if details and facility != null and p.get("valley_frontage", false):
				var front := (facility.transform * model_bounds(facility)).end.z
				var street: Vector3 = site.get_meta("frontage", Vector3.ZERO)
				var curb := (site.basis.inverse() * street).z - ROAD_HALF_WIDTH - CURB_WIDTH
				if curb > front:
					frontage_path(site, Vector3(0, 0, front - .07), Vector3(0, 0, curb), 2.35 if p.kind == "hospital" else 1.55)
					for x in [-1.55, 1.55]:
						building_asset(site, MEADOW_KIT + "Bush_Common.gltf", Vector3(x, .07, front + .29), .62)
			lightable = facility
		"market":
			lightable = building_asset(site, CIVIC + "building_11_supermarket.glb", Vector3(0,.025,-.25), 6.0)
			if details and lightable != null:
				store_pick_bounds(site, lightable)
				petroleum_frontage(site, "MarketAccess", 1.85, 1.15, true, 2.40)
				petroleum_marker(site, "MarketAisle", Vector3(1.85, .145, 2.38))
				petroleum_marker(site, "MarketBay", Vector3(.50, .145, 1.90))
		"fire_station":
			lightable = build_fire_station(site, details)
		"workshop":
			var workshop := building_asset(site, WORKSHOP_MODEL, Vector3(0, .055, 0), 4.45)
			if workshop != null:
				# Align the kit's loading door with the site's front (+Z).
				workshop.rotation.y = PI
				if details:
					store_pick_bounds(site, workshop)
					if powered:
						night_lighting.add_pool(site, Vector3(0, .95, 2.23), Color("#ffd19b"), 2.30, .66, 0.0)
		"intake":
			irrigation_view.build_intake(site, details)
			if details and powered:
				night_lighting.add_pool(site, Vector3(1.23, .78, .28), Color("#ffd19b"), 1.9, .44, 0.0)
		"water_tank":
			irrigation_view.build_tank(site)
		"grain_silo":
			var barn := building_asset(site, FARM + "Barn.fbx", Vector3(-1.38, .085, -1.13), 3.90)
			var silo := building_asset(site, FARM + "Silo.fbx", Vector3(1.60, .085, -.68), 2.08)
			tune_materials(barn, Color("#dfc6ad"))
			tune_materials(silo, Color("#ded9c6"))
			if details and barn != null:
				petroleum_marker(site, "GrainBay", Vector3(.25, .06, 2.05))
				petroleum_slab(site, Vector3(.25, .033, 2.05), Vector2(2.55, .96), true)
				var front := (barn.transform * model_bounds(barn)).end.z
				var street: Vector3 = site.get_meta("frontage", Vector3.ZERO)
				var local := site.basis.inverse() * street
				if local.z > 1.0 and absf(local.x) < .4:
					frontage_path(site, Vector3(barn.position.x, 0, front), Vector3(barn.position.x, 0, local.z - ROAD_HALF_WIDTH - CURB_WIDTH), 1.55)
		"silo_iron", "silo_copper", "silo_gold", "silo_coal":
			build_ore_yard(site, p, details)
		"refinery":
			build_refinery_compound(site, details, powered)
		"fuel_station":
			build_fuel_station(site, details, powered)
		"drill":
			building_asset(site, PROPS + "drill-tower.glb", Vector3(-.3,.12,0), 2.8)
			if details and powered:
				night_lighting.add_pool(site, Vector3(1.5, .58, 1.05), Color("#ffd19b"), 1.8, .44, 0.0)
	if details and powered and lightable != null:
		var bounds := lightable.transform * model_bounds(lightable)
		night_lighting.light_building(site, lightable, bounds, p.kind in ["hub", "house"],
			p.kind in ["school", "hospital", "market", "diesel_generator"])


func build_refinery_compound(site: Node3D, details: bool, powered: bool) -> void:
	petroleum_slab(site, Vector3(0, .026, 0), Vector2(6.42, 6.48))
	var refinery := building_asset(site, REFINERY_MODEL, Vector3(0, .078, -1.92), 6.24)
	if refinery != null:
		refinery.scale.z *= .60
		for part_name: String in ["column_a_lights", "column_b_lights", "flare_lights", "flare_flame"]:
			var part := refinery.find_child(part_name, true, false) as Node3D
			if part != null:
				part.visible = details and powered
		if details:
			animate_refinery_flame(refinery)
	var garage := Vector3(-1.61, 0, .88)
	petroleum_canopy(site, garage, Vector2(2.54, 2.32), 1.66, .23, Color("#464d4b"))
	var office := building_asset(site, WORKSHOP_MODEL, Vector3(1.84, .064, .19), 1.73)
	if office != null:
		office.rotation.y = PI
		office.scale.y *= .72
	petroleum_slab(site, Vector3(-1.61, .046, 1.30), Vector2(2.27, 3.8), true)
	petroleum_dispenser(site, Vector3(-.38, .07, 1.94), .49, Color("#b8a074"))
	if not details:
		return
	petroleum_marker(site, "FuelGarage", Vector3(garage.x, PETROLEUM_APRON_Y, 1.02))
	petroleum_marker(site, "FuelLoading", Vector3(garage.x, PETROLEUM_APRON_Y, 2.02))
	petroleum_frontage(site, "FuelAccess", garage.x, 1.82)
	petroleum_crude_ports(site, 3.14, -1.57, .185)
	for side in [-1.0, 1.0]:
		var header := Vector3(side * 2.68, .185, -1.57)
		place_linear(site, PIPE, Vector3(side * 3.14, .185, -1.57), header, .19)
		place_linear(site, PIPE, header, Vector3(header.x, .26, -2.23), .19)
	if powered:
		night_lighting.add_pool(site, Vector3(.32, 1.44, -1.65), Color("#ffd5a0"), 3.20, 1.25, .08)
		night_lighting.add_pool(site, garage + Vector3(0, 1.57, .75), Color("#ffdabb"), 2.35, .68, 0.0)


func build_city_crude_tank(site: Node3D, details: bool) -> void:
	petroleum_slab(site, Vector3(0, .026, 0), Vector2(6.20, 6.48))
	var storage := building_asset(site, MATERIAL_SILO, Vector3(-.72, .06, -1.31), 3.62)
	if storage != null:
		storage.scale.y *= .58
		tune_materials(storage, Color("#a8aaa4"))
	var manifold := building_asset(site, PROPS + "fuel-tank.glb", Vector3(1.76, .07, -1.62), 1.86)
	tune_materials(manifold, Color("#9caa9f"))
	petroleum_slab(site, Vector3(.82, .046, 1.67), Vector2(2.35, 3.14), true)
	petroleum_dispenser(site, Vector3(-.36, .07, 1.22), .49, Color("#b8a074"))
	if not details:
		return
	site.set_meta("pick_bounds", placement_model_bounds("tank", 0, site.position))
	petroleum_marker(site, "TankerDock", Vector3(.82, PETROLEUM_APRON_Y, 1.63))
	petroleum_frontage(site, "TankerAccess", .82, 1.94)
	petroleum_crude_ports(site, 3.03, -1.57, .185)
	place_linear(site, PIPE, Vector3(-3.03, .185, -1.57), Vector3(-2.40, .185, -1.57), .19)
	place_linear(site, PIPE, Vector3(3.03, .185, -1.57), Vector3(2.63, .185, -1.57), .19)


func build_fire_station(site: Node3D, details: bool) -> Node3D:
	var station := building_asset(site, CIVIC + "fire_station_complete_godot.glb", Vector3(0, .025, -.18), 6.45)
	if station == null:
		return null
	var display_truck := station.find_child("FireTruck_Root", true, false) as Node3D
	if display_truck != null:
		var truck_scene := load(CIVIC + "fire_truck_lowpoly_godot.glb") as PackedScene
		if truck_scene != null:
			var garage := display_truck.get_parent()
			garage.remove_child(display_truck)
			display_truck.queue_free()
			display_truck = truck_scene.instantiate() as Node3D
			garage.add_child(display_truck)
			grade_civic_model(display_truck)
		display_truck.rotation = Vector3.ZERO
		display_truck.scale = Vector3.ONE * .84
		var truck_floor := model_bounds(display_truck).position.y * .84
		display_truck.position = Vector3(-1.95, .25 - truck_floor, .15)
	# Preserve the parked truck as a separate node while batching the station.
	if display_truck != null and station.is_inside_tree():
		var truck_pose := station.global_transform.affine_inverse() * display_truck.global_transform
		display_truck.get_parent().remove_child(display_truck)
		merge_static_subtree(station)
		station.add_child(display_truck)
		display_truck.transform = truck_pose
		merge_static_subtree(display_truck)
	if display_truck != null:
		var second_truck := display_truck.duplicate() as Node3D
		second_truck.name = "FireTruck_RightBay"
		display_truck.get_parent().add_child(second_truck)
		second_truck.position.x += 3.90
	if details:
		store_pick_bounds(site, station)
		var front := (station.transform * model_bounds(station)).end.z
		petroleum_frontage(site, "FireAccess", -.95, 1.55, true, front)
	return station


func build_fuel_station(site: Node3D, details: bool, powered: bool) -> void:
	petroleum_slab(site, Vector3(0, .026, 0), Vector2(6.42, 6.48))
	building_asset(site, CIVIC + "building_08_gas_station.glb", Vector3(0, .060, -.55), 5.65)
	petroleum_slab(site, Vector3(0, .090, 2.63), Vector2(5.96, 1.24), true)
	if not details:
		return
	petroleum_marker(site, "CarEntry", Vector3(-2.05, .16, 1.40))
	petroleum_marker(site, "CarPump", Vector3(-.81, .18, 1.35))
	petroleum_marker(site, "CarDeparture", Vector3(2.15, .16, 1.63))
	petroleum_marker(site, "DeliveryDock", Vector3(2.30, PETROLEUM_APRON_Y, 1.70))
	petroleum_frontage(site, "CarAccess", -2.32, 1.38, true)
	petroleum_frontage(site, "CarExit", 2.30, 1.55, true)
	var exit_marker := site.get_node("CarExit") as Marker3D
	petroleum_marker(site, "DeliveryAccess", exit_marker.position)
	for access: Marker3D in [site.get_node("CarAccess"), exit_marker]:
		var arrow := Label3D.new()
		arrow.text = "↑" if access != exit_marker else "↓"
		arrow.font_size = 48
		arrow.pixel_size = .011
		arrow.outline_size = 0
		arrow.modulate = Color("#f6e8cd")
		arrow.rotation.x = -PI * .5
		arrow.position = Vector3(access.position.x, .125, lerpf(PETROLEUM_APRON_DEPTH, access.position.z, .55))
		site.add_child(arrow)
	if powered:
		night_lighting.add_pool(site, Vector3(0, 1.28, 1.10), Color("#ffe5bd"), 2.9, .96, 0.0)


func petroleum_slab(site: Node3D, at: Vector3, dimensions: Vector2, asphalt := false) -> void:
	var tile := fit_tile(STREET if asphalt else SIDEWALK, at, dimensions, false, false, site)
	if tile != null:
		tile.scale.y *= .18
		if not asphalt:
			set_ground_material(tile, parcel_material("concrete", "petroleum_yard", Color("#b8b4a3")))


func petroleum_canopy(site: Node3D, at: Vector3, size: Vector2, clearance: float, thickness: float, tint: Color) -> void:
	var roof := fit_tile(INDUSTRIAL_ROOF, at + Vector3.UP * clearance, size, false, false, site)
	if roof != null:
		roof.scale.y = thickness / maxf(model_bounds(roof).size.y, .01)
		var paint := StandardMaterial3D.new()
		paint.albedo_color = tint
		paint.metallic = .23
		paint.roughness = .64
		for surface: MeshInstance3D in roof.find_children("*", "MeshInstance3D", true, false):
			surface.material_override = paint
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			var foot := at + Vector3(x * (size.x * .5 - .18), .035, z * (size.y * .5 - .22))
			var post := building_asset(site, PIPE, foot + Vector3.UP * clearance * .5, 1.0)
			if post != null:
				var bounds := model_bounds(post)
				(post.get_child(0) as Node3D).position.y -= bounds.size.y * .5
				post.rotation.x = PI * .5
				post.scale = Vector3(.14 / bounds.size.x, .14 / bounds.size.y, clearance / bounds.size.z)


func petroleum_dispenser(site: Node3D, at: Vector3, width: float, tint: Color) -> void:
	var dispenser := building_asset(site, FUEL_DISPENSER, at, width)
	if dispenser != null:
		dispenser.scale.y *= 1.7
		tune_materials(dispenser, tint)


func petroleum_marker(site: Node3D, socket: String, position_on_site: Vector3) -> void:
	var marker := Marker3D.new()
	marker.name = socket
	marker.position = position_on_site
	site.add_child(marker)


func petroleum_anchor(id: String, socket: String) -> Vector3:
	if not props.has(id) or int(props[id][0][1]) != 5:
		return Vector3.INF
	var site: Node3D = props[id][1]
	var marker := site.get_node_or_null(NodePath(socket)) as Marker3D
	return marker.global_position if marker != null else Vector3.INF


func petroleum_frontage(site: Node3D, socket: String, x: float, width: float, across_curb := false, apron_depth := PETROLEUM_APRON_DEPTH) -> void:
	var street: Vector3 = site.get_meta("frontage", Vector3.ZERO)
	var local := site.basis.inverse() * street
	var curb := local.z - ROAD_HALF_WIDTH - CURB_WIDTH
	var edge := maxf(apron_depth, curb)
	petroleum_marker(site, socket, Vector3(x, PETROLEUM_APRON_Y, edge))
	if across_curb and curb >= apron_depth - .04:
		var start := apron_depth - .015
		var end := curb + CURB_WIDTH + .06
		petroleum_slab(site, Vector3(x, .093, (start + end) * .5), Vector2(width, end - start), true)
	elif curb - apron_depth > .08:
		var start := apron_depth - .015
		petroleum_slab(site, Vector3(x, .026, (start + curb) * .5), Vector2(width, curb - start), true)


func petroleum_crude_ports(site: Node3D, half_width: float, z: float, height: float) -> void:
	petroleum_marker(site, "CrudePipe", Vector3(half_width, height, z))
	petroleum_marker(site, "CrudeWest", Vector3(-half_width, height, z))


func build_ore_yard(site: Node3D, plot: Dictionary, details: bool) -> void:
	var base := fit_tile(SIDEWALK, Vector3(0, .035, 0), Vector2(5.2, 4.8), false, false, site)
	tune_materials(base, Color("#b6a996"))
	var silo := building_asset(site, CIVIC + "building_09_mineral_silo.glb", Vector3(0, .09, -.18), 4.45)
	if details:
		store_pick_bounds(site, silo)


func ore_store_parts(site: Node3D, tint: Color, pieces: Array) -> void:
	var surface_builder := SurfaceTool.new()
	surface_builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	for piece: Array in pieces:
		var box := BoxMesh.new()
		box.size = piece[0]
		surface_builder.append_from(box, 0, Transform3D(Basis(Vector3.UP, piece[3] if piece.size() > 3 else 0.0) * Basis(Vector3.RIGHT, piece[2]), piece[1]))
	var finish := StandardMaterial3D.new()
	finish.albedo_color = tint
	finish.roughness = .86
	surface_builder.set_material(finish)
	var instance := MeshInstance3D.new()
	instance.mesh = surface_builder.commit()
	site.add_child(instance)


func ore_yard_fill(plot: Dictionary) -> int:
	return clampi(ceili(float(plot.get("ore_stock", 0)) / 40.0), 0, 3)


func animate_refinery_flame(refinery: Node3D) -> void:
	var flame := refinery.find_child("flare_flame_card", true, false) as MeshInstance3D
	if flame == null:
		return
	var original := flame.get_active_material(0) as StandardMaterial3D
	if original == null or original.albedo_texture == null:
		return
	var motion := ShaderMaterial.new()
	motion.shader = REFINERY_FLAME
	motion.set_shader_parameter("flame_texture", original.albedo_texture)
	flame.set_surface_override_material(0, motion)
	flame.extra_cull_margin = .45
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func stabilize_turbine_shadow(turbine: Node3D) -> void:
	var mast := turbine.find_child("body_paint", true, false) as MeshInstance3D
	if mast == null:
		return
	# A slightly wider caster keeps the narrow mast legible on the shared shadow map.
	var shadow := MeshInstance3D.new()
	shadow.name = "MastShadow"
	shadow.mesh = mast.mesh
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	shadow.transform = mast.transform
	shadow.scale *= Vector3(1.35, 1.0, 1.35)
	mast.get_parent().add_child(shadow)
	mast.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func energy_equipment_pad(site: Node3D, dimensions: Vector2) -> void:
	var pad := fit_tile(SIDEWALK, Vector3(0,.025,0), dimensions, false, false, site)
	set_ground_material(pad, parcel_material("concrete", "energy_pad", Color("#b8b8a7")))


func store_pick_bounds(site: Node3D, building: Node3D) -> void:
	if building != null:
		site.set_meta("pick_bounds", building.transform * model_bounds(building))


func residential_garden(site: Node3D, depot := false) -> void:
	var street: Vector3 = site.get_meta("frontage", Vector3.ZERO)
	if street.is_zero_approx() or not site.has_meta("pick_bounds"):
		return
	var bounds: AABB = site.get_meta("pick_bounds")
	var origin := Vector3(bounds.get_center().x, 0, 1.62 if depot else bounds.end.z - .04)
	var curb := site.basis.inverse() * (street - street.normalized() * (ROAD_HALF_WIDTH + CURB_WIDTH))
	var endpoint := Vector3(curb.x, 0, curb.z)
	var depth := endpoint.z - origin.z
	if depth <= .08:
		return
	frontage_path(site, origin, endpoint, 1.28 if depot else .78)
	if depot:
		return
	if depth < .43 or bounds.size.x < 1.7:
		return
	var cell := placement_cell(placement_ground(site.global_position))
	var style := posmod(cell.x * 7 + cell.y * 11, 3)
	for side: float in [-1.0, 1.0]:
		var x := bounds.get_center().x + side * (bounds.size.x * .5 - .28)
		var at := Vector3(x, .045, origin.z + minf(depth * .45, .46))
		if depth >= .82 and absf(x - origin.x) > .75:
			var bed := fit_tile(SOIL, at - Vector3.UP * .02, Vector2(.56, minf(depth * .55, .85)), false, false, site)
			set_ground_material(bed, parcel_material("soil", "front_garden_bed", Color("#a58c70")))
		if style == 2 and side > 0.0 and depth >= 1.05:
			building_asset(site, MEADOW_KIT + "CommonTree_1.gltf", at, .85)
		else:
			var shrub := "Bush_Common_Flowers.gltf" if style == 1 else "Bush_Common.gltf"
			building_asset(site, MEADOW_KIT + shrub, at, .42)
		if style == 0 and depth >= 1.05:
			building_asset(site, MEADOW_KIT + "Bush_Common.gltf", at + Vector3.BACK * .38, .35)


func build_valley_garden(site: Node3D, cell: Vector2i) -> void:
	var center_plaza := cell == Vector2i(1, -1)
	var path := Curve3D.new()
	path.bake_interval = .12
	if cell == Vector2i(0, -1):
		path.add_point(Vector3(-5.91, 0, -1.75), Vector3.ZERO, Vector3(2.2, 0, 0))
		path.add_point(Vector3(3.5, 0, -.85), Vector3(-2.0, 0, -.95))
	elif center_plaza:
		path.add_point(Vector3(-3.5, 0, -.85), Vector3.ZERO, Vector3(1.75, 0, .83))
		path.add_point(Vector3(3.5, 0, .85), Vector3(-1.75, 0, -.28))
	elif cell.y == -1:
		path.add_point(Vector3(-3.5, 0, .85), Vector3.ZERO, Vector3(2.1, 0, .30))
		path.add_point(Vector3(.86, 0, 3.5), Vector3(0, 0, -1.2))
	else:
		path.add_point(Vector3(.86, 0, -3.5), Vector3.ZERO, Vector3(0, 0, 3.0))
		path.add_point(Vector3(1.1, 0, 5.91), Vector3(0, 0, -2.0))
	build_garden_walk(site, path, center_plaza)
	site.set_meta("park_walk", path)
	var perimeter := []
	for i in 15:
		var along := -3.27 + i * .467
		if cell.y == -1:
			perimeter.append([Vector3(.49, .39, .43), Vector3(along, .29, -3.16), 0.0])
		if cell.x == 0 and absf(along + 1.75) > 1.25:
			perimeter.append([Vector3(.43, .39, .49), Vector3(-3.16, .29, along), 0.0])
		if cell.x == 2:
			perimeter.append([Vector3(.43, .39, .49), Vector3(3.16, .29, along), 0.0])
		if cell.y == 0 and absf(along - 1.1) > 1.27:
			perimeter.append([Vector3(.49, .39, .43), Vector3(along, .29, 3.16), 0.0])
	ore_store_parts(site, Color("#647935"), perimeter)
	if center_plaza:
		for layer in [[3.02, .065, .12, Color("#e2c49b")], [1.52, .12, .21, Color("#aa9478")],
				[1.36, .23, .27, Color("#c2b39a")],
				[1.19, .035, .388, Color("#4e9caa")], [.27, .40, .52, Color("#cfc1a7")],
				[.34, .09, .72, Color("#d4c7ab")], [.047, .66, 1.06, Color("#c0e6e8")]]:
			var basin := MeshInstance3D.new()
			var ring := CylinderMesh.new()
			ring.top_radius = layer[0]
			ring.bottom_radius = layer[0]
			ring.height = layer[1]
			ring.radial_segments = 32
			basin.mesh = ring
			var material := StandardMaterial3D.new()
			material.albedo_color = layer[3]
			basin.material_override = valley_park_paving() if layer[0] == 3.02 else material
			basin.position.y = layer[2]
			site.add_child(basin)
		for x in [-1.16, 1.16]:
			for z in [-2.13, 2.13]:
				var at := Vector3(x, .13, z)
				var toward := -at
				add_park_bench(site, at, atan2(toward.x, toward.z))
		for x in [-2.32, 2.32]:
			for z in [-1.85, 1.85]:
				add_park_lantern(site, Vector3(x, .11, z))
	var trees: Array[Vector3] = []
	if cell.x == 0:
		trees = [Vector3(-1.55, .11, 2.10), Vector3(.25, .11, 2.48)]
	elif cell.x == 2 and cell.y == -1:
		trees = [Vector3(.65, .11, -2.05), Vector3(2.30, .11, -2.19)]
	for i in trees.size():
		var tree := building_asset(site, MEADOW_KIT + "CommonTree_3.gltf", trees[i], 3.2 - i * .35)
		if tree != null:
			shade_tree(tree, Color("#849b43"))
	if cell.x == 0 or cell.y == 0:
		for side in [-1.0, 1.0]:
			for i in 3:
				var at := Vector3(-2.75 + i * .47, .10, -2.85 if side < 0 else -.62)
				if cell.y == 0:
					at = Vector3(1.1 + side * (1.23 + i * .17), .10, 3.62 - i * .45)
				building_asset(site, MEADOW_KIT + "Bush_Common_Flowers.gltf", at, .70)


func add_park_bench(site: Node3D, at: Vector3, yaw: float) -> void:
	var bench := Node3D.new()
	bench.name = "ParkBench"
	bench.position = at
	bench.rotation.y = yaw
	site.add_child(bench)
	var timber := []
	var iron := []
	for board in 4:
		timber.append([Vector3(1.19, .047, .081), Vector3(0, .30, -.12 + board * .088), 0.0])
	for board in 3:
		timber.append([Vector3(1.19, .069, .046), Vector3(0, .41 + board * .081, -.18 - board * .021), -.18])
	for x in [-.48, .48]:
		iron.append([Vector3(.065, .065, .39), Vector3(x, .075, 0), 0.0])
		iron.append([Vector3(.053, .49, .058), Vector3(x, .28, -.17), -.10])
		iron.append([Vector3(.053, .29, .058), Vector3(x, .17, .13), .13])
		iron.append([Vector3(.064, .055, .37), Vector3(x, .41, .015), 0.0])
	ore_store_parts(bench, Color("#ad6937"), timber)
	ore_store_parts(bench, Color("#35322e"), iron)


func add_park_lantern(site: Node3D, at: Vector3) -> void:
	var lantern := Node3D.new()
	lantern.name = "ParkLantern"
	lantern.position = at
	site.add_child(lantern)
	ore_store_parts(lantern, Color("#302f2a"), [
		[Vector3(.23, .08, .23), Vector3(0, .04, 0), 0.0],
		[Vector3(.13, .21, .13), Vector3(0, .15, 0), 0.0],
		[Vector3(.054, 1.40, .054), Vector3(0, .81, 0), 0.0],
		[Vector3(.20, .06, .20), Vector3(0, 1.50, 0), 0.0],
		[Vector3(.30, .075, .30), Vector3(0, 1.78, 0), 0.0],
		[Vector3(.07, .085, .07), Vector3(0, 1.85, 0), 0.0],
	])
	var frame := []
	for x in [-.087, .087]:
		for z in [-.087, .087]:
			frame.append([Vector3(.023, .25, .023), Vector3(x, 1.64, z), 0.0])
	ore_store_parts(lantern, Color("#38362d"), frame)
	var glass := MeshInstance3D.new()
	var pane := BoxMesh.new()
	pane.size = Vector3(.16, .22, .16)
	glass.mesh = pane
	glass.position.y = 1.64
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var amber := StandardMaterial3D.new()
	amber.albedo_color = Color("#ffe1a0")
	amber.emission_enabled = true
	amber.emission = Color("#e7a74d")
	amber.emission_energy_multiplier = .7
	glass.material_override = amber
	lantern.add_child(glass)
	night_lighting.add_pool(site, at + Vector3.UP * 1.62, Color("#ffca79"), 1.75, .48, 0.0)


func valley_park_paving() -> StandardMaterial3D:
	if not ground_materials.has("valley_park_paving"):
		var stone := StandardMaterial3D.new()
		stone.albedo_texture = load("res://game/materials/ground/valley_park_paving.png")
		stone.uv1_triplanar = true
		stone.uv1_world_triplanar = true
		stone.uv1_scale = Vector3.ONE * .36
		stone.roughness = .88
		ground_materials["valley_park_paving"] = stone
	return ground_materials["valley_park_paving"]


func build_garden_walk(site: Node3D, path: Curve3D, plaza: bool) -> void:
	var paving := SurfaceTool.new()
	paving.begin(Mesh.PRIMITIVE_TRIANGLES)
	var points := path.get_baked_points()
	var edges: Array[Vector3] = []
	var hedge := []
	var curb := []
	for i in points.size():
		var tangent := (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]).normalized()
		var across := Vector3(-tangent.z, 0, tangent.x)
		for side: float in [-1.0, 1.0]:
			edges.append(points[i] + across * side * 1.03 + Vector3.UP * .12)
			if i % 3 != 0 or i == 0 or i >= points.size() - 3:
				continue
			var at := points[i] + across * side * 1.23
			if plaza and at.length() < 3.14:
				continue
			var yaw := atan2(-tangent.z, tangent.x)
			curb.append([Vector3(.42, .11, .36), at + Vector3.UP * .16, 0.0, yaw])
			hedge.append([Vector3(.43, .36, .33), at + Vector3.UP * .35, 0.0, yaw])
	for i in range(2, edges.size(), 2):
		for index: int in [i - 2, i, i + 1, i - 2, i + 1, i - 1]:
			paving.set_normal(Vector3.UP)
			paving.add_vertex(edges[index])
	paving.set_material(valley_park_paving())
	var walkway := MeshInstance3D.new()
	walkway.mesh = paving.commit()
	walkway.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	site.add_child(walkway)
	ore_store_parts(site, Color("#c6aa81"), curb)
	ore_store_parts(site, Color("#53682d"), hedge)


func frontage_path(site: Node3D, origin: Vector3, endpoint: Vector3, width: float) -> void:
	var path_axis := endpoint - origin
	if path_axis.length() <= .08:
		return
	var path := fit_tile(SOIL, (origin + endpoint) * .5 + Vector3.UP * .030,
		Vector2(width, path_axis.length()), false, false, site)
	if path == null:
		return
	path.rotation.y = atan2(path_axis.x, path_axis.z)
	set_ground_material(path, parcel_material("concrete", "residential_path", Color("#d7c3a6")))


func shade_tree(tree: Node3D, foliage: Color) -> void:
	for child in tree.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		for index in range(mesh.mesh.get_surface_count()):
			var original := mesh.mesh.surface_get_material(index) as StandardMaterial3D
			if original == null:
				continue
			var material := original.duplicate() as StandardMaterial3D
			if original.resource_name.to_lower().begins_with("leaf") or original.resource_name.to_lower() == "leaves":
				material.albedo_color = foliage
			material.metallic = 0.0
			material.roughness = 1.0
			mesh.set_surface_override_material(index, material)


func grade_civic_model(model: Node3D, market := false) -> void:
	for child in model.find_children("*", "MeshInstance3D", true, false):
		var part := child as MeshInstance3D
		if part.mesh == null:
			continue
		for index in part.mesh.get_surface_count():
			var original := part.get_active_material(index) as StandardMaterial3D
			if original == null:
				continue
			if not civic_palette.has(original):
				var material := original.duplicate() as StandardMaterial3D
				var color := original.albedo_color
				var neutral := Color(color.get_luminance(), color.get_luminance(), color.get_luminance(), color.a)
				material.albedo_color = color.lerp(neutral, .24) * Color("#d9d0c4")
				if market and original.resource_name in ["Concrete_Mid", "Concrete_Light"]:
					material.albedo_texture = null
					material.albedo_color = Color("#46433e")
					material.metallic = 0.0
					material.roughness = .94
				if original.resource_name in ["Glass_CurtainWall", "Glass_Smoked", "Metal_Iron", "Stone_Charcoal"]:
					material.metallic = minf(material.metallic, .18)
					material.roughness = maxf(material.roughness, .34)
					material.albedo_color = color.lerp(Color("#839caf"), .28)
				if original.resource_name.begins_with("Mine_Cliff") or original.resource_name == "Mine_Mountain_Peak":
					material.albedo_color = color.lerp(neutral, .38) * Color("#b8b2a3")
				if original.resource_name == "Solar_Panel_Grid":
					material.albedo_color = Color.WHITE
					material.metallic = .04
					material.roughness = .54
					material.emission_enabled = true
					material.emission = Color("#386a9c")
					material.emission_energy_multiplier = .22
				civic_palette[original] = material
			part.set_surface_override_material(index, civic_palette[original])


func tune_materials(model: Node3D, tint: Color) -> void:
	if model == null:
		return
	for child in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		for index in range(mesh.mesh.get_surface_count()):
			var original := mesh.mesh.surface_get_material(index) as StandardMaterial3D
			if original == null:
				continue
			var material := original.duplicate() as StandardMaterial3D
			material.albedo_color *= tint
			material.emission_enabled = false
			material.metallic = minf(.08, material.metallic)
			material.roughness = maxf(.66, material.roughness)
			mesh.set_surface_override_material(index, material)


func farm_bed_center(column: int, row: int) -> Vector2:
	return (Vector2(column, row) - (Vector2(FARM_BEDS) - Vector2.ONE) * .5) * FARM_BED_SPACING


func farm_bed_at(index: int) -> Vector2:
	var row := floori(index / float(FARM_BEDS.x))
	var column := index % FARM_BEDS.x
	return farm_bed_center(column if row % 2 == 0 else FARM_BEDS.x - 1 - column, row)


func add_farm_beds(site: Node3D) -> void:
	if farm_bed_mesh == null:
		var soil := fit_tile(SOIL, Vector3(0.0, .10, 0.0), FARM_BED_SIZE)
		if soil == null:
			return
		soil.scale.y *= .18
		tune_materials(soil, Color("#d8c3a2"))
		farm_bed_mesh = merge_static_mesh_parts(soil)
		farm_bed_transform = soil.transform
		soil.free()
		if farm_bed_mesh == null:
			return
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = farm_bed_mesh
	batch.instance_count = BasinEconomy.FARM_BED_COUNT
	var local_offset := farm_bed_transform.basis.inverse()
	for index in BasinEconomy.FARM_BED_COUNT:
		var bed := farm_bed_at(index)
		var pose := Transform3D(Basis.IDENTITY, local_offset * Vector3(bed.x, 0.0, bed.y))
		batch.set_instance_transform(index, pose)
	var beds := MultiMeshInstance3D.new()
	beds.name = "FarmSoilBeds"
	beds.multimesh = batch
	beds.transform = farm_bed_transform
	beds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	site.add_child(beds)


func show_crop_beds(id: String, bed_count: int) -> void:
	if not props.has(id):
		return
	var site: Node3D = props[id][1]
	if not site.has_meta("cropped_beds"):
		return
	var batch: MultiMesh = site.get_meta("cropped_beds")
	var count := floori(bed_count * batch.instance_count / float(BasinEconomy.FARM_BED_COUNT))
	if batch.visible_instance_count != count:
		batch.visible_instance_count = count


func crop_rows(site: Node3D, corn: bool, growth: int) -> void:
	var stage := mini(4, 1 + floori(growth / 15.0))
	var ripe := growth >= 60
	var kind := "Corn" if corn else "Wheat"
	var template := crop_template(site, kind, stage, ripe)
	if template.is_empty():
		return

	var stems := Vector2i(3, 5) if corn else Vector2i(5, 8)
	var height_steps := [.34, .56, .91, 1.37] if corn else [.16, .31, .51, .72]
	var height := float(height_steps[stage - 1]) * (1.08 if ripe else 1.0) * CROP_DISPLAY_SCALE
	var scale_per_stem := height / float(template.height)
	# Leave enough width for the ears to read as a golden crop canopy.
	var foliage_width := 1.45 if corn else (2.1 if stage < 3 else 2.75)
	var model: ArrayMesh = template.mesh
	var transform: Transform3D = template.transform
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = model
	batch.instance_count = FARM_BEDS.x * FARM_BEDS.y * stems.x * stems.y
	var index := 0
	for slot in BasinEconomy.FARM_BED_COUNT:
		var bed := farm_bed_at(BasinEconomy.FARM_BED_COUNT - 1 - slot if ripe else slot)
		for row in range(stems.x):
			for column in range(stems.y):
				var x := bed.x + lerpf(-.49, .49, row / float(stems.x - 1))
				var z := bed.y + lerpf(-.88, .88, column / float(stems.y - 1))
				var variation := .92 + fposmod(float(index) * .618, .16)
				var angle := float(index % 11) * .57
				var basis := Basis(Vector3.UP, angle)
				basis = basis.scaled(Vector3(foliage_width, 1.0, foliage_width) * scale_per_stem * variation)
				batch.set_instance_transform(index, Transform3D(basis, Vector3(x, .14, z)) * transform)
				index += 1
	var plants := MultiMeshInstance3D.new()
	plants.name = kind + "GrowthStage" + str(stage)
	plants.multimesh = batch
	plants.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	site.add_child(plants)
	site.set_meta("cropped_beds", batch)


var crop_block_meshes: Dictionary = {}


func add_crop_block_models(site: Node3D, kind: String, growth: int) -> bool:
	var path := FARM + "crop_blocks/%s.glb" % kind
	if not site.is_inside_tree() or not ResourceLoader.exists(path):
		return false
	var mesh: ArrayMesh = crop_block_meshes.get(kind)
	if mesh == null:
		var scene := load(path) as PackedScene
		var sample := scene.instantiate() as Node3D
		site.add_child(sample)
		mesh = merge_static_mesh_parts(sample)
		site.remove_child(sample)
		sample.queue_free()
		if mesh == null:
			return false
		for surface in mesh.get_surface_count():
			var original := mesh.surface_get_material(surface) as StandardMaterial3D
			if original == null:
				continue
			var muted := original.duplicate() as StandardMaterial3D
			muted.albedo_color *= Color(.82, .85, .83)
			muted.roughness = maxf(muted.roughness, .78)
			mesh.surface_set_material(surface, muted)
		crop_block_meshes[kind] = mesh
	var bounds := mesh.get_aabb()
	var grain := kind in ["field", "cornfield"]
	var rows_per_bed := 3 if grain else 1
	var growth_scale := lerpf(.32, 1.0, clampf(growth / 60.0, 0.0, 1.0))
	var sx := FARM_BED_SIZE.x * .83 / maxf(bounds.size.x, .01)
	var sz := FARM_BED_SIZE.y * .83 / maxf(bounds.size.z, .01)
	var orchard := kind in ["apple", "orange"]
	var uniform_width := minf(sx, sz)
	var scale_axes := Vector3(sx, uniform_width * growth_scale * (.82 if grain else 1.0), sz / rows_per_bed)
	if orchard:
		scale_axes = Vector3.ONE * minf(uniform_width, 2.25 / maxf(bounds.size.y, .01)) * growth_scale
	var offset := Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z) * scale_axes
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = BasinEconomy.FARM_BED_COUNT * rows_per_bed
	for slot in BasinEconomy.FARM_BED_COUNT:
		var bed := farm_bed_at(BasinEconomy.FARM_BED_COUNT - 1 - slot)
		for row in rows_per_bed:
			var depth := FARM_BED_SIZE.y * .86 / rows_per_bed
			var at := Vector3(bed.x, .16, bed.y + (row - (rows_per_bed - 1) * .5) * depth)
			batch.set_instance_transform(slot * rows_per_bed + row, Transform3D(Basis.from_scale(scale_axes), at - offset))
	var plants := MultiMeshInstance3D.new()
	plants.multimesh = batch
	plants.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	site.add_child(plants)
	site.set_meta("cropped_beds", batch)
	return true


func add_crop_bed_images(site: Node3D, kind: String, growth: int) -> bool:
	var legacy := kind in ["field", "cornfield"]
	var corn := kind == "cornfield"
	var complete_bed := not legacy and growth >= 60
	var material_key := kind + "_ripe" if complete_bed else kind
	if not crop_bed_materials.has(material_key):
		var path := "res://game/ui/crops/plants/%s.png" % kind
		if legacy:
			path = CROP_BED_SHEET
		elif complete_bed:
			path = "res://game/ui/crops/beds/%s.png" % kind
		var sheet := load(path) as Texture2D
		if sheet == null:
			return false
		var material := ShaderMaterial.new()
		material.shader = CROP_BED_SHADER if legacy or complete_bed else preload("res://game/materials/crop_bed_sprite.gdshader")
		if legacy or complete_bed:
			material.set_shader_parameter("bed_sheet", sheet)
			material.set_shader_parameter("sheet_row", float(corn))
			material.set_shader_parameter("standalone_bed", complete_bed)
			if complete_bed:
				material.set_shader_parameter("frame_pixels", Vector4(56, 8, 430, 462))
		else:
			material.set_shader_parameter("crop_sprite", sheet)
		material.set_shader_parameter("night_amount", maxf(shown_night, 0.0))
		if corn:
			material.set_shader_parameter("bed_center_pixels", Vector2(279, 273))
		crop_bed_materials[material_key] = material

	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_custom_data = true
	var card := QuadMesh.new()
	card.size = Vector2.ONE
	batch.mesh = card
	var seedlings := not legacy and not complete_bed
	var plants_per_bed := 6 if seedlings else 1
	batch.instance_count = BasinEconomy.FARM_BED_COUNT * plants_per_bed
	var growth_scale: float = [.34, .53, .72, .89, 1.0][mini(4, floori(growth / 15.0))]
	# Draw the last bed first so reducing the instance count uncovers harvested soil in work order.
	for slot in BasinEconomy.FARM_BED_COUNT:
		var bed := farm_bed_at(BasinEconomy.FARM_BED_COUNT - 1 - slot)
		for plant in plants_per_bed:
			var index := slot * plants_per_bed + plant
			var size := Vector3(FARM_BED_SIZE.x, 1, FARM_BED_SIZE.y)
			var base := Vector3(bed.x, .16, bed.y)
			var variation := fposmod(float(index) * .618, 1.0)
			if seedlings:
				base.x += -.43 if plant % 2 == 0 else .43
				base.z += (floori(plant / 2.0) - 1) * .70
				base.x += (variation - .5) * .10
				size = Vector3(.86, .87, 1.0) * growth_scale * lerpf(.90, 1.07, variation)
			batch.set_instance_transform(index, Transform3D(Basis.from_scale(size * CROP_DISPLAY_SCALE), base))
			batch.set_instance_custom_data(index, Color(.82 + variation * .18, growth_scale, 0, 1))
	var plants := MultiMeshInstance3D.new()
	plants.name = "CropBedImages"
	plants.multimesh = batch
	plants.custom_aabb = AABB(Vector3(-3.65, -.10, -3.65), Vector3(7.3, 2.8, 7.3))
	plants.material_override = crop_bed_materials[material_key]
	plants.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	site.add_child(plants)
	site.set_meta("cropped_beds", batch)
	return true


func crop_template(site: Node3D, kind: String, stage: int, ripe: bool) -> Dictionary:
	var key := "%s_%d_%s" % [kind, stage, ripe]
	if crop_templates.has(key):
		return crop_templates[key]
	var source := building_asset(site, STAGED_CROPS + "%s_%d.glb" % [kind, stage], Vector3.ZERO, 1.0)
	if source == null:
		return {}
	source.scale = Vector3.ONE
	var bounds := model_bounds(source)
	var inverse := source.global_transform.affine_inverse()
	var template := {}
	for child in source.find_children("*", "MeshInstance3D", true, false):
		var part := child as MeshInstance3D
		if not part.mesh is ArrayMesh:
			continue
		var mesh := part.mesh.duplicate() as ArrayMesh
		for i in range(mesh.get_surface_count()):
			var original := mesh.surface_get_material(i) as StandardMaterial3D
			if original == null:
				continue
			var tint := original.duplicate() as StandardMaterial3D
			tint.metallic = 0
			tint.metallic_specular = .10
			tint.roughness = .96
			tint.cull_mode = BaseMaterial3D.CULL_DISABLED
			if kind == "Wheat" and stage == 4:
				tint.albedo_color = Color("#e1af55") if ripe else Color("#b89445")
			elif kind == "Corn":
				match original.resource_name:
					"Green":
						tint.albedo_color = Color("#73a54e")
					"DarkGreen2":
						tint.albedo_color = Color("#49733e")
					"Yellow":
						tint.albedo_color = Color("#ffd25a") if ripe else Color("#c7a849")
			mesh.surface_set_material(i, tint)
		template = {"mesh": mesh, "height": maxf(.01, bounds.size.y), "transform": inverse * part.global_transform}
		break
	site.remove_child(source)
	source.queue_free()
	if not template.is_empty():
		crop_templates[key] = template
	return template


func patrol(site: Node3D, path: String, start: Vector3, finish: Vector3, scale_value: float, seconds: float) -> StreetMotion:
	var person := make_walker(site, path, start, scale_value)
	if person == null:
		return null
	var heading := atan2((finish-start).x, (finish-start).z)
	person.rotation.y = heading
	var cycle := person.create_tween().set_loops()
	cycle.tween_property(person, "position", finish, seconds)
	cycle.tween_property(person, "rotation:y", heading + PI, .2)
	cycle.tween_property(person, "position", start, seconds)
	cycle.tween_property(person, "rotation:y", heading, .2)
	return person


func make_walker(site: Node3D, path: String, start: Vector3, scale_value: float) -> StreetMotion:
	var person := Motion.new()
	site.add_child(person)
	person.position = start
	var character := building_asset(person, path, Vector3.ZERO, 1.0)
	if character == null:
		person.queue_free()
		return null
	character.scale = Vector3.ONE
	var character_height := model_bounds(character).size.y
	if character_height > .001:
		character.scale = Vector3.ONE * (scale_value * 1.32 / character_height)
	person.set_walker(character)
	return person


func register_power_wire(span: Node3D, points: PackedVector3Array, battery_id := "", tapped_site := "", buried := false) -> Dictionary:
	if live_wire_material == null:
		live_wire_material = ShaderMaterial.new()
		live_wire_material.shader = LIVE_WIRE_SHADER
	var drawn_points := power_diagram_path(points) if buried else points
	var flow_material: ShaderMaterial
	if not battery_id.is_empty():
		flow_material = live_wire_material.duplicate() as ShaderMaterial
		flow_material.set_shader_parameter("flow_sign", 0.0)
	var sparks := make_wire_sparks(span, drawn_points, flow_material if flow_material != null else live_wire_material)
	var wire := {
		"sparks": sparks, "edges": [], "live": false,
		"battery_id": battery_id, "flow_sign": 0, "flow_material": flow_material,
		"tapped_site": tapped_site, "points": points, "drawn_points": drawn_points, "node": span, "buried": buried,
	}
	power_wire_groups.append(wire)
	return wire


func make_wire_sparks(span: Node3D, points: PackedVector3Array, material: ShaderMaterial) -> MeshInstance3D:
	if points.size() < 2 or span.get_child_count() == 0:
		return null
	var vertices := PackedVector3Array()
	var tangents := PackedVector3Array()
	var travel := PackedVector2Array()
	var distance := points[0].dot(Vector3(.53, .15, .38))
	for index in points.size():
		var point := points[index]
		var before := points[maxi(0, index - 1)]
		var after := points[mini(points.size() - 1, index + 1)]
		distance += point.distance_to(before)
		var tangent := (after - before).normalized()
		for side in [0.0, 1.0]:
			vertices.append(span.to_local(point))
			tangents.append(tangent)
			travel.append(Vector2(distance, side))

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = tangents
	arrays[Mesh.ARRAY_TEX_UV] = travel
	var ribbon := ArrayMesh.new()
	ribbon.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP, arrays)
	var sparks := MeshInstance3D.new()
	sparks.name = "ElectricSparks"
	sparks.mesh = ribbon
	sparks.material_override = material
	sparks.extra_cull_margin = .38
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sparks.hide()
	span.add_child(sparks)
	return sparks


func set_network_effects(data: BasinEconomy, enabled: bool, show_electricity := false) -> void:
	if network_effects_enabled == enabled and electrical_view == show_electricity:
		return
	network_effects_enabled = enabled
	electrical_view = show_electricity
	buried_power.visible = enabled and show_electricity
	oil_pipe_network.visible = enabled
	irrigation_view.show_flow = enabled
	irrigation_view.refresh_flow(data)
	refresh_wire_glow(data)


func refresh_wire_glow(data: BasinEconomy) -> void:
	for wire: Dictionary in power_wire_groups:
		var lit := false
		var flow_sign := 0
		var material: ShaderMaterial = wire.flow_material
		if electrical_view:
			if material != null:
				flow_sign = signi(data.battery_flow_kw(wire.battery_id))
				lit = flow_sign != 0
			if not lit and wire.tapped_site != "":
				lit = data.power_drop_live(wire.tapped_site)
			if not lit:
				for edge: Array in wire.edges:
					if data.power_wire_live(edge[0], edge[1]):
						lit = true
						break
		if material != null and flow_sign != wire.flow_sign:
			material.set_shader_parameter("flow_sign", float(flow_sign))
			wire.flow_sign = flow_sign
		wire.live = lit
		var sparks: MeshInstance3D = wire.sparks
		if sparks != null:
			sparks.visible = lit and (material == null or flow_sign != 0)


func redraw_links(data: BasinEconomy) -> void:
	drawn_network_city = data
	drawn_network_revision = network_revision(data)
	power_wire_groups.clear()
	power_service_states.clear()
	for network: Node3D in [links, buried_power]:
		for old in network.get_children():
			network.remove_child(old)
			old.queue_free()
	var layout := data.power_layout()
	var routes: Dictionary = layout.routes
	var poles := {}
	var settled_poles: Array[Vector3] = []
	var spans := {}
	var drops := {}
	for wire_key: String in routes:
		var edge: Array = data.grid[wire_key]
		var route := power_route_points(data, routes[wire_key])
		for point in route:
			if not poles.has(point):
				poles[point] = true
				if network_initialized and not installed_poles.has(point):
					add_pole(point, links, true)
				else:
					settled_poles.append(point)
		for i in range(1, route.size()):
			var a := route[i - 1]
			var b := route[i]
			var ends: Array[String] = [str(a), str(b)]
			ends.sort()
			var key := "|".join(ends)
			if not spans.has(key):
				var span := Node3D.new()
				links.add_child(span)
				spans[key] = register_power_wire(span, add_span(a, b, span, WIRE_COLOR))
				if network_initialized and (not installed_poles.has(a) or not installed_poles.has(b)):
					span.hide()
					span.create_tween().tween_callback(span.show).set_delay(.75)
			spans[key].edges.append(edge)
		for id: String in edge:
			var pole := route[0] if id == edge[0] else route[-1]
			var service := [id, pole]
			if drops.has(service):
				drops[service].edges.append(edge)
				continue
			drops[service] = draw_power_drop(data, id, pole)
			drops[service].edges.append(edge)
	for id: String in data.power_taps:
		if not layout.taps.has(id):
			continue
		var pole := data.road_pole_position(layout.taps[id])
		var service := [id, pole]
		if not drops.has(service):
			draw_power_drop(data, id, pole, true)
		else:
			drops[service].tapped_site = id
	batch_settled_poles(settled_poles)
	batch_settled_power_spans(spans)
	installed_poles = poles
	power_pole_points.clear()
	for point: Vector3 in poles:
		power_pole_points["pole:" + str(point)] = point
	network_initialized = true
	refresh_wire_glow(data)

	for network: Node3D in [oil_pipe_network, refinery_feed_pipes]:
		for old in network.get_children():
			network.remove_child(old)
			old.queue_free()
	var pipe_segments := {}
	for edge: Array in data.pipes.values():
		if edge[0] == data.extraction.oil_site:
			continue
		if data.plots[edge[0]].kind == "tank" and data.plots[edge[1]].kind == "refinery":
			if draw_refinery_feed(data, edge[0], edge[1]):
				continue
		var route := corridor_route(edge[0], edge[1], .40)
		for i in range(1, route.size()):
			var a := route[i - 1] + Vector3(0, .18, 0)
			var b := route[i] + Vector3(0, .18, 0)
			var ends: Array[String] = [str(a), str(b)]
			ends.sort()
			var key := "|".join(ends)
			if not pipe_segments.has(key):
				pipe_segments[key] = true
				place_linear(oil_pipe_network, PIPE, a, b, .15, PIPE_COLOR)
		for id: String in edge:
			var socket := center(id) + Vector3(1.48, .18, 1.12)
			if data.plots[id].kind in ["tank", "refinery"]:
				var port := petroleum_anchor(id, "CrudePipe")
				if port.is_finite():
					socket = port
			elif data.plots[id].kind == "workshop":
				socket = building_position(data, id) + Vector3(1.80, .18, .95).rotated(Vector3.UP, building_facing(data, id))
			var branch := Vector3(route[0].x if id == edge[0] else route[-1].x, socket.y, socket.z)
			place_linear(oil_pipe_network, PIPE, socket, branch, .15, PIPE_COLOR)


func draw_refinery_feed(data: BasinEconomy, tank: String, refinery: String) -> bool:
	var shortest := 8.0
	var feed := PackedVector3Array()
	for from_socket: String in ["CrudePipe", "CrudeWest"]:
		var a := petroleum_anchor(tank, from_socket)
		if not a.is_finite():
			continue
		var tank_side := Vector3.RIGHT.rotated(Vector3.UP, building_facing(data, tank)) * (1.0 if from_socket == "CrudePipe" else -1.0)
		for to_socket: String in ["CrudePipe", "CrudeWest"]:
			var b := petroleum_anchor(refinery, to_socket)
			if not b.is_finite() or a.distance_to(b) >= shortest:
				continue
			var refinery_side := Vector3.RIGHT.rotated(Vector3.UP, building_facing(data, refinery)) * (1.0 if to_socket == "CrudePipe" else -1.0)
			var heading := (b - a).normalized()
			if heading.dot(tank_side) < .52 or heading.dot(refinery_side) > -.52:
				continue
			if not refinery_feed_clear(data, tank, refinery, a, b):
				continue
			shortest = a.distance_to(b)
			feed = PackedVector3Array([a, b])
	if feed.is_empty():
		return false
	place_linear(refinery_feed_pipes, PIPE, feed[0], feed[1], .22)
	return true


func refinery_feed_clear(data: BasinEconomy, tank: String, refinery: String, a: Vector3, b: Vector3) -> bool:
	var samples := maxi(2, ceili(a.distance_to(b) / .40))
	for step in range(1, samples):
		var at := a.lerp(b, float(step) / samples)
		if absf(at.z - RIVER_Z) < 4.0 or road_at(data, placement_cell(placement_ground(at))):
			return false
		if data.legacy_starter_road and at.x >= -16.0 and at.x <= 8.15 and absf(at.z) < ROAD_HALF_WIDTH + CURB_WIDTH:
			return false
		var occupied: String = visual_index.get(placement_cell(placement_ground(at)), "")
		if not occupied.is_empty() and occupied not in [tank, refinery] and data.plots[occupied].kind != "":
			return false
	return true


func power_service_state(data: BasinEconomy, id: String) -> Array:
	var plot: Dictionary = data.plots[id]
	var dimensions := farm_size(data, id) if plot.kind in BasinEconomy.CROP_KINDS else Vector2.ZERO
	return [plot.kind, int(plot.get("level", 0)), data.active(id), building_position(data, id), building_facing(data, id), dimensions]


func underground_power_path(data: BasinEconomy, id: String, pole: Vector3) -> PackedVector3Array:
	var plot: Dictionary = data.plots[id]
	var at := building_position(data, id)
	var facing := building_facing(data, id)
	var bounds := placement_model_bounds(plot.kind, int(plot.get("level", 0)), at, int(plot.get("model_variant", -1)))
	var placement := Transform3D(Basis(Vector3.UP, facing), at)
	var local_pole := placement.affine_inverse() * pole
	var center := bounds.get_center()
	var toward := local_pole - center
	var half := bounds.size * .5
	var direction := Vector3.RIGHT if absf(toward.x) * half.z > absf(toward.z) * half.x else Vector3.BACK
	if direction.dot(toward) < 0.0:
		direction = -direction
	var entry := placement * (center + direction * (half.dot(direction.abs()) + .05))
	entry.y = POWER_SERVICE_DEPTH
	var base := Vector3(pole.x, POWER_SERVICE_DEPTH, pole.z)
	var elbow := Vector3(entry.x, POWER_SERVICE_DEPTH, pole.z)
	if absf(entry.x - pole.x) > absf(entry.z - pole.z):
		elbow = Vector3(pole.x, POWER_SERVICE_DEPTH, entry.z)
	return PackedVector3Array([pole, base, elbow, entry])


func power_diagram_path(points: PackedVector3Array) -> PackedVector3Array:
	# The network view paints the cable route on the ground, under the buildings.
	var diagram := PackedVector3Array()
	for point: Vector3 in points:
		point.y = POWER_DIAGRAM_HEIGHT
		if diagram.is_empty() or not diagram[-1].is_equal_approx(point):
			diagram.append(point)
	return diagram


func power_pin(pole: Vector3) -> Vector3:
	return pole + Vector3.UP * (POLE_HEIGHT - .14)


func draw_power_drop(data: BasinEconomy, id: String, pole: Vector3, tapped := false) -> Dictionary:
	var branch := Node3D.new()
	branch.name = "BuriedService_" + id
	buried_power.add_child(branch)
	var points := underground_power_path(data, id, pole)
	power_service_states[id] = power_service_state(data, id)
	place_cable(branch, power_diagram_path(points), .075, POWER_SERVICE_COLOR, true)
	var battery_id := id if data.plots[id].kind == "battery" else ""
	if battery_id == "" and data.plots[id].kind in BasinEconomy.POWER_SOURCE_KINDS:
		points.reverse()
	return register_power_wire(branch, points, battery_id, id if tapped else "", true)


func pick_power_pole(screen: Vector2) -> String:
	var picked := ""
	var best_distance := 10.0
	for endpoint: String in power_pole_points:
		var pole: Vector3 = power_pole_points[endpoint]
		var foot := camera.unproject_position(pole)
		var top := camera.unproject_position(power_pin(pole))
		var nearest := Geometry2D.get_closest_point_to_segment(screen, foot, top)
		var distance := screen.distance_to(nearest)
		if distance < best_distance:
			picked = endpoint
			best_distance = distance
	return picked


func pick_power_wire(screen: Vector2) -> Dictionary:
	var picked := {}
	var best_distance := 11.0
	for wire: Dictionary in power_wire_groups:
		if wire.sparks == null or not wire.node.is_visible_in_tree():
			continue
		var points: PackedVector3Array = wire.drawn_points
		for index in range(1, points.size()):
			var a := camera.unproject_position(points[index - 1])
			var b := camera.unproject_position(points[index])
			var nearest := Geometry2D.get_closest_point_to_segment(screen, a, b)
			var distance := screen.distance_to(nearest)
			if distance < best_distance:
				picked = wire
				best_distance = distance
	return picked


func show_power_cut(wire: Dictionary) -> void:
	clear_power_preview()
	if wire.is_empty():
		return
	power_preview = Node3D.new()
	add_child(power_preview)
	var points: PackedVector3Array = wire.drawn_points
	place_cable(power_preview, points, .097, Color("#ff842f"), wire.buried)
	if wire.buried:
		return
	var highlight := StandardMaterial3D.new()
	highlight.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	highlight.albedo_color = Color("#ff842f")
	for segment in power_preview.get_children():
		segment.material_override = highlight


func power_route_points(data: BasinEconomy, path: Array) -> Array[Vector3]:
	var points: Array[Vector3] = []
	for cell: Vector2i in path:
		points.append(data.road_pole_position(cell))
	return points


func clear_power_preview() -> void:
	if power_preview != null:
		remove_child(power_preview)
		power_preview.queue_free()
		power_preview = null


func show_power_preview(data: BasinEconomy, source: String, target: String) -> void:
	clear_power_preview()
	if source == "":
		return
	power_preview = Node3D.new()
	add_child(power_preview)
	if source.begins_with("pole:") or target.begins_with("pole:"):
		var pole_endpoint := source if source.begins_with("pole:") else target
		var id := target if pole_endpoint == source else source
		if power_pole_points.has(pole_endpoint) and data.has_road_access(id):
			var pole: Vector3 = power_pole_points[pole_endpoint]
			preview_service_drop(data, id, pole)
		return
	var route := power_route_points(data, data.power_route(source, target if target != "" else source))
	if route.is_empty():
		return
	for point in route:
		if not installed_poles.has(point):
			var pole := add_pole(point, power_preview)
			if pole != null:
				tune_materials(pole, Color("#ffcf67"))
	for i in range(1, route.size()):
		add_span(route[i - 1], route[i], power_preview, AMBER)
	preview_service_drop(data, source, route[0])
	if target not in ["", source]:
		preview_service_drop(data, target, route[-1])


func preview_service_drop(data: BasinEconomy, id: String, pole: Vector3) -> void:
	var points := power_diagram_path(underground_power_path(data, id, pole))
	place_cable(power_preview, points, .093, AMBER, true)


func corridor_route(from: String, to: String, offset: float) -> Array[Vector3]:
	var a := center(from)
	var b := center(to)
	var from_cell := visual_cell(from)
	var to_cell := visual_cell(to)
	var z_from := from_cell.y
	var z_to := to_cell.y
	var x_from := from_cell.x
	var x_to := to_cell.x
	var points: Array[Vector3] = [service_pole(a, offset)]
	var row_direction := 1 if z_to >= z_from else -1
	var row_edge := power_verge(a.z + row_direction * 3.5, offset)
	points.append(Vector3(points[0].x, .10, row_edge))
	if x_from != x_to:
		var column_direction := 1 if x_to > x_from else -1
		for column in range(x_from + column_direction, x_to + column_direction, column_direction):
			points.append(Vector3(corridor_x((column - 1) * 7.0, offset), .10, row_edge))
	for row in range(z_from + row_direction, z_to, row_direction):
		if row == 4:
			continue
		var row_center := (row - 1.5) * 7.0
		points.append(Vector3(corridor_x(b.x, offset), .10, row_center))
		points.append(Vector3(corridor_x(b.x, offset), .10, power_verge(row_center + row_direction * 3.5, offset)))
	points.append(service_pole(b, offset))
	return points


func power_verge(z: float, offset: float) -> float:
	if z in CROSS_STREETS:
		return z + 1.30 + offset
	if is_equal_approx(z, 21.0):
		return 21.25 + offset
	return z + offset


func corridor_x(parcel_x: float, offset: float) -> float:
	return parcel_x + 4.76 + offset if parcel_x + 3.5 in AVENUES else parcel_x + 3.47 - offset


func service_pole(at: Vector3, offset: float) -> Vector3:
	return Vector3(corridor_x(at.x, offset), .10, at.z)


func batch_settled_poles(points: Array[Vector3]) -> void:
	if points.is_empty():
		return
	var prototype := Node3D.new()
	links.add_child(prototype)
	add_pole(Vector3.ZERO, prototype)
	var base := building_asset(prototype, LAND, Vector3.DOWN * .08, .46)
	costume_land(base, Color("#8b8170"))
	var mesh := merge_static_mesh_parts(prototype)
	prototype.free()
	if mesh == null:
		return
	var regions := {}
	for point in points:
		regions.get_or_add(landscape_chunk(point), []).append(point)
	for region: Array in regions.values():
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = mesh
		batch.instance_count = region.size()
		for i in region.size():
			batch.set_instance_transform(i, Transform3D(Basis.IDENTITY, region[i]))
		var poles := MultiMeshInstance3D.new()
		poles.name = "StreetPowerPoles"
		poles.multimesh = batch
		links.add_child(poles)


func add_pole(point: Vector3, parent: Node3D, animate := false) -> Node3D:
	var pole := building_asset(parent, INFRA + "PowerPole.glb", point, .43)
	if pole == null:
		return null
	pole.scale = Vector3.ONE
	var height := model_bounds(pole).size.y
	if height <= .001:
		return pole
	pole.scale = Vector3.ONE * (POLE_HEIGHT / height)
	if parent == links:
		var footing := building_asset(parent, LAND, point - Vector3.UP * .08, .46)
		costume_land(footing, Color("#8b8170"))
	if animate:
		var final_scale := pole.scale
		pole.scale.y *= .025
		var install := pole.create_tween()
		install.tween_interval(.18)
		install.tween_property(pole, "scale:y", final_scale.y, .52).set_trans(Tween.TRANS_CUBIC)
	return pole


func batch_settled_power_spans(spans: Dictionary) -> void:
	var groups := {}
	for wire: Dictionary in spans.values():
		var span: Node3D = wire.node
		if not span.visible:
			continue
		for child: Node in span.get_children():
			if not child is MultiMeshInstance3D:
				continue
			var cable := child as MultiMeshInstance3D
			var mesh := cable.multimesh
			for i in mesh.instance_count:
				var transform := span.transform * cable.transform * mesh.get_instance_transform(i)
				var sector := Vector2i(floori(transform.origin.x / 56.0), floori(transform.origin.z / 56.0))
				var key := [sector, mesh.mesh, cable.material_override]
				groups.get_or_add(key, []).append(transform)
			span.remove_child(cable)
			cable.queue_free()
	for key: Array in groups:
		var transforms: Array = groups[key]
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = key[1]
		batch.instance_count = transforms.size()
		for i in transforms.size():
			batch.set_instance_transform(i, transforms[i])
		var instance := MultiMeshInstance3D.new()
		instance.name = "PowerCableSector"
		instance.multimesh = batch
		instance.material_override = key[2]
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		links.add_child(instance)


func add_span(a: Vector3, b: Vector3, parent: Node3D, color: Color) -> PackedVector3Array:
	var points := catenary_points(power_pin(a), power_pin(b), minf(.32, a.distance_to(b) * .043))
	place_cable(parent, points, .031, color)
	return points


func catenary_points(a: Vector3, b: Vector3, sag: float) -> PackedVector3Array:
	var points := PackedVector3Array([a])
	var segments := clampi(ceili(sqrt(sag / .024)), 2, 6)
	for step in range(1, segments + 1):
		var t := float(step) / segments
		points.append(a.lerp(b, t) - Vector3.UP * (sag * 4.0 * t * (1.0 - t)))
	return points


func place_cable(parent: Node3D, points: PackedVector3Array, width: float, color: Color, buried := false) -> void:
	if wire_meshes.is_empty():
		prepare_wire_meshes()
	if wire_meshes.is_empty():
		return
	var key := [color, buried]
	if not wire_materials.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = .85
		if buried:
			material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		wire_materials[key] = material
	var transforms: Array[Transform3D] = []
	for index in range(1, points.size()):
		var last := points[index - 1]
		var point := points[index]
		var axis := point - last
		if axis.length_squared() >= .0004:
			var up := Vector3.BACK if absf(axis.normalized().y) > .98 else Vector3.UP
			var basis := Basis.looking_at(axis, up)
			basis = basis.scaled_local(Vector3(width, width, axis.length() + .014) / wire_dimensions)
			transforms.append(Transform3D(basis, last.lerp(point, .5)))
	if transforms.is_empty():
		return
	for entry: Dictionary in wire_meshes:
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = entry.mesh
		batch.instance_count = transforms.size()
		for index in transforms.size():
			batch.set_instance_transform(index, transforms[index] * (entry.local as Transform3D))
		var wire := MultiMeshInstance3D.new()
		wire.multimesh = batch
		wire.material_override = wire_materials[key]
		wire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(wire)


func prepare_wire_meshes() -> void:
	var source := building_asset(self, POWER_CABLE, Vector3.ZERO, 1.0)
	if source == null:
		return
	source.scale = Vector3.ONE
	var bounds := model_bounds(source)
	var content := source.get_child(0) as Node3D
	content.position.y -= bounds.size.y * .5
	if bounds.size.x > bounds.size.z:
		content.rotate_y(PI * .5)
		bounds.size = Vector3(bounds.size.z, bounds.size.y, bounds.size.x)
	wire_dimensions = bounds.size.max(Vector3.ONE * .001)
	var inverse := source.global_transform.affine_inverse()
	for child in source.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		if mesh.mesh != null:
			wire_meshes.append({"mesh": mesh.mesh, "local": inverse * mesh.global_transform})
	source.hide()
	source.queue_free()


func show_irrigation_preview(source: String, target: String, data: BasinEconomy, junction: Dictionary = {}) -> void:
	irrigation_view.show_route(source, target, data, junction)


func clear_irrigation_preview() -> void:
	irrigation_view.clear_preview()
