@tool
extends EditorPlugin

var dock: VBoxContainer
var overlay: TextureRect
var chooser: FileDialog
var alignment := Vector2.ZERO
var zoom := 1.0

func _enter_tree() -> void:
	dock = VBoxContainer.new()
	dock.name = "Park Reference"
	var load_shot := Button.new()
	load_shot.text = "Open Godot screenshot"
	dock.add_child(load_shot)
	var opacity := HSlider.new()
	opacity.max_value = 1.0
	opacity.step = .01
	opacity.value = .5
	opacity.tooltip_text = "Screenshot opacity"
	dock.add_child(opacity)
	var guide := Label.new()
	guide.text = "Align the screenshot to the reference with X, Y and zoom."
	guide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dock.add_child(guide)
	var reference := TextureRect.new()
	reference.texture = load("res://addons/park_reference/reference.png")
	reference.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	reference.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	reference.size_flags_vertical = Control.SIZE_EXPAND_FILL
	reference.custom_minimum_size = Vector2(220, 260)
	dock.add_child(reference)
	overlay = TextureRect.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	overlay.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.modulate.a = opacity.value
	reference.add_child(overlay)
	opacity.value_changed.connect(func(value: float): overlay.modulate.a = value)
	for axis in ["X", "Y", "Zoom"]:
		var row := HBoxContainer.new()
		var caption := Label.new()
		caption.text = axis
		row.add_child(caption)
		var slider := HSlider.new()
		slider.min_value = .25 if axis == "Zoom" else -300.0
		slider.max_value = 4.0 if axis == "Zoom" else 300.0
		slider.step = .01 if axis == "Zoom" else 1.0
		slider.value = 1.0 if axis == "Zoom" else 0.0
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.value_changed.connect(adjust_alignment.bind(axis))
		row.add_child(slider)
		dock.add_child(row)
	reference.resized.connect(update_alignment)
	reference.clip_contents = true
	chooser = FileDialog.new()
	chooser.access = FileDialog.ACCESS_FILESYSTEM
	chooser.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	chooser.filters = PackedStringArray(["*.png,*.jpg,*.webp ; Screenshot"])
	dock.add_child(chooser)
	load_shot.pressed.connect(func(): chooser.popup_centered_ratio(.65))
	chooser.file_selected.connect(load_capture)
	add_control_to_dock(DOCK_SLOT_RIGHT_BL, dock)

func load_capture(path: String) -> void:
	var photo := Image.load_from_file(path)
	if photo != null and not photo.is_empty():
		overlay.texture = ImageTexture.create_from_image(photo)

func adjust_alignment(value: float, axis: String) -> void:
	match axis:
		"X": alignment.x = value
		"Y": alignment.y = value
		"Zoom": zoom = value
	update_alignment()

func update_alignment() -> void:
	overlay.pivot_offset = overlay.size * .5
	overlay.scale = Vector2.ONE * zoom
	overlay.position = alignment

func _exit_tree() -> void:
	remove_control_from_docks(dock)
	dock.queue_free()
