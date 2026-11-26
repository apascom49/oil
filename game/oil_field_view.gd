extends Control

const Field = preload("res://game/extraction_state.gd")
const ART := "res://game/ui/extraction/"
const SURVEY_SHADER = preload("res://game/ui/extraction/oil_survey.gdshader")
const GEOLOGY_SHADER = preload("res://game/ui/extraction/oil_geology.gdshader")
const TANK_FILL_SHADER = preload("res://game/ui/extraction/oil_tank_fill.gdshader")
const TANKER_WHEEL_SHADER = preload("res://game/ui/extraction/oil_tanker_wheels.gdshader")
const INVALID := Vector2(-1, -1)
const MASK_SIZE := Vector2i(224, 768)
const MASK_COLUMNS := 3
const MASK_BANDS := 2
const PUMP_FRAME := Vector2(240, 216)
const PUMP_EXTENT := Vector2(110, 99)
const WELLHEAD_EXTENT := Vector2(52, 47)
const TANKER_EXTENT := Vector2(106, 40.8)
const SCANNER_FRAME := Vector2(128, 144)
const GOLD := Color("#f6c476")
const PALE := Color("#f0e0c2")
const VALID := Color("#98ebd5")
const BLOCKED := Color("#f48772")

signal action_requested(command: String, point: Vector2, source: int, origin: Vector2)
signal quote_changed(caption: String)

var state: BasinExtraction
var ready_to_work := false
var tool := "scan"
var cash := 0
var quote := ""
var font: Font
var plaque: StyleBoxFlat
var textures: Dictionary = {}
var landscape := ColorRect.new()
var veil := ColorRect.new()
var deposits := Node2D.new()
var tank := TextureRect.new()
var tanker := TextureRect.new()
var visible_crude := 0.0
var tanker_x := Field.OIL_TANKER_DEPOT_X
var tanker_wheel_angle := 0.0
var tanker_facing := 1
var tanker_leg := ""
var tanker_departure := 0.0
var tanker_destination := 0.0
var tanker_leg_started := 0.0
var tanker_leg_seconds := 0.0
var mask := Image.create_empty(MASK_SIZE.x * MASK_COLUMNS, MASK_SIZE.y * MASK_BANDS, false, Image.FORMAT_L8)
var mask_texture: ImageTexture
var survey_masks: Dictionary[Vector2i, Image] = {}
var first_mask_tile := Vector2i.ZERO
var visible_scans := 0
var scan_at := -3.0
var last_scan := INVALID
var pending_scan := false
var pumps: Dictionary = {}
var drilling: Dictionary = {}
var motion_time := 0.0
var frame_budget := 0.0
var pointer := INVALID
var pressed_at := INVALID
var held := false
var moved := false
var origin := INVALID
var source := -1
var touch_id := -1
var touches: Dictionary = {}
var camera_offset := Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	landscape.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var geology := ShaderMaterial.new()
	geology.shader = GEOLOGY_SHADER
	landscape.material = geology
	landscape.show_behind_parent = true
	add_child(landscape)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.show_behind_parent = true
	add_child(veil)
	deposits.show_behind_parent = true
	deposits.draw.connect(draw_deposits)
	add_child(deposits)
	tank.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tank.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tank.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var tank_surface := ShaderMaterial.new()
	tank_surface.shader = TANK_FILL_SHADER
	tank.material = tank_surface
	tank.hide()
	add_child(tank)
	tanker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tanker.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tanker.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var wheels := ShaderMaterial.new()
	wheels.shader = TANKER_WHEEL_SHADER
	tanker.material = wheels
	tanker.hide()
	add_child(tanker)
	mask_texture = ImageTexture.create_from_image(mask)
	for layer: CanvasItem in [veil, deposits]:
		var material_override := ShaderMaterial.new()
		material_override.shader = SURVEY_SHADER
		material_override.set_shader_parameter("survey", mask_texture)
		material_override.set_shader_parameter("mask_deposits", layer == deposits)
		layer.material = material_override
	plaque = StyleBoxFlat.new()
	plaque.bg_color = Color("#202c2eeb")
	plaque.border_color = Color("#ac946c")
	plaque.set_border_width_all(1)
	plaque.set_corner_radius_all(9)
	resized.connect(reframe)
	visibility_changed.connect(func():
		if not is_visible_in_tree():
			tanker_leg = ""
	)
	mouse_exited.connect(func():
		if not held:
			pointer = INVALID
			update_quote()
			queue_redraw()
	)


func assign(resource: BasinExtraction, running: bool, active_tool: String, balance: int) -> void:
	if textures.is_empty():
		var geology := landscape.material as ShaderMaterial
		geology.set_shader_parameter("overview", load(ART + "oil_landscape.jpg"))
		for strata in ["sandstone", "shale", "slate", "bedrock"]:
			geology.set_shader_parameter(strata, load(ART + strata + ".jpg"))
		for equipment: String in ["pump", "wellhead", "scanner", "storage", "tanker"]:
			textures[equipment] = load(ART + "oil_side_" + equipment + ".png")
		textures.rock = load(ART + "slate.jpg")
		tank.texture = textures.storage
		tanker.texture = textures.tanker
		reframe()
	if state != resource:
		reset_pointer()
		visible_scans = 0
		survey_masks.clear()
		camera_offset = Vector2.ZERO
		refresh_mask_texture()
		reframe()
		last_scan = INVALID
		pending_scan = false
		drilling.clear()
		tanker_x = float(resource.oil_tanker.x)
		tanker_wheel_angle = 0.0
		tanker_leg = ""
		visible_crude = float(resource.crude)
		update_tank_fill()
	if tool != active_tool or (ready_to_work and not running):
		reset_pointer()
	state = resource
	tool = active_tool
	ready_to_work = running
	cash = balance
	sync_tanker_leg()
	position_tank()
	position_tanker()
	if not pending_scan:
		update_survey()
	pumps.clear()
	if running:
		for key: String in state.oil_pumping:
			var intake := state.oil_intake(int(key))
			if intake >= 0 and int(state.oil_well_stock.get(key, 0)) < Field.WELL_CRUDE_CAPACITY:
				pumps[int(key)] = intake
	deposits.queue_redraw()
	update_quote()
	queue_redraw()


func reframe() -> void:
	camera_offset = bounded_offset(camera_offset)
	landscape.size = size
	var geology := landscape.material as ShaderMaterial
	geology.set_shader_parameter("viewport_size", size.max(Vector2.ONE))
	geology.set_shader_parameter("camera_offset", camera_offset)
	geology.set_shader_parameter("surface_y", surface_height())
	geology.set_shader_parameter("depth_step", field_rect().size.y)
	var field := field_rect()
	veil.position = Vector2(0, maxf(0.0, ground_y()))
	veil.size = Vector2(size.x, maxf(1.0, size.y - veil.position.y))
	var tile := survey_tile(to_field(Vector2.ZERO))
	if tile != first_mask_tile:
		first_mask_tile = tile
		refresh_mask_texture()
	var mask_origin := to_screen(Vector2(first_mask_tile.x, first_mask_tile.y * Field.OIL_BAND_DEPTH))
	var mask_span := field.size * Vector2(MASK_COLUMNS, MASK_BANDS * Field.OIL_BAND_DEPTH)
	(veil.material as ShaderMaterial).set_shader_parameter("field_origin", mask_origin - veil.position)
	(veil.material as ShaderMaterial).set_shader_parameter("field_size", mask_span)
	(deposits.material as ShaderMaterial).set_shader_parameter("field_origin", mask_origin)
	(deposits.material as ShaderMaterial).set_shader_parameter("field_size", mask_span)
	position_tank()
	position_tanker()
	deposits.queue_redraw()
	queue_redraw()


func surface_height() -> float:
	return size.y * .395


func ground_y() -> float:
	return surface_height() - camera_offset.y


func storage_margin() -> float:
	return clampf(size.x * .153, 89.0, 140.0)


func field_rect() -> Rect2:
	var span := (size - Vector2(57 + storage_margin(), surface_height() + 77.0)).max(Vector2(120, 108))
	return Rect2(Vector2(51, surface_height()) - camera_offset, span)


func in_field(point: Vector2) -> bool:
	return state.in_oil_field(point)


func to_field(local: Vector2) -> Vector2:
	var rect := field_rect()
	return (local - rect.position) / rect.size


func to_screen(point: Vector2) -> Vector2:
	var rect := field_rect()
	return rect.position + rect.size * point


func update_survey() -> void:
	if visible_scans == state.oil_surveys.size():
		return
	if visible_scans > state.oil_surveys.size():
		visible_scans = 0
		survey_masks.clear()
	for index in range(visible_scans, state.oil_surveys.size()):
		var spot: Array = state.oil_surveys[index]
		var point := Vector2(spot[0], spot[1])
		for tile in state.oil_covered_tiles(point):
			survey_masks.erase(tile)
	visible_scans = state.oil_surveys.size()
	refresh_mask_texture()


func paint_survey(image: Image, tile: Vector2i, point: Vector2) -> void:
	var scale := Vector2(MASK_SIZE.x, MASK_SIZE.y / Field.OIL_BAND_DEPTH)
	var center := (point - Vector2(tile.x, tile.y * Field.OIL_BAND_DEPTH)) * scale
	var radius := Field.OIL_SURVEY_RADIUS * scale
	var first := Vector2i((center - radius).floor()).max(Vector2i.ZERO)
	var last := Vector2i((center + radius).ceil()).min(MASK_SIZE - Vector2i.ONE)
	for y in range(first.y, last.y + 1):
		for x in range(first.x, last.x + 1):
			var ring := ((Vector2(x, y) + Vector2(.5, .5) - center) / radius).length()
			var strength := 1.0 - smoothstep(.68, 1.0, ring)
			if strength > image.get_pixel(x, y).r:
				image.set_pixel(x, y, Color(strength, strength, strength))


func refresh_mask_texture() -> void:
	var visible := Rect2i(first_mask_tile, Vector2i(MASK_COLUMNS, MASK_BANDS))
	for tile: Vector2i in survey_masks.keys():
		if not visible.has_point(tile):
			survey_masks.erase(tile)
	mask.fill(Color.BLACK)
	if state != null:
		for row in MASK_BANDS:
			for column in MASK_COLUMNS:
				var tile := first_mask_tile + Vector2i(column, row)
				if not state.oil_survey_tiles.has(tile):
					continue
				if not survey_masks.has(tile):
					var image := Image.create_empty(MASK_SIZE.x, MASK_SIZE.y, false, Image.FORMAT_L8)
					for spot: Vector2 in state.oil_survey_tiles[tile]:
						if not pending_scan or not spot.is_equal_approx(last_scan):
							paint_survey(image, tile, spot)
					survey_masks[tile] = image
				mask.blit_rect(survey_masks[tile], Rect2i(Vector2i.ZERO, MASK_SIZE), Vector2i(column, row) * MASK_SIZE)
	mask_texture.update(mask)


func survey_tile(point: Vector2) -> Vector2i:
	return Vector2i(floori(point.x), maxi(0, floori(point.y / Field.OIL_BAND_DEPTH)))


func bounded_offset(at: Vector2) -> Vector2:
	var bounds := state.oil_sectors if state != null else Vector2i(0, 1)
	var width := field_rect().size.x
	return Vector2(clampf(at.x, bounds.x * width, (bounds.y - 1) * width), maxf(0.0, at.y))


func scroll_by(delta: Vector2) -> void:
	var next := bounded_offset(camera_offset + delta)
	if next.distance_squared_to(camera_offset) < .001:
		return
	camera_offset = next
	reframe()


func go_to_surface() -> void:
	reset_pointer()
	scroll_by(-camera_offset)


func go_deeper() -> void:
	reset_pointer()
	scroll_by(Vector2(0, field_rect().size.y * .87))


func position_tank() -> void:
	var bounds := storage_bounds()
	tank.position = bounds.position
	tank.size = bounds.size
	tank.visible = state != null and state.leased("oil") and bounds.intersects(Rect2(Vector2.ZERO, size).grow(15.0))


func update_tank_fill() -> void:
	(tank.material as ShaderMaterial).set_shader_parameter("fill_level", visible_crude / Field.CRUDE_CAPACITY)


func tanker_bounds() -> Rect2:
	var at := to_screen(Vector2(tanker_x, 0)) + Vector2(0, 1)
	return Rect2(at - TANKER_EXTENT * Vector2(.5, .976), TANKER_EXTENT)


func position_tanker() -> void:
	var bounds := tanker_bounds()
	tanker.position = bounds.position
	tanker.size = bounds.size
	tanker.visible = state != null and state.leased("oil") and bounds.intersects(Rect2(Vector2.ZERO, size).grow(15.0))
	if state != null:
		tanker.flip_h = tanker_facing < 0
		(tanker.material as ShaderMaterial).set_shader_parameter("wheel_angle", tanker_wheel_angle)


func sync_tanker_leg() -> void:
	var truck := state.oil_tanker
	if not ready_to_work:
		tanker_leg = ""
		tanker_leg_seconds = 0.0
		return
	var phase := str(truck.phase)
	if phase == tanker_leg:
		return
	var logical_x := float(truck.x)
	if tanker_leg == "" or absf(logical_x - tanker_x) > Field.OIL_TANKER_SPEED * 1.5:
		tanker_x = logical_x
	tanker_leg = phase
	tanker_departure = tanker_x
	tanker_destination = logical_x
	tanker_leg_started = motion_time
	tanker_facing = int(truck.facing)
	tanker_leg_seconds = .12
	if phase in ["to_well", "to_storage"]:
		tanker_destination = state.oil_pickup_x(int(truck.well)) if phase == "to_well" else Field.OIL_TANKER_DEPOT_X
		tanker_leg_seconds = maxf(1.0, ceilf(absf(tanker_destination - logical_x) / Field.OIL_TANKER_SPEED - .0001))
		if not is_equal_approx(tanker_destination, tanker_departure):
			tanker_facing = 1 if tanker_destination > tanker_departure else -1


func animate_tanker() -> bool:
	if not ready_to_work or tanker_leg_seconds <= 0.0:
		return false
	var fraction := smoothstep(0.0, tanker_leg_seconds, motion_time - tanker_leg_started)
	var next := lerpf(tanker_departure, tanker_destination, fraction)
	var distance := absf(next - tanker_x)
	tanker_x = next
	if distance <= .000001:
		return false
	var wheel_radius := TANKER_EXTENT.x * 31.0 / 512.0
	tanker_wheel_angle = fposmod(tanker_wheel_angle + distance * field_rect().size.x / wheel_radius, TAU)
	position_tanker()
	return true


func animate_action(command: String, point: Vector2) -> void:
	if command == "scan":
		last_scan = point
		scan_at = motion_time
		pending_scan = true
	elif command == "bore":
		var index := state.oil_spans.size() - 1
		var span := state.oil_spans[index]
		var duration := clampf(to_screen(state.oil_point(span.from)).distance_to(to_screen(point)) / 130.0, .26, 1.95)
		var parent := int(span.from) - Field.COLUMNS
		var start := float(drilling[parent].end) if drilling.has(parent) else motion_time
		drilling[index] = {"start": start, "end": start + duration}
	queue_redraw()


func _process(delta: float) -> void:
	if not visible or state == null:
		return
	motion_time += delta
	var changing_level := not is_equal_approx(visible_crude, float(state.crude))
	var truck_moving := animate_tanker()
	var moving := changing_level or truck_moving or not drilling.is_empty() or not pumps.is_empty() or motion_time - scan_at < 1.84
	if changing_level:
		var speed := clampf(absf(float(state.crude) - visible_crude) * 1.6, 9.0, 68.0)
		visible_crude = move_toward(visible_crude, float(state.crude), speed * delta)
		update_tank_fill()
	if pending_scan and motion_time - scan_at >= .48:
		pending_scan = false
		update_survey()
	if held and moved and tool == "bore" and in_field(origin):
		var edge := Vector2.ZERO
		if pointer.x < 21.0:
			edge.x = -1.0
		elif pointer.x > size.x - 21.0:
			edge.x = 1.0
		if pointer.y > size.y - 68.0:
			edge.y = 1.0
		if edge != Vector2.ZERO:
			scroll_by(edge.normalized() * 206.0 * delta)
			update_quote()
	if not moving:
		return
	frame_budget += delta
	if frame_budget < 1.0 / 30.0:
		return
	frame_budget = fmod(frame_budget, 1.0 / 30.0)
	for id: int in drilling.keys():
		if motion_time >= float(drilling[id].end):
			drilling.erase(id)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if state == null or event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventMouseButton and event.pressed and not held and event.button_index in [
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT]:
		var sign_value := -1.0 if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_LEFT] else 1.0
		var axis := Vector2.RIGHT if event.shift_pressed or event.button_index in [MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT] else Vector2.DOWN
		scroll_by(axis * sign_value * 57.0 * maxf(event.factor, 1.0))
		update_quote()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and touches.is_empty():
		if event.pressed:
			start_pointer(event.position)
		elif held:
			finish_pointer(event.position)
	elif event is InputEventMouseMotion and touches.is_empty():
		follow_pointer(event.position)
	elif event is InputEventScreenTouch:
		if event.pressed:
			touches[event.index] = event.position
			if touches.size() == 1:
				touch_id = event.index
				start_pointer(event.position)
			else:
				clear_hold()
				touch_id = -1
		else:
			touches.erase(event.index)
			if event.index == touch_id:
				if event.canceled:
					clear_hold()
				elif held:
					finish_pointer(event.position)
				touch_id = -1
	elif event is InputEventScreenDrag and touches.has(event.index):
		var last: Vector2 = touches[event.index]
		touches[event.index] = event.position
		if touches.size() > 1:
			scroll_by((last - event.position) / touches.size())
		elif event.index == touch_id:
			follow_pointer(event.position)
	elif event is InputEventPanGesture and not held:
		scroll_by(event.delta * 38.0)
	accept_event()


func start_pointer(local: Vector2) -> void:
	pointer = local
	pressed_at = local
	held = true
	moved = false
	source = -1
	origin = INVALID
	var point := to_field(local)
	if ready_to_work and tool == "bore":
		source = pick_joint(local, false)
		if source >= 0:
			origin = state.oil_point(source)
		elif near_surface(local):
			origin = Vector2(point.x, 0)
	elif ready_to_work and tool == "pump":
		source = pick_joint(local, true)
	update_quote()
	queue_redraw()


func follow_pointer(local: Vector2) -> void:
	var last := pointer
	pointer = local
	if held and local.distance_squared_to(pressed_at) >= 25.0:
		moved = true
		var attaches := tool == "bore" and in_field(origin)
		if not attaches:
			scroll_by(last - local)
	update_quote()
	queue_redraw()


func finish_pointer(local: Vector2) -> void:
	follow_pointer(local)
	var point := to_field(local)
	var previous_source := source
	var previous_origin := origin
	var was_dragged := moved
	clear_hold()
	if not ready_to_work:
		return
	match tool:
		"bore":
			if was_dragged and in_field(previous_origin) and in_field(point):
				action_requested.emit("bore", point, previous_source, previous_origin)
		"pump":
			if previous_source >= 0 and not was_dragged:
				action_requested.emit("pump", INVALID, previous_source, INVALID)
		"well":
			if not was_dragged and near_surface(local):
				action_requested.emit("well", Vector2(point.x, 0), -1, INVALID)
		"scan":
			if not was_dragged and in_field(point):
				action_requested.emit("scan", point, -1, INVALID)


func near_surface(local: Vector2) -> bool:
	return absf(local.y - ground_y()) < 22.0 and Rect2(Vector2.ZERO, size).has_point(local)


func clear_hold() -> void:
	held = false
	moved = false
	source = -1
	origin = INVALID
	update_quote()
	queue_redraw()


func reset_pointer() -> void:
	pointer = INVALID
	touches.clear()
	touch_id = -1
	clear_hold()


func pick_joint(local: Vector2, surface_only: bool) -> int:
	var id := -1
	var nearest := 23.0 * 23.0
	var total := Field.COLUMNS if surface_only else Field.COLUMNS + state.oil_spans.size()
	for candidate in total:
		var point := state.oil_point(candidate)
		if not in_field(point) or (candidate >= Field.COLUMNS and drilling.has(candidate - Field.COLUMNS)):
			continue
		var distance := to_screen(point).distance_squared_to(local)
		if candidate < Field.COLUMNS and equipment_bounds(candidate).grow(4.0).has_point(local):
			distance = minf(distance, 18.0 * 18.0)
		if distance < nearest:
			nearest = distance
			id = candidate
	return id


func update_quote() -> void:
	var caption := ""
	if ready_to_work and state != null:
		var point := to_field(pointer)
		if tool == "bore" and held and moved and in_field(origin) and in_field(point):
			caption = price_caption("bore", point, source, origin)
		elif tool == "pump" and held and source >= 0:
			caption = price_caption("pump", INVALID, source, INVALID)
		elif tool == "scan" and in_field(point) and not held:
			if state.oil_command_problem("scan", point, -1, INVALID) == "":
				caption = price_caption("scan", point, -1, INVALID)
	if quote != caption:
		quote = caption
		quote_changed.emit(quote)


func price_caption(command: String, point: Vector2, from: int, start: Vector2) -> String:
	var problem := state.oil_command_problem(command, point, from, start)
	if problem != "":
		return problem
	var cost := state.oil_command_price(command, point, from, start)
	if cost > cash:
		return "الرصيد غير كافٍ · \u2066$%d\u2069" % cost
	var label := {"scan": "مسح الرقعة", "bore": "البئر والحفر" if from < 0 else "تمديد الحفر", "pump": "تشغيل البئر"}
	if command != "pump":
		return "%s · %d م · \u2066$%d\u2069" % [label[command], roundi(point.y * Field.OIL_METRES), cost]
	return "%s · \u2066$%d\u2069" % [label[command], cost]


func draw_deposits() -> void:
	if state == null or not state.leased("oil"):
		return
	var visible_world := Rect2(to_field(Vector2.ZERO), size / field_rect().size).grow(.035)
	var first := survey_tile(visible_world.position)
	var last := survey_tile(visible_world.end)
	for band in range(first.y, last.y + 1):
		for sector in range(maxi(first.x, state.oil_sectors.x), mini(last.x + 1, state.oil_sectors.y)):
			for index in Field.OIL_POCKETS.size():
				var id := state.oil_pocket_id(sector, index, band)
				var pocket := state.oil_pocket_bounds(id)
				if visible_world.intersects(pocket):
					draw_pocket(id, pocket)


func draw_pocket(id: int, pocket: Rect2) -> void:
	var rim := PackedVector2Array()
	var inside := PackedVector2Array()
	var uvs := PackedVector2Array()
	var center := pocket.get_center()
	for vertex in 34:
		var angle := float(vertex) * TAU / 34.0
		var unit := Vector2.from_angle(angle) * state.pocket_size_at(id, angle)
		var offset := unit * pocket.size * .5
		rim.append(to_screen(center + offset))
		inside.append(to_screen(center + offset * .94))
		uvs.append(Vector2(.5, .5) + unit * .427)
	var amount := float(state.oil_remaining(id)) / state.oil_reserve(id)
	var outline := rim.duplicate()
	outline.append(rim[0])
	deposits.draw_polyline(outline, Color("#3d3029"), 5.4, true)
	deposits.draw_colored_polygon(rim, Color("#a98857"))
	deposits.draw_polyline(outline, Color("#be996ab9"), 1.6, true)
	deposits.draw_colored_polygon(inside, Color("#47392d").lerp(Color("#132428"), amount))
	var oil_color := Color("#cbaa88").lerp(Color("#809c9e"), amount)
	oil_color.a = lerpf(.72, .24, amount)
	deposits.draw_polygon(inside, PackedColorArray([oil_color]), uvs, textures.rock)


func _draw() -> void:
	if state == null:
		return
	draw_depth_scale()
	if not state.leased("oil"):
		return
	draw_bores()
	if ground_y() >= -14.0:
		draw_surface()
	else:
		for well: int in pumps:
			if pump_is_on(well):
				draw_flow(well)
	draw_survey()
	draw_preview()


func draw_depth_scale() -> void:
	var first := maxi(1, ceili(to_field(Vector2(0, 58)).y * 4.0))
	var last := floori(to_field(Vector2(0, size.y - 112)).y * 4.0)
	for index in range(first, last + 1):
		var y := to_screen(Vector2(0, float(index) * .25)).y
		var width := maxf(38.0, 14.0 + str(25 * index).length() * 7.0)
		var badge := Rect2(8, y - 9, width, 19)
		draw_style_box(plaque, badge)
		draw_caption("%d م" % (25 * index), badge, 11)


func draw_survey() -> void:
	if not in_field(last_scan):
		return
	var age := motion_time - scan_at
	var base := to_screen(Vector2(last_scan.x, 0))
	var frame := scanner_frame(age)
	var origin := Vector2(frame % 2, frame / 2) * SCANNER_FRAME
	var extent := Vector2(40, 45)
	if base.y > 0.0:
		draw_texture_rect_region(textures.scanner, Rect2(base - extent * Vector2(.5, .965), extent),
			Rect2(origin, SCANNER_FRAME))
	if age >= 1.8:
		return
	var center := to_screen(last_scan)
	if not Rect2(Vector2.ZERO, size).grow(65.0).has_point(center):
		return
	var alpha := smoothstep(.46, .60, age) * (1.0 - smoothstep(1.08, 1.65, age))
	var tint := VALID
	tint.a = alpha * .80
	draw_dashed_line(Vector2(base.x, maxf(0.0, base.y)), center, tint, 1.7, 4.5)
	var phase := fmod(maxf(0.0, age - .48), .68) / .68
	var radius := survey_size() * (.30 + phase * .71)
	draw_ellipse(center, radius.x, radius.y, tint, false, 1.6, true)


func scanner_frame(age: float) -> int:
	if age >= .24 and age < .48:
		return 1
	if age >= .48 and age < 1.16:
		return 2
	if age >= 1.16 and age < 1.48:
		return 3
	return 0


func survey_size() -> Vector2:
	return field_rect().size * Field.OIL_SURVEY_RADIUS


func draw_bores() -> void:
	for index in state.oil_spans.size():
		var span := state.oil_spans[index]
		var start := to_screen(state.oil_point(span.from))
		var end := to_screen(Vector2(span.x, span.y))
		if not segment_in_view(start, end):
			continue
		if drilling.has(index):
			var timing: Dictionary = drilling[index]
			var progress := clampf(inverse_lerp(timing.start, timing.end, motion_time), 0.0, 1.0)
			if progress <= 0.0:
				continue
			var bit := start.lerp(end, progress)
			draw_pipe(PackedVector2Array([start, bit]))
			draw_drill_bit(bit)
		else:
			draw_pipe(PackedVector2Array([start, end]))
			draw_joint(end, Color("#b4c7bf"))


func draw_drill_bit(point: Vector2) -> void:
	draw_circle(point, 4.6, Color("#263132"))
	draw_circle(point, 3.0, GOLD, false, 1.5, true)
	for particle in 5:
		var phase := fmod(motion_time * 2.5 + particle * .2, 1.0)
		var vector := Vector2.from_angle(particle * 2.3) * phase * 13.0
		draw_circle(point + vector, 1.35, Color(1, .75, .44, (1.0 - phase) * .80))


func draw_joint(at: Vector2, tint: Color) -> void:
	draw_circle(at, 4.6, Color("#233333"), true, -1.0, true)
	draw_circle(at, 3.6, tint, false, 1.3, true)


func storage_bounds() -> Rect2:
	var extent := Vector2(153, 61.2)
	var center := to_screen(Vector2(Field.OIL_STORAGE_X, 0))
	return Rect2(center - Vector2(extent.x * .5, extent.y - 1.0), extent)


func draw_surface() -> void:
	for well: int in pumps:
		if pump_is_on(well):
			draw_flow(well)
	var storage := storage_bounds()
	var badge := Rect2(storage.get_center().x - 46, storage.position.y - 29, 92, 24)
	draw_style_box(plaque, badge)
	draw_caption("لتر \u2066%d / %d\u2069" % [state.crude, Field.CRUDE_CAPACITY], Rect2(badge.position, Vector2(92, 17)), 11)
	var level := Rect2(badge.position + Vector2(9, 17), Vector2(74, 2.8))
	draw_rect(level, Color("#666053"))
	level.size.x *= visible_crude / Field.CRUDE_CAPACITY
	draw_rect(level, GOLD)
	for well in Field.COLUMNS:
		if not state.wells.has(str(well)):
			continue
		var head := to_screen(state.oil_point(well))
		if state.oil_pumping.has(str(well)):
			var frame := floori(motion_time * 10.0) % 16 if pump_is_on(well) else 0
			var tile := Vector2(frame % 4, frame / 4) * PUMP_FRAME
			draw_texture_rect_region(textures.pump, equipment_bounds(well), Rect2(tile, PUMP_FRAME))
		else:
			draw_wellhead(head)
		draw_joint(head, GOLD if source == well else Color("#bfcabc"))
	draw_tanker_operation()


func draw_tanker_operation() -> void:
	if not tanker.visible:
		return
	var bounds := tanker_bounds()
	draw_ellipse(Vector2(bounds.get_center().x, bounds.end.y - 2.0), 45.0, 3.5, Color("#201b185e"), true)
	var truck := state.oil_tanker
	if truck.phase == "parked":
		return
	var cargo := int(truck.cargo)
	var arrived := absf(tanker_x - float(truck.x)) < .018
	var label := ""
	if arrived and truck.phase in ["loading", "unloading"]:
		var port := bounds.position + bounds.size * Vector2(.5 + .092 * tanker_facing, .635)
		var destination := storage_bounds().position + storage_bounds().size * Vector2(.017, .685)
		if truck.phase == "loading":
			var well := int(truck.well)
			var head := to_screen(state.oil_well_position(well))
			var side := 1.0 if port.x > head.x else -1.0
			destination = head + Vector2(55.0 if side > 0.0 else -6.0, -11.0)
			label = "تحميل · %d ل" % cargo
		else:
			label = "الخزان ممتلئ" if state.crude >= Field.CRUDE_CAPACITY else "تفريغ · %d ل" % cargo
		var hose := PackedVector2Array([port, port.lerp(destination, .45) + Vector2(0, 8), destination])
		draw_polyline(hose, Color("#293032"), 3.7, true)
		draw_polyline(hose, Color("#9a856b"), 1.0, true)
	elif cargo > 0:
		label = "خام · %d ل" % cargo
	if label != "":
		var badge := Rect2(bounds.get_center().x - 43.0, bounds.position.y - 22.0, 86.0, 18.0)
		draw_style_box(plaque, badge)
		draw_caption(label, badge, 10)


func draw_wellhead(at: Vector2, tint := Color.WHITE) -> void:
	draw_texture_rect(textures.wellhead, Rect2(at - WELLHEAD_EXTENT * Vector2(.6412, .8926), WELLHEAD_EXTENT), false, tint)


func equipment_bounds(well: int) -> Rect2:
	var head := to_screen(state.oil_point(well))
	if state.oil_pumping.has(str(well)):
		return Rect2(head - PUMP_EXTENT * Vector2(.1756, .81), PUMP_EXTENT)
	return Rect2(head - WELLHEAD_EXTENT * Vector2(.6412, .8926), WELLHEAD_EXTENT)


func pump_is_on(well: int) -> bool:
	if not pumps.has(well):
		return false
	var index: int = pumps[well]
	while index >= 0:
		if drilling.has(index):
			return false
		index = int(state.oil_spans[index].from) - Field.COLUMNS
	return true


func draw_flow(well: int) -> void:
	var index: int = pumps[well]
	var intake := state.oil_spans[index]
	var route := PackedVector2Array([to_screen(Vector2(intake.hit_x, intake.hit_y))])
	index = int(intake.from)
	while index >= Field.COLUMNS:
		route.append(to_screen(state.oil_point(index)))
		index = int(state.oil_spans[index - Field.COLUMNS].from)
	route.append(to_screen(state.oil_point(well)))
	var phase := fmod(motion_time * 102.0, 58.0)
	for leg in range(1, route.size()):
		var start := route[leg - 1]
		var end := route[leg]
		var length := start.distance_to(end)
		if length > .01 and segment_in_view(start, end):
			var delta := end - start
			var axis := 0 if absf(delta.x) > absf(delta.y) else 1
			var near := (-13.0 - start[axis]) / delta[axis]
			var far := (size[axis] + 13.0 - start[axis]) / delta[axis]
			var first := maxf(0.0, minf(near, far) * length)
			var last := minf(length, maxf(near, far) * length)
			var marker := phase + 58.0 * maxf(0.0, ceilf((first - phase) / 58.0))
			while marker < last:
				var tip := start.lerp(end, marker / length)
				var tail := start.lerp(end, maxf(0.0, marker - 6.5) / length)
				draw_line(tail, tip, GOLD, 2.3, true)
				marker += 58.0
		phase = fposmod(phase - length, 58.0)


func segment_in_view(first: Vector2, last: Vector2) -> bool:
	return maxf(first.x, last.x) >= -16.0 and minf(first.x, last.x) <= size.x + 16.0 \
		and maxf(first.y, last.y) >= -16.0 and minf(first.y, last.y) <= size.y + 16.0


func draw_pipe(route: PackedVector2Array) -> void:
	draw_polyline(route, Color("#171e21"), 7.7, true)
	draw_polyline(route, Color("#607982"), 4.7, true)
	draw_polyline(route, Color("#b0c4c1"), 1.15, true)


func draw_preview() -> void:
	if not ready_to_work:
		return
	var point := to_field(pointer)
	if tool == "scan" and in_field(point) and not (held and moved):
		var radius := survey_size()
		draw_ellipse(pointer, radius.x, radius.y, Color("#86dcca9e"), false, 1.3, true)
	elif tool == "well" and near_surface(pointer):
		draw_wellhead(to_screen(Vector2(point.x, 0)), Color(1, 1, 1, .65))
	elif tool == "bore" and held and in_field(origin) and in_field(point):
		var tint := preview_tint("bore", point)
		var start := to_screen(origin)
		if source < 0:
			draw_wellhead(start, Color(1, 1, 1, .68))
		draw_dashed_line(start, pointer, tint, 3.1, 6.5)
		draw_joint(pointer, tint)
	elif tool == "pump" and held and source >= 0:
		var head := to_screen(state.oil_point(source))
		draw_circle(head, 8.4, preview_tint("pump", INVALID), false, 1.8, true)


func preview_tint(command: String, point: Vector2) -> Color:
	var can_build := state.oil_command_problem(command, point, source, origin) == "" \
		and state.oil_command_price(command, point, source, origin) <= cash
	return VALID if can_build else BLOCKED


func draw_caption(caption: String, area: Rect2, pixels: int) -> void:
	var line := TextLine.new()
	line.add_string(caption, font, pixels)
	line.draw(get_canvas_item(), area.position + (area.size - line.get_size()) * .5, PALE)
