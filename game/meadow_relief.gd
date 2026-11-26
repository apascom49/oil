extends Node3D

const CHUNK := 28
const STEPS := 8
var chunks := {}
var graded := {}
var ground_material: Material

func form(at: Vector2) -> float:
	var waves := 0.5 + 0.5 * sin(at.x * .105 + cos(at.y * .13)) * cos(at.y * .14 - at.x * .039)
	var height := .06 + .52 * waves * waves
	return height * smoothstep(4.4, 10, absf(at.y - 17.25))

func elevation(at: Vector2) -> float:
	var cell := Vector2i((at / 7.0 + Vector2(1, 1.5)).round())
	var blend := 1.0
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var neighbor := cell + Vector2i(dx, dz)
			if graded.has(neighbor):
				var center := (Vector2(neighbor) - Vector2(1, 1.5)) * 7
				var outside := ((at - center).abs() - Vector2.ONE * 4.9).max(Vector2.ZERO)
				blend = minf(blend, smoothstep(0, 2.1, outside.length()))
	return form(at) * blend

func initialize(material: Material) -> void:
	ground_material = material
	for z in range(-5, 5):
		for x in range(-5, 5):
			var key := Vector2i(x, z)
			var patch := MeshInstance3D.new()
			add_child(patch)
			patch.material_override = material
			patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			patch.position = Vector3(x * CHUNK, -.035, z * CHUNK)
			chunks[key] = patch
			rebuild(key)

func grade(occupied: Dictionary) -> void:
	var dirty := {}
	for cells: Dictionary in [graded, occupied]:
		for cell: Vector2i in cells:
			if graded.has(cell) == occupied.has(cell):
				continue
			var center := (Vector2(cell) - Vector2(1, 1.5)) * 7
			var start := Vector2i(((center - Vector2.ONE * 9) / CHUNK).floor())
			var end := Vector2i(((center + Vector2.ONE * 9) / CHUNK).floor())
			for z in range(start.y, end.y + 1):
				for x in range(start.x, end.x + 1):
					dirty[Vector2i(x, z)] = true
	graded = occupied
	for key: Vector2i in dirty:
		if chunks.has(key):
			rebuild(key)

func rebuild(key: Vector2i) -> void:
	var grid := PlaneMesh.new()
	grid.size = Vector2.ONE * CHUNK
	grid.subdivide_width = STEPS - 1
	grid.subdivide_depth = STEPS - 1
	var arrays := grid.get_mesh_arrays()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	for i in vertices.size():
		var p := Vector2(vertices[i].x, vertices[i].z) + Vector2.ONE * CHUNK * .5
		var world := p + Vector2(key) * CHUNK
		vertices[i] = Vector3(p.x, elevation(world), p.y)
		var dx := elevation(world + Vector2.RIGHT * .5) - elevation(world - Vector2.RIGHT * .5)
		var dz := elevation(world + Vector2.DOWN * .5) - elevation(world - Vector2.DOWN * .5)
		normals[i] = Vector3(-dx, 1, -dz).normalized()
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	chunks[key].mesh = mesh
