extends Control

const State = preload("res://game/extraction_state.gd")
const MineTerrain = preload("res://game/mine_terrain.gd")
const ART := "res://game/ui/extraction/"
const WORKER_FRAME := Vector2i(128, 160)
const WORKER_FRAMES := 10
const CART_SIZE := Vector2(35, 21)
const MINE_HORIZON := .402
const LEVEL_METRES := 25
const PATH_TOOLS := ["dig", "rail", "demolish"]
const INVALID_CELL := Vector2i(-1, -1)
const CARDINAL := [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
const GOLD := Color("#edba61")
const PALE := Color("#f0e0c2")
const BADGE_COLOR := Color("#222925eb")
signal site_pressed(cell: Vector2i)
signal path_committed(cells: Array[Vector2i])
signal surface_pressed(column: int, shift: float)
signal quote_changed(caption: String)
signal silo_preview_changed

var state: BasinExtraction
var tool := "explore"
var font: Font
var textures: Dictionary = {}
var survey_light: GradientTexture2D
var ground_shade: GradientTexture2D
var mine_underlay := Node2D.new()
var mine_actors := Node2D.new()
var mine_terrain: MineTerrain
var terrain_key: Array = []
var mine_band := Vector2i.ZERO
var mine_pan := Vector2.ZERO
var timbers: Array[Rect2] = []
var miner_frames: SpriteFrames
var miners: Dictionary = {}
var render_crew: Array[String] = []
var cart_visuals: Dictionary = {}
var veins: Dictionary = {}
var plaque: StyleBoxFlat
var hover := INVALID_CELL
var surface_hover := -1
var surface_shift := 0.0
var silo_preview_column := -1
var silo_preview_shift := 0.0
var silo_preview_existing := false
var silo_drag := false
var silo_grab_offset := 0.0
var selected_ore := "iron"
var cash := 0
var quote := ""
var draft: Array[Vector2i] = []
var draft_plan: Dictionary = {}
var pointer_start := Vector2.ZERO
var pointer_at := Vector2.ZERO
var pointer_down := false
var pointer_moved := false
var pointer_pans := false
var edge_hold := 0.0
var mouse_button := MOUSE_BUTTON_NONE
var primary_touch := -1
var fingers: Dictionary[int, Vector2] = {}
var scout := Vector2i(-1, -1)
var scout_from := Vector2i(-1, -1)
var scout_progress := 1.0
var scout_on_surface := false
var work_time := 0.0
var silo_display: Dictionary = {}
var moving_silo_fill := false
var cart_ready := false
var night_worker: TextureRect


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	clip_contents = true
	custom_minimum_size = Vector2(0, 235)
	mine_underlay.show_behind_parent = true
	add_child(mine_underlay)
	add_child(mine_actors)
	var cairo := FontVariation.new()
	cairo.base_font = preload("res://game/fonts/Cairo.ttf")
	cairo.variation_opentype = {0x77676874: 700}
	font = cairo
	for name_value: String in ["open_silo", "iron", "copper", "gold", "coal", "cart_side", "mine_track",
		"lift_guide", "lift_platform", "scout"]:
		textures[name_value] = load(ART + name_value + ".png")
	survey_light = make_gradient(Color("#e5ab6138"), Color("#e5ab6100"), true)
	ground_shade = make_gradient(Color("#25231680"), Color("#25231600"), true)
	plaque = StyleBoxFlat.new()
	plaque.bg_color = BADGE_COLOR
	plaque.border_color = Color("#cda161aa")
	plaque.set_border_width_all(1)
	plaque.set_corner_radius_all(8)
	night_worker = moving_actor("scout")
	resized.connect(update_art_positions)
	set_process(false)


func make_gradient(first: Color, second: Color, radial: bool) -> GradientTexture2D:
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([first, second])
	var texture := GradientTexture2D.new()
	texture.gradient = ramp
	if radial:
		texture.fill = GradientTexture2D.FILL_RADIAL
		texture.fill_from = Vector2(.5, .5)
		texture.fill_to = Vector2(1, .5)
	else:
		texture.width = 2
		texture.fill_to = Vector2(0, 1)
	return texture


func moving_actor(art: String, layer: Node2D = null) -> TextureRect:
	var actor := TextureRect.new()
	actor.texture = textures[art]
	actor.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	actor.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	actor.mouse_filter = MOUSE_FILTER_IGNORE
	(mine_actors if layer == null else layer).add_child(actor)
	actor.hide()
	return actor


func assign(resource: BasinExtraction, running: bool, active_tool: String, ore: String, balance: int) -> void:
	var reset_view := state != resource
	if reset_view or tool != active_tool:
		cancel_gesture()
		cancel_silo_preview()
	if reset_view:
		silo_display.clear()
		moving_silo_fill = false
		scout = Vector2i(-1, -1)
		scout_from = scout
		terrain_key.clear()
		mine_pan = Vector2.ZERO
	state = resource
	tool = active_tool
	selected_ore = ore
	cash = balance
	cart_ready = running
	load_mine_art()
	for column: String in silo_display.keys():
		if not state.silos.has(column):
			silo_display.erase(column)
	for column: String in state.silos:
		var amount := float(state.silo_level(int(column)))
		if not silo_display.has(column):
			silo_display[column] = amount
		elif not is_equal_approx(silo_display[column], amount):
			moving_silo_fill = true
	night_worker.visible = state.inside(scout)
	update_art_positions()
	update_quote()


func load_mine_art() -> void:
	if is_instance_valid(mine_terrain):
		return
	mine_terrain = MineTerrain.new()
	mine_underlay.add_child(mine_terrain)
	for name_value: String in ["mine_timbers", "mine_lantern"]:
		textures[name_value] = load(ART + name_value + ".png")
	for ore: String in State.ORES:
		textures["stored_" + ore] = load(ART + "stored_" + ore + ".png")
		textures["vein_" + ore] = load(ART + "vein_" + ore + ".png")
	miner_frames = SpriteFrames.new()
	var atlas: Texture2D = load(ART + "miner_pickaxe.png")
	for worker_type in 2:
		var motion := "crew_%d" % worker_type
		miner_frames.add_animation(motion)
		miner_frames.set_animation_speed(motion, 9.0)
		for frame in WORKER_FRAMES:
			var tile := AtlasTexture.new()
			tile.atlas = atlas
			tile.filter_clip = true
			tile.region = Rect2(Vector2(frame, worker_type) * Vector2(WORKER_FRAME), Vector2(WORKER_FRAME))
			miner_frames.add_frame(motion, tile)


func visit(cell: Vector2i, command: String) -> void:
	if command != "explore":
		return
	var standing := cell
	for direction: Vector2i in CARDINAL:
		var near := cell + direction
		if state.inside(near) and state.dug.has(state.key(near)):
			standing = near
			break
	var next_surface := not state.dug.has(state.key(standing))
	var steps := absi(scout.x - standing.x) + absi(scout.y - standing.y)
	scout_from = scout if state.inside(scout) and next_surface == scout_on_surface and steps <= 1 else standing
	scout = standing
	scout_on_surface = next_surface
	scout_progress = 0.0
	night_worker.show()


func surface_y() -> float:
	return size.y * MINE_HORIZON


func world_rect() -> Rect2:
	return Rect2(size.x * .05, surface_y(), mine_cell_size().x * State.MINE_COLUMNS, mine_cell_size().y * State.MINE_ROWS)


func mine_cell_size() -> Vector2:
	return Vector2(maxf(79, size.x * .145), maxf(43, size.y * .119))


func tile_for(cell: Vector2i) -> Rect2:
	var area := world_rect()
	var step := mine_cell_size()
	return Rect2(area.position + Vector2(cell) * step, step)


func track_point(cell: Vector2i) -> Vector2:
	var tile := tile_for(cell)
	return Vector2(tile.get_center().x, tile.position.y + tile.size.y * .88)


func cell_for(point: Vector2) -> Vector2i:
	var world := world_rect()
	var ground := point + mine_pan
	return Vector2i(((ground - world.position) / mine_cell_size()).floor()) if world.has_point(ground) else INVALID_CELL


func _gui_input(event: InputEvent) -> void:
	if state == null or event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventMouseButton:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT:
				if event.pressed and not pointer_down:
					var step := mine_cell_size().y * maxf(1.0, event.factor) * 1.4
					var direction := -1.0 if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_LEFT] else 1.0
					var vertical: bool = not event.shift_pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]
					move_camera((Vector2.DOWN if vertical else Vector2.RIGHT) * step * direction)
					aim_at(event.position)
			MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE:
				if event.pressed:
					if not pointer_down:
						begin_pointer(event.position, event.button_index != MOUSE_BUTTON_LEFT)
						mouse_button = event.button_index
				elif event.button_index == mouse_button:
					end_pointer(event.position)
	if event is InputEventMouseMotion and primary_touch < 0:
		move_pointer(event.position)
	if event is InputEventPanGesture and not pointer_down:
		move_camera(event.delta * 30.0)
	if event is InputEventScreenTouch:
		receive_touch(event)
	if event is InputEventScreenDrag and fingers.has(event.index):
		var last := fingers[event.index]
		fingers[event.index] = event.position
		if fingers.size() > 1:
			move_camera((last - event.position) / float(fingers.size()))
		elif event.index == primary_touch:
			move_pointer(event.position)
	accept_event()


func receive_touch(event: InputEventScreenTouch) -> void:
	if event.pressed:
		fingers[event.index] = event.position
		if fingers.size() == 1:
			primary_touch = event.index
			begin_pointer(event.position, false)
		else:
			clear_pointer()
			primary_touch = -1
	else:
		fingers.erase(event.index)
		if event.index == primary_touch:
			primary_touch = -1
			if event.canceled:
				clear_pointer()
			else:
				end_pointer(event.position)


func begin_pointer(point: Vector2, pan: bool) -> void:
	pointer_start = point
	pointer_at = point
	pointer_down = true
	pointer_moved = false
	pointer_pans = pan or tool == "pan"
	aim_at(point)
	if not pointer_pans and tool == "silo" and cart_ready:
		start_silo_preview(point)
		if silo_drag:
			return
	if not pointer_pans and tool in PATH_TOOLS and state.inside(hover) and surface_hover < 0:
		draft = [hover]
		update_quote()
		queue_redraw()


func move_pointer(point: Vector2) -> void:
	if not pointer_down:
		aim_at(point)
		return
	var next := point
	if not pointer_moved and next.distance_to(pointer_start) < 5.0:
		return
	pointer_moved = true
	if silo_drag:
		move_silo_preview(next)
	elif pointer_pans or draft.is_empty():
		move_camera(pointer_at - next)
		clear_aim()
	else:
		aim_at(next)
		if state.inside(hover):
			extend_draft(hover)
	pointer_at = next


func end_pointer(point: Vector2) -> void:
	if not pointer_down:
		return
	move_pointer(point)
	var drawn := draft.duplicate()
	var column := surface_hover
	var shift := surface_shift
	var cell := hover
	var tap := not pointer_moved and not pointer_pans and not silo_drag and Rect2(Vector2.ZERO, size).has_point(point)
	clear_pointer()
	if not drawn.is_empty():
		path_committed.emit(drawn)
	elif tap and column >= 0 and tool == "demolish":
		surface_pressed.emit(column, shift)
	elif tap and tool == "explore" and state.inside(cell):
		site_pressed.emit(cell)


func clear_pointer() -> void:
	draft.clear()
	draft_plan.clear()
	pointer_down = false
	silo_drag = false
	silo_grab_offset = 0.0
	edge_hold = 0.0
	mouse_button = MOUSE_BUTTON_NONE
	clear_aim()


func clear_aim() -> void:
	hover = INVALID_CELL
	surface_hover = -1
	update_quote()
	queue_redraw()


func cancel_gesture() -> void:
	fingers.clear()
	primary_touch = -1
	clear_pointer()


func start_silo_preview(point: Vector2) -> void:
	var world := point + mine_pan
	if silo_preview_column >= 0:
		var preview := silo_bounds(silo_preview_column, silo_preview_shift)
		if preview.grow(8).has_point(world):
			silo_drag = true
			silo_grab_offset = preview.get_center().x - world.x
			return
	if not in_surface_strip(world):
		return
	silo_drag = true
	if surface_hover >= 0 and state.silos.has(str(surface_hover)):
		silo_preview_column = surface_hover
		silo_preview_shift = surface_shift
		silo_preview_existing = true
		silo_grab_offset = silo_x(surface_hover) - world.x
		refresh_silo_preview()
	else:
		move_silo_preview(point)


func move_silo_preview(point: Vector2) -> void:
	var world_x := point.x + mine_pan.x + silo_grab_offset
	var position_x := clampf((world_x - world_rect().position.x) / mine_cell_size().x, .03, State.MINE_COLUMNS - .03)
	var column := floori(position_x)
	var shift := clampf(position_x - column - .5, -.47, .47)
	if column == silo_preview_column and is_equal_approx(shift, silo_preview_shift):
		return
	silo_preview_column = column
	silo_preview_shift = shift
	silo_preview_existing = false
	refresh_silo_preview()


func refresh_silo_preview() -> void:
	update_quote()
	queue_redraw()
	silo_preview_changed.emit()


func cancel_silo_preview() -> void:
	if silo_preview_column < 0:
		return
	silo_preview_column = -1
	silo_preview_shift = 0.0
	silo_preview_existing = false
	refresh_silo_preview()


func silo_preview_price() -> int:
	return 0 if silo_preview_existing else State.MINE_COSTS.silo


func silo_preview_problem() -> String:
	if not cart_ready or silo_preview_column < 0:
		return "اختَر مكان الصومعة على السطح."
	var occupied := state.silos.has(str(silo_preview_column))
	if occupied and not silo_preview_existing:
		return "حرّك الصومعة إلى مكان فارغ."
	if silo_preview_existing and not occupied:
		return "الصومعة غير موجودة بهذا المكان."
	var problem := state.mine_problem("silo", Vector2i(silo_preview_column, 0), selected_ore, silo_preview_shift)
	if problem == "" and cash < silo_preview_price():
		return "الرصيد غير كافٍ لبناء الصومعة."
	return problem


func in_surface_strip(point: Vector2) -> bool:
	return point.y >= surface_y() - 105.0 and point.y <= surface_y() + 3.0


func aim_at(point: Vector2) -> void:
	var old := hover
	var old_surface := surface_hover
	var old_shift := surface_shift
	hover = cell_for(point)
	surface_hover = -1
	if tool in ["silo", "demolish"]:
		var world := point + mine_pan
		if in_surface_strip(world):
			for slot: String in state.silos:
				if silo_bounds(int(slot)).grow(6).has_point(world):
					surface_hover = int(slot)
					break
			if surface_hover >= 0:
				surface_shift = state.silo_shift(surface_hover)
			elif tool == "silo":
				var position_x := (world.x - world_rect().position.x) / mine_cell_size().x
				if position_x >= 0.0 and position_x < State.MINE_COLUMNS:
					var column := floori(position_x)
					if state.silo_ore(column) == "":
						surface_hover = column
						surface_shift = clampf(position_x - float(column) - .5, -.47, .47)
	if old != hover or old_surface != surface_hover or not is_equal_approx(old_shift, surface_shift):
		update_quote()
		queue_redraw()


func extend_draft(target: Vector2i) -> void:
	var current: Vector2i = draft[-1]
	if current == target:
		return
	var index := draft.find(target)
	if index >= 0:
		draft.resize(index + 1)
	else:
		var move := Vector2(target - current) * mine_cell_size()
		var horizontal_first := absf(move.x) >= absf(move.y)
		while current != target:
			if current.x != target.x and (horizontal_first or current.y == target.y):
				current.x += signi(target.x - current.x)
			else:
				current.y += signi(target.y - current.y)
			var previous := draft.find(current)
			if previous >= 0:
				draft.resize(previous + 1)
			else:
				draft.append(current)
	update_quote()
	queue_redraw()


func update_quote() -> void:
	if state == null:
		return
	var caption := ""
	if not draft.is_empty():
		draft_plan = state.mine_plan(tool, draft)
		var cells: Array[Vector2i] = draft_plan.cells
		var depth := (draft[-1].y + 1) * LEVEL_METRES
		if cells.is_empty():
			caption = state.mine_problem(tool, draft[-1])
		else:
			caption = "المسار %d · العمق %d م · \u2066$%d\u2069" % [cells.size(), depth, draft_plan.price]
			if int(draft_plan.price) > cash:
				caption += " · الرصيد غير كافٍ"
	elif tool == "silo" and silo_preview_column >= 0 and cart_ready:
		caption = silo_preview_problem()
		if caption == "":
			caption = "تغيير خام الصومعة إلى %s" % State.ORE_NAMES[selected_ore] if silo_preview_existing else "اسحب صومعة %s للمكان المناسب ثم اضغط بناء." % State.ORE_NAMES[selected_ore]
	elif surface_hover >= 0 and tool in ["silo", "demolish"] and cart_ready:
		var command := "silo" if tool == "silo" else "remove_silo"
		var cell := Vector2i(surface_hover, 0)
		caption = state.mine_problem(command, cell, selected_ore, surface_shift)
		if caption == "":
			var cost := state.mine_price(command, cell)
			if tool == "demolish":
				caption = "إزالة صومعة %s" % State.ORE_NAMES[state.silo_ore(surface_hover)]
			else:
				caption = "صومعة %s · $%d" % [State.ORE_NAMES[selected_ore], cost] if cost > 0 else "تغيير الخام إلى %s" % State.ORE_NAMES[selected_ore]
	elif state.inside(hover) and tool in PATH_TOOLS and cart_ready:
		var problem := state.mine_problem(tool, hover)
		caption = "%d م · $%d" % [(hover.y + 1) * LEVEL_METRES, state.mine_price(tool, hover)] if problem == "" else problem
	if caption != quote:
		quote = caption
		quote_changed.emit(quote)


func move_camera(delta: Vector2) -> void:
	var area := world_rect()
	var edge := area.end + Vector2(mine_cell_size().x * .38, 0)
	var offset := (mine_pan + delta).clamp(Vector2.ZERO, (edge - size).max(Vector2.ZERO))
	if mine_pan.is_equal_approx(offset):
		return
	mine_pan = offset
	mine_underlay.position = -mine_pan
	mine_actors.position = -mine_pan
	if band_rows() != mine_band:
		update_art_positions()
	queue_redraw()


func go_to_surface() -> void:
	cancel_gesture()
	move_camera(Vector2(0, -mine_pan.y))


func go_to_deepest_tunnel() -> void:
	cancel_gesture()
	var deepest := 0
	for id: String in state.dug:
		deepest = maxi(deepest, int(id))
	var point := track_point(state.cell_at(deepest))
	move_camera(point - size * Vector2(.5, .54) - mine_pan)


func _process(delta: float) -> void:
	if state == null:
		return
	work_time += delta
	pan_during_build(delta)
	if moving_silo_fill:
		var changed := false
		for column: String in silo_display:
			var goal := float(state.silo_level(int(column)))
			var speed := 42.0 if goal > float(silo_display[column]) else 88.0
			silo_display[column] = move_toward(silo_display[column], goal, delta * speed)
			changed = changed or not is_equal_approx(silo_display[column], goal)
		moving_silo_fill = changed
		queue_redraw()
	if night_worker.visible:
		scout_progress = minf(1.0, scout_progress + delta * 1.7)
		var origin := track_point(scout_from)
		var goal := track_point(scout)
		if scout_on_surface:
			origin.y = surface_y()
			goal.y = surface_y()
		var blend := smoothstep(0.0, 1.0, scout_progress)
		var extent := Vector2(18, 31)
		night_worker.size = extent
		var bob := sin(work_time * 20.0) * (1.5 if blend < 1.0 else 0.0)
		night_worker.position = origin.lerp(goal, blend) - extent * Vector2(.5, 1.0) + Vector2(-9.0, bob)
	if cart_ready:
		for cart: Dictionary in cart_visuals.values():
			if float(cart.duration) > 0.0:
				place_mine_cart(cart, delta)


func pan_during_build(delta: float) -> void:
	if not pointer_moved or draft.is_empty():
		return
	var edge := Vector2.ZERO
	if pointer_at.x < 24.0:
		edge.x = -1.0
	elif pointer_at.x > size.x - 24.0:
		edge.x = 1.0
	if pointer_at.y < 42.0:
		edge.y = -1.0
	elif pointer_at.y > size.y - 42.0:
		edge.y = 1.0
	if edge == Vector2.ZERO:
		edge_hold = 0.0
		return
	edge_hold += delta
	if edge_hold < .28:
		return
	move_camera(edge.normalized() * 240.0 * delta)
	aim_at(pointer_at.clamp(Vector2(1, 1), size - Vector2.ONE))
	if state.inside(hover):
		extend_draft(hover)


func _draw() -> void:
	if state == null:
		return
	var rows := visible_rows(grow_margin())
	draw_set_transform(-mine_pan)
	for row in range(rows.x, rows.y):
		for col in State.MINE_COLUMNS:
			draw_mine_tile(Vector2i(col, row))
	for beam: Rect2 in timbers:
		if beam.end.y >= mine_pan.y and beam.position.y <= mine_pan.y + size.y:
			draw_timber_lamp(beam)
	draw_mine_track_runs(rows)
	draw_loading_tracks(rows)
	draw_mine_lifts(rows)
	if mine_pan.y < surface_y() + 32.0:
		draw_mine_surface()
	draw_draft()
	draw_set_transform(Vector2.ZERO)
	for row in range(rows.x, rows.y):
		var y := tile_for(Vector2i(0, row)).get_center().y - mine_pan.y
		if y >= 54.0 and y < size.y - 108.0:
			var badge := Rect2(8, y - 9.0, 49 if row >= 39 else 39, 18)
			draw_style_box(plaque, badge)
			center_text("%d م" % ((row + 1) * LEVEL_METRES), badge, PALE, 10)


func draw_draft() -> void:
	if draft.is_empty():
		if state.inside(hover) and tool == "explore":
			draw_arc(track_point(hover) - Vector2(0, 20), 17.0, .37, TAU - .37, 28, GOLD, 1.4, true)
		elif state.inside(hover) and tool in PATH_TOOLS and surface_hover < 0 and cart_ready:
			draw_rect(tile_for(hover).grow(-4), Color("#f9cc8c65"), false, 1.25)
		return
	var color := GOLD if tool != "demolish" else Color("#ef937c")
	if int(draft_plan.get("price", 0)) > cash:
		color = Color("#e6765f")
	var cells: Array[Vector2i] = draft_plan.cells
	var view_area := Rect2(mine_pan, size).grow(grow_margin())
	for cell: Vector2i in cells:
		var tile := tile_for(cell).grow(-2)
		if tile.intersects(view_area):
			draw_rect(tile, Color(color, .20))
			draw_rect(tile, Color(color, .78), false, 1.35)
	for step in range(1, draft.size()):
		var from := track_point(draft[step - 1]) - Vector2(0, 10)
		var to := track_point(draft[step]) - Vector2(0, 10)
		if view_area.has_point(from) or view_area.has_point(to):
			draw_line(from, to, color, 2.6, true)


func grow_margin() -> float:
	return mine_cell_size().y + 4.0


func visible_rows(padding: float) -> Vector2i:
	var first := floori((mine_pan.y - surface_y() - padding) / mine_cell_size().y)
	var last := ceili((mine_pan.y + size.y + padding - surface_y()) / mine_cell_size().y)
	return Vector2i(maxi(0, first), clampi(last, 0, State.MINE_ROWS))


func band_rows() -> Vector2i:
	# Keep a buffered texture window. Dragging within it needs a translation only.
	var step := mine_cell_size().y
	var stride := maxi(5, ceili(size.y / step))
	var first := maxi(0, floori((mine_pan.y - surface_y()) / (stride * step)) * stride - 2)
	return Vector2i(first, mini(State.MINE_ROWS, first + stride * 2 + 5))


func update_art_positions() -> void:
	if state == null or size.x <= 0.0 or size.y <= 0.0:
		queue_redraw()
		return
	mine_underlay.position = -mine_pan
	mine_actors.position = -mine_pan
	update_cutaway()
	render_crew.clear()
	state.refresh_excavation_access()
	for row in range(mine_band.x, mine_band.y):
		for column in State.MINE_COLUMNS:
			var cell := Vector2i(column, row)
			var id := state.key(cell)
			if state.excavation_access.has(id) and (state.remaining_ore(cell) > 0 or id in state.carts):
				render_crew.append(id)
	update_veins()
	update_miners(render_crew)
	update_cart_visuals()
	queue_redraw()


func update_cutaway() -> void:
	mine_terrain.set_lamp_power(cart_ready)
	mine_band = band_rows()
	var layout := [size, mine_band, state.mine_layout_revision]
	if layout == terrain_key:
		return
	terrain_key = layout
	var mine := world_rect()
	var level_height := mine_cell_size().y
	var top := 0.0 if mine_band.x == 0 else mine.position.y + float(mine_band.x) * level_height
	var bottom := mine.position.y + float(mine_band.y) * level_height
	var width := mine.end.x + mine_cell_size().x * .38
	mine_terrain.fit_window(Rect2(0, top, width, bottom - top), size)
	timbers.clear()
	var shafts: Array[Rect2] = []
	var cutouts: Array[Rect2] = []
	var lamps: Array[Vector2] = []
	for row in range(maxi(0, mine_band.x - 1), mine_band.y):
		for column in State.MINE_COLUMNS:
			var cell := Vector2i(column, row)
			var id := state.key(cell)
			if not state.dug.has(id):
				continue
			var point := track_point(cell)
			var below := cell + Vector2i.DOWN
			if state.inside(below) and state.dug.has(state.key(below)):
				shafts.append(Rect2(point.x - 22, point.y - 16, 44, track_point(below).y - point.y + 19))
			if row == 0:
				var entrance := silo_x(column) if state.silo_ore(column) != "" and state.rails.has(id) else point.x
				shafts.append(Rect2(entrance - 22, surface_y() - 1.0, 44, point.y - surface_y() + 4.0))
				if not is_equal_approx(entrance, point.x):
					cutouts.append(Rect2(minf(entrance, point.x) - 23, point.y - 30,
						absf(entrance - point.x) + 46, 35))
		for run: Vector2i in mine_runs(state.dug, row):
			var stop := Vector2i(run.x, row)
			var shaft_midpoint := run.x == run.y and row > 0 and row < State.MINE_ROWS - 1 \
				and state.dug.has(state.key(stop + Vector2i.UP)) and state.dug.has(state.key(stop + Vector2i.DOWN))
			if shaft_midpoint and state.ore_at(stop) == "":
				continue
			var room := gallery_bounds(row, run)
			cutouts.append(room)
			var count := maxi(1, roundi(room.size.x / 174.0))
			var floor_y := track_point(stop).y
			for support in count:
				var fraction := (float(support) + .39) / float(count)
				var x := lerpf(room.position.x, room.end.x, fraction)
				var height := room.size.y * .87
				var beam := Rect2(x - 11, floor_y - height + 2, 22, height)
				timbers.append(beam)
				lamps.append(lantern_bounds(beam).get_center())
	mine_terrain.carve(cutouts, shafts, lamps)


func update_veins() -> void:
	var shown: Dictionary = {}
	if mine_terrain.cut_texture == null:
		return
	for row in range(mine_band.x, mine_band.y):
		for column in State.MINE_COLUMNS:
			var cell := Vector2i(column, row)
			var id := state.key(cell)
			if not state.dug.has(id):
				continue
			var ore := state.ore_at(cell)
			if ore == "" or state.remaining_ore(cell) <= 0:
				continue
			shown[id] = true
			if not veins.has(id):
				var sprite := moving_actor("vein_" + ore, mine_underlay)
				sprite.stretch_mode = TextureRect.STRETCH_SCALE
				var shade := ShaderMaterial.new()
				shade.shader = MineTerrain.Cutaway
				shade.set_shader_parameter("mineral_vein", true)
				shade.set_shader_parameter("openings", mine_terrain.cut_texture)
				shade.set_shader_parameter("lamps", mine_terrain.lamp_texture)
				sprite.material = shade
				veins[id] = sprite
			var vein: TextureRect = veins[id]
			var bounds := vein_bounds(cell)
			vein.position = bounds.position
			vein.size = bounds.size
			vein.show()
			var shading := vein.material as ShaderMaterial
			var region := (bounds.position - mine_terrain.position) / mine_terrain.size
			var region_size := bounds.size / mine_terrain.size
			shading.set_shader_parameter("mineral_area", Vector4(region.x, region.y, region_size.x, region_size.y))
			shading.set_shader_parameter("lamp_power", 1.0 if cart_ready else 0.0)
	for id: String in veins.keys():
		if not shown.has(id):
			veins[id].queue_free()
			veins.erase(id)


func update_miners(crew: Array[String]) -> void:
	for id: String in crew:
		var cell := state.cell_at(int(id))
		if not miners.has(id):
			var worker := AnimatedSprite2D.new()
			worker.sprite_frames = miner_frames
			worker.animation = "crew_%d" % posmod(cell.x + cell.y, 2)
			worker.frame = (cell.x + cell.y * 3) % WORKER_FRAMES
			worker.scale = Vector2.ONE * .30
			mine_actors.add_child(worker)
			miners[id] = worker
		var actor: AnimatedSprite2D = miners[id]
		actor.position = track_point(cell) + Vector2(-13, -22)
		actor.modulate = Color("#d8bea5")
		var load_state := state.cart_at(id)
		if cart_ready and load_state.get("path", []).is_empty() and int(load_state.get("load", 0)) < state.cart_load_limit(id):
			actor.play()
		else:
			actor.pause()
			actor.frame = 0
	for id: String in miners.keys():
		if not id in crew:
			miners[id].hide()
			miners[id].queue_free()
			miners.erase(id)


func cart_bay(cell: Vector2i) -> Vector2:
	var room := tile_for(cell).size.x
	var offset := -clampf(room * .31, 28.0, 42.0) if room >= 88.0 else 6.0
	return track_point(cell) + Vector2(offset, 4.0)


func update_cart_visuals() -> void:
	for id: String in state.carts:
		var cell := state.cell_at(int(id))
		var job := state.cart_at(id)
		var path: Array = job.get("path", [])
		if path.is_empty():
			if cart_visuals.has(id):
				hide_mine_cart(cart_visuals[id])
			continue
		if not cart_visuals.has(id):
			var deck := moving_actor("lift_platform")
			deck.size = Vector2(43, 27)
			var load_art := moving_actor(state.ore_at(cell))
			var body := moving_actor("cart_side")
			body.size = CART_SIZE
			body.pivot_offset = CART_SIZE * Vector2(.55, .60)
			cart_visuals[id] = {"body": body, "cargo": load_art, "lift": deck,
				"clock": 0.0, "sample": 0.0, "duration": 0.0, "path": []}
		var visual: Dictionary = cart_visuals[id]
		var sample := float(job.get("progress", 0.0))
		var new_route: bool = visual.path != path
		if new_route or not is_equal_approx(visual.sample, sample) or not cart_ready:
			visual.clock = sample
		visual.sample = sample
		visual.path = path
		visual.duration = float(job.get("duration", 0.0))
		visual.amount = int(job.get("load", 0))
		visual.bay = cart_bay(cell)
		if new_route or visual.get("viewport_size", Vector2.ZERO) != size:
			var route := PackedVector2Array([visual.bay])
			for station: int in path:
				route.append(track_point(state.cell_at(station)))
			var shaft_x := silo_x(state.cell_at(int(path[-1])).x)
			if not is_equal_approx(route[-1].x, shaft_x):
				route.append(Vector2(shaft_x, route[-1].y))
			route.append(Vector2(shaft_x, surface_y() - 3.0))
			visual.route = route
			visual.viewport_size = size
			var lengths := PackedFloat32Array([0.0])
			for i in range(1, route.size()):
				lengths.append(lengths[-1] + route[i - 1].distance_to(route[i]))
			visual.lengths = lengths
		place_mine_cart(visual, 0.0)
	for id: String in cart_visuals.keys():
		if not state.carts.has(id):
			for part: String in ["body", "cargo", "lift"]:
				var actor: TextureRect = cart_visuals[id][part]
				actor.hide()
				actor.queue_free()
			cart_visuals.erase(id)


func hide_mine_cart(visual: Dictionary) -> void:
	visual.body.hide()
	visual.cargo.hide()
	visual.lift.hide()
	visual.duration = 0.0
	visual.path = []


func place_mine_cart(visual: Dictionary, delta: float) -> void:
	var location: Vector2 = visual.bay
	var route: PackedVector2Array = visual.route
	var duration := float(visual.duration)
	var lifting := false
	var tilt := 0.0
	if duration > 0.0 and route.size() > 1:
		var clock := minf(float(visual.clock) + delta, minf(float(visual.sample) + 1.0, duration * 2.0))
		visual.clock = clock
		var progress := clampf(1.0 - absf(1.0 - clock / duration), 0.0, 1.0)
		var lengths: PackedFloat32Array = visual.lengths
		var distance := progress * lengths[-1]
		var index := clampi(lengths.bsearch(distance) - 1, 0, route.size() - 2)
		var from := route[index]
		var to := route[index + 1]
		location = from.lerp(to, (distance - lengths[index]) / maxf(.01, lengths[index + 1] - lengths[index]))
		lifting = index > 0 and is_equal_approx(from.x, to.x)
		tilt = -.16 * smoothstep(.91, 1.0, progress)
	var body: TextureRect = visual.body
	body.position = location - Vector2(CART_SIZE.x * .5, CART_SIZE.y)
	body.rotation = tilt
	body.show()
	var deck: TextureRect = visual.lift
	deck.visible = lifting
	deck.position = location - Vector2(deck.size.x * .5, deck.size.y - 3.0)
	var load_art: TextureRect = visual.cargo
	load_art.visible = int(visual.amount) > 0
	if load_art.visible:
		var load_ratio := clampf(float(visual.amount) / State.CART_CAPACITY, 0.0, 1.0)
		load_art.size = Vector2(27, 12) * lerpf(.48, 1.0, load_ratio)
		load_art.position = body.position + Vector2((CART_SIZE.x - load_art.size.x) * .5, 4.0 - load_art.size.y)
		load_art.rotation = tilt


func mine_runs(cells: Dictionary, row: int) -> Array[Vector2i]:
	var runs: Array[Vector2i] = []
	var column := 0
	while column < State.MINE_COLUMNS:
		if cells.has(state.key(Vector2i(column, row))):
			var first := column
			while column + 1 < State.MINE_COLUMNS and cells.has(state.key(Vector2i(column + 1, row))):
				column += 1
			runs.append(Vector2i(first, column))
		column += 1
	return runs


func draw_mine_track_runs(rows: Vector2i) -> void:
	var track: Texture2D = textures["mine_track"]
	var art_size := track.get_size()
	for row in range(rows.x, rows.y):
		for run: Vector2i in mine_runs(state.rails, row):
			var from := track_point(Vector2i(run.x, row))
			var end := track_point(Vector2i(run.y, row)).x + 18.0
			var x := from.x - 18.0
			if row == 0:
				for column in range(run.x, run.y + 1):
					if state.silo_ore(column) != "":
						x = minf(x, silo_x(column) - 6.0)
						end = maxf(end, silo_x(column) + 6.0)
			while x < end:
				var span := minf(130.0, end - x)
				var sample := Rect2(art_size.x * .022, 0, art_size.x * .923 * span / 130.0, art_size.y)
				draw_texture_rect_region(track, Rect2(x, from.y - 2.0, span, 9.0), sample)
				x += span


func draw_loading_tracks(rows: Vector2i) -> void:
	var track: Texture2D = textures["mine_track"]
	var art := track.get_size()
	var sample := Rect2(art.x * .022, 0.0, art.x * .31, art.y)
	for id: String in render_crew:
		var cell := state.cell_at(int(id))
		if cell.y < rows.x or cell.y >= rows.y:
			continue
		var bay := cart_bay(cell)
		if state.rails.has(id):
			draw_texture_rect_region(track, Rect2(bay.x - 20, bay.y - 1.0, 40, 6), sample, Color("#c8b2a1"))
		var pending := state.cart_at(id)
		var amount := int(pending.get("load", 0))
		if amount > 0 and pending.get("path", []).is_empty():
			var pile := Vector2(21, 13) * lerpf(.42, 1.0, float(amount) / State.CART_CAPACITY)
			paint_prop(state.ore_at(cell), Rect2(bay - pile * Vector2(.5, 1), pile))


func gallery_bounds(row: int, run: Vector2i) -> Rect2:
	var entrance := Vector2i(run.x, row)
	var exit := Vector2i(run.y, row)
	var from := track_point(entrance)
	var to := track_point(exit)
	var left := from.x - clampf(tile_for(entrance).size.x * .40, 23.0, 72.0)
	var right := to.x + clampf(tile_for(exit).size.x * .40, 23.0, 72.0)
	var height := 54.0 if row == 2 else 43.0
	if row == 0:
		height = minf(height, (from.y - surface_y() - 10.0) / .86)
	else:
		height = minf(height, mine_cell_size().y * 1.13)
	return Rect2(left, from.y - height * .86, right - left, height)


func lantern_bounds(beam: Rect2) -> Rect2:
	return Rect2(beam.position + Vector2(21, 5), Vector2(10, 17))


func draw_timber_lamp(beam: Rect2) -> void:
	draw_texture_rect(textures["mine_timbers"], beam, false, Color("#b7a08c"))
	draw_texture_rect(textures["mine_lantern"], lantern_bounds(beam), false, Color.WHITE if cart_ready else Color("#80674f"))


func draw_mine_tile(cell: Vector2i) -> void:
	var id := state.key(cell)
	var opened := state.dug.has(id)
	var scanned := state.surveyed.has(id)
	var floor_point := track_point(cell)
	if scanned and not opened:
		draw_texture_rect(survey_light, Rect2(floor_point - Vector2(35, 43), Vector2(70, 58)), false)
		var ore := state.ore_at(cell)
		if ore != "":
			draw_texture_rect(textures["vein_" + ore], vein_bounds(cell), false, Color("#aa867791"))


func vein_bounds(cell: Vector2i) -> Rect2:
	var tile := tile_for(cell)
	var height := clampf(tile.size.y * .86, 29.0, 48.0)
	var dimensions := Vector2(height * 1.54, height)
	var base := track_point(cell) + Vector2(23.0, -1.0)
	return Rect2(base - dimensions * Vector2(.5, 1), dimensions)


func draw_mine_lifts(rows: Vector2i) -> void:
	var lift: Texture2D = textures["lift_guide"]
	for column in State.MINE_COLUMNS:
		for row in range(rows.x, rows.y):
			var cell := Vector2i(column, row)
			if not state.rails.has(state.key(cell)):
				continue
			var point := track_point(cell)
			if row == 0 and state.silo_ore(column) != "":
				draw_texture_rect(lift, Rect2(silo_x(column) - 16, surface_y() - 1.0,
					32, point.y - surface_y() + 5.0), false, Color("#c5ad97"))
			if row + 1 < State.MINE_ROWS and state.rails.has(state.key(cell + Vector2i.DOWN)):
				draw_texture_rect(lift, Rect2(point.x - 16, point.y - 2, 32, mine_cell_size().y + 4),
					false, Color("#c5ad97"))


func silo_x(column: int) -> float:
	return track_point(Vector2i(column, 0)).x + state.silo_shift(column) * mine_cell_size().x


func silo_bounds(column: int, shift := INF) -> Rect2:
	var x := silo_x(column) if is_inf(shift) else track_point(Vector2i(column, 0)).x + shift * mine_cell_size().x
	var ground := Vector2(x, surface_y())
	var height := minf(size.y * .231, surface_y() - 66.0)
	var width := mine_cell_size().x * .81
	var silo := fitted("open_silo", Rect2(ground.x - .5 * width, ground.y - height, width, height))
	silo.position.y = ground.y - silo.size.y + 1.0
	return silo


func draw_mine_surface() -> void:
	for key: String in state.silos:
		var column := int(key)
		var ore := state.silo_ore(column)
		var ground := Vector2(silo_x(column), surface_y())
		var silo := silo_bounds(column)
		draw_ground_shadow(ground, silo.size.x * .93)
		draw_silo(column, ore, silo)
		var amount := state.silo_level(column)
		draw_silo_plaque(ore, ground.x, silo.position.y - 24, "%d / %d" % [amount, State.ORE_CAPACITY])
		if tool == "silo" and silo_preview_existing and silo_preview_column == column:
			draw_ellipse_mark(ground, GOLD)
		elif surface_hover == column and silo_preview_column < 0:
			draw_ellipse_mark(ground, GOLD if tool == "silo" else Color("#ef937c"))
	if tool != "silo" or not cart_ready or silo_preview_existing:
		return
	var column := silo_preview_column if silo_preview_column >= 0 else surface_hover
	if column >= 0 and (silo_preview_column >= 0 or not state.silos.has(str(column))):
		var shift := silo_preview_shift if silo_preview_column >= 0 else surface_shift
		var silo := silo_bounds(column, shift)
		var ground := Vector2(silo.get_center().x, surface_y())
		var has_room := silo_preview_problem() == "" if silo_preview_column >= 0 else state.mine_problem("silo", Vector2i(column, 0), selected_ore, shift) == ""
		var tint := Color(1, .94, .76, .79) if has_room else Color(1, .57, .43, .66)
		draw_texture_rect(textures["open_silo"], silo, false, tint)
		draw_silo_plaque(selected_ore, ground.x, silo.position.y - 24, "معاينة")
		draw_ellipse_mark(ground, GOLD if has_room else Color("#ef937c"))


func draw_ground_shadow(point: Vector2, span: float) -> void:
	draw_texture_rect(ground_shade, Rect2(point - Vector2(span * .5, 4), Vector2(span, 10)), false)


func draw_silo_plaque(ore: String, x: float, y: float, amount: String) -> void:
	var area := Rect2(x - 46.5, y, 93, 20)
	draw_style_box(plaque, area)
	paint_prop(ore, Rect2(area.position + Vector2(74, 2), Vector2(16, 16)))
	center_text(State.ORE_NAMES[ore], Rect2(area.position + Vector2(48, 0), Vector2(27, 20)), PALE, 11)
	center_text(amount, Rect2(area.position + Vector2(2, 0), Vector2(46, 20)), PALE, 10)


func draw_ellipse_mark(point: Vector2, tone: Color) -> void:
	var points := PackedVector2Array()
	for segment in 33:
		var angle := float(segment) * TAU / 32.0
		points.append(point + Vector2(cos(angle) * 20.0, sin(angle) * 5.8))
	draw_polyline(points, tone, 2.0, true)


func draw_silo(column: int, ore: String, area: Rect2) -> void:
	draw_texture_rect(textures["open_silo"], area, false)
	var ratio := clampf(float(silo_display.get(str(column), state.silo_level(column))) / State.ORE_CAPACITY, 0.0, 1.0)
	if ratio <= 0.0:
		return
	var chamber := Rect2(area.position + area.size * Vector2(.156, .36), area.size * Vector2(.688, .574))
	var fill_height := chamber.size.y * ratio
	var texture: Texture2D = textures["stored_" + ore]
	var image_size := texture.get_size()
	var fill := Rect2(chamber.position.x, chamber.end.y - fill_height, chamber.size.x, fill_height)
	var region := Rect2(Vector2.ZERO, Vector2(image_size.x, image_size.y * lerpf(.085, 1.0, ratio)))
	draw_texture_rect_region(texture, fill, region)


func paint_prop(name_value: String, area: Rect2, aspect := true) -> void:
	var texture: Texture2D = textures[name_value]
	if texture == null:
		return
	if aspect:
		area = fitted(name_value, area)
	draw_texture_rect(texture, area, false)


func fitted(name_value: String, area: Rect2) -> Rect2:
	var image_size: Vector2 = textures[name_value].get_size()
	var fitted_size := image_size * minf(area.size.x / image_size.x, area.size.y / image_size.y)
	return Rect2(area.get_center() - fitted_size * .5, fitted_size)


func center_text(caption: String, area: Rect2, color: Color, font_size: int) -> void:
	var line := TextLine.new()
	line.direction = TextServer.DIRECTION_AUTO
	line.add_string(caption, font, font_size)
	var offset := (area.size - line.get_size()) * .5
	line.draw(get_canvas_item(), area.position + offset, color)
