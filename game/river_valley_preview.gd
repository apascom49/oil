extends Node2D

@onready var camera: Camera2D = $Camera
@onready var landscape: Sprite2D = $Landscape
var magnification := 1.0

func _ready() -> void:
	get_viewport().size_changed.connect(update_view)
	update_view()

func update_view() -> void:
	var frame := get_viewport_rect().size
	var art := landscape.texture.get_size()
	var fit := minf(frame.x / art.x, frame.y / art.y)
	camera.zoom = Vector2.ONE * fit * magnification
	var limit := ((art - frame / camera.zoom) * 0.5).max(Vector2.ZERO)
	camera.position = camera.position.clamp(-limit, limit)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			magnification *= 1.15
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			magnification /= 1.15
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		camera.position -= event.relative / camera.zoom
	elif event is InputEventMagnifyGesture:
		magnification *= event.factor
	elif event is InputEventScreenDrag:
		camera.position -= event.relative / camera.zoom
	else:
		return
	magnification = clampf(magnification, 1.0, 2.5)
	update_view()
