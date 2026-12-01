extends Node

const Economy = preload("res://game/economy.gd")
const Industry = preload("res://game/industry.gd")
const ExtractionMap = preload("res://game/extraction_map.gd")
const OilFieldView = preload("res://game/oil_field_view.gd")
const View = preload("res://game/basin_view.gd")
const ClockScript = preload("res://offline_clock.gd")
const CAIRO = preload("res://game/fonts/Cairo.ttf")
const NATIVE_TITLE := "الذهب الأسود والحقول الخضراء"
const SEED_NAMES := {
	"apple": "تفاح", "orange": "برتقال",
	"cucumber": "خيار",
	"field": "قمح", "cornfield": "ذرة", "potato": "بطاطا", "tomato": "طماطم",
	"carrot": "جزر", "cabbage": "ملفوف", "sunflower": "دوّار الشمس",
}
const NAMES := {
	"apple": "حقل تفاح", "orange": "حقل برتقال",
	"cucumber": "حقل خيار",
	"fire_station": "مركز إطفاء",
	"hub":"مستودع الإمداد", "pumpjack":"مضخة نفط", "tank":"خزان نفط خام", "refinery":"مصفاة النفط", "fuel_station":"محطة وقود",
	"drill":"حفّارة عميقة", "solar":"ألواح شمسية", "diesel_generator":"محطة كهرباء", "wind_turbine":"مولّد رياح", "battery":"مخزن طاقة", "house":"بيت", "market":"سوق", "road":"طريق", "school":"مدرسة", "hospital":"مستشفى", "apartments":"عمارة سكنية", "park":"حديقة",
	"intake":"مضخة النهر", "water_tank":"خزان ماء", "field":"حقل قمح", "cornfield":"حقل ذرة",
	"grain_silo":"صومعة الحبوب", "workshop":"معمل", "tunnel":"نفق", "mine_site":"منجم المعادن", "oilfield_site":"حقل النفط",
	"potato":"حقل بطاطا", "tomato":"حقل طماطم", "carrot":"حقل جزر", "cabbage":"حقل ملفوف", "sunflower":"حقل دوّار الشمس",
	"cow_pen":"حظيرة الأبقار", "sheep_pen":"مرعى الأغنام", "horse_pen":"إسطبل الخيول",
	"llama_pen":"مرعى اللاما", "zebra_pen":"مرعى الحمار الوحشي", "chicken_pen":"قنّ الدجاج",
	"silo_iron":"مخزن الحديد", "silo_copper":"مخزن النحاس", "silo_gold":"مخزن الذهب", "silo_coal":"مخزن الفحم"
}
var town := Economy.new()
var river_layout := false
var save_path := Economy.SAVE_PATH
var view: Node3D
var resource_values: Dictionary = {}
var coverage_meter: ProgressBar
var coverage_label: Label
var sidebar_buttons: Array[Button] = []
var ore_counters: Dictionary = {}
var city_power: Dictionary = {}
var extraction_power: Dictionary = {}
var product_icons: Dictionary = {}
var ore_icons: Dictionary = {}
var industry_overlay: ColorRect
var industry_title: Label
var industry_choices: Dictionary = {}
var warehouse_page_row: HBoxContainer
var warehouse_tabs: Dictionary = {}
var warehouse_grids: Dictionary = {}
var warehouse_amounts: Dictionary = {}
var warehouse_page := "city"
var pen_tool := ""
var pen_edit_site := ""
var pen_build_hint: Label
var pen_first := Vector2.INF
var industry_catalog: GridContainer
var industry_controls: HBoxContainer
var industry_inputs: Dictionary = {}
var industry_storage: HBoxContainer
var industry_residue: Label
var industry_recipe_info: Label
var industry_status: Label
var industry_start: Button
var industry_stop: Button
var industry_oil: Button
var industry_sell: Button
var industry_site := ""
var industry_recipe := "steel"
var refinery_overlay: ColorRect
var refinery_status_label: Label
var refinery_products: Dictionary = {}
var refinery_sell: Button
var refinery_site := ""
var refinery_product := "gasoline"
var build_confirm_caption: Label
var build_confirm_materials: HBoxContainer
var catalog_materials: Dictionary = {}
var day_label: Label
var day_art: TextureRect
var compact_power_label: Button
var frame_counter: PanelContainer
var frame_counter_label: Label
var draw_counter_label: Label
var last_frame_usec := 0
var counter_update_usec := 0
var longest_frame_usec := 0
var tabs: Array[Button] = []
const UI_ICONS := "res://game/ui/game_ui_icons.png"
const REFINERY_ICONS := "res://game/ui/refinery-products.png"
const CIVIC_ICON_IDS := {0: "land", 1: "hammer", 2: "pylon", 3: "wheat", 4: "gear", 5: "road", 9: "water", 10: "coin", 11: "oil", 12: "ore", 13: "bolt"}
const DOCK_BUTTON_SIZE := Vector2(49, 48)
const SIDEBAR_BUTTON_SIZE := Vector2(35, 31)
const DOCK_BUTTON_GAP := 2
var road_shortcut: Button

const GOLD := Color("#efbd68")
const INK := Color("#1d211f")
const TEXT := Color("#f2eadc")
const MUTED := Color("#c0c9c6")
var detail: Label
var page_title: Label
var page_hint: Label
const PAGE_TITLES := ["شراء الأراضي", "تخطيط المناطق", "شبكة المدينة", "الزراعة", "الإدارة والتجارة", "سكان المدينة", "تنبيهات المدينة", "إنجازات المدينة", "مهام المدينة", "إحصاءات المدينة"]
var zone_brush := "off"
var draft: Array[String] = []
var draft_size := Vector2i.ZERO
var link_target := ""
var demolition: ConfirmationDialog
var demolition_id := ""
var control_state := ""
var crop_status: HBoxContainer
var crop_caption: Label
var crop_meter: ProgressBar
var crop_art: TextureRect
const CORN_ART := "res://game/ui/corn_icon.png"
var land_art: TextureRect
var harvest_slot: HBoxContainer
var seed_drag := ""
var seed_previous := Vector2.ZERO
var seeded_sites := {}
var action_sheet: PanelContainer
var action_scroll: ScrollContainer
var action_body: MarginContainer
var action_title_row: HBoxContainer
var city_column: VBoxContainer
var field_column: VBoxContainer
var confirm_column: VBoxContainer
var confirm_bar: HBoxContainer
var confirm_action: Button
var selection_info: Label
var pan_tool := false
var menu_open := false
var hud: Control
var game_frame: Control
var extraction_overlay: ColorRect
var extraction_map: Control
var oil_field: OilFieldView
var extraction_head: Label
var extraction_resources: Array[Label] = []
var extraction_storage_art: TextureRect
var extraction_hint_panel: PanelContainer
var extraction_hint: Label
var extraction_note := ""
var extraction_notice: Timer
var extraction_tools: HBoxContainer
var extraction_mine_navigation: HBoxContainer
var extraction_oil_navigation: HBoxContainer
var extraction_oil_pan: Button
var extraction_silo_palette: HBoxContainer
var extraction_silo_actions: HBoxContainer
var extraction_silo_confirm: Button
var extraction_hints := ""
var extraction_lease: Button
var extraction_transfer: Button
var extraction_buttons: Dictionary = {}
var extraction_page := ""
var extraction_directory := false
var extraction_tool := ""
var extraction_ore := "iron"
var extraction_ore_buttons: Dictionary = {}
var extraction_controls: Array = []
var starter_hint: Button
var system_overlay: ColorRect
var system_page := ""
var system_title: Label
var offline_overlay: ColorRect
var offline_progress: ProgressBar
var system_body: HBoxContainer
var settings := ConfigFile.new()
var settings_path := "user://settings.cfg"
const DEFAULT_GRAPHICS_QUALITY := 1
const GRAPHICS_QUALITIES := ["منخفضة · 60٪", "متوسطة · 80٪", "عالية · 100٪"]
const FRAME_RATE_LIMITS := [0, 30, 60, 90, 120]
const MENU_ART := "res://game/ui/system_menu_icons.png"
var pending_build := ""
var preview_variant := -1
var build_facing := 0
var build_dragging := false
var build_ground := Vector3.ZERO
var build_drag_offset := Vector3.ZERO
var pending_build_visual := ""
const BUILD_CHOICES := ["house", "apartments", "school", "hospital", "fire_station", "workshop", "park", "market", "solar", "tank", "refinery", "fuel_station"]
const IRRIGATION_BUILD_TAB := 3
const ENERGY_BUILD_TAB := 4
const SILO_BUILD_TAB := 5
const ENERGY_BUILDINGS := ["solar", "wind_turbine", "diesel_generator", "battery"]
var build_tab := 0
var build_card: PanelContainer
var build_tabs: Array[Button] = []
var build_pages: Array[Control] = []
var build_scroll: ScrollContainer
var build_drawer: VBoxContainer
var build_drawer_motion: Tween
var build_tools: Dictionary = {}
var build_confirm: HBoxContainer
var build_confirm_action: Button
var road_confirm: HBoxContainer
var road_confirm_action: Button
var road_turn: Button
var road_tool_hint: Label
var zone_tool_hint: Label
var road_pan_action: Button
var road_started := false
var road_dragging := false
var road_start := Vector2i.ZERO
var road_end := Vector2i.ZERO
var road_x_first := true
var road_manual_turn := false
var road_error := ""
var road_route: Array[Vector2i] = []
var road_detour_graph: AStar2D
var road_detour_points: Dictionary = {}
var road_detour_key: Array = []
var button_skins := {}
var message: Label
var actions: HFlowContainer
var goods_sale: Button
var selected := "1"
var mode := 4
var first_endpoint := ""
var first_link_pipe: Dictionary = {}
var pressed_link_source := ""
var pressed_pipe: Dictionary = {}
enum NetworkTool { POWER, OIL, IRRIGATION }
var network_tool := NetworkTool.POWER
var link_issue := ""
var power_cut_mode := false
var power_cut_wire: Dictionary = {}
var elapsed := 0.0
var autosave_due_at := -1
var construction_save_pending := false
var autosave_writer := Thread.new()
var ready_to_play := false
var backgrounded := false
var pointer_start := Vector2.ZERO
var pointer_last_map := Vector2.ZERO
var pointer_moved := false
var camera_drag_captured := false
var queued_camera_pan := Vector2.ZERO
var pending_map_point := Vector2.ZERO
var map_motion_pending := false
var pinch_motion_pending := false
var camera_moved_until := 0
var city_render_scale := 1.0
var map_ui: Array[Control] = []
var last_network_preview := ""
var last_preview_pipe: Dictionary = {}
var last_zone_selection := Vector2i(-2, -2)
var mouse_active := false
var mobile_input := OS.has_feature("mobile")
var touches: Dictionary = {}
var pinching := false
var pinch_distance := 0.0
var pinch_midpoint := Vector2.ZERO


func _ready() -> void:
	get_window().title = NATIVE_TITLE
	river_layout = "--river-layout" in OS.get_cmdline_user_args()
	var valley_city := "--valley-city" in OS.get_cmdline_user_args()
	if valley_city:
		save_path = "user://valley-city-v4.json"
	if river_layout:
		save_path = "user://river-town-v1.json"
		selected = "9"
		mode = 3
		menu_open = true
	view = View.new()
	view.reference_layout = river_layout
	add_child(view)
	build_ui()
	load_settings()
	view.prepare_building_art()
	await get_tree().process_frame
	await get_tree().process_frame
	view.release_building_art()
	var checkpoint: int = int(Time.get_unix_time_from_system())
	var saved := read_save()
	var catchup := 0
	if not saved.is_empty():
		town.restore(saved)
		if not river_layout:
			town.setup_extraction_sites()
		var result: Dictionary = await replay_offline(int(saved.utc), checkpoint)
		catchup = result.simulated_seconds
		checkpoint = result.checkpoint_utc
		if valley_city:
			preload("res://game/valley_city.gd").densify_neighborhoods(town)
			preload("res://game/valley_city.gd").add_solar_expansion(town)
			preload("res://game/valley_city.gd").add_night_district(town)
			preload("res://game/valley_city.gd").add_livestock_ranch(town)
			preload("res://game/valley_city.gd").move_mine_to_northern_edge(town)
		write_save(checkpoint)
	elif valley_city:
		preload("res://game/valley_city.gd").populate(town)
		write_save(checkpoint)
	elif river_layout:
		seed_river_town()
	else:
		town.setup_extraction_sites()
	town.refresh_service_connections()
	ready_to_play = true
	view.redraw_links(town)
	refresh() 
	if catchup > 0:
		message.text = "استمرت البلدة بالعمل %s أثناء غيابك." % duration(catchup)
		message.show()

func seed_river_town() -> void:
	town.legacy_starter_road = true
	var buildings := {"0":"tank","1":"pumpjack","4":"hub","6":"house","8":"hospital",
		"9":"field","10":"cornfield","27":"intake"}
	for id: String in buildings:
		var plot: Dictionary = town.plots[id]
		plot.owned = true
		plot.kind = buildings[id]
	town.plots["1"].survey = true
	town.plots["1"].work = 8
	town.plots["9"].growth = 56
	town.plots["10"].growth = 49
	town.grid["4:6"] = ["4","6"]
	town.grid["4:8"] = ["4","8"]
	town.stock.cash = 1875
	town.seed_crude(112)
	town.stock.water = 95
	town.stock.fuel = 90
	town.simulate()


func read_save() -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(save_path)) if FileAccess.file_exists(save_path) else null
	if parsed is Dictionary and parsed.has("utc") and parsed.get("stock") is Dictionary and parsed.get("plots") is Dictionary:
		return parsed
	return {}


func write_save(checkpoint: int = 0) -> void:
	finish_autosave(true)
	var time := checkpoint if checkpoint > 0 else int(Time.get_unix_time_from_system())
	var previous := read_save()
	time = maxi(int(previous.get("utc", 0)), time)
	if not save_checkpoint(save_path, time):
		push_warning("The save checkpoint could not be committed.")
	else:
		autosave_due_at = -1
		construction_save_pending = false


func save_checkpoint(path: String, timestamp: int) -> bool:
	return store_checkpoint(path, town.snapshot(timestamp))


static func store_checkpoint(path: String, snapshot: Dictionary) -> bool:
	var pending := path + ".tmp"
	var file := FileAccess.open(pending, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(snapshot))
	var stored := file.get_error() == OK
	file.close()
	return stored and DirAccess.rename_absolute(pending, path) == OK


func queue_autosave() -> void:
	if autosave_writer.is_started():
		return
	# The worker owns this copy. The city can keep editing its live dictionaries.
	var snapshot := town.snapshot(int(Time.get_unix_time_from_system()), true)
	var path := ProjectSettings.globalize_path(save_path)
	autosave_due_at = -1
	if autosave_writer.start(store_autosave.bind(path, snapshot)) != OK:
		push_warning("The autosave could not start.")
	else:
		construction_save_pending = false


static func store_autosave(path: String, snapshot: Dictionary) -> bool:
	if FileAccess.file_exists(path):
		var previous: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if previous is Dictionary:
			snapshot.utc = maxi(int(snapshot.utc), int(previous.get("utc", 0)))
	return store_checkpoint(path, snapshot)


func finish_autosave(wait := false) -> void:
	if not autosave_writer.is_started() or (not wait and autosave_writer.is_alive()):
		return
	if not bool(autosave_writer.wait_to_finish()):
		push_warning("The autosave could not be committed.")


func _exit_tree() -> void:
	finish_autosave(true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT and ready_to_play:
		reset_city_pointer()
	if what == NOTIFICATION_APPLICATION_PAUSED and ready_to_play:
		write_save()
		backgrounded = true
		ready_to_play = false
		reset_city_pointer()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST and ready_to_play:
		write_save()
	elif what == NOTIFICATION_APPLICATION_RESUMED and backgrounded:
		backgrounded = false
		resume_game()


func reset_city_pointer() -> void:
	touches.clear()
	mouse_active = false
	seed_drag = ""
	seeded_sites.clear()
	pinching = false
	pinch_motion_pending = false
	cancel_map_pointer()
	road_dragging = false


func resume_game() -> void:
	ready_to_play = false
	var saved := read_save()
	if not saved.is_empty():
		var result := await replay_offline(int(saved.utc), int(Time.get_unix_time_from_system()))
		write_save(result.checkpoint_utc)
		if result.simulated_seconds > 0:
			message.text = "استمرت البلدة بالعمل %s أثناء غيابك." % duration(result.simulated_seconds)
	ready_to_play = true
	refresh(false)


func replay_offline(checkpoint: int, now: int) -> Dictionary:
	var wait_seconds: int = ClockScript.elapsed_seconds(checkpoint, now)
	var progress := Callable()
	if wait_seconds > ClockScript.BATCH_SECONDS:
		offline_progress.value = 0
		offline_overlay.show()
		get_viewport().disable_3d = true
		progress = func(advanced: int, total: int):
			offline_progress.value = 100.0 * advanced / total
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
	var checkpoints := {}
	var result: Dictionary = await ClockScript.replay(get_tree(), checkpoint, now, town.offline_step(), progress,
		town.skip_repeated_days.bind(checkpoints), Economy.SOLAR_CYCLE_TICKS)
	if offline_overlay.visible:
		get_viewport().disable_3d = false
	offline_overlay.hide()
	return result


func _process(delta: float) -> void:
	update_frame_counter()
	finish_autosave()
	if not ready_to_play or system_page != "" or extraction_page != "":
		update_touch_render_scale(false)
	if not ready_to_play or system_page != "":
		return
	if extraction_page != "":
		elapsed += delta
		while elapsed >= 1.0:
			elapsed -= 1.0
			town.simulate()
			refresh_extraction()
			if town.tick % 5 == 0:
				autosave_due_at = town.tick
		if autosave_due_at >= 0:
			queue_autosave()
		return
	flush_map_motion()
	apply_camera_pan()
	view.camera_is_moving = Time.get_ticks_msec() < camera_moved_until
	update_touch_render_scale(Engine.max_fps == 120 and view.camera_is_moving
		and not touches.is_empty() and (camera_drag_captured or pinching))
	view.place_utility_alerts()
	elapsed += delta
	var had_city_tick := elapsed >= 1.0
	while elapsed >= 1.0:
		elapsed -= 1.0
		view.town_life.delay_pickup_if_needed(town)
		view.town_life.delay_freight_if_needed(town)
		town.simulate()
		refresh(false)
		if town.tick % 5 == 0 and autosave_due_at < 0:
			autosave_due_at = town.tick
	var moving_map := (mouse_active or not touches.is_empty()) and (pointer_moved or pinching)
	var started_site := pending_build_visual != ""
	if started_site:
		if not view.props.has(pending_build_visual) and town.plots[pending_build_visual].work > 0:
			view.begin_build_visual(town, pending_build_visual)
		pending_build_visual = ""
		refresh(false)
	if not started_site and not had_city_tick and autosave_due_at >= 0 and (construction_save_pending or not moving_map or town.tick - autosave_due_at >= 10):
		queue_autosave()
	view.animate_construction(town, elapsed)
	view.town_life.animate_grain_truck(town, elapsed, delta)
	view.town_life.animate_freight(town, elapsed, delta)
	view.town_life.update_pedestrian_detail()
	view.town_life.resolve_traffic(delta)
	view.town_life.farm_workers.animate(town, elapsed, delta, view.town_life.grain_truck)
	view.update_day_night(town.tick, elapsed)


func update_frame_counter() -> void:
	if frame_counter == null or not frame_counter.visible:
		return
	var now := Time.get_ticks_usec()
	if last_frame_usec > 0:
		longest_frame_usec = maxi(longest_frame_usec, now - last_frame_usec)
	last_frame_usec = now
	if now < counter_update_usec:
		return
	frame_counter_label.text = "%d FPS  ·  %d ms" % [Engine.get_frames_per_second(), roundi(longest_frame_usec / 1000.0)]
	draw_counter_label.text = "%d Draws  ·  %s Prims" % [
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		grouped_amount(int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))]
	longest_frame_usec = 0
	counter_update_usec = now + 500000


func surface(fill: Color, edge: Color, radius: int, padding: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	style.content_margin_left = padding
	style.content_margin_right = padding
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	return style


func panel(parent: Control, compact := false) -> VBoxContainer:
	var border := PanelContainer.new()
	var style := surface(Color("#162226"), Color("#415356"), 13, 10)
	style.content_margin_top = 7 if compact else 8
	style.content_margin_bottom = 7 if compact else 8
	style.shadow_color = Color(0.04, 0.06, 0.06, .36)
	style.shadow_size = 5
	style.shadow_offset = Vector2(0, 2)
	border.add_theme_stylebox_override("panel", style)
	parent.add_child(border)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 5)
	border.add_child(content)
	return content


func label(parent: Control, caption: String, size: int, tint := TEXT) -> Label:
	var item := Label.new()
	item.text = caption
	item.add_theme_font_size_override("font_size", size)
	item.add_theme_color_override("font_color", tint)
	item.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(item)
	return item


func civic_art(asset: String) -> Texture2D:
	return load("res://game/ui/civic/%s.png" % asset)


func civic_skin(asset: String, edges: Vector4, padding: Vector4) -> StyleBoxTexture:
	if button_skins.has(asset):
		return button_skins[asset]
	var style := StyleBoxTexture.new()
	style.texture = civic_art(asset)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		style.set_texture_margin(side, edges[side])
		style.set_content_margin(side, padding[side])
	button_skins[asset] = style
	return style


func action_skin(tile: bool, state: int) -> StyleBoxTexture:
	var asset: String = ["tile" if tile else "action", "selected", "disabled", "pressed"][state]
	return civic_skin(asset, Vector4(9, 9, 9, 10), Vector4(6, 3, 6, 5))


func card_skin() -> StyleBoxTexture:
	return civic_skin("card", Vector4(10, 34, 10, 11), Vector4(10, 3, 10, 10))



func reference_face(item: Button, art: String, caption: String, extent: Vector2) -> void:
	item.accessibility_name = caption
	item.tooltip_text = caption
	item.text = ""
	item.icon = null
	item.custom_minimum_size = extent
	var face := picture(item, civic_art("ref_" + art), Vector2.ZERO)
	face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	item.set_meta("face", face)
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		item.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	item.button_down.connect(func(): face.self_modulate = Color("#bcbcbc"))
	item.button_up.connect(func(): face.self_modulate = Color.WHITE)
	style_button(item, false)


func style_button(item: BaseButton, active: bool) -> void:
	item.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	if item.has_meta("face"):
		item.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		return
	var tile: bool = item.get_meta("tile", false)
	var idle := action_skin(tile, 0)
	item.add_theme_stylebox_override("normal", idle)
	item.add_theme_stylebox_override("hover", idle)
	item.add_theme_stylebox_override("pressed", action_skin(tile, 3))
	item.add_theme_stylebox_override("hover_pressed", action_skin(tile, 3))
	item.add_theme_stylebox_override("disabled", action_skin(tile, 2))
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		item.add_theme_color_override(key, Color("#ffe4ab") if active else TEXT)
	item.add_theme_constant_override("outline_size", 2)
	item.add_theme_color_override("font_outline_color", Color("#30251e"))
	item.add_theme_color_override("font_disabled_color", TEXT)


func button(parent: Control, caption: String, action: Callable, height := 44, primary := false) -> Button:
	var item := Button.new()
	item.text = caption
	item.custom_minimum_size.y = height
	item.add_theme_font_size_override("font_size", 13)
	style_button(item, primary)
	item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if action.is_valid():
		item.pressed.connect(action)
	parent.add_child(item)
	return item


func header_close(parent: Control, action: Callable) -> void:
	var item := button(parent, "×", action, 20)
	item.custom_minimum_size.x = 25
	item.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	item.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	item.tooltip_text = "إغلاق"
	item.accessibility_name = item.tooltip_text
	item.add_theme_font_size_override("font_size", 17)
	for state: String in ["normal", "hover", "pressed"]:
		var fill := Color.TRANSPARENT if state == "normal" else Color("#485459")
		var skin := surface(fill, Color.TRANSPARENT, 5, 0)
		skin.content_margin_top = 0
		skin.content_margin_bottom = 0
		item.add_theme_stylebox_override(state, skin)
	for key: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		item.add_theme_color_override(key, Color("#fff0d1"))


func crop_icon(kind: String) -> Texture2D:
	if kind in ["apple", "orange"]:
		return load("res://game/ui/crops/%s.svg" % kind) as Texture2D
	if kind == "cucumber":
		return load("res://game/ui/crops/cucumber.svg") as Texture2D
	if kind == "cornfield":
		return load(CORN_ART) as Texture2D
	if kind in Economy.CROP_KINDS and kind != "field":
		return load("res://game/ui/crops/%s.png" % kind)
	return game_icon(3)


func game_icon(index: int) -> Texture2D:
	if CIVIC_ICON_IDS.has(index):
		return civic_art(CIVIC_ICON_IDS[index])
	var source := load(UI_ICONS) as Texture2D
	var columns := [61, 380, 730, 1080, 1400]
	var rows := [8, 278, 551, 816, 1067]
	var x := index % 4
	var y := floori(index / 4.0)
	var atlas := AtlasTexture.new()
	atlas.atlas = source
	atlas.region = Rect2(columns[x], rows[y], columns[x + 1] - columns[x], rows[y + 1] - rows[y])
	atlas.filter_clip = true
	return atlas


func icon_button(parent: Control, caption: String, icon_id: int, action: Callable, height: int,
		primary := false, tile := false) -> Button:
	var item := button(parent, caption, action, height, primary)
	item.set_meta("tile", tile)
	item.icon = game_icon(icon_id)
	item.expand_icon = true
	item.add_theme_constant_override("icon_max_width", 34 if tile else 25)
	if tile:
		item.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		item.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		item.add_theme_constant_override("h_separation", 0)
		item.add_theme_font_size_override("font_size", 12)
	style_button(item, primary)
	return item


func top_hud_chip() -> StyleBoxFlat:
	var style := surface(Color("#171e20"), Color("#756b56"), 9, 8)
	style.content_margin_top = 2
	style.content_margin_bottom = 3
	return style


func resource_header(parent: Control) -> void:
	var header := HBoxContainer.new()
	header.layout_direction = Control.LAYOUT_DIRECTION_LTR
	header.add_theme_constant_override("separation", 5)
	parent.add_child(header)
	var summary: Button
	var power: Button
	var arrow: TextureRect
	var keys := ["ore", "steel", "oil", "crop", "water", "cash", "power"]
	var art := ["ore", "steel", "oil", "grain", "water", "coin", "bolt"]
	var names := ["مخزون المعادن", "مخزون الفولاذ", "النفط الخام", "المحاصيل", "الماء المخزّن", "خزينة المدينة", "تفاصيل الكهرباء"]
	for n in keys.size():
		var key: String = keys[n]
		var chip := button(header, "", Callable(), 25)
		chip.tooltip_text = names[n]
		chip.accessibility_name = names[n]
		chip.size_flags_stretch_ratio = 1.4 if key == "cash" else 1.0
		for state in ["normal", "hover", "pressed"]:
			var skin := surface(Color("#171e20") if state == "normal" else Color("#283337"), Color("#756b56"), 8, 2)
			skin.content_margin_top = 0
			skin.content_margin_bottom = 0
			chip.add_theme_stylebox_override(state, skin)
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.layout_direction = Control.LAYOUT_DIRECTION_LTR
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 4)
		chip.add_child(row)
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var compact_icon := key in ["water", "oil", "crop", "power"]
		var icon := picture(row, civic_art(art[n]), Vector2(16, 13 if compact_icon else 16))
		if compact_icon:
			icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var count := label(row, "", 11, TEXT)
		count.text_direction = Control.TEXT_DIRECTION_LTR
		count.autowrap_mode = TextServer.AUTOWRAP_OFF
		count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		resource_values[key] = count
		var minimum_width := 84.0 if key == "cash" else 53.0
		chip.custom_minimum_size.x = minimum_width
		row.minimum_size_changed.connect(func():
			chip.custom_minimum_size.x = maxf(minimum_width, row.get_combined_minimum_size().x + 12.0))
		if key == "ore":
			arrow = picture(row, civic_art("down"), Vector2(8, 6))
			summary = chip
		elif key == "power":
			power = chip
		else:
			picture(row, civic_art("ref_plus"), Vector2(13, 13))
			match key:
				"steel": chip.pressed.connect(open_industry)
				"oil": chip.pressed.connect(open_extraction_directory)
				"crop": chip.pressed.connect(toggle_menu.bind(3))
				"water": chip.pressed.connect(open_irrigation_tool)
				"cash": chip.pressed.connect(toggle_menu.bind(9))
	compact_power_label = power
	var details_column := hud_column(Control.PRESET_TOP_RIGHT, Vector2(-389, 78), 380)
	var detail_panel := panel(details_column)
	var ores := HBoxContainer.new()
	ores.layout_direction = Control.LAYOUT_DIRECTION_RTL
	detail_panel.add_child(ores)
	for ore: String in Economy.Extraction.ORES:
		ore_counters[ore] = ore_counter(ores, ore, TEXT, 15)
	var power_details := VBoxContainer.new()
	detail_panel.add_child(power_details)
	city_power = make_power_metrics(power_details, true)
	var shell := detail_panel.get_parent() as PanelContainer
	map_ui.append(shell)
	shell.add_theme_stylebox_override("panel", top_hud_chip())
	shell.hide()
	summary.pressed.connect(func(): toggle_hud_details(shell, ores, power_details))
	power.pressed.connect(func(): toggle_hud_details(shell, power_details, ores))
	shell.visibility_changed.connect(func(): arrow.flip_v = shell.visible and ores.visible)
	ores.visibility_changed.connect(func(): arrow.flip_v = shell.visible and ores.visible)


func toggle_hud_details(shell: PanelContainer, target: Control, other: Control) -> void:
	var open := not shell.visible or not target.visible
	target.visible = open
	other.hide()
	shell.visible = open


func make_power_metrics(parent: Control, dark := false) -> Dictionary:
	var row := HBoxContainer.new()
	row.layout_direction = Control.LAYOUT_DIRECTION_RTL
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)
	parent.add_child(row)
	picture(row, game_icon(13), Vector2(14, 17))
	var unit := label(row, "كيلوواط", 11, MUTED if dark else Color("#625840"))
	unit.autowrap_mode = TextServer.AUTOWRAP_OFF
	var metrics := {}
	for metric: String in ["available", "served", "demand", "balance"]:
		var counter := label(row, "", 11, TEXT if dark else INK)
		counter.mouse_filter = Control.MOUSE_FILTER_PASS
		counter.autowrap_mode = TextServer.AUTOWRAP_OFF
		counter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		metrics[metric] = counter
	metrics.available.tooltip_text = "قدرة المصادر والبطاريات المتاحة حاليًا."
	metrics.served.tooltip_text = "القدرة المستهلكة فعليًا."
	metrics.demand.tooltip_text = "طلب المباني الجاهزة، ويشمل اللي بعده ينتظر التوصيل."
	metrics.balance.tooltip_text = "الفرق بين الإنتاج المتاح والطلب الكلي."
	return metrics


func refresh_power_metrics(metrics: Dictionary) -> void:
	var balance := town.supply - town.power_demand
	metrics.available.text = "إنتاج متاح %d" % town.supply
	metrics.served.text = "استهلاك %d" % town.served
	metrics.demand.text = "الطلب %d" % town.power_demand
	var dark := metrics == city_power
	var balance_color := TEXT if dark else INK
	if balance > 0:
		metrics.balance.text = "فائض %d" % balance
		balance_color = Color("#a8da90") if dark else Color("#37643b")
	elif balance < 0:
		metrics.balance.text = "نقص %d" % -balance
		balance_color = Color("#ff9985") if dark else Color("#a23521")
	else:
		metrics.balance.text = "متوازن"
	metrics.balance.add_theme_color_override("font_color", balance_color)


func ore_icon(ore: String) -> Texture2D:
	if not ore_icons.has(ore):
		ore_icons[ore] = load("res://game/ui/extraction/%s.png" % ore)
	return ore_icons[ore]


func picture(parent: Control, art: Texture2D, extent: Vector2) -> TextureRect:
	var icon := TextureRect.new()
	icon.texture = art
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.custom_minimum_size = extent
	parent.add_child(icon)
	return icon


func ore_counter(parent: Control, ore: String, tint: Color, icon_size := 18) -> Label:
	var counter := HBoxContainer.new()
	counter.alignment = BoxContainer.ALIGNMENT_CENTER
	counter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	counter.accessibility_name = Economy.Extraction.ORE_NAMES[ore]
	counter.add_theme_constant_override("separation", 4)
	parent.add_child(counter)
	picture(counter, ore_icon(ore), Vector2(icon_size, icon_size))
	var value := label(counter, "", 11, tint)
	value.autowrap_mode = TextServer.AUTOWRAP_OFF
	value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return value


func product_icon(kind: String) -> Texture2D:
	if not product_icons.has(kind):
		var source := load("res://game/ui/industry-products.png") as Texture2D
		var index := Industry.RECIPES.keys().find(kind)
		var column := index % 5
		var row := index / 5
		var left := floori(float(column) * source.get_width() / 5.0)
		var right := floori(float(column + 1) * source.get_width() / 5.0)
		var top := floori(float(row) * source.get_height() / 2.0)
		var bottom := floori(float(row + 1) * source.get_height() / 2.0)
		var art := AtlasTexture.new()
		art.atlas = source
		art.region = Rect2(left, top, right - left, bottom - top)
		art.filter_clip = true
		product_icons[kind] = art
	return product_icons[kind]


func make_industry_panel(parent: Control) -> void:
	industry_overlay = ColorRect.new()
	industry_overlay.color = Color("#121e2444")
	industry_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(industry_overlay)
	industry_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	industry_overlay.hide()
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	industry_overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card := panel(center)
	var shell := card.get_parent() as PanelContainer
	shell.custom_minimum_size.x = 542
	var skin := card_skin()
	shell.add_theme_stylebox_override("panel", skin)
	card.layout_direction = Control.LAYOUT_DIRECTION_RTL
	card.add_theme_constant_override("separation", 3)
	var heading := HBoxContainer.new()
	card.add_child(heading)
	industry_title = label(heading, "إنتاج المعمل", 17, TEXT)
	industry_title.custom_minimum_size.y = 31
	industry_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	industry_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_close(heading, close_industry)

	warehouse_page_row = HBoxContainer.new()
	card.add_child(warehouse_page_row)
	for page: String in ["city", "crops", "animals", "refinery"]:
		var titles := {"city": "منتجات المدينة", "crops": "المحاصيل", "animals": "المواشي", "refinery": "المصفاة"}
		var tab := button(warehouse_page_row, titles[page], select_warehouse_page.bind(page), 34)
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		warehouse_tabs[page] = tab

	var catalog := GridContainer.new()
	industry_catalog = catalog
	catalog.columns = 5
	catalog.add_theme_constant_override("h_separation", 5)
	catalog.add_theme_constant_override("v_separation", 4)
	card.add_child(catalog)
	for kind: String in Industry.RECIPES:
		var entry := button(catalog, "", select_industry_recipe.bind(kind), 69)
		entry.custom_minimum_size.x = 96
		entry.set_meta("tile", true)
		entry.accessibility_name = Industry.RECIPES[kind].name
		var content := VBoxContainer.new()
		content.mouse_filter = Control.MOUSE_FILTER_IGNORE
		content.add_theme_constant_override("separation", 0)
		entry.add_child(content)
		content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		content.offset_top = 4
		content.offset_bottom = -8
		var art := picture(content, product_icon(kind), Vector2(32, 32))
		art.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var caption := label(content, Industry.RECIPES[kind].name, 11, TEXT)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.autowrap_mode = TextServer.AUTOWRAP_OFF
		var badge := PanelContainer.new()
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.layout_direction = Control.LAYOUT_DIRECTION_LTR
		badge.custom_minimum_size.x = 18
		badge.add_theme_stylebox_override("panel", surface(Color("#172126f0"), Color.TRANSPARENT, 6, 2))
		entry.add_child(badge)
		badge.position = Vector2(7, 7)
		var quantity := label(badge, "0", 10, TEXT)
		quantity.autowrap_mode = TextServer.AUTOWRAP_OFF
		quantity.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		industry_choices[kind] = [entry, quantity]

	for page: String in ["city", "crops", "animals", "refinery"]:
		var grid := GridContainer.new()
		grid.columns = 4 if page == "city" else 3
		grid.add_theme_constant_override("h_separation", 12)
		grid.add_theme_constant_override("v_separation", 6)
		card.add_child(grid)
		warehouse_grids[page] = grid
	for kind: String in Industry.RECIPES:
		add_warehouse_row("city", kind, Industry.RECIPES[kind].name, product_icon(kind))
	for kind: String in Economy.CROP_KINDS:
		add_warehouse_row("crops", kind, NAMES[kind].trim_prefix("حقل "), crop_icon(kind))
	add_warehouse_row("crops", "unclassified", "محاصيل غير مصنّفة")
	add_warehouse_row("crops", "residue", "بقايا المحاصيل")
	var animal_titles := {"cow_pen": "الأبقار", "sheep_pen": "الأغنام", "horse_pen": "الخيول",
		"llama_pen": "اللاما", "zebra_pen": "الحمار الوحشي", "chicken_pen": "قنّ الدجاج"}
	for kind: String in Economy.ANIMAL_PENS:
		var job: Dictionary = Economy.ANIMAL_JOBS[kind]
		var art := load("res://game/ui/warehouse/%s.png" % kind) as Texture2D
		add_warehouse_row("animals", kind, animal_titles[kind], art, job.product)
	var refinery_atlas := preload("res://game/ui/refinery-products.png")
	var refinery_cell := refinery_atlas.get_size() / Vector2(4, 2)
	var refinery_index := 0
	for kind: String in Industry.PETROLEUM_PRODUCTS:
		var art := AtlasTexture.new()
		art.atlas = refinery_atlas
		art.region = Rect2(Vector2(refinery_index % 4, refinery_index / 4) * refinery_cell, refinery_cell)
		art.filter_clip = true
		add_warehouse_row("refinery", kind, Industry.PETROLEUM_PRODUCTS[kind], art)
		refinery_index += 1

	industry_storage = HBoxContainer.new()
	industry_storage.custom_minimum_size.y = 24
	industry_storage.add_theme_constant_override("separation", 3)
	card.add_child(industry_storage)
	var storage_title := label(industry_storage, "مخزن المعمل", 11, INK)
	storage_title.autowrap_mode = TextServer.AUTOWRAP_OFF
	storage_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	for ore: String in Economy.Extraction.ORES:
		industry_inputs[ore] = ore_counter(industry_storage, ore, INK)
	industry_residue = label(card, "", 12, INK)
	industry_recipe_info = label(card, "", 12, INK)
	industry_status = label(card, "", 12, Color("#5f5235"))
	var controls := HBoxContainer.new()
	industry_controls = controls
	controls.add_theme_constant_override("separation", 6)
	card.add_child(controls)
	industry_start = button(controls, "تصنيع", commit_industry_recipe, 36, true)
	industry_oil = icon_button(controls, "أنبوب النفط", 11, open_factory_oil, 36)
	industry_stop = button(controls, "إيقاف الإنتاج", stop_industry_recipe, 36)
	industry_sell = button(controls, "بيع وحدة", sell_industry_product, 36)


func add_warehouse_row(page: String, kind: String, title: String, art: Texture2D = null, product := "") -> void:
	var grid: GridContainer = warehouse_grids[page]
	var tile := PanelContainer.new()
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var raised := surface(Color("#faeacd"), Color("#fff7e3"), 11, 9)
	raised.set_border_width_all(2)
	raised.content_margin_top = 6
	raised.content_margin_bottom = 7
	raised.shadow_color = Color("#74502266")
	raised.shadow_size = 3
	raised.shadow_offset = Vector2(0, 2)
	tile.add_theme_stylebox_override("panel", raised)
	grid.add_child(tile)
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 67 if page == "animals" else 55
	row.add_theme_constant_override("separation", 7)
	tile.add_child(row)
	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(copy)
	var caption := label(copy, title, 13, Color("#392815"))
	caption.autowrap_mode = TextServer.AUTOWRAP_OFF
	var amount := label(copy, "", 12, Color("#785119"))
	amount.autowrap_mode = TextServer.AUTOWRAP_OFF
	warehouse_amounts[page + "/" + kind] = amount
	if page == "animals":
		tile.custom_minimum_size.x = 170
		copy.custom_minimum_size.x = 80
		caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		amount.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if product != "":
		var divider := HSeparator.new()
		var line := StyleBoxLine.new()
		line.color = Color("#c0a279")
		divider.add_theme_stylebox_override("separator", line)
		copy.add_child(divider)
		var product_row := HBoxContainer.new()
		copy.add_child(product_row)
		var product_name := label(product_row, Economy.ANIMAL_JOBS[kind].name, 12, Color("#392815"))
		product_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		product_name.autowrap_mode = TextServer.AUTOWRAP_OFF
		product_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var product_amount := label(product_row, "", 15, Color("#975d0b"))
		product_amount.autowrap_mode = TextServer.AUTOWRAP_OFF
		product_amount.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		warehouse_amounts[page + "/" + product] = product_amount
	if art != null:
		picture(row, art, Vector2(64, 64) if page == "animals" else Vector2(42, 42))
	if page == "city":
		var select := Button.new()
		select.flat = true
		select.accessibility_name = title
		tile.add_child(select)
		select.pressed.connect(select_industry_recipe.bind(kind))


func select_warehouse_page(page: String) -> void:
	warehouse_page = page
	for key: String in warehouse_tabs:
		style_button(warehouse_tabs[key], key == page)
	refresh_industry_panel()


func refresh_warehouse_amounts(page: String) -> void:
	match page:
		"city":
			for kind: String in Industry.RECIPES:
				warehouse_amounts["city/" + kind].text = str(town.industry.product_amount(town, kind))
		"crops":
			for kind: String in Economy.CROP_KINDS:
				warehouse_amounts["crops/" + kind].text = str(town.crop_amount(kind))
			warehouse_amounts["crops/unclassified"].text = str(town.unclassified_crops())
			warehouse_amounts["crops/residue"].text = str(town.stock.crop_residue)
		"animals", "refinery":
			var totals := {}
			for id: String in town.plots:
				var kind: String = town.plots[id].kind
				if page == "animals" and kind in Economy.ANIMAL_PENS and town.active(id):
					totals[kind] = int(totals.get(kind, 0)) + 1
					var herd_key := kind + "/herd"
					totals[herd_key] = int(totals.get(herd_key, 0)) + Economy.herd_ages(town.plots[id]).size()
				elif page == "refinery" and kind == "refinery":
					for product: String in Industry.PETROLEUM_PRODUCTS:
						totals[product] = int(totals.get(product, 0)) + town.refinery_product_amount(id, product)
			if page == "animals":
				for kind: String in Economy.ANIMAL_PENS:
					warehouse_amounts["animals/" + kind].text = "%d مبنى · %d رأس" % [
						int(totals.get(kind, 0)), int(totals.get(kind + "/herd", 0))]
					var product: String = Economy.ANIMAL_JOBS[kind].product
					if not product.is_empty():
						warehouse_amounts["animals/" + product].text = str(town.stock[product])
			else:
				for product: String in Industry.PETROLEUM_PRODUCTS:
					warehouse_amounts["refinery/" + product].text = str(totals.get(product, 0))


func open_industry(id := "") -> void:
	if not ready_to_play:
		return
	if id != "" and (town.plots[id].kind != "workshop" or not town.active(id)):
		message.text = "كمّل بناء المعمل حتى تفتح وصفاته."
		refresh(false)
		return
	industry_site = id
	industry_recipe = str(town.plots[id].get("recipe", "")) if id != "" else "steel"
	if not Industry.RECIPES.has(industry_recipe):
		industry_recipe = "steel"
	industry_title.text = "إنتاج المعمل" if id != "" else "مخزون منتجات المدينة"
	industry_overlay.show()
	touches.clear()
	mouse_active = false
	queued_camera_pan = Vector2.ZERO
	cancel_map_pointer()
	select_warehouse_page("city")
	select_industry_recipe(industry_recipe)


func close_industry() -> void:
	industry_overlay.hide()


func select_industry_recipe(kind: String) -> void:
	industry_recipe = kind
	for item: String in industry_choices:
		style_button(industry_choices[item][0], item == kind)
	refresh_industry_panel()


func refresh_industry_panel() -> void:
	if not industry_overlay.visible:
		return
	var has_factory := industry_site != ""
	var page := "city" if has_factory else warehouse_page
	warehouse_page_row.visible = not has_factory
	for key: String in warehouse_grids:
		warehouse_grids[key].visible = not has_factory and key == page
	industry_catalog.visible = has_factory
	if not has_factory and page == "city":
		refresh_warehouse_amounts(page)
	industry_controls.visible = page == "city"
	industry_recipe_info.visible = page == "city"
	industry_status.visible = page == "city"
	if page != "city":
		industry_storage.hide()
		industry_residue.hide()
		refresh_warehouse_amounts(page)
		return
	var plot: Dictionary = town.plots[industry_site] if has_factory else {}
	var recipe: Dictionary = Industry.RECIPES[industry_recipe]
	var running: String = plot.get("recipe", "")
	for kind: String in industry_choices:
		industry_choices[kind][1].text = str(town.industry.product_amount(town, kind))
	var requirements := PackedStringArray()
	for ore: String in recipe.raw:
		requirements.append("%s %d" % [Economy.Extraction.ORE_NAMES[ore], recipe.raw[ore]])
	if recipe.has("residue"):
		requirements.append("بقايا محاصيل %d" % recipe.residue)
	if int(recipe.oil) > 0:
		requirements.append("%d ل نفط" % recipe.oil)
	requirements.append("%d ث" % recipe.seconds)
	requirements.append("الناتج %d" % recipe.output)
	industry_recipe_info.text = " · ".join(requirements)
	industry_storage.visible = has_factory and not recipe.has("residue")
	industry_residue.visible = has_factory and recipe.has("residue")
	if industry_residue.visible:
		industry_residue.text = "بقايا المحاصيل المتوفرة · %d" % town.stock.crop_residue
	industry_start.visible = has_factory
	industry_stop.visible = has_factory
	industry_oil.visible = has_factory and int(recipe.oil) > 0
	industry_start.disabled = industry_recipe == running
	industry_start.text = "تصنيع %s" % recipe.name
	industry_stop.disabled = running == ""
	industry_sell.text = "بيع وحدة · \u2066$%d\u2069" % recipe.sale
	industry_sell.disabled = town.industry.product_amount(town, industry_recipe) == 0
	if has_factory:
		for ore: String in industry_inputs:
			industry_inputs[ore].text = "%s \u2066%d/%d\u2069" % [Economy.Extraction.ORE_NAMES[ore],
				town.industry.factory_stock(plot, ore), Industry.FACTORY_CAPACITY]
		industry_status.text = factory_status(industry_site)
	else:
		industry_status.text = "متوفر للبناء · %s %d" % [recipe.name, town.industry.product_amount(town, industry_recipe)]


func factory_status(id: String) -> String:
	var plot: Dictionary = town.plots[id]
	var job: Dictionary = town.industry.jobs.get("factory:" + id, {})
	if not town.operating(id):
		return town.service_problem(id)
	var kind: String = plot.get("recipe", "")
	if kind == "":
		return "اختَر المنتج واضغط تصنيع."
	var recipe: Dictionary = Industry.RECIPES[kind]
	var action := "تصنيع %s · %d/%d ث" % [recipe.name, int(plot.get("production", 0)), recipe.seconds]
	var residue := int(recipe.get("residue", 0))
	if residue > 0 and int(town.stock.crop_residue) < residue:
		action = "بانتظار بقايا المحاصيل من صومعة الحبوب."
	elif int(recipe.oil) > 0 and town.factory_oil_source(id, int(recipe.oil)) == "":
		action = "بانتظار %d لتر نفط للدفعة." % recipe.oil
	elif not town.industry.recipe_raw_ready(plot, recipe):
		action = "بانتظار الخامات المطلوبة."
	elif town.industry.product_amount(town, kind) + int(recipe.output) > Industry.PRODUCT_CAPACITY:
		action = "مخزون المنتج ممتلئ."
	if job.is_empty():
		return action
	var shipment := "الشاحنة ترجع للمعمل" if job.to == id else "الشاحنة تجمع الخامات"
	if job.cells.is_empty():
		shipment = "الشاحنة تنتظر فتح الطريق"
	return "%s · %s" % [action, shipment]


func commit_industry_recipe() -> void:
	town.set_factory_recipe(industry_site, industry_recipe)
	autosave_due_at = town.tick
	refresh_industry_panel()


func stop_industry_recipe() -> void:
	town.set_factory_recipe(industry_site, "")
	autosave_due_at = town.tick
	refresh_industry_panel()


func sell_industry_product() -> void:
	town.sell_product(industry_recipe)
	autosave_due_at = town.tick
	refresh(false)


func open_factory_oil() -> void:
	close_industry()
	select_mode(2)
	select_network_tool(NetworkTool.OIL)


func make_refinery_panel(parent: Control) -> void:
	refinery_overlay = ColorRect.new()
	refinery_overlay.color = Color("#121e2444")
	refinery_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(refinery_overlay)
	refinery_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	refinery_overlay.hide()
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	refinery_overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card := panel(center)
	var shell := card.get_parent() as PanelContainer
	shell.custom_minimum_size.x = 469
	shell.add_theme_stylebox_override("panel",
		card_skin())
	card.layout_direction = Control.LAYOUT_DIRECTION_RTL
	var heading := HBoxContainer.new()
	card.add_child(heading)
	var title := label(heading, "مشتقات النفط", 17, TEXT)
	title.custom_minimum_size.y = 31
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_close(heading, close_refinery)

	refinery_status_label = label(card, "", 12, INK)
	var products := GridContainer.new()
	products.columns = 4
	products.add_theme_constant_override("h_separation", 5)
	products.add_theme_constant_override("v_separation", 3)
	card.add_child(products)
	var icons := load(REFINERY_ICONS) as Texture2D
	var icon_cell := icons.get_size() / Vector2(4, 2)
	var index := 0
	for kind: String in Industry.PETROLEUM_PRODUCTS:
		var name_text: String = Industry.PETROLEUM_PRODUCTS[kind]
		var entry := button(products, "", select_refinery_product.bind(kind), 82)
		entry.custom_minimum_size.x = 108
		entry.accessibility_name = name_text
		var content := VBoxContainer.new()
		content.mouse_filter = Control.MOUSE_FILTER_IGNORE
		content.add_theme_constant_override("separation", 0)
		entry.add_child(content)
		content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		content.offset_top = 4
		content.offset_bottom = -7
		var icon := AtlasTexture.new()
		icon.atlas = icons
		icon.region = Rect2(Vector2(index % 4, floori(index / 4.0)) * icon_cell, icon_cell)
		icon.filter_clip = true
		picture(content, icon, Vector2(37, 37))
		index += 1
		var caption := label(content, name_text, 11, TEXT)
		caption.autowrap_mode = TextServer.AUTOWRAP_OFF
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var badge := PanelContainer.new()
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.layout_direction = Control.LAYOUT_DIRECTION_LTR
		badge.custom_minimum_size.x = 20
		badge.add_theme_stylebox_override("panel", surface(Color("#172126f0"), Color.TRANSPARENT, 6, 2))
		entry.add_child(badge)
		badge.position = Vector2(7, 7)
		var amount := label(badge, "", 11, TEXT)
		amount.autowrap_mode = TextServer.AUTOWRAP_OFF
		amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		refinery_products[kind] = [entry, amount]

	var controls := HBoxContainer.new()
	card.add_child(controls)
	icon_button(controls, "ربط خزان الخام", 14, open_refinery_oil, 38)
	refinery_sell = button(controls, "بيع المخزون", sell_refinery_product, 38, true)


func open_refinery(id: String) -> void:
	if not ready_to_play or not town.plots.has(id) or town.plots[id].kind != "refinery" or not town.active(id):
		return
	refinery_site = id
	refinery_overlay.show()
	touches.clear()
	mouse_active = false
	queued_camera_pan = Vector2.ZERO
	cancel_map_pointer()
	select_refinery_product("gasoline")


func close_refinery() -> void:
	refinery_overlay.hide()
	refinery_site = ""


func select_refinery_product(kind: String) -> void:
	refinery_product = kind
	for key: String in refinery_products:
		style_button(refinery_products[key][0], key == kind)
	refresh_refinery_panel()


func refresh_refinery_panel() -> void:
	if not refinery_overlay.visible:
		return
	if not town.plots.has(refinery_site) or town.plots[refinery_site].kind != "refinery":
		close_refinery()
		return
	refinery_status_label.text = "\n".join(town.refinery_status(refinery_site))
	for kind: String in refinery_products:
		var amount := town.refinery_product_amount(refinery_site, kind)
		refinery_products[kind][1].text = str(amount)
		refinery_products[kind][0].accessibility_description = "المخزون %d" % amount
	var selected_amount := town.refinery_product_amount(refinery_site, refinery_product)
	refinery_sell.text = "بيع مخزون %s" % Industry.PETROLEUM_PRODUCTS[refinery_product]
	refinery_sell.disabled = selected_amount == 0
	refinery_sell.tooltip_text = "\u2066$%d\u2069" % (selected_amount * int(Industry.PETROLEUM_SALE[refinery_product]))


func sell_refinery_product() -> void:
	if refinery_site != "":
		transact(func(): return town.sell_petroleum_product(refinery_site, refinery_product))


func open_refinery_oil() -> void:
	selected = refinery_site
	close_refinery()
	open_oil_tool()


func material_strip(parent: Control) -> HBoxContainer:
	var line := HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.layout_direction = Control.LAYOUT_DIRECTION_RTL
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_theme_constant_override("separation", 4)
	parent.add_child(line)
	line.hide()
	return line


func show_build_materials(line: HBoxContainer, kind: String, icon_size: int, on_dark := false) -> void:
	var recipe := town.construction_supplies(kind)
	line.visible = not recipe.is_empty()
	if recipe != line.get_meta("recipe", {}):
		line.set_meta("recipe", recipe)
		for child in line.get_children():
			line.remove_child(child)
			child.queue_free()
		var quantities := {}
		for item: String in recipe:
			var chip := HBoxContainer.new()
			chip.layout_direction = Control.LAYOUT_DIRECTION_LTR
			chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
			chip.add_theme_constant_override("separation", 1)
			line.add_child(chip)
			picture(chip, product_icon(item), Vector2(icon_size, icon_size))
			var quantity := label(chip, "×%d" % recipe[item], 10, INK)
			quantity.autowrap_mode = TextServer.AUTOWRAP_OFF
			quantity.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			quantities[item] = quantity
		line.set_meta("quantities", quantities)
	for item: String in recipe:
		var quantity: Label = line.get_meta("quantities")[item]
		var stored := town.industry.product_amount(town, item)
		var enough := stored >= int(recipe[item])
		var color := TEXT if on_dark else INK
		if not enough:
			color = Color("#ffd198") if on_dark else Color("#a43620")
		if quantity.get_theme_color("font_color") != color:
			quantity.add_theme_color_override("font_color", color)


func refresh_catalog_materials() -> void:
	for row: HBoxContainer in catalog_materials:
		if row.get_parent().is_visible_in_tree():
			show_build_materials(row, catalog_materials[row], 10, true)


var drawer_skins: Dictionary = {}


func drawer_skin(asset: String, corner: float) -> StyleBoxTexture:
	if not drawer_skins.has(asset):
		var style := StyleBoxTexture.new()
		style.texture = load("res://game/ui/drawer/%s.png" % asset)
		for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
			style.set_texture_margin(side, corner)
			style.set_content_margin(side, 6 if asset == "panel" else 3)
		drawer_skins[asset] = style
	return drawer_skins[asset]


func build_drawer_button_skin(active: bool, hover := false) -> StyleBoxTexture:
	return drawer_skin("selected" if active else ("hover" if hover else "card"), 9)


func build_list_entry(parent: Control, kind: String, art: Texture2D, action: Callable) -> Button:
	var entry := button(parent, "", action, 40)
	var line := HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.layout_direction = Control.LAYOUT_DIRECTION_RTL
	entry.add_child(line)
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	line.offset_left = 9
	line.offset_top = 2
	line.offset_right = -9
	line.offset_bottom = -7
	picture(line, art, Vector2(21, 21))
	var name_value := "%s · \u2066$%d\u2069" % [NAMES[kind], Economy.TYPES[kind][0]]
	var caption := label(line, name_value, 11, TEXT)
	caption.autowrap_mode = TextServer.AUTOWRAP_OFF
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	catalog_materials[material_strip(line)] = kind
	entry.accessibility_name = name_value
	return entry


func make_build_controls() -> void:
	build_drawer = hud_column(Control.PRESET_BOTTOM_LEFT, Vector2(0, -57), 221)
	var frame := panel(build_drawer)
	build_card = frame.get_parent() as PanelContainer
	build_card.add_theme_stylebox_override("panel", drawer_skin("panel", 16))
	build_card.hide()
	var layout := HBoxContainer.new()
	layout.add_theme_constant_override("separation", 7)
	frame.add_child(layout)
	var tab_row := VBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 4)
	layout.add_child(tab_row)
	var captions := ["مبانٍ", "مناطق", "طرق", "مزرعة", "طاقة", "صوامع", "حظائر"]
	var symbols := [
		preload("res://game/ui/buildings/house.png"), civic_art("land"), civic_art("road"),
		civic_art("wheat"), civic_art("pylon"), preload("res://game/ui/drawer/mineral_store.svg"),
		preload("res://game/ui/drawer/livestock.svg"),
	]
	for index in captions.size():
		var tab := icon_button(tab_row, "", 0, func(): switch_build_tab(index), 29, index == 0, true)
		tab.custom_minimum_size.x = 32
		tab.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
		tab.add_theme_constant_override("icon_max_width", 20)
		tab.tooltip_text = captions[index]
		tab.accessibility_name = captions[index]
		tab.add_theme_stylebox_override("pressed", build_drawer_button_skin(true))
		tab.icon = symbols[index]
		build_tabs.append(tab)
	var scroll := ScrollContainer.new()
	build_scroll = scroll
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(167, 261)
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout.add_child(scroll)
	var card := VBoxContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.layout_direction = Control.LAYOUT_DIRECTION_RTL
	scroll.add_child(card)
	var handle := button(build_card, "‹", close_menu, 27)
	for state in ["normal", "hover", "pressed"]:
		handle.add_theme_stylebox_override(state, drawer_skin("handle", 8))
	handle.set_as_top_level(true)
	handle.custom_minimum_size.x = 21
	handle.tooltip_text = "إغلاق البناء"
	handle.accessibility_name = handle.tooltip_text
	build_drawer.item_rect_changed.connect(func():
		handle.global_position = build_card.global_position + Vector2(build_card.size.x - 1, build_card.size.y * .5 - 13))
	map_ui.append(handle)

	var catalog := VBoxContainer.new()
	catalog.add_theme_constant_override("separation", 3)
	card.add_child(catalog)
	build_pages.append(catalog)
	var buildings := GridContainer.new()
	buildings.columns = 2
	buildings.layout_direction = Control.LAYOUT_DIRECTION_LTR
	buildings.add_theme_constant_override("separation", 3)
	catalog.add_child(buildings)
	for kind: String in BUILD_CHOICES:
		var price := int(Economy.TYPES[kind][0])
		var entry := button(buildings, "", preview_build.bind(kind), 73)
		entry.add_theme_stylebox_override("normal", build_drawer_button_skin(false))
		entry.add_theme_stylebox_override("hover", build_drawer_button_skin(false, true))
		entry.add_theme_stylebox_override("pressed", build_drawer_button_skin(true))
		entry.custom_minimum_size.x = 78
		entry.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		entry.accessibility_name = "%s · $%d" % [NAMES[kind], price]
		entry.tooltip_text = entry.accessibility_name
		var content := VBoxContainer.new()
		content.mouse_filter = Control.MOUSE_FILTER_IGNORE
		entry.add_child(content)
		content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		content.offset_top = 5
		content.offset_bottom = -7
		content.add_theme_constant_override("separation", 0)
		var thumbnail := TextureRect.new()
		thumbnail.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var thumbnail_path := "res://game/ui/buildings/%s.png" % kind
		thumbnail.texture = load(thumbnail_path) as Texture2D if ResourceLoader.exists(thumbnail_path) else game_icon(14)
		thumbnail.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		thumbnail.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		thumbnail.size_flags_vertical = Control.SIZE_EXPAND_FILL
		content.add_child(thumbnail)
		label(content, "$%d" % price, 11, TEXT).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		catalog_materials[material_strip(content)] = kind

	var zone_page := VBoxContainer.new()
	card.add_child(zone_page)
	build_pages.append(zone_page)
	var zones := GridContainer.new()
	zones.columns = 2
	zone_page.add_child(zones)
	var tools := {"housing": ["سكن", 6], "industrial": ["صناعة", 7], "agricultural": ["زراعة", 3], "": ["مسح التخطيط", 15]}
	for key: String in tools:
		var tool := icon_button(zones, tools[key][0], tools[key][1], func(): choose_zone(key), 45)
		if key == "":
			tool.icon = preload("res://game/ui/planning_eraser.svg")
		build_tools[key] = tool
	zone_tool_hint = label(zone_page, "", 12, TEXT)

	var roads := VBoxContainer.new()
	card.add_child(roads)
	build_pages.append(roads)
	var road_tools := HBoxContainer.new()
	roads.add_child(road_tools)
	build_tools["road"] = icon_button(road_tools, "رسم طريق", 5, enable_road_drawing, 44)
	road_pan_action = button(road_tools, "تحريك الخريطة", enable_road_pan, 44)
	road_tool_hint = label(roads, "", 13, TEXT)

	var irrigation_build := VBoxContainer.new()
	card.add_child(irrigation_build)
	build_pages.append(irrigation_build)
	add_farm_build_button(irrigation_build, "intake")
	add_farm_build_button(irrigation_build, "water_tank")
	add_farm_build_button(irrigation_build, "grain_silo")
	label(irrigation_build, "اربط الحقول والصومعة بالطريق حتى تمر شاحنة الحصاد.", 12, TEXT)

	var energy_build := VBoxContainer.new()
	card.add_child(energy_build)
	build_pages.append(energy_build)
	for kind: String in ENERGY_BUILDINGS:
		build_list_entry(energy_build, kind, game_icon(13), preview_build.bind(kind))
	label(energy_build, "وصّل مخزن الطاقة بالشبكة حتى يخزّن فائض الشمس والرياح ويغذّي البلدة وقت النقص.", 12, TEXT)

	var silo_page := VBoxContainer.new()
	card.add_child(silo_page)
	build_pages.append(silo_page)
	var silo_grid := GridContainer.new()
	silo_grid.columns = 2
	silo_page.add_child(silo_grid)
	for kind: String in Industry.SILOS:
		var caption := "%s · \u2066$%d\u2069" % [NAMES[kind], Economy.TYPES[kind][0]]
		var entry := button(silo_grid, caption, preview_build.bind(kind), 40)
		extraction_button_art(entry, ore_icon(Industry.SILOS[kind]))
		entry.add_theme_font_size_override("font_size", 12)
	label(silo_page, "توصل شاحنة المنجم الخام إلى صومعة نوعه عبر الطريق.", 12, TEXT)

	var pen_page := GridContainer.new()
	pen_page.columns = 2
	pen_page.add_theme_constant_override("h_separation", 4)
	pen_page.add_theme_constant_override("v_separation", 4)
	card.add_child(pen_page)
	build_pages.append(pen_page)
	var pen_tools := {
		"fence": ["سياج", "res://game/ui/drawer/pen_fence.svg"],
		"gate": ["بوابة", "res://game/ui/drawer/pen_gate.svg"],
		"shelter": ["مأوى", "res://game/ui/drawer/livestock.svg"],
		"erase": ["إزالة قطعة", "res://game/ui/planning_eraser.svg"],
		"": ["إنهاء التعديل", "res://game/ui/drawer/pen_done.svg"],
	}
	for tool: String in pen_tools:
		var item: Array = pen_tools[tool]
		var entry := pen_icon(pen_page, item[0], item[1], choose_pen_tool.bind(tool))
		if tool != "":
			build_tools["pen_" + tool] = entry
	pen_build_hint = label(pen_page, "", 11, TEXT)
	for kind: String in Economy.ANIMAL_PENS:
		var caption := "%s · \u2066$%d\u2069" % [NAMES[kind], Economy.TYPES[kind][0]]
		pen_icon(pen_page, caption, "res://game/ui/warehouse/%s.png" % kind, preview_irrigation_build.bind(kind))
	pen_icon(pen_page, "مجمّع المواشي", "res://game/ui/drawer/livestock.svg", func(): transact(
		func(): return town.build_livestock_complex(selected)))

	var center := hud_column(Control.PRESET_CENTER_BOTTOM, Vector2(-160, -12), 320)
	center.grow_vertical = Control.GROW_DIRECTION_BEGIN
	build_confirm = construction_commands(center)
	build_confirm_action = button(build_confirm, "", confirm_build, 57, true)
	build_confirm_action.custom_minimum_size.x = 149
	build_confirm_action.size_flags_stretch_ratio = 1.65
	var confirm_content := VBoxContainer.new()
	confirm_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	build_confirm_action.add_child(confirm_content)
	confirm_content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	confirm_content.offset_left = 6
	confirm_content.offset_right = -6
	confirm_content.offset_top = 2
	confirm_content.offset_bottom = -8
	confirm_content.alignment = BoxContainer.ALIGNMENT_CENTER
	confirm_content.add_theme_constant_override("separation", 0)
	build_confirm_caption = label(confirm_content, "", 13, TEXT)
	build_confirm_caption.autowrap_mode = TextServer.AUTOWRAP_OFF
	build_confirm_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	build_confirm_materials = material_strip(confirm_content)
	button(build_confirm, "تدوير ↻", rotate_build, 57)
	button(build_confirm, "إلغاء ×", cancel_build, 57)

	road_confirm = construction_commands(center)
	road_confirm_action = button(road_confirm, "", commit_draft, 45, true)
	road_confirm_action.size_flags_stretch_ratio = 1.65
	road_confirm_action.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	road_confirm_action.custom_minimum_size.x = 137
	road_turn = button(road_confirm, "غيّر الانعطاف", switch_road_turn, 45)
	button(road_confirm, "إلغاء ×", cancel_draft, 45)


func construction_commands(parent: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.layout_direction = Control.LAYOUT_DIRECTION_RTL
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 7)
	parent.add_child(row)
	row.hide()
	return row


func pen_icon(parent: Control, caption: String, path: String, action: Callable) -> Button:
	var item := button(parent, "", action, 48)
	item.custom_minimum_size.x = 70
	item.icon = load(path) as Texture2D
	item.expand_icon = true
	item.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	item.add_theme_constant_override("icon_max_width", 38)
	item.tooltip_text = caption
	item.accessibility_name = caption
	return item


func switch_build_tab(index: int) -> void:
	clear_pen_tool()
	clear_draft()
	build_tab = index
	build_scroll.set_deferred("scroll_vertical", 0)
	zone_brush = "road" if index == 2 else "off"
	refresh()


func refresh_build_controls(planning_confirm: bool) -> void:
	var active := menu_open and mode == 1
	build_confirm.visible = active and pending_build != ""
	road_confirm.visible = active and zone_brush == "road" and road_started and not road_dragging
	var show_drawer := active and pending_build == "" and not planning_confirm and not road_confirm.visible
	if show_drawer != build_card.visible:
		if build_drawer_motion != null:
			build_drawer_motion.kill()
		build_card.visible = show_drawer
		if show_drawer:
			build_drawer.position.x = -build_card.size.x
			build_drawer_motion = create_tween()
			build_drawer_motion.tween_property(build_drawer, "position:x", 0.0, .19).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if build_card.visible:
		for index in range(build_pages.size()):
			build_pages[index].visible = index == build_tab
			build_tabs[index].add_theme_stylebox_override("normal", build_drawer_button_skin(index == build_tab))
			build_tabs[index].add_theme_stylebox_override("hover", build_drawer_button_skin(index == build_tab, true))
		refresh_catalog_materials()
		for key: String in build_tools:
			var active_tool := key == "pen_" + pen_tool if key.begins_with("pen_") else key == zone_brush and not pan_tool
			style_button(build_tools[key], active_tool)
		style_button(road_pan_action, pan_tool)
		if build_tab == 1:
			zone_tool_hint.text = "اختَر نوع المنطقة، وبعدها اسحب على الأرض." if zone_brush == "off" else "اسحب على الأراضي الفارغة يم شارع متصل."
			if zone_brush == "":
				zone_tool_hint.text = "اسحب فوق المنطقة اللي تريد تمسح تخطيطها."
		if build_tab == 2 and not road_dragging:
			road_tool_hint.text = "حرّك الخريطة، ثم اختَر رسم طريق." if pan_tool else "اسحب على الأرض لرسم الطريق، وإلى الجسر للربط."
			if not pan_tool and town.connected_road_cells().is_empty():
				road_tool_hint.text = "ابدأ من مربع ملاصق لمستودع الإمداد. اسحب أو اضغط نقطتين."
	if road_confirm.visible:
		var fixed_bridge := Economy.is_bridge_cell(road_start) or Economy.is_bridge_cell(road_end)
		road_turn.visible = road_path(true) != road_path(false)
		road_turn.text = "غيّر الجسر" if road_crosses_river() and not fixed_bridge else "غيّر الانعطاف"
		var blocker := road_blocker()
		road_confirm_action.disabled = blocker != ""
		road_confirm_action.tooltip_text = blocker
		road_confirm_action.text = road_price_caption("✓ تعبيد") if blocker == "" else blocker
	if build_confirm.visible:
		update_build_preview()


func enable_road_drawing() -> void:
	pan_tool = false
	refresh()


func enable_road_pan() -> void:
	clear_draft()
	pan_tool = true
	refresh()


func build_ui() -> void:
	var overlay := CanvasLayer.new()
	add_child(overlay)
	var frame := Control.new()
	game_frame = frame
	overlay.add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.layout_direction = Control.LAYOUT_DIRECTION_RTL
	var arabic_theme := Theme.new()
	var cairo_bold := FontVariation.new()
	cairo_bold.base_font = CAIRO
	cairo_bold.variation_opentype = {0x77676874: 700}
	arabic_theme.default_font = cairo_bold
	for button_type: String in ["Button", "CheckButton", "CheckBox", "MenuButton", "OptionButton"]:
		arabic_theme.set_stylebox("focus", button_type, StyleBoxEmpty.new())
	frame.theme = arabic_theme
	view.make_utility_alerts(frame, game_icon(5), game_icon(13))

	hud = Control.new()
	frame.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Anchors use physical screen edges; each panel retains RTL content.
	hud.layout_direction = Control.LAYOUT_DIRECTION_LTR

	var header_column := hud_column(Control.PRESET_TOP_LEFT, Vector2.ZERO, 0)
	header_column.anchor_left = 0.218
	header_column.anchor_right = 1.0
	header_column.offset_right = -9
	header_column.offset_top = 5
	resource_header(header_column)
	starter_hint = button(header_column, "ارسم أول طريق", start_town, 35, true)
	starter_hint.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	starter_hint.custom_minimum_size.x = 172
	starter_hint.hide()

	var clock_column := hud_column(Control.PRESET_TOP_RIGHT, Vector2(-99, 36), 90)
	var clock_shell := panel(clock_column, true)
	(clock_shell.get_parent() as PanelContainer).add_theme_stylebox_override("panel", top_hud_chip())
	var clock_row := HBoxContainer.new()
	clock_row.alignment = BoxContainer.ALIGNMENT_CENTER
	clock_shell.add_child(clock_row)
	day_art = picture(clock_row, civic_art("sun"), Vector2(17, 17))
	day_label = label(clock_row, "", 10, Color("#f9e9bd"))
	day_label.custom_minimum_size.y = 24
	day_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	day_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	day_label.text_direction = Control.TEXT_DIRECTION_RTL
	day_label.autowrap_mode = TextServer.AUTOWRAP_OFF

	var speed := button(clock_row, "", Callable(), 21)
	reference_face(speed, "speed", "تسريع الوقت", Vector2(23, 23))
	speed.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	speed.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
			speed.release_focus())
	speed.pressed.connect(func():
		Engine.time_scale = 1.0 if Engine.time_scale > 1.0 else 2.0
		speed.tooltip_text = "سرعة الوقت ×%d" % int(Engine.time_scale))
	var efficiency := hud_column(Control.PRESET_TOP_LEFT, Vector2(49, 6), 100)
	coverage_meter = ProgressBar.new()
	coverage_meter.custom_minimum_size = Vector2(100, 16)
	coverage_meter.show_percentage = false
	coverage_meter.tooltip_text = "تغطية الطلب على الكهرباء"
	coverage_meter.add_theme_stylebox_override("background", surface(Color("#14191a"), Color("#736347"), 6, 0))
	coverage_meter.add_theme_stylebox_override("fill", surface(Color("#267ba1"), Color("#5496aa"), 6, 0))
	efficiency.add_child(coverage_meter)
	coverage_label = label(coverage_meter, "", 9, TEXT)
	coverage_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	coverage_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coverage_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	coverage_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	map_ui.append(efficiency)
	var counter_column := hud_column(Control.PRESET_TOP_LEFT, Vector2(49, 25), 100)
	var counter_box := panel(counter_column, true)
	frame_counter = counter_box.get_parent() as PanelContainer
	frame_counter.add_theme_stylebox_override("panel", top_hud_chip())
	frame_counter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	counter_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame_counter_label = label(counter_box, "— FPS", 9, Color("#f9e9bd"))
	frame_counter_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	frame_counter_label.text_direction = Control.TEXT_DIRECTION_LTR
	frame_counter_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	frame_counter_label.accessibility_name = "معدل الإطارات وزمن أطول إطار"
	draw_counter_label = label(counter_box, "", 8, MUTED)
	draw_counter_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	draw_counter_label.text_direction = Control.TEXT_DIRECTION_LTR
	draw_counter_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	draw_counter_label.accessibility_name = "عدد أوامر الرسم والعناصر الهندسية"

	city_column = hud_column(Control.PRESET_BOTTOM_LEFT, Vector2(9, -4), 308)
	field_column = hud_column(Control.PRESET_BOTTOM_RIGHT, Vector2(-269, -4), 266)
	confirm_column = hud_column(Control.PRESET_BOTTOM_RIGHT, Vector2(-508, -12), 216)
	confirm_bar = HBoxContainer.new()
	confirm_bar.layout_direction = Control.LAYOUT_DIRECTION_RTL
	confirm_bar.add_theme_constant_override("separation", 7)
	var status := panel(confirm_column, true)
	selection_info = label(status, "", 12)
	selection_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	confirm_column.add_child(confirm_bar)
	confirm_action = button(confirm_bar, "✓ تثبيت", commit_draft, 45, true)
	button(confirm_bar, "إلغاء", cancel_draft, 45)
	button(confirm_bar, "تحريك", toggle_planning_pan, 45)
	confirm_column.hide()
	make_build_controls()

	var sheet := panel(field_column)
	var frame_skin := card_skin()
	(sheet.get_parent() as PanelContainer).add_theme_stylebox_override("panel", frame_skin)
	sheet.add_theme_constant_override("separation", 0)
	action_sheet = sheet.get_parent() as PanelContainer
	action_sheet.layout_direction = Control.LAYOUT_DIRECTION_RTL
	action_sheet.hide()
	var title_margin := MarginContainer.new()
	title_margin.add_theme_constant_override("margin_left", 7)
	title_margin.add_theme_constant_override("margin_right", 10)
	sheet.add_child(title_margin)
	var title_row := HBoxContainer.new()
	action_title_row = title_row
	title_row.add_theme_constant_override("separation", 5)
	title_margin.add_child(title_row)
	page_title = label(title_row, "", 17, Color("#fff0c9"))
	page_title.autowrap_mode = TextServer.AUTOWRAP_OFF
	page_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	page_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	page_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_close(title_row, close_menu)

	action_scroll = ScrollContainer.new()
	action_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	action_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	action_scroll.follow_focus = true
	sheet.add_child(action_scroll)
	var sheet_body := MarginContainer.new()
	action_body = sheet_body
	sheet_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for edge in ["left", "right", "top", "bottom"]:
		sheet_body.add_theme_constant_override("margin_" + edge, 6)
	action_scroll.add_child(sheet_body)
	action_body.minimum_size_changed.connect(update_action_height)
	get_viewport().size_changed.connect(update_action_height)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 6)
	sheet_body.add_child(body)

	var sheet_header := HBoxContainer.new()
	sheet_header.add_theme_constant_override("separation", 10)
	body.add_child(sheet_header)
	var sheet_text := VBoxContainer.new()
	sheet_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sheet_header.add_child(sheet_text)
	detail = label(sheet_text, "", 14, INK)
	page_hint = label(sheet_text, "", 11, Color("#5e594b"))
	crop_status = HBoxContainer.new()
	crop_status.add_theme_constant_override("separation", 9)
	sheet_text.add_child(crop_status)
	crop_art = TextureRect.new()
	crop_art.texture = game_icon(3)
	crop_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	crop_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	crop_art.custom_minimum_size = Vector2(58, 53)
	crop_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crop_art.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sheet_header.add_child(crop_art)
	crop_art.hide()
	land_art = TextureRect.new()
	land_art.texture = game_icon(0)
	land_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	land_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	land_art.custom_minimum_size = Vector2(75, 58)
	land_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	land_art.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sheet_header.add_child(land_art)
	land_art.hide()
	crop_caption = label(crop_status, "", 12, Color("#294520"))
	crop_caption.add_theme_stylebox_override("normal", surface(Color("#afdc7d"), Color("#abc969"), 11, 8))
	crop_caption.autowrap_mode = TextServer.AUTOWRAP_OFF
	crop_meter = ProgressBar.new()
	crop_meter.max_value = 60
	crop_meter.show_percentage = false
	crop_meter.custom_minimum_size.y = 8
	crop_meter.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	crop_meter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	crop_meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crop_meter.add_theme_stylebox_override("background", surface(Color("#304246"), Color("#425452"), 5, 0))
	crop_meter.add_theme_stylebox_override("fill", surface(Color("#92b964"), Color("#a4c379"), 5, 0))
	crop_status.add_child(crop_meter)
	crop_status.hide()
	harvest_slot = HBoxContainer.new()
	body.add_child(harvest_slot)
	message = label(body, "", 12, Color("#594017"))
	message.hide()
	actions = HFlowContainer.new()
	actions.add_theme_constant_override("h_separation", 5)
	actions.add_theme_constant_override("v_separation", 5)
	body.add_child(actions)

	var city_dock := HBoxContainer.new()
	city_dock.add_theme_constant_override("separation", DOCK_BUTTON_GAP)
	var city_tools := HBoxContainer.new()
	city_tools.add_child(city_dock)
	city_column.add_child(city_tools)
	var field_dock := HBoxContainer.new()
	field_dock.add_theme_constant_override("separation", DOCK_BUTTON_GAP)
	var field_tools := HBoxContainer.new()
	field_tools.alignment = BoxContainer.ALIGNMENT_END
	field_tools.add_child(field_dock)
	field_column.add_child(field_tools)
	var titles := ["أراضي", "بناء", "شبكة", "زراعة", "إدارة", "سكان"]
	for tab in range(titles.size()):
		var dock := city_dock if tab < 4 else field_dock
		var item := icon_button(dock, titles[tab], tab, func(): toggle_menu(tab), 45, false, true)
		reference_face(item, ["land", "build", "network", "farm", "admin", "people"][tab], titles[tab], DOCK_BUTTON_SIZE)
		tabs.append(item)
	road_shortcut = icon_button(city_dock, "طرق", 5, toggle_road_shortcut, 45, false, true)
	reference_face(road_shortcut, "road", "طرق", DOCK_BUTTON_SIZE)
	city_dock.move_child(road_shortcut, 2)
	var store := icon_button(field_dock, "مخزن", 7, open_industry, 45, false, true)
	reference_face(store, "store", "مخزن", DOCK_BUTTON_SIZE)
	field_dock.move_child(store, 0)
	field_dock.move_child(tabs[5], 1)
	map_ui.append_array([road_shortcut, store])
	field_column.move_child(action_sheet, 0)

	var system_corner := hud_column(Control.PRESET_TOP_LEFT, Vector2(9, 4), 32)
	var menu_button := icon_button(system_corner, "", 4, func(): show_system("pause"), 33, false, true)
	reference_face(menu_button, "settings", "القائمة", Vector2(32, 30))
	var sidebar := hud_column(Control.PRESET_TOP_LEFT, Vector2(8, 51), SIDEBAR_BUTTON_SIZE.x)
	sidebar.add_theme_constant_override("separation", 1)
	var shortcut_row := HBoxContainer.new()
	hud.add_child(shortcut_row)
	shortcut_row.position = Vector2(8, 64)
	shortcut_row.hide()
	build_card.visibility_changed.connect(func():
		shortcut_row.visible = build_card.visible
		for shortcut in sidebar_buttons:
			shortcut.reparent(shortcut_row if build_card.visible else sidebar, false))
	var sidebar_art := ["mail", "trophy", "tasks", "stats"]
	for n in sidebar_art.size():
		var tab := 6 + n
		var shortcut := button(sidebar, "", toggle_menu.bind(tab), 28)
		reference_face(shortcut, sidebar_art[n], PAGE_TITLES[tab], SIDEBAR_BUTTON_SIZE)
		sidebar_buttons.append(shortcut)
		map_ui.append(shortcut)
	if not river_layout:
		var quarry_corner := hud_column(Control.PRESET_TOP_RIGHT, Vector2(-131, 38), 26)
		var quarry := button(quarry_corner, "", open_extraction_directory, 26)
		quarry.icon = civic_art("pick")
		quarry.expand_icon = true
		quarry.add_theme_constant_override("icon_max_width", 17)
		quarry.tooltip_text = "التنقيب"
		quarry.accessibility_name = "التنقيب"
		map_ui.append(quarry)
	map_ui.append_array([header_column, clock_column, menu_button, build_card, build_confirm, road_confirm, confirm_column, action_sheet])
	map_ui.append_array(tabs)
	make_industry_panel(frame)
	make_refinery_panel(frame)
	build_system_ui(frame)
	build_offline_ui(frame)

	demolition = ConfirmationDialog.new()
	demolition.theme = arabic_theme
	demolition.title = "إزالة المبنى"
	demolition.ok_button_text = "إزالة"
	demolition.cancel_button_text = "إلغاء"
	demolition.dialog_text = "ينشال المبنى وتوصيلاته، ويتوقف البناء التلقائي هنا."
	demolition.confirmed.connect(confirm_demolition)
	demolition.canceled.connect(cancel_demolition)
	add_child(demolition)


func build_offline_ui(frame: Control) -> void:
	offline_overlay = ColorRect.new()
	offline_overlay.color = Color("#18272c")
	offline_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	frame.add_child(offline_overlay)
	offline_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	offline_overlay.hide()
	var centered := CenterContainer.new()
	offline_overlay.add_child(centered)
	centered.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card := panel(centered)
	(card.get_parent() as PanelContainer).add_theme_stylebox_override("panel", top_hud_chip())
	card.custom_minimum_size.x = 228
	card.add_theme_constant_override("separation", 8)
	var caption := label(card, "جاري احتساب تقدّم البلدة", 15, TEXT)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	offline_progress = ProgressBar.new()
	card.add_child(offline_progress)
	offline_progress.show_percentage = true
	offline_progress.custom_minimum_size.y = 22
	offline_progress.layout_direction = Control.LAYOUT_DIRECTION_RTL
	offline_progress.add_theme_stylebox_override("background", civic_skin("track", Vector4(6, 5, 6, 5), Vector4.ZERO))
	offline_progress.add_theme_stylebox_override("fill", civic_skin("fill", Vector4(6, 5, 6, 5), Vector4.ZERO))
	offline_progress.add_theme_color_override("font_color", TEXT)
	offline_progress.add_theme_constant_override("outline_size", 3)
	offline_progress.add_theme_color_override("font_outline_color", INK)


func build_system_ui(frame: Control) -> void:
	system_overlay = ColorRect.new()
	system_overlay.color = Color(0.05, 0.10, 0.10, .22)
	system_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	frame.add_child(system_overlay)
	system_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	system_overlay.hide()
	var centered := CenterContainer.new()
	centered.mouse_filter = Control.MOUSE_FILTER_IGNORE
	system_overlay.add_child(centered)
	centered.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card := panel(centered)
	var shell := card.get_parent() as PanelContainer
	shell.custom_minimum_size.x = 365
	shell.add_theme_stylebox_override("panel", card_skin())
	card.add_theme_constant_override("separation", 10)
	var head := HBoxContainer.new()
	card.add_child(head)
	system_title = label(head, "", 17, Color("#fff0c9"))
	system_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	system_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_close(head, back_system)
	system_body = HBoxContainer.new()
	system_body.add_theme_constant_override("separation", 10)
	card.add_child(system_body)


func system_icon(index: int) -> Texture2D:
	var source := load(MENU_ART) as Texture2D
	if source == null:
		return game_icon(4)
	var cell := Vector2(source.get_size()) / Vector2(4, 2)
	var tile := AtlasTexture.new()
	tile.atlas = source
	tile.region = Rect2(Vector2(index % 4, floori(index / 4.0)) * cell, cell)
	tile.filter_clip = true
	return tile


func system_button(parent: Control, caption: String, icon: int, action: Callable, primary := false) -> Button:
	var item := button(parent, caption, action, 40, primary)
	item.icon = system_icon(icon)
	item.layout_direction = Control.LAYOUT_DIRECTION_LTR
	item.expand_icon = true
	item.add_theme_constant_override("icon_max_width", 23)
	item.add_theme_font_size_override("font_size", 15)
	return item


func show_system(page: String) -> void:
	if not ready_to_play:
		return
	if system_page == "":
		write_save()
		touches.clear()
		mouse_active = false
		road_dragging = false
		camera_drag_captured = false
		queued_camera_pan = Vector2.ZERO
		map_motion_pending = false
		pinch_motion_pending = false
		pinching = false
	system_page = page
	view.town_life.process_mode = Node.PROCESS_MODE_DISABLED
	view.set_network_effects(town, false)
	system_overlay.show()
	for child in system_body.get_children():
		system_body.remove_child(child)
		child.queue_free()
	system_title.text = {
		"pause": "إيقاف مؤقت", "home": NATIVE_TITLE, "save": "حفظ وتحميل",
		"settings": "الإعدادات", "new": "لعبة جديدة"
	}[page]
	var options := VBoxContainer.new()
	options.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	options.add_theme_constant_override("separation", 5)
	system_body.add_child(options)
	match page:
		"pause":
			system_button(options, "استئناف", 4, close_system, true)
			system_button(options, "حفظ وتحميل", 5, func(): show_system("save"))
			system_button(options, "القائمة الرئيسية", 6, func(): show_system("home"))
		"home":
			system_button(options, "متابعة اللعب", 4, close_system, true)
			system_button(options, "لعبة جديدة", 6, func(): show_system("new"))
			system_button(options, "الإعدادات", 3, func(): show_system("settings"))
		"save":
			system_button(options, "حفظ اللعبة", 5, save_manual, true)
			var load_button := system_button(options, "تحميل اللعبة", 7, load_manual)
			load_button.disabled = not FileAccess.file_exists(save_path + ".manual")
		"settings":
			audio_setting(options, "الموسيقى", "Music")
			audio_setting(options, "المؤثرات", "Effects")
			graphics_setting(options, "دقّة العالم", GRAPHICS_QUALITIES, saved_quality(), set_quality)
			var frame_rates: Array[String] = []
			for rate: int in FRAME_RATE_LIMITS:
				frame_rates.append("تلقائي" if rate == 0 else "\u2066%d\u2069 إطار/ث" % rate)
			graphics_setting(options, "حدّ الإطارات", frame_rates, FRAME_RATE_LIMITS.find(saved_frame_rate()), set_frame_rate)
			graphics_setting(options, "إحصاءات الفريمات والرسم", ["ظاهر", "مخفي"], 0 if frame_counter.visible else 1, set_frame_counter)
		"new":
			label(options, "تبدأ من جديد. يبقى الحفظ اليدوي متاحًا.", 14, INK)
			system_button(options, "بدء لعبة جديدة", 4, reset_city, true)
			button(options, "إلغاء", back_system, 37)
	if page in ["home", "save", "settings"]:
		system_body.add_child(VSeparator.new())
		var art := TextureRect.new()
		art.texture = system_icon(["home", "save", "settings"].find(page))
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.custom_minimum_size = Vector2(110, 102)
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		system_body.add_child(art)


func back_system() -> void:
	match system_page:
		"settings", "new": show_system("home")
		"save", "home": show_system("pause")
		_: close_system()


func close_system() -> void:
	system_page = ""
	view.town_life.process_mode = Node.PROCESS_MODE_INHERIT
	system_overlay.hide()
	view.set_network_effects(town, menu_open and mode == 2, menu_open and mode == 2 and network_tool == NetworkTool.POWER)


func save_manual() -> void:
	if not save_checkpoint(save_path + ".manual", int(Time.get_unix_time_from_system())):
		system_title.text = "تعذّر الحفظ"
		return
	show_system("save")
	system_title.text = "تم حفظ اللعبة"


func load_manual() -> void:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(save_path + ".manual"))
	if not (data is Dictionary and data.get("plots") is Dictionary and data.get("stock") is Dictionary):
		system_title.text = "تعذّر تحميل الحفظ"
		return
	town = Economy.new()
	town.restore(data)
	apply_city_change()


func reset_city() -> void:
	town = Economy.new()
	apply_city_change()


func apply_city_change() -> void:
	view.work_fx.clear_roads()
	if not river_layout:
		town.setup_extraction_sites()
	town.refresh_service_connections()
	pending_build_visual = ""
	selected = "4"
	elapsed = 0.0
	close_menu()
	close_system()
	view.redraw_links(town)
	write_save()


func load_settings() -> void:
	settings.load(settings_path)
	for bus in ["Music", "Effects"]:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
		set_bus_volume(bus, float(settings.get_value("audio", bus, .8)), false)
	apply_quality(saved_quality())
	apply_frame_rate(saved_frame_rate())
	frame_counter.visible = bool(settings.get_value("graphics", "show_frame_counter", true))


func graphics_setting(parent: Control, caption: String, choices: Array, selected_index: int, changed: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)
	var title := label(row, caption, 13, INK)
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var option := OptionButton.new()
	option.accessibility_name = caption
	option.custom_minimum_size = Vector2(112, 38)
	option.add_theme_font_size_override("font_size", 13)
	for choice: String in choices:
		option.add_item(choice)
	option.select(selected_index)
	style_button(option, true)
	for state in ["normal_mirrored", "hover_mirrored", "pressed_mirrored", "hover_pressed_mirrored"]:
		option.add_theme_stylebox_override(state, action_skin(false, 1))
	var choices_menu := option.get_popup()
	choices_menu.add_theme_stylebox_override("panel", surface(Color("#f5e6c4"), Color("#736248"), 8, 8))
	choices_menu.add_theme_stylebox_override("hover", surface(Color("#f9bc42"), Color("#d29430"), 6, 0))
	choices_menu.add_theme_color_override("font_color", INK)
	choices_menu.add_theme_color_override("font_hover_color", INK)
	choices_menu.add_theme_constant_override("v_separation", 16)
	choices_menu.add_theme_font_size_override("font_size", 13)
	option.item_selected.connect(changed)
	row.add_child(option)


func audio_setting(parent: Control, caption: String, bus: String) -> void:
	var row := HBoxContainer.new()
	parent.add_child(row)
	label(row, caption, 13, INK).custom_minimum_size.x = 66
	var slider := HSlider.new()
	slider.layout_direction = Control.LAYOUT_DIRECTION_LTR
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = .01
	slider.value = float(settings.get_value("audio", bus, .8))
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.custom_minimum_size = Vector2(105, 33)
	slider.add_theme_stylebox_override("slider", surface(Color("#283b3d"), Color("#7c6b48"), 7, 0))
	slider.add_theme_stylebox_override("grabber_area", surface(Color("#efaf27"), Color("#93620d"), 7, 0))
	slider.add_theme_stylebox_override("grabber_area_highlight", surface(Color("#ffbd3c"), Color("#93620d"), 7, 0))
	slider.value_changed.connect(func(value: float): set_bus_volume(bus, value, true))
	row.add_child(slider)


func set_bus_volume(bus: String, value: float, persist: bool) -> void:
	var index := AudioServer.get_bus_index(bus)
	AudioServer.set_bus_mute(index, value <= 0.0)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(value, .001)))
	if persist:
		save_setting("audio", bus, value)


func saved_quality() -> int:
	var value: Variant = settings.get_value("graphics", "quality", DEFAULT_GRAPHICS_QUALITY)
	return clampi(value, 0, GRAPHICS_QUALITIES.size() - 1) if value is int else DEFAULT_GRAPHICS_QUALITY


func saved_frame_rate() -> int:
	var fallback := 60 if OS.has_feature("mobile") else 0
	var value: Variant = settings.get_value("graphics", "frame_rate", fallback)
	return value if value is int and FRAME_RATE_LIMITS.has(value) else fallback


func apply_quality(index: int) -> void:
	var quality := clampi(index, 0, 2)
	var viewport := get_viewport()
	viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	city_render_scale = [.6, .85, 1.0][quality]
	update_touch_render_scale(false)
	viewport.msaa_3d = Viewport.MSAA_2X if quality == 2 else Viewport.MSAA_DISABLED
	viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if quality == 1 else Viewport.SCREEN_SPACE_AA_DISABLED
	view.set_lighting_quality(quality)


func update_touch_render_scale(fast_drag: bool) -> void:
	var viewport := get_viewport()
	var target := city_render_scale * .5 if fast_drag else city_render_scale
	if not mobile_input and viewport.scaling_3d_mode == Viewport.SCALING_3D_MODE_BILINEAR:
		var window_size := Vector2(get_window().size)
		var pixels := window_size.x * window_size.y
		if pixels > 0.0:
			var render_budget := 1104.0 * 621.0
			target = maxf(.25, target * minf(1.0, sqrt(render_budget / pixels)))
	if not is_equal_approx(viewport.scaling_3d_scale, target):
		viewport.scaling_3d_scale = target


func set_quality(index: int) -> void:
	apply_quality(index)
	save_setting("graphics", "quality", index)


func set_frame_rate(index: int) -> void:
	var limit: int = FRAME_RATE_LIMITS[index]
	apply_frame_rate(limit)
	save_setting("graphics", "frame_rate", limit)


func apply_frame_rate(limit: int) -> void:
	if OS.has_feature("windows") and DisplayServer.get_name() != "headless":
		# Manual caps are independent of the panel's refresh rate.
		var vsync := DisplayServer.VSYNC_ENABLED if limit == 0 else DisplayServer.VSYNC_DISABLED
		if DisplayServer.window_get_vsync_mode() != vsync:
			DisplayServer.window_set_vsync_mode(vsync)
	Engine.max_fps = limit


func set_frame_counter(index: int) -> void:
	frame_counter.visible = index == 0
	last_frame_usec = 0
	longest_frame_usec = 0
	counter_update_usec = 0
	save_setting("graphics", "show_frame_counter", frame_counter.visible)


func save_setting(section: String, key: String, value: Variant) -> void:
	settings.set_value(section, key, value)
	if settings.save(settings_path) != OK and system_page == "settings":
		system_title.text = "تعذّر حفظ الإعدادات"


func hud_column(preset: Control.LayoutPreset, origin: Vector2, width: float) -> VBoxContainer:
	var column := VBoxContainer.new()
	hud.add_child(column)
	column.set_anchors_and_offsets_preset(preset)
	column.offset_left = origin.x
	column.offset_right = origin.x + width
	column.offset_top = origin.y
	column.offset_bottom = origin.y
	column.grow_vertical = Control.GROW_DIRECTION_BEGIN if preset in [Control.PRESET_BOTTOM_RIGHT, Control.PRESET_BOTTOM_LEFT] else Control.GROW_DIRECTION_END
	if preset in [Control.PRESET_TOP_RIGHT, Control.PRESET_BOTTOM_RIGHT]:
		column.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	elif preset in [Control.PRESET_CENTER_TOP, Control.PRESET_CENTER_BOTTOM]:
		column.grow_horizontal = Control.GROW_DIRECTION_BOTH
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 7)
	return column


func update_action_height() -> void:
	if action_scroll == null:
		return
	var network := mode == 2 and not extraction_directory
	action_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED if network else ScrollContainer.SCROLL_MODE_AUTO
	action_scroll.follow_focus = not network
	if network:
		action_scroll.custom_minimum_size.y = action_body.get_combined_minimum_size().y
		return
	# Reserve the resource bar and bottom controls while longer cards scroll.
	var frame: StyleBox = action_sheet.get_theme_stylebox("panel")
	var available := get_viewport().get_visible_rect().size.y - 139.0
	available -= frame.get_minimum_size().y + action_title_row.get_combined_minimum_size().y
	action_scroll.custom_minimum_size.y = minf(action_body.get_combined_minimum_size().y, maxf(44.0, available))


func toggle_road_shortcut() -> void:
	if not ready_to_play:
		return
	if menu_open and mode == 1 and build_tab == 2:
		close_menu()
	else:
		select_mode(1)
		switch_build_tab(2)


func toggle_menu(index: int) -> void:
	if menu_open and index == mode:
		close_menu()
	else:
		select_mode(index)


func close_menu() -> void:
	if not ready_to_play:
		return
	menu_open = false
	reset_tools()
	refresh()


func reset_tools() -> void:
	clear_pen_tool()
	extraction_directory = false
	zone_brush = "off"
	build_tab = 0
	clear_draft()
	first_endpoint = ""
	message.text = ""


func select_mode(index: int) -> void:
	if not ready_to_play:
		return
	mode = index
	menu_open = true
	reset_tools()
	action_scroll.scroll_vertical = 0
	refresh()


func choose_zone(zone: String) -> void:
	zone_brush = "off" if zone_brush == zone and zone != "road" else zone
	build_tab = 2 if zone == "road" else 1
	clear_draft()
	refresh()


func confirm_demolition() -> void:
	if demolition_id == "":
		return
	var target := demolition_id
	demolition_id = ""
	view.invalid_hover.clear()
	transact(func(): return town.demolish(target))


func ask_demolition() -> void:
	demolition_id = selected
	view.invalid_hover[selected] = true
	view.show_build_grid(true, false, false, true)
	view.redraw(town, selected)
	demolition.title = "إزالة %s" % NAMES[town.plots[selected].kind]
	demolition.popup_centered()


func cancel_demolition() -> void:
	demolition_id = ""
	view.invalid_hover.clear()
	refresh()


func update_day_label() -> void:
	var phase := posmod(town.tick, Economy.SOLAR_CYCLE_TICKS)
	var is_day := phase < Economy.SOLAR_DAYLIGHT_TICKS
	var remaining := (Economy.SOLAR_DAYLIGHT_TICKS if is_day else Economy.SOLAR_CYCLE_TICKS) - phase
	day_label.text = "%s\n%d:%02d" % ["نهار" if is_day else "ليل", remaining / 60, remaining % 60]
	day_label.add_theme_constant_override("line_spacing", -6)
	day_art.texture = civic_art("sun" if is_day else "moon")
	day_label.tooltip_text = "نهار" if is_day else "ليل"
	var tint := Color("#f9e9bd") if is_day else Color("#bfd6ff")
	if day_label.get_theme_color("font_color") != tint:
		day_label.add_theme_color_override("font_color", tint)


func energy_details(id: String) -> String:
	var plot: Dictionary = town.plots[id]
	if plot.work > 0:
		return "قيد الإنشاء"
	if plot.get("paused", false):
		return "متوقف"
	match plot.kind:
		"battery":
			return town.battery_status(id)
		"solar":
			return "الألواح متوقفة بالليل." if town.source_capacity(id) == 0 else "إنتاج %d ك.و بالنهار." % int(Economy.SOLAR_CAPACITY)
		"wind_turbine":
			return "إنتاج %d ك.و نهار وليل." % int(Economy.WIND_CAPACITY)
		"diesel_generator":
			if town.stock.fuel <= 0:
				return "المحطة تحتاج وقودًا."
			return "قدرة %d ك.و · وقود متاح %d لتر" % [Economy.DIESEL_GENERATOR_CAPACITY, town.stock.fuel]
	return ""


func building_requirements(id: String) -> String:
	var plot: Dictionary = town.plots[id]
	var kind: String = plot.kind
	var accessible := town.has_road_access(id)
	if plot.work > 0:
		return ("قيد البناء · %d ث" % int(plot.work)) if accessible else "البناء ينتظر شارعًا متصلًا."
	if plot.get("paused", false):
		return "متوقف. اضغط تشغيل حتى يرجع للعمل."
	var lines := PackedStringArray()
	var demand := int(Economy.TYPES.get(kind, [0, 0])[1])
	if kind != "road" and kind != "hub":
		lines.append("الطريق واصل." if accessible else "يحتاج شارعًا متصلًا بالإمداد.")
	if kind in Economy.ANIMAL_JOBS:
		var job: Dictionary = Economy.ANIMAL_JOBS[kind]
		if plot.has("pen_pieces"):
			lines.append("الحظيرة جاهزة." if not Economy.pen_boundary(plot).is_empty()
				else "أغلق السياج ببوابة وضع مأوى داخله.")
		var ages := Economy.herd_ages(plot)
		var adults := ages.count(Economy.ANIMAL_GROWTH_TICKS)
		lines.append("الحيوانات · %d بالغ · %d صغير" % [adults, ages.size() - adults])
		lines.append("السعة · %d من %d" % [ages.size(), Economy.herd_capacity(plot)])
		var sale: Dictionary = town.industry.jobs.get("livestock:" + id, {})
		if not sale.is_empty():
			if sale.get("queued", false):
				lines.append("طلب النقل بانتظار انتهاء الرحلة الحالية.")
			elif sale.phase == "delivery":
				lines.append("الشاحنة تنقل الحيوان للسوق.")
			elif sale.phase == "purchase":
				lines.append("جاري إدخال الحيوان للحظيرة." if town.tick >= int(sale.arrival) else "شاحنة الشراء بالطريق.")
			elif sale.phase == "purchase_return":
				lines.append("وصل الحيوان والشاحنة راجعة للسوق.")
			else:
				lines.append("جاري تحميل الحيوان." if town.tick >= int(sale.arrival) else "شاحنة المواشي بالطريق.")
		var remaining := int(plot.get("animal_work", 0))
		if remaining > 0:
			lines.append("%s · باقي %d ث" % [job.label, remaining])
		elif plot.get("animal_job_done", false):
			lines.append("الراعي خلّص العمل." if job.product == "" else "الدفعة جاهزة · +%d %s" % [job.amount, job.name])
		if job.product != "":
			lines.append("مخزون %s · %d" % [job.name, town.stock[job.product]])
	if kind in ENERGY_BUILDINGS:
		if accessible:
			lines.append(energy_details(id))
		if accessible and not has_power_link(id):
			lines.append("اربطه بالشبكة من تبويب الكهرباء.")
	elif demand > 0:
		if accessible:
			lines.append(town.power_status(id))
		else:
			lines.append("يحتاج توصيل كهرباء.")
	match kind:
		"mine_site", "oilfield_site":
			var mine: bool = kind == "mine_site"
			var resource := town.extraction
			if not plot.owned:
				lines.append("اشترِ مربع الموقع من قائمة الأراضي.")
			elif not resource.leased("mine" if mine else "oil"):
				lines.append("الامتياز متاح للشراء.")
			else:
				if mine:
					lines.append(town.mine_shipping_status())
				else:
					lines.append("خام بالحقل · %d لتر" % resource.crude)
					lines.append(town.oil_shipping_status())
		"refinery":
			var status := town.refinery_status(id)
			if not status.is_empty():
				lines.append(status[0])
		"fuel_station":
			lines.append_array(PackedStringArray(town.fuel_station_status(id)))
		"hub":
			lines.append("وقود الإمداد · %d لتر" % town.stock.fuel if town.stock.fuel > 0 else "المولّد يحتاج وقودًا.")
			if town.connected_road_cells().is_empty():
				lines.append("ارسم طريقًا بجانب المستودع.")
		"intake", "water_tank":
			if kind == "water_tank" or plot.get("powered", false):
				lines.append(town.irrigation_status(id))
			if kind == "water_tank" and not has_pipe(town.irrigation_pipes, id, 1):
				lines.append("وصّل الخزان بمضخة النهر.")
		"field", "cornfield", "potato", "tomato", "carrot", "cabbage", "sunflower", "cucumber", "apple", "orange":
			if town.waiting_grain.has(id):
				var collecting: bool = town.grain_trip.get("to", "") == id and town.tick >= town.grain_arrival_tick()
				var amount := int(town.waiting_grain[id])
				if collecting and town.standing_grain.has(id):
					lines.append("حُمّلت %d من %d قطع" % [town.standing_grain[id].loaded_beds, Economy.FARM_BED_COUNT])
				else:
					lines.append("%d وحدة بانتظار الشاحنة." % amount)
				if town.grain_trip.is_empty():
					lines.append("تحتاج صومعة جاهزة وطريقًا متصلًا.")
			elif town.is_seeding(plot):
				var planted_beds := floori(int(plot.seed_bed_seconds) / float(Economy.SEED_BED_SECONDS))
				lines.append("البستاني يزرع · %d من %d" % [planted_beds, Economy.FARM_BED_COUNT])
			elif town.can_plant(id):
				lines.append("اختَر البذور من القائمة.")
				if not has_pipe(town.irrigation_pipes, id, 1) and town.stock.water <= 0:
					lines.append("وصّل الحقل بأنبوب ري.")
			else:
				lines.append(town.irrigation_status(id))
				if int(plot.get("growth", 0)) >= 60 and not plot.get("automatic", false) and town.stock.fuel <= 0:
					lines.append("الحصاد يحتاج وقودًا.")
		"grain_silo":
			lines.append("المخزون · %d | بانتظار التسليم · %d" % [town.stock.crop, town.undelivered_grain()])
			if town.grain_cargo > 0:
				lines.append("حمولة الشاحنة · %d وحدة" % town.grain_cargo)
			if town.grain_trip.is_empty() and town.undelivered_grain() > 0 and accessible:
				lines.append("اربط الصومعة بطريق الحقول.")
		"pumpjack":
			if not town.outgoing(id, "tank"):
				lines.append("مدّ أنبوبًا من المضخة لخزان النفط.")
			elif int(plot.get("reserve", 0)) <= 0:
				lines.append("نفد مخزون النفط في هذه القطعة.")
		"tank":
			lines.append("الخام في هذا الخزان · %d لتر" % town.oil_tank_amount(id))
			lines.append(town.oil_shipping_status())
		"workshop":
			if accessible and plot.get("powered", false):
				lines.append(factory_status(id))
			var recipe: Dictionary = Industry.RECIPES.get(plot.get("recipe", ""), {})
			if int(recipe.get("oil", 0)) > 0:
				if town.factory_oil_source(id) == "":
					lines.append("وصّله بخزان النفط بالمدينة.")
				else:
					lines.append("النفط المتاح · %d لتر" % town.factory_oil_amount(id))
		"silo_iron", "silo_copper", "silo_gold", "silo_coal":
			var ore: String = Industry.SILOS[kind]
			lines.append("%s · \u2066%d/%d\u2069" % [Economy.Extraction.ORE_NAMES[ore], town.industry.silo_stock(plot), Industry.SILO_CAPACITY])
			var delivery: Dictionary = town.industry.jobs.get("mine", {})
			if delivery.get("home", "") == id:
				lines.append(town.mine_shipping_status())
			elif town.industry.silo_stock(plot) == 0:
				lines.append("تستقبل الخام من شاحنة المنجم.")
		"market":
			if town.stock.crop == 0 and town.stock.ore == 0 and town.stock.goods == 0:
				lines.append("بانتظار محاصيل أو خام أو بضائع للبيع.")
		"drill":
			if int(plot.get("reserve", 0)) <= 0:
				lines.append("نفد الخام في هذه القطعة.")
		"road":
			if not town.connected_road_cells().has(Economy.SITES[int(id)]):
				lines.append("اربط الطريق بشارع يوصل لمستودع الإمداد.")
	return "جاهز للعمل." if lines.is_empty() else "\n".join(lines)


func has_pipe(connections: Dictionary, id: String, end_index: int) -> bool:
	for edge: Array in connections.values():
		if edge[end_index] == id:
			return true
	return false


func has_power_link(id: String) -> bool:
	return town.has_power_connection(id)


func page_instruction(p: Dictionary) -> String:
	match mode:
		0:
			return "اضغط على مربع بحد ذهبي حتى تشتريه." if not p.owned else "هذه القطعة ملكك. ارسم منطقتها من تبويب البناء."
		1:
			if draft_size != Vector2i.ZERO:
				return "راجع المربعات المحددة ثم ثبّت التخطيط أو ألغِه."
			if zone_brush != "off":
				return "اسحب بجانب الشارع وحدّد المربعات، ثم اضغط تثبيت."
			return "نمو الحي يعتمد على الطلب والخدمات ومواد البناء."
		2:
			if power_cut_mode:
				if power_cut_wire.is_empty():
					return "اضغط السلك اللي تريد تحذفه من الخريطة."
				var affected: int = power_cut_wire.edges.size() + int(power_cut_wire.tapped_site != "")
				return "هذا المقطع مشترك. حذفه يقطع %d توصيلات." % affected if affected > 1 else "السلك المحدد بالبرتقالي جاهز للحذف."
			if link_issue != "":
				return link_issue
			if network_tool == NetworkTool.IRRIGATION:
				if not first_link_pipe.is_empty():
					return "اختَر الحقل حتى تفرّع له من هذا الأنبوب."
				return "وصّل المضخة بالخزان. للحقل، اسحب من أقرب أنبوب ري أو من الخزان."
			if network_tool == NetworkTool.POWER:
				if first_endpoint.begins_with("pole:"):
					return "اختَر المبنى اللي تريد تربطه بالعمود."
				return "وصّل مبنيين بطريق مشترك، أو اربط مبنى بعمود موجود."
			if first_endpoint != "":
				return "اختَر الوجهة وثبّت الأنبوب."
			if p.kind == "refinery":
				return "اسحب من خزان الخام القريب إلى المصفاة."
			if p.kind == "workshop":
				return "اسحب من خزان الخام إلى المعمل."
			return "ابدأ من المضخة أو خزان الخام، واسحب إلى المبنى الوجهة."
		3:
			return "حدّد منطقة زراعية. بعد تجهيز الحقل، اختَر البذور واحصد عند النضج."
		_:
			return "أدر المبنى المحدد، أو بع إنتاج المعامل والمحاصيل."


func grouped_amount(amount: int) -> String:
	var digits := str(amount)
	var index := digits.length() - 3
	while index > 0:
		digits = digits.insert(index, ",")
		index -= 3
	return digits


func duration(seconds: int) -> String:
	return "%d د و%02d ث" % [floori(seconds / 60.0), seconds % 60]


func refresh(rebuild := true) -> void:
	update_day_label()
	view.update_day_night(town.tick, elapsed)
	var first_housing := needs_first_housing()
	var road_ready: bool = first_housing and not town.connected_road_cells().is_empty()
	var between_roads: bool = menu_open and mode == 1 and build_tab == 2 and not road_started and not road_dragging
	starter_hint.visible = first_housing and (not menu_open or (road_ready and between_roads))
	if starter_hint.visible:
		starter_hint.text = "خطّط أول حي سكني" if road_ready else "ارسم أول طريق"
	resource_values.cash.text = grouped_amount(int(town.stock.cash))
	resource_values.oil.text = grouped_amount(int(town.stock.oil))
	resource_values.crop.text = grouped_amount(int(town.stock.crop))
	resource_values.steel.text = grouped_amount(town.industry.product_amount(town, "steel"))
	var water := int(town.stock.water)
	for plot: Dictionary in town.plots.values():
		if plot.kind == "water_tank":
			water += int(plot.get("stored_water", 0))
	resource_values.water.text = grouped_amount(water)
	var city_raw := town.industry.city_ore_totals(town)
	var minerals := 0
	for quantity: int in city_raw.values():
		minerals += quantity
	resource_values.ore.text = grouped_amount(minerals)
	coverage_label.text = "⚡ %d / %d" % [town.served, town.power_demand]
	coverage_meter.value = 100.0 * town.served / maxi(1, town.power_demand)
	for ore: String in ore_counters:
		ore_counters[ore].text = "%s %d" % [Economy.Extraction.ORE_NAMES[ore], int(city_raw.get(ore, 0))]
	refresh_power_metrics(city_power)
	var balance := town.supply - town.power_demand
	resource_values.power.text = "%s%d" % ["+" if balance > 0 else "", balance]
	var power_color := Color("#ff8a78") if balance < 0 else Color("#f9e9bd")
	resource_values.power.add_theme_color_override("font_color", power_color)
	compact_power_label.add_theme_color_override("font_hover_color", power_color)
	compact_power_label.tooltip_text = "تفاصيل الكهرباء بالكيلوواط"
	refresh_industry_panel()
	refresh_refinery_panel()
	message.visible = not message.text.is_empty()
	if not rebuild and not menu_open:
		view.refresh_city_tick(town, selected)
		return
	if extraction_directory and not rebuild:
		view.refresh_city_tick(town, selected)
		return
	var p: Dictionary = town.plots[selected]
	var field_ready: bool = p.kind in Economy.CROP_KINDS and town.active(selected)
	var planted: bool = p.get("planted", not p.get("automatic", false))
	var harvest_queued := town.waiting_grain.has(selected)
	crop_status.visible = mode == 3 and field_ready and planted
	crop_art.visible = mode == 3 and field_ready
	if crop_art.visible:
		crop_art.texture = crop_icon(p.kind)
	harvest_slot.visible = crop_status.visible and not harvest_queued
	land_art.visible = mode == 0
	var target_column := city_column if mode < 3 or mode >= 6 else field_column
	if action_sheet.get_parent() != target_column:
		action_sheet.reparent(target_column, false)
		target_column.move_child(action_sheet, 0)
	var planning_confirm := menu_open and mode == 1 and zone_brush != "road" and draft_size != Vector2i.ZERO
	confirm_column.visible = planning_confirm
	selection_info.text = draft_caption() if planning_confirm else ""
	confirm_action.disabled = draft.is_empty()
	action_sheet.visible = menu_open and mode != 1
	refresh_build_controls(planning_confirm)
	road_shortcut.visible = not (planning_confirm or build_confirm.visible or road_confirm.visible)
	var farm_site := mode == 3 and is_farm_plot(p)
	var inspect_building: bool = p.kind != "" and (farm_site or mode == 4)
	page_title.text = NAMES.get(p.kind, "أرض زراعية") if farm_site or inspect_building else PAGE_TITLES[mode]
	page_hint.visible = not crop_status.visible or farm_site
	page_hint.text = building_requirements(selected) if inspect_building else page_instruction(p)
	if mode == 2 and network_tool == NetworkTool.POWER and not power_cut_mode and link_target == "" and link_issue == "":
		if p.kind in ENERGY_BUILDINGS:
			if first_endpoint != "":
				page_hint.text = "اختَر الوجهة وثبّت السلك."
			elif not town.has_road_access(selected):
				page_hint.text = "تحتاج شارعًا متصلًا بالإمداد."
			else:
				page_hint.text = energy_details(selected)
				if not has_power_link(selected):
					page_hint.text += "\nوصّلها بالشبكة."
		elif first_endpoint == "" and int(Economy.TYPES.get(p.kind, [0, 0])[1]) > 0:
			page_hint.text = town.power_status(selected)
	if farm_site and p.kind == "":
		page_hint.text = "يتجهّز الحقل تدريجيًا إذا توفّر الرصيد." if town.road_access(selected, town.connected_road_cells()) else "الحقل ينتظر شارعًا متصلًا."
	if crop_status.visible:
		var growth := int(p.get("growth", 0))
		crop_meter.value = growth
		crop_meter.visible = growth < 60 and not town.is_seeding(p)
		if town.is_seeding(p):
			crop_caption.text = "تجري الزراعة"
		elif harvest_queued:
			crop_caption.text = "استلام المحصول"
		else:
			crop_caption.text = "جاهز للحصاد" if growth >= 60 else "النمو · %d%%" % int(growth * 100.0 / 60.0)
	if mode == 2:
		var names := ["شبكة الكهرباء", "أنابيب النفط", "أنابيب الري"]
		detail.text = names[network_tool]
		if power_cut_mode:
			detail.text = "حذف سلك الكهرباء"
		elif not first_link_pipe.is_empty():
			detail.text = "تفريع من أنبوب الري"
		elif first_endpoint != "":
			detail.text += " · " + network_endpoint_name(first_endpoint)
		elif network_tool == NetworkTool.POWER:
			detail.text += " · " + str(NAMES[p.kind]) if p.kind in ENERGY_BUILDINGS else " · الوقود %d ل" % town.stock.fuel
	else:
		var status := "مملوكة"
		if p.survey:
			status = town.geology(selected)
		if p.kind != "":
			status = NAMES[p.kind]
			if p.work > 0:
				status += " · %s (%d ث)" % [Economy.STAGES[view.stage_index(p)], p.work]
			elif int(Economy.TYPES.get(p.kind, [0, 0])[1]) > 0 and not p.get("powered", false):
				status += " · بلا كهرباء"
		var district: String = Economy.ZONES.get(p.get("zone", ""), "قطعة أرض")
		if p.kind == "house" and p.get("automatic", false) and p.work == 0:
			status = "بيت · مستوى %d" % (int(p.get("level", 0)) + 1)
		if p.get("paused", false):
			status += " · متوقف"
		if p.kind == "" and p.get("zone", "") in ["housing", "industrial", "agricultural"]:
			if p.get("hold", false):
				status += " · البناء موقوف"
			elif not town.road_access(selected, town.connected_road_cells()):
				status = "تنتظر طريقًا متصلًا"
			else:
				status = "تنمو عند توفر الطلب والرصيد ومواد البناء"
		detail.text = "%s · %02d · %s" % [district, int(selected)+1, status]
	detail.visible = not crop_status.visible
	if inspect_building:
		detail.text = "قطعة %02d" % (int(selected) + 1)
	var purchase_state := town.district_state(Economy.district_at(Economy.SITES[int(selected)]))
	if mode == 5:
		detail.text = "عدد السكان  %d" % town.residents
		page_hint.text = "يسكن الأهالي في البيوت والعمارات."
	if mode >= 6:
		match mode:
			6:
				detail.text = "عجز الكهرباء · %d ك.و" % -balance if balance < 0 else "القدرة المتاحة تكفي الطلب الحالي."
				page_hint.text = "وقود المدينة · %d لتر" % town.stock.fuel
			7:
				detail.text = "استقرار %d ساكن في المدينة" % town.residents if town.residents > 0 else "لم يستقر سكان بعد."
				page_hint.text = "المعادن المخزّنة · %d" % minerals
			8:
				detail.text = "زِد إنتاج الكهرباء" if balance < 0 else "راجع إنتاج المحاصيل"
				page_hint.text = "الطلب %d ك.و · المتاح %d ك.و" % [town.power_demand, town.supply] if balance < 0 else "مخزون المحاصيل · %d" % town.stock.crop
			9:
				detail.text = "السكان  %d   ·   المحاصيل  %d" % [town.residents, town.stock.crop]
				page_hint.text = "الرصيد  %s  ·  النفط  %d لتر  ·  الوقود  %d لتر" % [grouped_amount(town.stock.cash), town.stock.oil, town.stock.fuel]
	if not p.owned and mode in [0, 1]:
		detail.text = "مربع توسعة  ٥ × ٥" if purchase_state == 1 else "توسّع من مربع ملاصق أولًا"
	if mode == 2 and link_target != "":
		var from_name := network_endpoint_name(first_endpoint) if first_link_pipe.is_empty() else "أنبوب الري"
		detail.text = "%s ← %s" % [from_name, network_endpoint_name(link_target)]
	var show_grid: bool = menu_open and (
		(mode == 1 and pending_build == "" and (planning_confirm or not view.zone_hover.is_empty() or not view.invalid_hover.is_empty()))
		or (mode == 2 and network_tool == NetworkTool.OIL and not view.zone_hover.is_empty()))
	view.show_build_grid(show_grid or demolition_id != "", menu_open and mode == 0,
		menu_open and mode == 3 and field_ready, mode == 1 or mode == 2 or demolition_id != "")
	var network_open := menu_open and mode == 2 and system_page == ""
	view.set_network_effects(town, network_open, network_open and network_tool == NetworkTool.POWER)
	if rebuild:
		view.redraw(town, selected)
	else:
		view.refresh_city_tick(town, selected)
	var current_controls := "%s/%s/%s/%s/%s" % [p.kind, p.work == 0, planted, p.get("hold", false), p.get("paused", false)]
	current_controls += "/%s" % (int(p.get("animal_work", 0)) > 0)
	current_controls += "/%d/%s/%s/%s" % [purchase_state, link_target, pending_build, int(p.get("growth", 0)) >= 60]
	current_controls += "/%s/%s" % [power_cut_mode, not power_cut_wire.is_empty()]
	current_controls += "/%s/%s" % [harvest_queued, has_power_link(selected)]
	current_controls += "/%s" % town.has_road_access(selected)
	current_controls += "/%s/%d/%s/%s/%s/%s/%s" % [not view.zone_hover.is_empty(), int(p.get("level", 0)), town.stock.crop > 0,
		town.stock.cash >= 30, int(p.get("growth", 0)) >= 60 and town.stock.fuel > 0, farm_site, p.get("powered", false)]
	if not rebuild and control_state == current_controls:
		if is_instance_valid(goods_sale):
			goods_sale.tooltip_text = "بضائع مخزنة · %d" % town.stock.goods
		update_action_height()
		return
	control_state = current_controls
	goods_sale = null
	for index in range(tabs.size()):
		style_button(tabs[index], menu_open and index == mode and not (index == 1 and build_tab == 2))
	style_button(road_shortcut, menu_open and mode == 1 and build_tab == 2)
	for index in sidebar_buttons.size():
		style_button(sidebar_buttons[index], menu_open and mode == index + 6)
	for container: Container in [actions, harvest_slot]:
		for old in container.get_children():
			container.remove_child(old)
			old.queue_free()
	match mode:
		0:
			if purchase_state == 1:
				var purchase := icon_button(actions, "شراء المربع   |   $%d" % Economy.DISTRICT_PRICE, 10, claim_or_survey, 44, true)
				purchase.custom_minimum_size.x = 270
			elif p.owned:
				button(actions, "تخطيط المنطقة", func(): select_mode(1), 44, true)

		2:
			var stack := VBoxContainer.new()
			stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			stack.add_theme_constant_override("separation", 4)
			actions.add_child(stack)
			var tools := HBoxContainer.new()
			tools.add_theme_constant_override("separation", 5)
			stack.add_child(tools)
			var captions := ["كهرباء", "نفط", "ري"]
			for index: int in range(captions.size()):
				var tool := icon_button(tools, captions[index], [13, 14, 9][index],
					func(): select_network_tool(index), 38, network_tool == index)
				tool.custom_minimum_size.x = 76
				tool.add_theme_font_size_override("font_size", 15)
			stack.add_child(HSeparator.new())
			var commands := HBoxContainer.new()
			commands.add_theme_constant_override("separation", 5)
			stack.add_child(commands)
			var caption := "تثبيت السلك" if network_tool == NetworkTool.POWER else "تثبيت الأنبوب"
			if network_tool == NetworkTool.IRRIGATION:
				caption += " · $%d" % Economy.IRRIGATION_PIPE_PRICE
			var apply := button(commands, "تأكيد حذف السلك" if power_cut_mode else caption,
				apply_power_cut if power_cut_mode else apply_link, 34, true)
			apply.disabled = power_cut_wire.is_empty() if power_cut_mode else (link_target == "" or link_issue != "")
			apply.size_flags_stretch_ratio = 1.65
			var offer_cut := network_tool == NetworkTool.POWER and first_endpoint == "" and not power_cut_mode
			var cancel := button(commands, "حذف سلك" if offer_cut else "إلغاء", start_power_cut if offer_cut else cancel_link, 34)
			for state in ["normal", "hover"]:
				cancel.add_theme_stylebox_override(state, action_skin(false, 2))
			for state in ["font_color", "font_hover_color", "font_focus_color"]:
				cancel.add_theme_color_override(state, TEXT)
			if network_tool == NetworkTool.POWER and first_endpoint == "" and not power_cut_mode:
				var power_options := HBoxContainer.new()
				stack.add_child(power_options)
				button(power_options, "بناء الطاقة", open_power_build, 32)
				var refuel := button(power_options, "15 لتر وقود · \u2066$30\u2069", buy_fuel, 32)
				refuel.disabled = town.stock.cash < 30

		3:
			if field_ready and planted and not harvest_queued:
				var harvest := icon_button(harvest_slot, "حصاد", 3,
					func(): transact(func(): return town.harvest(selected)), 38, true)
				harvest.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				harvest.icon = crop_icon(p.kind)
				var needs_fuel: bool = not p.get("automatic", false) and int(town.stock.fuel) <= 0
				harvest.disabled = int(p.get("growth", 0)) < 60 or needs_fuel or not town.operating(selected)
				if needs_fuel and int(p.get("growth", 0)) >= 60:
					button(actions, "وقود للجرّار · \u2066$30\u2069", buy_fuel, 35).disabled = town.stock.cash < 30
				var irrigation := icon_button(actions, "ترقية الري", 9,
					func(): transact(func(): return town.upgrade_irrigation(selected)), 35)
				var sell_crop := icon_button(actions, "بيع", 10,
					func(): transact(func(): return town.sell("crop")), 35)
				for crop_action: Button in [irrigation, sell_crop]:
					crop_action.custom_minimum_size.x = 92
					crop_action.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				sell_crop.disabled = town.stock.crop <= 0
				actions.move_child(sell_crop, 0)

			elif field_ready and not harvest_queued:
				var ready := town.operating(selected)
				var seeds := GridContainer.new()
				seeds.columns = 2
				seeds.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				seeds.add_theme_constant_override("h_separation", 5)
				seeds.add_theme_constant_override("v_separation", 4)
				actions.add_child(seeds)
				for crop: String in SEED_NAMES:
					add_seed_button(seeds, SEED_NAMES[crop], crop, ready)
			elif p.kind in Economy.ANIMAL_JOBS:
				var job: Dictionary = Economy.ANIMAL_JOBS[p.kind]
				var busy := int(p.get("animal_work", 0)) > 0
				var pen_job := button(actions, "الراعي يعمل…" if busy else job.label,
					func(): transact(func(): return town.start_animal_job(selected)), 41, true)
				pen_job.disabled = busy or not town.operating(selected)
				if town.active(selected):
					button(actions, "شراء حيوان · $%d" % Economy.FactorySupply.livestock_purchase_price(p.kind),
						func(): transact(func(): return town.industry.schedule_livestock_sale(town, selected, true)), 34)
					button(actions, "بيع حيوان", func(): transact(
						func(): return town.industry.schedule_livestock_sale(town, selected)), 34)
			elif p.kind == "grain_silo" and town.active(selected):
				var sell := icon_button(actions, "بيع المحاصيل", 10, func(): transact(func(): return town.sell("crop")), 40, true)
				sell.disabled = town.stock.crop <= 0
			elif not farm_site:
				button(actions, "تخطيط حقل", select_farm_brush, 40, true)
			if farm_site and int(Economy.TYPES.get(p.kind, [0, 0])[1]) > 0 and town.active(selected) and town.has_road_access(selected) and not p.get("powered", false):
				button(actions, "توصيل الكهرباء", open_pump_power, 35, true)
			if p.kind in ["intake", "water_tank"] or field_ready:
				button(actions, "توصيل الري", open_irrigation_tool, 35, p.kind in ["intake", "water_tank"])
			button(actions, "مباني المزرعة", open_irrigation_build, 35)
		4:
			if p.kind in ["mine_site", "oilfield_site"]:
				var mine: bool = p.kind == "mine_site"
				var open := button(actions, "دخول المنجم" if mine else "دخول حقل النفط", open_extraction.bind("mine" if mine else "oil"), 39, true)
				open.icon = game_icon(12 if mine else 11)
				open.expand_icon = true
				open.add_theme_constant_override("icon_max_width", 23)
				if not p.owned and purchase_state == 1:
					button(actions, "شراء الأرض  $%d" % Economy.DISTRICT_PRICE, claim_or_survey, 39)
			var needs_wire: bool = (p.kind in ENERGY_BUILDINGS and not has_power_link(selected)) \
				or (int(Economy.TYPES.get(p.kind, [0, 0])[1]) > 0 and not p.get("powered", false))
			if inspect_building and town.has_road_access(selected) and town.active(selected) and needs_wire:
				button(actions, "ربط الكهرباء", open_pump_power, 35, true)
			if p.kind == "workshop":
				var production := icon_button(actions, "إنتاج المعمل", 7, open_industry.bind(selected), 38, true)
				production.disabled = not town.active(selected)
			if p.kind == "refinery":
				var refinery_actions := action_row()
				var products := button(refinery_actions, "المشتقات", open_refinery.bind(selected), 38, true)
				products.disabled = not town.active(selected)
				button(refinery_actions, "ربط الخام", open_oil_tool, 38)
			elif inspect_building and p.kind in ["pumpjack", "tank", "workshop"]:
				button(actions, "ربط أنبوب النفط", open_oil_tool, 35)
			if p.kind == "pumpjack" and town.active(selected) and int(p.get("level", 0)) < 2:
				button(actions, "ترقية المضخة · %d $" % (150 * (int(p.get("level", 0)) + 1)),
					func(): transact(func(): return town.upgrade(selected)), 40, true)
			if p.owned and p.kind != "" and p.kind != "hub" and not town.is_extraction_site(selected):
				var building_actions := action_row()
				button(building_actions, "تشغيل" if p.get("paused", false) else "إيقاف التشغيل",
					func(): transact(func(): return town.manage(selected)), 39)
				icon_button(building_actions, "إزالة المبنى", 15, ask_demolition, 39)
			elif p.owned and p.kind == "" and p.get("zone", "") != "":
				button(actions, "استئناف البناء" if p.get("hold", false) else "تعليق البناء",
					func(): transact(func(): return town.manage(selected)), 39)
			if p.kind == "hub" or p.kind == "market":
				icon_button(actions, "مخزون المنتجات", 7, open_industry, 39)
			if p.kind == "market":
				var sell := icon_button(actions, "بيع المحاصيل", 3, func(): transact(func(): return town.sell("crop")), 39)
				sell.disabled = town.stock.crop <= 0
				if town.stock.goods > 0:
					goods_sale = button(actions, "بيع بضائع سابقة", func(): transact(func(): return town.sell("goods")), 34)
					goods_sale.tooltip_text = "بضائع مخزنة · %d" % town.stock.goods
	update_action_height()


func action_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.custom_minimum_size.x = 225
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 5)
	actions.add_child(row)
	return row


func select_farm_brush() -> void:
	select_mode(1)
	choose_zone("agricultural")


func needs_first_housing() -> bool:
	for plot: Dictionary in town.plots.values():
		if plot.get("zone", "") == "housing" or plot.kind in ["house", "apartments"]:
			return false
	return true


func start_town() -> void:
	select_mode(1)
	if town.connected_road_cells().is_empty():
		selected = "4"
		var screen := get_viewport().get_visible_rect().get_center()
		view.pan(screen - view.camera.unproject_position(view.building_position(town, selected)))
		switch_build_tab(2)
	else:
		choose_zone("housing")


func transact(action: Callable) -> void:
	if not ready_to_play:
		return
	message.text = str(action.call())
	town.refresh_service_connections()
	write_save()
	refresh()


func claim_or_survey() -> void:
	transact(func(): return town.buy(selected))


func buy_fuel() -> void:
	transact(func():
		if not town.pay(30):
			return "الرصيد غير كافٍ."
		town.stock.fuel += 15
		return "وصل ١٥ لترًا من الوقود.")


func add_farm_build_button(parent: Control, kind: String) -> void:
	build_list_entry(parent, kind, game_icon(3 if kind == "grain_silo" else 9), preview_irrigation_build.bind(kind))


func open_power_build() -> void:
	select_mode(1)
	switch_build_tab(ENERGY_BUILD_TAB)


func open_irrigation_build() -> void:
	select_mode(1)
	switch_build_tab(IRRIGATION_BUILD_TAB)


func preview_irrigation_build(kind: String) -> void:
	preview_build(kind)
	var point: Vector2 = view.camera.unproject_position(view.center(selected))
	var visible_area := get_viewport().get_visible_rect()
	if not visible_area.grow(-70.0).has_point(point):
		view.pan(visible_area.get_center() - point)


func open_irrigation_tool() -> void:
	select_mode(2)
	select_network_tool(NetworkTool.IRRIGATION)
	if network_source(selected):
		first_endpoint = selected
		preview_link(selected, "")
		refresh()


func open_pump_power() -> void:
	if not town.has_road_access(selected):
		message.text = Economy.ROAD_ACCESS_NEEDED
		refresh(false)
		return
	select_mode(2)
	select_network_tool(NetworkTool.POWER)
	set_link_target(selected, "")
	refresh()


func open_oil_tool() -> void:
	select_mode(2)
	select_network_tool(NetworkTool.OIL)
	if network_source(selected):
		set_link_target(selected, "")
	refresh()


func open_extraction_directory() -> void:
	select_mode(4)
	extraction_directory = true
	for control: Node in actions.get_children():
		actions.remove_child(control)
		control.queue_free()
	control_state = ""
	var row := action_row()
	button(row, "منجم المعادن", focus_extraction_site.bind("mine"), 42, true)
	button(row, "حقل النفط", focus_extraction_site.bind("oil"), 42, true)
	page_title.text = "مواقع التنقيب"
	detail.text = "اختَر الموقع على خريطة المدينة."
	page_hint.text = ""
	land_art.hide()
	crop_art.hide()
	update_action_height()


func focus_extraction_site(kind: String) -> void:
	var id := town.facility_id(kind)
	if not town.plots.has(id):
		message.text = "الموقع غير متاح."
		return
	selected = id
	var screen := get_viewport().get_visible_rect().get_center()
	view.pan(screen - view.camera.unproject_position(view.center(selected)))
	select_mode(4)


func open_extraction(kind: String) -> void:
	if not is_instance_valid(extraction_overlay):
		make_extraction_ui(game_frame)
	extraction_page = kind
	touches.clear()
	mouse_active = false
	camera_drag_captured = false
	map_motion_pending = false
	pinch_motion_pending = false
	pinching = false
	queued_camera_pan = Vector2.ZERO
	extraction_tool = "explore" if kind == "mine" else "scan"
	extraction_map.cancel_gesture()
	extraction_map.cancel_silo_preview()
	oil_field.reset_pointer()
	extraction_note = ""
	extraction_notice.stop()
	extraction_overlay.show()
	hud.hide()
	view.hide()
	view.process_mode = Node.PROCESS_MODE_DISABLED
	var mining := kind == "mine"
	extraction_map.visible = mining
	extraction_map.process_mode = Node.PROCESS_MODE_INHERIT if mining else Node.PROCESS_MODE_DISABLED
	extraction_map.set_process(mining)
	oil_field.visible = not mining
	oil_field.set_process(not mining)
	refresh_extraction(true)


func close_extraction() -> void:
	extraction_page = ""
	extraction_notice.stop()
	extraction_map.cancel_gesture()
	extraction_map.cancel_silo_preview()
	extraction_map.set_process(false)
	extraction_map.process_mode = Node.PROCESS_MODE_DISABLED
	oil_field.reset_pointer()
	oil_field.set_process(false)
	extraction_overlay.hide()
	hud.show()
	view.show()
	view.process_mode = Node.PROCESS_MODE_INHERIT
	refresh()


func make_extraction_ui(parent: Control) -> void:
	extraction_overlay = ColorRect.new()
	extraction_overlay.color = Color("#101b1eff")
	extraction_overlay.clip_contents = true
	extraction_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	extraction_overlay.layout_direction = Control.LAYOUT_DIRECTION_LTR
	parent.add_child(extraction_overlay)
	parent.move_child(extraction_overlay, hud.get_index() + 1)
	extraction_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	extraction_overlay.hide()
	extraction_map = ExtractionMap.new()
	extraction_overlay.add_child(extraction_map)
	extraction_map.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	extraction_map.site_pressed.connect(use_extraction_tool)
	extraction_map.path_committed.connect(edit_extraction_path)
	extraction_map.surface_pressed.connect(edit_extraction_surface)
	extraction_map.quote_changed.connect(update_extraction_hint)
	oil_field = OilFieldView.new()
	oil_field.font = extraction_map.font
	extraction_overlay.add_child(oil_field)
	oil_field.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	oil_field.hide()
	oil_field.set_process(false)
	oil_field.action_requested.connect(use_oil_field_tool)
	oil_field.quote_changed.connect(update_extraction_hint)

	var back := icon_button(extraction_overlay, "المدينة", 6, close_extraction, 36)
	extraction_button_art(back, back.icon)
	pin_extraction_control(back, Vector2.ZERO, Rect2(13, 10, 89, 36))
	make_extraction_resource_bar()

	var title_panel := extraction_panel(action_skin(false, 2))
	pin_extraction_control(title_panel, Vector2(1, 0), Rect2(-156, 11, 143, 34))
	extraction_head = extraction_label(title_panel, 17, Color("#f5e8c7"))

	var hint_style := surface(Color("#1c2b2ce9"), Color("#ad9362"), 9, 4)
	extraction_hint_panel = extraction_panel(hint_style)
	pin_extraction_control(extraction_hint_panel, Vector2.ONE, Rect2(-230, -83, 217, 23))
	extraction_hint = extraction_label(extraction_hint_panel, 11, Color("#f5e8c7"))
	extraction_hint.clip_text = true

	extraction_notice = Timer.new()
	extraction_notice.one_shot = true
	extraction_notice.wait_time = 2.8
	extraction_overlay.add_child(extraction_notice)
	extraction_notice.timeout.connect(func():
		extraction_note = ""
		refresh_extraction()
	)

	extraction_tools = HBoxContainer.new()
	extraction_tools.layout_direction = Control.LAYOUT_DIRECTION_LTR
	extraction_tools.alignment = BoxContainer.ALIGNMENT_END
	extraction_tools.mouse_filter = Control.MOUSE_FILTER_IGNORE
	extraction_tools.add_theme_constant_override("separation", 6)
	extraction_overlay.add_child(extraction_tools)
	pin_extraction_control(extraction_tools, Vector2.ONE, Rect2(-537, -55, 524, 42))
	extraction_controls = [
		["explore", "استكشاف", load("res://game/ui/extraction/scout.png")], ["dig", "حفر", game_icon(12)],
		["rail", "سكك", load("res://game/ui/extraction/rail.png")], ["silo", "صوامع", load("res://game/ui/extraction/ore_silo.png")],
		["demolish", "هدم", game_icon(15)],
		["scan", "جهاز المسح", oil_scanner_icon()],
		["well", "رأس بئر", load("res://game/ui/extraction/oil_side_wellhead.png")],
		["bore", "حفر", game_icon(12)],
		["pump", "تشغيل البئر", load("res://game/ui/extraction/oil_side_tanker.png")],
	]
	for definition: Array in extraction_controls:
		var tool: String = definition[0]
		var command := button(extraction_tools, definition[1], choose_extraction_tool.bind(tool), 42)
		command.custom_minimum_size.x = 100
		command.clip_text = true
		extraction_button_art(command, definition[2])
		extraction_buttons[tool] = command
		extraction_tools.move_child(command, 0)
	extraction_transfer = button(extraction_overlay, "نقل للمدينة", transfer_extraction, 42)
	pin_extraction_control(extraction_transfer, Vector2(0, 1), Rect2(13, -55, 131, 42))
	extraction_lease = button(extraction_overlay, "شراء الامتياز", buy_extraction, 42, true)
	pin_extraction_control(extraction_lease, Vector2.ONE, Rect2(-177, -55, 164, 42))

	extraction_mine_navigation = HBoxContainer.new()
	extraction_mine_navigation.mouse_filter = Control.MOUSE_FILTER_IGNORE
	extraction_mine_navigation.add_theme_constant_override("separation", 5)
	extraction_overlay.add_child(extraction_mine_navigation)
	pin_extraction_control(extraction_mine_navigation, Vector2(0, 1), Rect2(13, -101, 233, 38))
	extraction_buttons["pan"] = button(extraction_mine_navigation, "تحريك", choose_extraction_tool.bind("pan"), 38)
	button(extraction_mine_navigation, "السطح", extraction_map.go_to_surface, 38)
	button(extraction_mine_navigation, "أعمق نفق", extraction_map.go_to_deepest_tunnel, 38)

	extraction_oil_navigation = HBoxContainer.new()
	extraction_oil_navigation.mouse_filter = Control.MOUSE_FILTER_IGNORE
	extraction_oil_navigation.add_theme_constant_override("separation", 5)
	extraction_overlay.add_child(extraction_oil_navigation)
	pin_extraction_control(extraction_oil_navigation, Vector2(0, 1), Rect2(13, -101, 224, 38))
	extraction_oil_pan = button(extraction_oil_navigation, "تحريك", choose_extraction_tool.bind("pan"), 38)
	button(extraction_oil_navigation, "السطح", oil_field.go_to_surface, 38)
	button(extraction_oil_navigation, "أعمق ↓", oil_field.go_deeper, 38)

	extraction_silo_palette = HBoxContainer.new()
	extraction_silo_palette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	extraction_silo_palette.add_theme_constant_override("separation", 5)
	extraction_overlay.add_child(extraction_silo_palette)
	pin_extraction_control(extraction_silo_palette, Vector2.ONE, Rect2(-324, -124, 311, 36))
	for ore: String in Economy.Extraction.ORES:
		var choice := button(extraction_silo_palette, Economy.Extraction.ORE_NAMES[ore], choose_extraction_ore.bind(ore), 36)
		extraction_button_art(choice, load("res://game/ui/extraction/%s.png" % ore))
		choice.add_theme_font_size_override("font_size", 12)
		extraction_ore_buttons[ore] = choice

	extraction_silo_actions = HBoxContainer.new()
	extraction_silo_actions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	extraction_silo_actions.add_theme_constant_override("separation", 5)
	extraction_overlay.add_child(extraction_silo_actions)
	pin_extraction_control(extraction_silo_actions, Vector2(0, 1), Rect2(13, -149, 233, 41))
	button(extraction_silo_actions, "إلغاء", extraction_map.cancel_silo_preview, 41)
	extraction_silo_confirm = button(extraction_silo_actions, "بناء", confirm_extraction_silo, 41, true)
	extraction_silo_confirm.size_flags_stretch_ratio = 1.7
	extraction_silo_actions.hide()
	extraction_map.silo_preview_changed.connect(update_silo_actions)


func pin_extraction_control(item: Control, pivot: Vector2, rect: Rect2) -> void:
	item.anchor_left = pivot.x
	item.anchor_right = pivot.x
	item.anchor_top = pivot.y
	item.anchor_bottom = pivot.y
	item.offset_left = rect.position.x
	item.offset_top = rect.position.y
	item.offset_right = rect.end.x
	item.offset_bottom = rect.end.y


func extraction_button_art(command: Button, art: Texture2D) -> void:
	command.layout_direction = Control.LAYOUT_DIRECTION_LTR
	command.icon = art
	command.expand_icon = true
	command.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	command.add_theme_font_size_override("font_size", 14)
	command.add_theme_constant_override("icon_max_width", 24)
	command.add_theme_constant_override("h_separation", 3)


func oil_scanner_icon() -> AtlasTexture:
	var icon := AtlasTexture.new()
	icon.atlas = load("res://game/ui/extraction/oil_side_scanner.png")
	icon.region = Rect2(Vector2.ZERO, OilFieldView.SCANNER_FRAME)
	icon.filter_clip = true
	return icon


func extraction_label(parent: Control, font_size: int, tint: Color) -> Label:
	var item := Label.new()
	item.add_theme_font_size_override("font_size", font_size)
	item.add_theme_color_override("font_color", tint)
	item.autowrap_mode = TextServer.AUTOWRAP_OFF
	item.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	item.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(item)
	return item


func extraction_panel(style: StyleBox) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.layout_direction = Control.LAYOUT_DIRECTION_LTR
	panel.add_theme_stylebox_override("panel", style)
	extraction_overlay.add_child(panel)
	return panel


func make_extraction_resource_bar() -> void:
	var style := surface(Color("#f3e8c8"), Color("#554e3b"), 18, 5)
	style.shadow_color = Color("#373632a3")
	style.shadow_size = 3
	style.shadow_offset = Vector2(0, 2)
	var bar := extraction_panel(style)
	pin_extraction_control(bar, Vector2(.5, 0), Rect2(-200, 10, 400, 43))
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 0)
	bar.add_child(rows)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 5)
	rows.add_child(row)
	for icon_id: int in [12, 10]:
		if not extraction_resources.is_empty():
			row.add_child(VSeparator.new())
		var group := HBoxContainer.new()
		group.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		group.alignment = BoxContainer.ALIGNMENT_CENTER
		group.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(group)
		var counter := extraction_label(group, 13, INK)
		extraction_resources.append(counter)
		var icon := TextureRect.new()
		icon.texture = game_icon(icon_id)
		icon.custom_minimum_size = Vector2(19, 19)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		group.add_child(icon)
		if icon_id == 12:
			extraction_storage_art = icon
	rows.add_child(HSeparator.new())
	extraction_power = make_power_metrics(rows)


func refresh_extraction(rebuild := false) -> void:
	if extraction_page == "":
		return
	var mine := extraction_page == "mine"
	var resource := town.extraction
	var leased := resource.leased(extraction_page)
	var problem := town.extraction_problem(extraction_page)
	var id := town.facility_id(extraction_page)
	var playable := leased and problem == ""
	var costs := Economy.Extraction.MINE_COSTS if mine else Economy.Extraction.OIL_COSTS
	extraction_head.text = "منجم المعادن" if mine else "حقل النفط"
	var amount := resource.ore_stock() if mine else resource.crude
	var capacity := resource.ore_capacity() if mine else Economy.Extraction.CRUDE_CAPACITY
	refresh_power_metrics(extraction_power)
	extraction_resources[0].text = "%d / %d" % [amount, capacity]
	extraction_resources[1].text = "$%d" % town.stock.cash
	if rebuild:
		extraction_storage_art.texture = game_icon(12 if mine else 11)
		extraction_button_art(extraction_transfer, load("res://game/ui/extraction/cart_side.png") if mine else game_icon(14))
		for definition: Array in extraction_controls:
			var tool: String = definition[0]
			var command: Button = extraction_buttons[tool]
			command.visible = leased and costs.has(tool)
			if command.visible:
				command.tooltip_text = definition[1]
				style_button(command, tool == extraction_tool)
		style_button(extraction_buttons["pan"], extraction_tool == "pan")
		style_button(extraction_oil_pan, extraction_tool == "pan")
		for ore: String in extraction_ore_buttons:
			style_button(extraction_ore_buttons[ore], extraction_ore == ore)
	for definition: Array in extraction_controls:
		var tool: String = definition[0]
		if costs.has(tool):
			extraction_buttons[tool].disabled = not playable or (not mine and town.stock.cash < int(costs[tool]))
	extraction_mine_navigation.visible = mine
	extraction_oil_navigation.visible = not mine
	extraction_silo_palette.visible = mine and playable and extraction_tool == "silo"
	extraction_lease.visible = not leased
	extraction_lease.text = "شراء الامتياز  $%d" % resource.initial_lease(extraction_page)
	extraction_lease.disabled = not town.plots.has(id) or not town.plots[id].owned
	extraction_transfer.visible = leased
	extraction_transfer.disabled = not playable
	var refinery_linked := not mine and resource.refinery != "" and town.factory_oil_source(resource.refinery) != ""
	extraction_transfer.text = "شحن الخام" if mine else ("متصل بالمصفاة" if refinery_linked else "ربط المصفاة")
	extraction_transfer.tooltip_text = town.mine_shipping_status() if mine else town.oil_shipping_status()
	if problem != "":
		extraction_hints = problem
	elif not leased:
		extraction_hints = "اشترِ الامتياز حتى تبدأ الشغل."
	else:
		var hints := {
			"explore": "اضغط حتى تفحص الصخر. اسحب حتى تتحرك.",
			"dig": "اسحب أفقي أو عمودي حتى تحفر. الكلفة تزيد بالعمق.",
			"rail": "اسحب مسارًا يوصل الخام إلى صومعته. حفر الصخر يدخل بالسعر.",
			"silo": "اختَر الخام واسحب معاينة الصومعة على السطح، ثم اضغط بناء.",
			"demolish": "اسحب على مسار لهدمه، أو اضغط على صومعة لإزالتها.",
			"pan": "اسحب الخريطة حتى تتحرك داخل المنجم." if mine else "اسحب لفوك حتى تنزل للجيوف الأعمق.",
			"scan": "المس أي نقطة تحت الأرض حتى يكشف الجهاز رقعة حولها.",
			"well": "المس السطح وضع رأس البئر.",
			"bore": "اسحب من السطح أو من رأس بئر أو وصلة.",
			"pump": "اضغط رأس بئر واصل للنفط. الصهريج يستلم الخام تلقائيًا.",
		}
		extraction_hints = hints[extraction_tool]
		if not mine and extraction_tool == "scan":
			extraction_hints += "  ·  من $%d" % costs.scan
		elif costs.has(extraction_tool) and (extraction_tool == "explore" or (not mine and extraction_tool != "bore")):
			extraction_hints += "  ·  $%d" % costs[extraction_tool]
	if mine:
		extraction_map.assign(resource, playable, extraction_tool, extraction_ore, int(town.stock.cash))
		update_extraction_hint(extraction_map.quote)
	else:
		oil_field.assign(resource, playable, extraction_tool, int(town.stock.cash))
		update_extraction_hint(oil_field.quote)
	update_silo_actions()


func update_extraction_hint(quote: String) -> void:
	var instruction := quote
	if instruction == "":
		instruction = extraction_note if extraction_note != "" else extraction_hints
	extraction_hint.text = instruction
	var text_width := extraction_hint.get_theme_font("font").get_string_size(instruction, HORIZONTAL_ALIGNMENT_LEFT,
		-1, extraction_hint.get_theme_font_size("font_size")).x
	extraction_hint_panel.offset_left = -13 - clampf(text_width + 24.0, 217.0, 570.0)


func choose_extraction_tool(tool: String) -> void:
	extraction_tool = tool
	extraction_note = ""
	extraction_notice.stop()
	refresh_extraction(true)


func choose_extraction_ore(ore: String) -> void:
	extraction_ore = ore
	extraction_note = ""
	extraction_notice.stop()
	refresh_extraction(true)


func use_extraction_tool(cell: Vector2i) -> void:
	if extraction_page != "mine":
		return
	var before: int = town.stock.cash
	var result := town.extraction_action(extraction_page, extraction_tool, cell)
	if town.stock.cash != before:
		extraction_map.visit(cell, extraction_tool)
		autosave_due_at = town.tick
	show_extraction_result(result)


func use_oil_field_tool(command: String, point: Vector2, source: int, origin: Vector2) -> void:
	if extraction_page != "oil" or extraction_tool != command:
		return
	var before: int = town.stock.cash
	var result := town.use_oil_tool(command, point, source, origin)
	if town.stock.cash < before:
		oil_field.animate_action(command, point)
		autosave_due_at = town.tick
	show_extraction_result(result)


func edit_extraction_path(path: Array[Vector2i]) -> void:
	if extraction_page != "mine":
		return
	var previous := town.extraction.mine_layout_revision
	var result := town.edit_mine_path(extraction_tool, path)
	if town.extraction.mine_layout_revision != previous:
		autosave_due_at = town.tick
	show_extraction_result(result)


func update_silo_actions() -> void:
	var placing: bool = extraction_page == "mine" and extraction_tool == "silo" and extraction_map.silo_preview_column >= 0
	extraction_silo_actions.visible = placing
	if not placing:
		return
	var problem: String = extraction_map.silo_preview_problem()
	extraction_silo_confirm.text = "تثبيت الخام" if extraction_map.silo_preview_existing else "بناء  $%d" % extraction_map.silo_preview_price()
	extraction_silo_confirm.disabled = problem != ""
	extraction_silo_confirm.tooltip_text = problem


func confirm_extraction_silo() -> void:
	if extraction_page != "mine" or extraction_tool != "silo" or extraction_map.silo_preview_problem() != "":
		return
	var column: int = extraction_map.silo_preview_column
	var shift: float = extraction_map.silo_preview_shift
	extraction_map.cancel_silo_preview()
	edit_extraction_surface(column, shift)


func edit_extraction_surface(column: int, shift: float) -> void:
	if extraction_page != "mine" or extraction_tool not in ["silo", "demolish"]:
		return
	var previous := town.extraction.mine_layout_revision
	var command := "silo" if extraction_tool == "silo" else "remove_silo"
	var result := town.extraction_action("mine", command, Vector2i(column, 0), extraction_ore, shift)
	if town.extraction.mine_layout_revision != previous:
		autosave_due_at = town.tick
	show_extraction_result(result)


func show_extraction_result(result: String) -> void:
	extraction_note = result
	extraction_notice.start()
	refresh_extraction()


func buy_extraction() -> void:
	extraction_note = town.lease_extraction(extraction_page)
	extraction_notice.start()
	autosave_due_at = town.tick
	refresh_extraction(true)


func transfer_extraction() -> void:
	extraction_note = town.ship_mine_ore() if extraction_page == "mine" else town.link_extraction_refinery()
	extraction_notice.start()
	autosave_due_at = town.tick
	refresh_extraction()


func irrigation_pipe_at(screen: Vector2) -> Dictionary:
	if not menu_open or mode != 2 or network_tool != NetworkTool.IRRIGATION:
		return {}
	var hit: Dictionary = view.irrigation_view.pick_pipe(screen)
	return hit if not hit.is_empty() and town.irrigation_branch_source(hit.key) != "" else {}


func select_network_tool(tool: NetworkTool) -> void:
	network_tool = tool
	cancel_link()


func connectable(id: String) -> bool:
	return town.plots.has(id) and town.plots[id].kind not in ["", "road"]


func network_endpoint_name(id: String) -> String:
	return "عمود كهرباء" if id.begins_with("pole:") else NAMES[town.plots[id].kind]


func network_endpoint_at(screen: Vector2) -> String:
	if network_tool == NetworkTool.POWER:
		var pole: String = view.pick_power_pole(screen)
		if pole != "":
			return pole
	return view.pick_building(screen)


func network_source(id: String) -> bool:
	if network_tool == NetworkTool.POWER and id.begins_with("pole:"):
		return view.power_pole_points.has(id)
	if not connectable(id):
		return false
	if network_tool == NetworkTool.OIL:
		return town.plots[id].kind in ["pumpjack", "tank"]
	return network_tool != NetworkTool.IRRIGATION or town.plots[id].kind in ["intake", "water_tank"]


func target_problem(source: String, target: String, junction: Dictionary = {}) -> String:
	if network_tool == NetworkTool.IRRIGATION:
		if not junction.is_empty():
			return town.irrigation_branch_problem(junction.key, target)
		return town.irrigation_connection_problem(source, target)
	if network_tool == NetworkTool.POWER and (source.begins_with("pole:") or target.begins_with("pole:")):
		var pole := source if source.begins_with("pole:") else target
		var building := target if pole == source else source
		return town.power_tap_problem(building, view.power_pole_points.get(pole, Vector3.INF))
	return town.connection_problem(source, target, network_tool == NetworkTool.OIL)


func set_link_target(source: String, target: String, junction: Dictionary = {}) -> void:
	first_endpoint = source
	first_link_pipe = junction
	link_target = ""
	link_issue = ""
	if target != "" and target != source:
		link_issue = target_problem(source, target, junction)
		if link_issue == "":
			link_target = target
	elif network_tool == NetworkTool.POWER and town.plots.has(source) and not town.has_road_access(source):
		link_issue = Economy.ROAD_ACCESS_NEEDED
	preview_link(source, link_target, junction)


func cancel_link() -> void:
	first_endpoint = ""
	clear_draft()
	refresh()


func start_power_cut() -> void:
	first_endpoint = ""
	clear_draft()
	message.text = ""
	power_cut_mode = true
	refresh()


func apply_power_cut() -> void:
	if not power_cut_mode or power_cut_wire.is_empty():
		return
	var wire := power_cut_wire
	clear_draft()
	transact(func(): return town.disconnect_power(wire.edges, wire.tapped_site))


func apply_link() -> void:
	if first_endpoint == "" or link_target == "":
		return
	var source := first_endpoint
	var target := link_target
	var junction := first_link_pipe
	first_endpoint = ""
	clear_draft()
	if not junction.is_empty():
		transact(func(): return town.connect_irrigation_branch(junction.key, target, junction.point))
	elif network_tool == NetworkTool.IRRIGATION:
		transact(func(): return town.connect_irrigation(source, target))
	elif network_tool == NetworkTool.POWER and (source.begins_with("pole:") or target.begins_with("pole:")):
		var pole := source if source.begins_with("pole:") else target
		var building := target if pole == source else source
		var point: Vector3 = view.power_pole_points.get(pole, Vector3.INF)
		transact(func(): return town.connect_power_tap(building, point))
	else:
		transact(func(): return town.connect_sites(source, target, network_tool == NetworkTool.OIL))


func is_farm_plot(plot: Dictionary) -> bool:
	return plot.kind in Economy.FARM_BUILDINGS or (plot.kind == "" and plot.get("zone", "") == "agricultural")


func select_at(position_value: Vector2) -> void:
	if pending_build != "":
		aim_build_at(position_value)
		return
	if menu_open and mode == 2 and network_tool == NetworkTool.POWER:
		if power_cut_mode:
			power_cut_wire = view.pick_power_wire(position_value)
			view.show_power_cut(power_cut_wire)
			refresh()
			return
		var endpoint := network_endpoint_at(position_value)
		if network_source(endpoint):
			if connectable(endpoint):
				selected = endpoint
			if first_endpoint == "" or first_endpoint == endpoint:
				set_link_target(endpoint, "")
			else:
				set_link_target(first_endpoint, endpoint)
			refresh()
		return
	if first_endpoint == "":
		var junction := irrigation_pipe_at(position_value)
		if not junction.is_empty():
			set_link_target(town.irrigation_branch_source(junction.key), "", junction)
			refresh()
			return
	var id: String = view.pick_building(position_value)
	if extraction_directory:
		extraction_directory = false
	var farm_card := menu_open and mode == 3 and is_farm_plot(town.plots[selected])
	if id == "":
		if farm_card:
			close_menu()
		return
	var plot: Dictionary = town.plots[id]
	if selected != id:
		action_scroll.scroll_vertical = 0
	selected = id
	if farm_card and plot.kind == "" and not is_farm_plot(plot):
		close_menu()
		return
	if menu_open and mode == 2:
		if first_endpoint != "":
			set_link_target(first_endpoint, id, first_link_pipe)
		elif network_source(id):
			set_link_target(id, "")
		elif network_tool == NetworkTool.IRRIGATION:
			link_issue = "ابدأ بمضخة النهر أو بخزان الماء أو بأنبوب ري."
	elif is_farm_plot(plot) and (not menu_open or mode == 4 or (mode == 1 and pending_build == "" and zone_brush == "off")):
		select_mode(3)
		return
	elif plot.kind != "" and (not menu_open or mode == 3) and not is_farm_plot(plot):
		select_mode(4)
		return
	refresh()


func add_seed_button(parent: Control, caption: String, crop: String, ready: bool) -> void:
	var item := icon_button(parent, caption, 3, func(): transact(func(): return town.plant(selected, crop)), 40)
	item.icon = crop_icon(crop)
	item.custom_minimum_size.x = 102
	item.tooltip_text = "$10 · الحصاد %d وحدة" % Economy.CROP_YIELDS[crop] if ready else town.service_problem(selected)
	item.disabled = not ready
	item.button_down.connect(func():
		seed_drag = crop
		seed_previous = get_viewport().get_mouse_position()
		seeded_sites.clear()
	)


func _input(event: InputEvent) -> void:
	if not ready_to_play or system_page != "":
		seed_drag = ""
		return
	if extraction_page != "" or (industry_overlay != null and industry_overlay.visible) or (refinery_overlay != null and refinery_overlay.visible):
		return
	# Godot still sends the emulated mouse event to buttons and scroll containers.
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and not mobile_input:
		if mouse_active or not touches.is_empty() or seed_drag != "":
			reset_city_pointer()
	if seed_drag != "":
		handle_seed_input(event)
		return
	if event is InputEventScreenDrag and touches.has(event.index):
		touches[event.index] = event.position
		if pinching:
			pinch_motion_pending = true
		else:
			queue_map_motion(event.position)
		get_viewport().set_input_as_handled()
		return
	if not mobile_input and mouse_active and event is InputEventMouseMotion:
		queue_map_motion(event.position)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenTouch and not event.pressed and touches.has(event.index):
		if not event.canceled:
			flush_map_motion()
		touches.erase(event.index)
		if pinching:
			pinch_motion_pending = false
			pinching = false
			if touches.size() == 1:
				pointer_start = touches.values()[0]
				pointer_last_map = pointer_start
				pointer_moved = true
				camera_drag_captured = true
		else:
			if event.canceled:
				cancel_map_pointer()
			else:
				finish_map_pointer(event.position)
		get_viewport().set_input_as_handled()
	elif not mobile_input and mouse_active and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		flush_map_motion()
		mouse_active = false
		finish_map_pointer(event.position)
		get_viewport().set_input_as_handled()


func handle_seed_input(event: InputEvent) -> void:
	if not menu_open or mode != 3:
		seed_drag = ""
		return
	if event is InputEventMouseMotion or event is InputEventScreenDrag:
		sow_seed_drag(event.position)
	elif (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed) or (
		event is InputEventScreenTouch and not event.pressed):
		if not (event is InputEventScreenTouch and event.canceled):
			sow_seed_drag(event.position)
		seed_drag = ""
		if not seeded_sites.is_empty():
			message.text = "بدأ البستانيون الزراعة في %d حقل." % seeded_sites.size()
			write_save()
			refresh()
			get_viewport().set_input_as_handled()


func map_blocked(at: Vector2) -> bool:
	for control: Control in map_ui:
		if control.is_visible_in_tree() and control.get_global_rect().has_point(at):
			return true
	return false


func sow_seed_drag(at: Vector2) -> void:
	var distance := seed_previous.distance_to(at)
	var steps := maxi(1, ceili(distance / 10.0))
	var previous_count := seeded_sites.size()
	for step in range(1, steps + 1):
		var point := seed_previous.lerp(at, step / float(steps))
		if map_blocked(point):
			continue
		var id: String = view.pick_building(point)
		if id != "" and not seeded_sites.has(id) and town.can_plant(id) and town.stock.cash >= 10:
			town.plant(id, seed_drag)
			seeded_sites[id] = true
	if previous_count != seeded_sites.size():
		view.redraw(town, selected)
	seed_previous = at


func _unhandled_input(event: InputEvent) -> void:
	if not ready_to_play:
		return
	if event.is_action_pressed("ui_cancel"):
		if system_page != "":
			back_system()
		elif extraction_page == "mine" and extraction_map.silo_preview_column >= 0:
			extraction_map.cancel_gesture()
			extraction_map.cancel_silo_preview()
		elif extraction_page != "":
			close_extraction()
		elif industry_overlay.visible:
			close_industry()
		elif refinery_overlay.visible:
			close_refinery()
		elif menu_open:
			close_menu()
		else:
			show_system("pause")
		get_viewport().set_input_as_handled()
		return
	if extraction_page != "" or industry_overlay.visible or refinery_overlay.visible:
		return
	if system_page != "" or seed_drag != "" or event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventScreenTouch and event.pressed:
		if touches.size() >= 2:
			return
		if mouse_active:
			mouse_active = false
			cancel_map_pointer()
		touches[event.index] = event.position
		if touches.size() == 1:
			pointer_start = event.position
			begin_map_pointer()
			pinching = false
		elif touches.size() == 2:
			map_motion_pending = false
			apply_camera_pan()
			camera_drag_captured = false
			road_dragging = false
			build_dragging = false
			pinching = true
			var positions := touches.values()
			pinch_distance = positions[0].distance_to(positions[1])
			pinch_midpoint = (positions[0] + positions[1]) * .5
	elif not mobile_input and touches.is_empty() and event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			mouse_active = true
			pointer_start = event.position
			begin_map_pointer()
		elif event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			view.zoom(.9 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.1)


func queue_map_motion(at: Vector2) -> void:
	pending_map_point = at
	map_motion_pending = true


func flush_map_motion() -> void:
	if pinch_motion_pending:
		pinch_motion_pending = false
		update_pinch()
	elif map_motion_pending:
		map_motion_pending = false
		move_map_pointer(pending_map_point)


func update_pinch() -> void:
	var positions := touches.values()
	var midpoint: Vector2 = (positions[0] + positions[1]) * .5
	var distance: float = positions[0].distance_to(positions[1])
	if distance > 8.0 and pinch_distance > 8.0:
		var anchor: Vector3 = view.ground_at(pinch_midpoint)
		view.zoom(pinch_distance / distance)
		view.camera.position += anchor - view.ground_at(midpoint)
		view.clamp_camera()
		camera_moved_until = Time.get_ticks_msec() + 220
	pinch_distance = distance
	pinch_midpoint = midpoint


func move_map_pointer(at: Vector2) -> void:
	if (not camera_drag_captured and map_blocked(at)) or (not pointer_moved and at.distance_to(pointer_start) < 7.0):
		return
	var relative := at - pointer_last_map
	if road_dragging and not pointer_moved:
		road_started = false
		road_manual_turn = false
	pointer_moved = true
	pointer_last_map = at
	if road_dragging:
		move_road_pointer(at)
	elif build_drag():
		move_build_preview(at)
	elif zone_drag():
		preview_area(at)
	elif grid_drag():
		preview_link(pressed_link_source, network_endpoint_at(at), pressed_pipe)
	else:
		queued_camera_pan += relative


func apply_camera_pan() -> void:
	if queued_camera_pan != Vector2.ZERO:
		var largest_step := get_viewport().get_visible_rect().size.y * .30
		view.pan(queued_camera_pan.limit_length(largest_step))
		queued_camera_pan = Vector2.ZERO
		camera_moved_until = Time.get_ticks_msec() + 220


func cancel_map_pointer() -> void:
	camera_drag_captured = false
	queued_camera_pan = Vector2.ZERO
	map_motion_pending = false
	build_dragging = false
	if road_dragging or zone_drag():
		cancel_draft()


func finish_map_pointer(at: Vector2) -> void:
	apply_camera_pan()
	var dragged_camera := camera_drag_captured
	camera_drag_captured = false
	if map_blocked(at) and not pointer_moved:
		road_dragging = false
		build_dragging = false
		return
	var destination := pointer_last_map if map_blocked(at) else at
	if dragged_camera and pointer_moved:
		return
	if road_dragging:
		finish_road_pointer(destination)
	else:
		release_pointer(destination)


func begin_map_pointer() -> void:
	map_motion_pending = false
	pointer_last_map = pointer_start
	pointer_moved = false
	pressed_pipe = irrigation_pipe_at(pointer_start)
	pressed_link_source = ""
	if menu_open and mode == 2 and not power_cut_mode:
		if not pressed_pipe.is_empty():
			pressed_link_source = town.irrigation_branch_source(pressed_pipe.key)
		else:
			var start := network_endpoint_at(pointer_start)
			if network_source(start):
				pressed_link_source = start
	road_dragging = menu_open and mode == 1 and zone_brush == "road" and not pan_tool and road_map_contains(road_cell_at(pointer_start))
	build_dragging = menu_open and mode == 1 and pending_build != "" and view.placement_hit(pointer_start)
	build_drag_offset = Vector3.ZERO
	if build_dragging:
		build_drag_offset = view.placement_preview.global_position - view.ground_at(pointer_start)
	camera_drag_captured = not map_blocked(pointer_start) and not (road_dragging or build_drag() or zone_drag() or grid_drag())


func build_drag() -> bool:
	return build_dragging and pending_build != "" and mode == 1 and menu_open


func move_build_preview(at: Vector2) -> void:
	aim_build_at(at, build_drag_offset)


func aim_build_at(at: Vector2, grab_offset := Vector3.ZERO) -> void:
	if Economy.supports_manual_offset(pending_build):
		build_ground = view.ground_at(at) + grab_offset
	else:
		var target: String = view.pick(at, 3.52)
		if target == "":
			return
		selected = target
	update_build_preview()


func road_cell_at(screen: Vector2) -> Vector2i:
	var hit: Vector3 = view.ground_at(screen)
	return view.road_cell_at(hit)


func road_map_contains(cell: Vector2i) -> bool:
	return cell.x >= Economy.MAP_MIN.x and cell.x <= Economy.MAP_MAX.x and cell.y >= Economy.MAP_MIN.y and cell.y <= Economy.MAP_MAX.y


func move_road_pointer(screen: Vector2) -> void:
	var target := road_cell_at(screen)
	if not road_map_contains(target) or (road_started and target == road_end):
		return
	if not road_started:
		road_start = road_cell_at(pointer_start)
		road_started = true
	road_end = target
	update_road_preview()


func finish_road_pointer(screen: Vector2) -> void:
	move_road_pointer(screen)
	road_dragging = false
	refresh(false)


func road_crosses_river() -> bool:
	return mini(road_start.y, road_end.y) < Economy.BRIDGE_ROW and maxi(road_start.y, road_end.y) > Economy.BRIDGE_ROW


func road_path(first_option: bool) -> Array[Vector2i]:
	var path: Array[Vector2i] = [road_start]
	if Economy.is_bridge_cell(road_start):
		var bank := Economy.BRIDGE_ROW + signi(road_end.y - Economy.BRIDGE_ROW)
		var turn := road_end.y if first_option else bank
		append_road_segment(path, Vector2i(road_start.x, turn))
		append_road_segment(path, Vector2i(road_end.x, turn))
	elif Economy.is_bridge_cell(road_end):
		var bank := Economy.BRIDGE_ROW + signi(road_start.y - Economy.BRIDGE_ROW)
		var turn := road_start.y if first_option else bank
		append_road_segment(path, Vector2i(road_start.x, turn))
		append_road_segment(path, Vector2i(road_end.x, turn))
	elif road_crosses_river():
		var column: int = Economy.BRIDGE_COLUMNS[0 if first_option else 1]
		append_road_segment(path, Vector2i(column, road_start.y))
		append_road_segment(path, Vector2i(column, road_end.y))
	else:
		var corner := Vector2i(road_end.x, road_start.y) if first_option else Vector2i(road_start.x, road_end.y)
		append_road_segment(path, corner)
	append_road_segment(path, road_end)
	return path


func append_road_segment(path: Array[Vector2i], target: Vector2i) -> void:
	var cell := path.back() as Vector2i
	var direction := (target - cell).sign()
	while cell != target:
		cell += direction
		path.append(cell)


func road_cell_problem(cell: Vector2i) -> String:
	var id: String = view.visual_index.get(cell, "")
	return town.road_problem(cell if id == "" else Economy.SITES[int(id)])


func road_path_score(path: Array[Vector2i]) -> int:
	var score := 0
	for cell: Vector2i in path:
		var id: String = view.visual_index.get(cell, "")
		if road_cell_problem(cell) != "":
			score += 100
		elif id != "" and town.plots[id].kind != "road":
			score += 1
	if score < 100 and view.road_crosses_manual_building(town, path):
		score += 100
	return score


func road_detour() -> Array[Vector2i]:
	if road_cell_problem(road_start) != "" or road_cell_problem(road_end) != "":
		return []
	var key := [town, town.street_revision, town.tick, town.owned_districts.size()]
	if key != road_detour_key:
		road_detour_key = key
		road_detour_graph = AStar2D.new()
		road_detour_points.clear()
		for y in range(Economy.MAP_MIN.y, Economy.MAP_MAX.y + 1):
			for x in range(Economy.MAP_MIN.x, Economy.MAP_MAX.x + 1):
				var cell := Vector2i(x, y)
				if road_cell_problem(cell) != "":
					continue
				var index := road_detour_points.size()
				road_detour_points[cell] = index
				road_detour_graph.add_point(index, Vector2(cell), 1.0 if view.road_at(town, cell) else 1.08)
		for cell: Vector2i in road_detour_points:
			var directions := [Vector2i.DOWN] if cell.y == Economy.BRIDGE_ROW else [Vector2i.RIGHT, Vector2i.DOWN]
			for direction: Vector2i in directions:
				var next := cell + direction
				if road_detour_points.has(next):
					road_detour_graph.connect_points(road_detour_points[cell], road_detour_points[next])
	var route: Array[Vector2i] = []
	if not road_detour_points.has(road_start) or not road_detour_points.has(road_end):
		return route
	for point: Vector2 in road_detour_graph.get_point_path(road_detour_points[road_start], road_detour_points[road_end]):
		route.append(Vector2i(point))
	return route


func update_road_preview() -> void:
	var route: Array[Vector2i] = []
	var checked := false
	if road_manual_turn:
		route = road_path(road_x_first)
	if not road_manual_turn:
		var major_axis := absi(road_end.x - road_start.x) >= absi(road_end.y - road_start.y)
		var direct := road_path(major_axis)
		var alternate := road_path(not major_axis)
		var direct_score := road_path_score(direct)
		var alternate_score := direct_score if direct == alternate else road_path_score(alternate)
		var use_direct := direct_score <= alternate_score
		road_x_first = major_axis if use_direct else not major_axis
		route = direct if use_direct else alternate
		checked = mini(direct_score, alternate_score) < 100
		if mini(direct_score, alternate_score) >= 100:
			var detour := road_detour()
			if not detour.is_empty() and road_path_score(detour) < 100:
				route = detour
				checked = true
	road_route = route
	draft.clear()
	view.zone_hover.clear()
	view.invalid_hover.clear()
	view.hover_zone = "road"
	road_error = ""
	for cell: Vector2i in route:
		var id: String = view.visual_index.get(cell, "")
		var issue := road_cell_problem(cell)
		if issue != "":
			if road_error == "":
				road_error = issue
		elif id != "" and town.plots[id].kind != "road":
			draft.append(id)
	if not checked and road_error == "" and view.road_crosses_manual_building(town, route):
		road_error = "غيّر مسار الطريق حتى ما يمرّ داخل مبنى."
	var blocker := road_blocker()
	road_tool_hint.text = road_price_caption("المسار") if blocker == "" else blocker
	view.show_road_preview(town, route, blocker.is_empty())
	view.show_build_grid(false, false, false)


func road_price_caption(action: String) -> String:
	return "%s  \u2066$%d\u2069" % [action, draft.size() * int(Economy.TYPES["road"][0])]


func road_blocker() -> String:
	if road_error != "":
		return road_error
	if draft.is_empty():
		return "مدّ الطريق إلى أرض فارغة"
	if int(town.stock.cash) < draft.size() * int(Economy.TYPES["road"][0]):
		return "الرصيد غير كافٍ"
	return ""


func switch_road_turn() -> void:
	road_manual_turn = true
	road_x_first = not road_x_first
	update_road_preview()
	refresh(false)


func grid_drag() -> bool:
	return menu_open and mode == 2 and pressed_link_source != ""


func release_pointer(at: Vector2) -> void:
	if pen_tool != "" and menu_open and mode == 1 and not pointer_moved and at.distance_to(pointer_start) < 10:
		edit_pen_at(at)
		return
	if build_drag():
		if pointer_moved:
			move_build_preview(at)
		build_dragging = false
	elif zone_drag():
		if zone_brush == "agricultural" and not pointer_moved:
			var id: String = view.pick_building(at)
			if id != "" and is_farm_plot(town.plots[id]):
				selected = id
				select_mode(3)
				return
		preview_area(at, true)
		refresh()
	elif not pointer_moved and at.distance_to(pointer_start) < 10:
		select_at(at)
	elif grid_drag():
		set_link_target(pressed_link_source, network_endpoint_at(at), pressed_pipe)
		if town.plots.has(link_target):
			selected = link_target
		elif town.plots.has(first_endpoint):
			selected = first_endpoint
		refresh()


func choose_pen_tool(tool: String) -> void:
	clear_draft()
	clear_pen_tool()
	pen_tool = tool
	zone_brush = "off"
	pen_build_hint.text = "اختَر حظيرة على الخريطة." if tool != "" else ""
	refresh()


func clear_pen_tool() -> void:
	pen_tool = ""
	pen_edit_site = ""
	pen_first = Vector2.INF


func edit_pen_at(at: Vector2) -> void:
	if pen_edit_site == "":
		var target: String = view.pick_building(at)
		if target == "" or not view.props.has(target) or not town.plots[target].kind in Economy.ANIMAL_PENS or not town.active(target):
			pen_build_hint.text = "اختَر حظيرة مكتملة على الخريطة."
			return
		pen_edit_site = target
		selected = target
	var site: Node3D = view.props[pen_edit_site][1]
	var local := site.to_local(view.ground_at(at))
	var point := Vector2(local.x, local.z).snapped(Vector2(.25, .25))
	var edge := 3.5 if town.plots[selected].get("valley_ranch", false) else 3.0
	var front := Economy.VALLEY_RANCH_FRONT if edge == 3.5 else edge
	if absf(point.x) > edge or point.y < -edge or point.y > front:
		pen_build_hint.text = "اختَر نقطة داخل حدود الحظيرة."
		return
	if pen_tool in ["fence", "gate"] and not pen_first.is_finite():
		pen_first = point
		pen_build_hint.text = "اختَر نهاية القطعة."
		return
	var start := pen_first if pen_first.is_finite() else point
	if pen_tool in ["fence", "gate"] and start.distance_to(point) < .5:
		pen_build_hint.text = "اختَر نهاية أبعد."
		return
	pen_first = Vector2.INF
	var target := pen_edit_site
	pen_edit_site = ""
	transact(func(): return town.edit_pen_piece(target, pen_tool, start, point))
	pen_build_hint.text = message.text


func zone_drag() -> bool:
	return menu_open and mode == 1 and not pan_tool and zone_brush not in ["off", "road"] and view.pick(pointer_start, 3.52) != ""


func preview_area(at: Vector2, force := false) -> void:
	var origin: String = view.pick(pointer_start, 3.52)
	var target: String = view.pick(at, 3.52)
	if origin == "" or target == "":
		return
	var snap := Vector2i(origin.to_int(), target.to_int())
	if last_zone_selection == snap and not force:
		return
	last_zone_selection = snap
	var from: Vector2i = view.visual_cell(origin)
	var to: Vector2i = view.visual_cell(target)
	draft.clear()
	view.zone_hover.clear()
	view.invalid_hover.clear()
	view.hover_zone = zone_brush
	draft_size = (to - from).abs() + Vector2i.ONE
	for y in range(mini(from.y, to.y), maxi(from.y, to.y) + 1):
		for x in range(mini(from.x, to.x), maxi(from.x, to.x) + 1):
			preview_cell(Vector2i(x, y), true)
	detail.text = draft_caption()
	selection_info.text = detail.text
	view.show_build_grid(true, false, false, true)
	view.redraw(town, selected)


func draft_caption() -> String:
	if draft.is_empty():
		return "ماكو قطع صالحة بهالتحديد."
	if zone_brush != "":
		var roads := town.connected_road_cells()
		var has_access := false
		for id: String in draft:
			if town.road_access(id, roads):
				has_access = true
				break
		if not has_access:
			return "%d × %d · البناء ينتظر شارعًا متصلًا" % [draft_size.x, draft_size.y]
	return "%d × %d · %d قطع صالحة" % [draft_size.x, draft_size.y, draft.size()]


func preview_cell(cell: Vector2i, planning: bool) -> void:
	var id: String = view.visual_index.get(cell, "")
	if id == "":
		return
	var plot: Dictionary = town.plots[id]
	var occupied: bool = plot.kind != "" and zone_brush != ""
	if planning and (not plot.owned or occupied):
		view.invalid_hover[id] = true
	else:
		view.zone_hover.append(id)
		if planning:
			draft.append(id)


func preview_link_cells(from: Vector2i, to: Vector2i) -> void:
	var cell := from
	preview_cell(cell, false)
	while cell.x != to.x:
		cell.x += signi(to.x - cell.x)
		preview_cell(cell, false)
	while cell.y != to.y:
		cell.y += signi(to.y - cell.y)
		preview_cell(cell, false)


func preview_link(source: String, target: String, junction: Dictionary = {}) -> void:
	if source == "":
		return
	var snap := source + "|" + target
	if last_network_preview == snap and last_preview_pipe == junction:
		return
	last_network_preview = snap
	last_preview_pipe = junction
	view.zone_hover.clear()
	view.invalid_hover.clear()
	match network_tool:
		NetworkTool.POWER:
			view.show_power_preview(town, source, target)
		NetworkTool.OIL:
			view.hover_zone = "pipe"
			var origin: Vector2i = view.visual_cell(source)
			preview_link_cells(origin, view.visual_cell(target) if target != "" else origin)
		NetworkTool.IRRIGATION:
			var destination := target
			if destination != "" and target_problem(source, destination, junction) != "":
				destination = ""
			view.show_irrigation_preview(source, destination, town, junction)
	view.redraw(town, selected)


func toggle_planning_pan() -> void:
	pan_tool = not pan_tool
	confirm_bar.get_child(2).text = "تحديد" if pan_tool else "تحريك"


func commit_draft() -> void:
	if draft.is_empty() or (zone_brush == "road" and not road_blocker().is_empty()):
		return
	var selection: Array[String] = draft.duplicate()
	var brush := zone_brush
	var route: Array[Vector2i] = []
	if brush == "road":
		route = road_route.duplicate()
	clear_draft()
	if brush == "road":
		message.text = town.lay_roads(selection)
		town.refresh_service_connections()
		autosave_due_at = town.tick
		construction_save_pending = true
		refresh()
		var built: Array[String] = []
		for id: String in selection:
			if town.plots[id].kind == "road":
				built.append(id)
		view.work_fx.animate_roads(view, built, route)
	else:
		transact(func(): return town.designate(selection, brush))


func clear_draft() -> void:
	pan_tool = false
	confirm_bar.get_child(2).text = "تحريك"
	pending_build = ""
	preview_variant = -1
	build_dragging = false
	build_facing = 0
	build_ground = Vector3.ZERO
	view.hide_placement()
	view.clear_power_preview()
	draft.clear()
	draft_size = Vector2i.ZERO
	last_network_preview = ""
	last_preview_pipe = {}
	first_link_pipe = {}
	pressed_pipe = {}
	pressed_link_source = ""
	last_zone_selection = Vector2i(-2, -2)
	road_started = false
	road_detour_key.clear()
	road_dragging = false
	road_manual_turn = false
	road_error = ""
	road_route.clear()
	view.clear_road_preview()
	link_target = ""
	link_issue = ""
	power_cut_mode = false
	power_cut_wire = {}
	view.clear_irrigation_preview()
	view.zone_hover.clear()
	view.invalid_hover.clear()


func cancel_draft() -> void:
	clear_draft()
	refresh()


func preview_build(kind: String) -> void:
	clear_pen_tool()
	clear_draft()
	pending_build = kind
	var irrigation_build := kind in ["intake", "water_tank"]
	if not irrigation_build or town.build_problem(selected, kind) != "":
		var origin: Vector2i = view.visual_cell(selected)
		var nearest := INF
		for id: String in town.plots:
			if town.build_problem(id, kind, Vector2.INF, false, false) != "":
				continue
			var distance: float = Vector2(view.visual_cell(id) - origin).length_squared()
			if not town.has_road_access(id):
				distance += 10000.0
			if distance < nearest:
				nearest = distance
				selected = id
	build_ground = view.building_position(town, selected, kind)
	if kind in ["house", "apartments"]:
		preview_variant = view.residential_seed(kind, build_ground)
	if kind in ["house", "apartments", "school", "hospital", "market", "workshop", "refinery", "fuel_station"] or Industry.SILOS.has(kind):
		var road := town.access_street(selected, town.connected_road_cells())
		if road != Economy.NO_ROAD:
			var approach: Vector3 = Economy.street_center(road) - build_ground
			build_facing = posmod(roundi(atan2(approach.x, approach.z) / (PI * .5)), 4)
	if Economy.supports_manual_offset(kind) and town.has_road_access(selected):
		build_ground = view.move_preview_to_frontage(town, selected, kind, build_facing, preview_variant, build_ground)
	refresh(false)


func resolve_build_placement() -> Dictionary:
	if Economy.supports_manual_offset(pending_build):
		return view.manual_placement(town, selected, pending_build, build_facing, build_ground, preview_variant)
	return {"id": selected, "offset": Vector2.INF, "facing": build_facing, "valid": true}


func build_placement_problem(placement: Dictionary) -> String:
	var problem := town.build_problem(placement.id, pending_build, placement.offset)
	if problem == "" and not placement.valid:
		return "ابتعد شوي عن الشارع أو المبنى."
	return problem


func update_build_preview() -> void:
	var placement := resolve_build_placement()
	selected = placement.id
	var problem := build_placement_problem(placement)
	var plot: Dictionary = town.plots[selected]
	var caption := "موقع غير صالح"
	if int(town.stock.cash) < int(Economy.TYPES[pending_build][0]):
		caption = "الرصيد غير كافٍ"
	elif not plot.owned:
		caption = "أرض غير مملوكة"
	elif plot.kind != "":
		caption = "الموقع مشغول"
	elif pending_build == "intake" and not Economy.riverside(selected):
		caption = "اختَر ضفة النهر"
	elif problem == Economy.ROAD_ACCESS_NEEDED:
		caption = "يحتاج طريق متصل"
	elif not placement.valid:
		caption = "خلّي مسافة صغيرة"
	elif town.construction_problem(pending_build) != "":
		caption = "مواد ناقصة · \u2066$%d\u2069" % int(Economy.TYPES[pending_build][0])
	build_confirm_caption.text = "✓ بناء  \u2066$%d\u2069" % int(Economy.TYPES[pending_build][0]) if problem == "" else caption
	build_confirm_caption.add_theme_color_override("font_color", TEXT)
	build_confirm_action.tooltip_text = problem
	build_confirm_action.accessibility_name = build_confirm_caption.text
	build_confirm_action.disabled = problem != ""
	show_build_materials(build_confirm_materials, pending_build, 20, true)
	view.show_placement(selected, pending_build, placement.facing, problem == "", town, placement.offset, preview_variant)


func rotate_build() -> void:
	build_facing = (build_facing + 1) % 4
	update_build_preview()


func confirm_build() -> void:
	if not ready_to_play or pending_build == "":
		return
	var placement := resolve_build_placement()
	if build_placement_problem(placement) != "":
		return
	var kind := pending_build
	var variant := preview_variant
	selected = placement.id
	clear_draft()
	if kind in Economy.FARM_BUILDINGS:
		mode = 3
	elif kind in ENERGY_BUILDINGS:
		mode = 2
		network_tool = NetworkTool.POWER
	elif Industry.SILOS.has(kind) or kind == "workshop":
		mode = 4
	var result := town.build(placement.id, kind, placement.facing, placement.offset, variant)
	message.text = result
	autosave_due_at = town.tick
	construction_save_pending = true
	if town.plots[selected].kind == kind and town.plots[selected].work > 0:
		pending_build_visual = selected
		build_confirm.hide()
		refresh_build_controls(false)
		message.show()


func cancel_build() -> void:
	clear_draft()
	refresh()
