extends TextureRect

const Cutaway = preload("res://game/ui/extraction/mine_cutaway.gdshader")
const MASK_PIXELS := Vector2i(1024, 768)
const LIGHT_PIXELS := Vector2i(224, 160)

var shading := ShaderMaterial.new()
var cut_texture: ImageTexture
var lamp_texture: ImageTexture


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	show_behind_parent = true
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	texture = load("res://game/ui/extraction/mine_meadow.jpg")
	shading.shader = Cutaway
	shading.set_shader_parameter("rock_wall", load("res://game/ui/extraction/mine_wall.jpg"))
	shading.set_shader_parameter("shale", load("res://game/ui/extraction/shale.jpg"))
	shading.set_shader_parameter("slate", load("res://game/ui/extraction/slate.jpg"))
	shading.set_shader_parameter("bedrock", load("res://game/ui/extraction/bedrock.jpg"))
	material = shading


func fit_window(area: Rect2, view_size: Vector2) -> void:
	position = area.position
	size = area.size
	shading.set_shader_parameter("window_origin", (area.position - Vector2(area.size.x * .5 - view_size.x * .5, 0.0)) / view_size)
	shading.set_shader_parameter("window_scale", area.size / view_size)


func set_lamp_power(active: bool) -> void:
	shading.set_shader_parameter("lamp_power", 1.0 if active else 0.0)


func carve(galleries: Array[Rect2], shafts: Array[Rect2], lamp_positions: Array[Vector2]) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var mask := Image.create_empty(MASK_PIXELS.x, MASK_PIXELS.y, false, Image.FORMAT_L8)
	var scale_to_mask := Vector2(MASK_PIXELS) / size
	for shaft: Rect2 in shafts:
		cut_shaft(mask, Rect2i(Vector2i((shaft.position - position) * scale_to_mask), Vector2i(shaft.size * scale_to_mask)))
	for gallery: Rect2 in galleries:
		cut_gallery(mask, Rect2i(Vector2i((gallery.position - position) * scale_to_mask), Vector2i(gallery.size * scale_to_mask)))
	if cut_texture == null:
		cut_texture = ImageTexture.create_from_image(mask)
		shading.set_shader_parameter("openings", cut_texture)
	else:
		cut_texture.update(mask)

	var light := Image.create_empty(LIGHT_PIXELS.x, LIGHT_PIXELS.y, false, Image.FORMAT_L8)
	var scale_to_light := Vector2(LIGHT_PIXELS) / size
	for lamp: Vector2 in lamp_positions:
		paint_lamp(light, (lamp - position) * scale_to_light, Vector2(57, 41) * scale_to_light)
	if lamp_texture == null:
		lamp_texture = ImageTexture.create_from_image(light)
		shading.set_shader_parameter("lamps", lamp_texture)
	else:
		lamp_texture.update(light)


func cut_gallery(mask: Image, area: Rect2i) -> void:
	var bounds := area.intersection(Rect2i(Vector2i.ZERO, MASK_PIXELS))
	var lip := float(mini(31, maxi(1, area.size.x / 4)))
	var seed := float(area.position.y) * .17 + area.position.x * .023
	for x in range(bounds.position.x, bounds.end.x):
		var offset := float(x - area.position.x)
		var left_cap := 1.0 - smoothstep(0.0, lip, offset)
		var right_cap := 1.0 - smoothstep(0.0, lip, float(area.end.x - x))
		var arch := sin(offset * .081 + seed) * 2.5 + cos(offset * .29 + seed) * 1.24
		var top := area.position.y + roundi(arch + area.size.y * (.57 * left_cap + .44 * right_cap))
		var bottom := area.end.y - roundi(area.size.y * (.20 * left_cap + .33 * right_cap)
			+ sin(offset * .27 + seed) * 1.22)
		var strip := Rect2i(x, top, 1, maxi(0, bottom - top)).intersection(Rect2i(Vector2i.ZERO, MASK_PIXELS))
		if strip.has_area():
			mask.fill_rect(strip, Color.WHITE)


func cut_shaft(mask: Image, area: Rect2i) -> void:
	var bounds := area.intersection(Rect2i(Vector2i.ZERO, MASK_PIXELS))
	var seed := float(area.position.x) * .23
	for y in range(bounds.position.y, bounds.end.y):
		var left := area.position.x + roundi(sin(y * .34 + seed) * 1.7 + sin(y * .13) * 1.2)
		var right := area.end.x + roundi(sin(y * .24 + seed) * 2.3 + cos(y * .45))
		var strip := Rect2i(left, y, maxi(0, right - left), 1).intersection(Rect2i(Vector2i.ZERO, MASK_PIXELS))
		if strip.has_area():
			mask.fill_rect(strip, Color.WHITE)


func paint_lamp(light: Image, center: Vector2, reach: Vector2) -> void:
	var first := Vector2i((center - reach).floor()).max(Vector2i.ZERO)
	var last := Vector2i((center + reach).ceil()).min(LIGHT_PIXELS - Vector2i.ONE)
	for y in range(first.y, last.y + 1):
		for x in range(first.x, last.x + 1):
			var radius := ((Vector2(x, y) - center) / reach).length_squared()
			var energy := 1.0 - clampf(radius, 0.0, 1.0)
			energy *= energy
			if energy > light.get_pixel(x, y).r:
				light.set_pixel(x, y, Color(energy, energy, energy))
