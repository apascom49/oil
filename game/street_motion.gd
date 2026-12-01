class_name StreetMotion
extends Node3D

var wheels: Array[Node3D] = []
var wheel_axes: Array[Vector3] = []
var wheel_radius := 0.16
var route: Curve3D
var route_length := 0.0
var route_distance := 0.0
var route_speed := 0.0
var route_closed := true
var route_arrived := false
var trip_stops := Vector2.ZERO
var next_stop := 1
var wait_remaining := 0.0
var wait_times := Vector2.ZERO
var moving_speed := 0.0
var route_blocker: Callable
var movement_budget := INF
var vehicle_half_size := Vector2.ZERO
var waiting_to_join := false
var join_retry := 0.0
var blocked_by: StreetMotion
var blocked_seconds := 0.0
var yielding_to: StreetMotion
var yield_distance_left := 0.0
var yield_direction := -1.0
var reversing_manually := false
var skeleton: Skeleton3D
var joints: Array[int] = []
var rest: Array[Quaternion] = []
var swing_axes: Array[Vector3] = []
var field_work := 0.0
var field_carry := 0.0
var field_drop := 0.0
var field_drop_position := Vector3.ZERO
var torso := -1
var torso_rest := Quaternion.IDENTITY
var torso_axis := Vector3.RIGHT
var field_hands := Vector2i(-1, -1)
var hand_load: Node3D
var previous := Vector3.ZERO
var traveled := 0.0
var odometer := 0.0
var last_wheel_distance := 0.0
var initialized := false
var pose_visibility := VisibleOnScreenNotifier3D.new()


func _ready() -> void:
	pose_visibility.aabb = AABB(Vector3(-1.3, -.4, -1.6), Vector3(2.6, 2.5, 3.2))
	add_child(pose_visibility)


func set_walker(model: Node3D) -> void:
	var rigs := model.find_children("*", "Skeleton3D", true, false)
	if rigs.is_empty():
		return
	skeleton = rigs[0] as Skeleton3D
	joints.clear()
	rest.clear()
	swing_axes.clear()
	var rig_in_model := model.global_transform.affine_inverse() * skeleton.global_transform
	for name_value: String in ["UpperLeg.L", "UpperLeg.R", "LowerLeg.L", "LowerLeg.R",
			"UpperArm.L", "UpperArm.R", "LowerArm.L", "LowerArm.R"]:
		var index := skeleton.find_bone(name_value)
		joints.append(index)
		if index < 0:
			rest.append(Quaternion.IDENTITY)
			swing_axes.append(Vector3.RIGHT)
			continue
		var neutral := skeleton.get_bone_pose_rotation(index)
		var bone_in_model := rig_in_model * skeleton.get_bone_global_rest(index)
		var bone_basis := bone_in_model.basis.orthonormalized()
		var arm_drop := Quaternion.IDENTITY
		if name_value.contains("Arm"):
			var side := 1.0 if name_value.ends_with(".L") else -1.0
			var upper := skeleton.find_bone("UpperArm" + name_value.right(2))
			var lower := skeleton.find_bone("LowerArm" + name_value.right(2))
			if upper >= 0 and lower >= 0:
				var elbow_direction := rig_in_model.basis * (skeleton.get_bone_global_rest(lower).origin
					- skeleton.get_bone_global_rest(upper).origin)
				arm_drop = Quaternion(elbow_direction.normalized(), Vector3(side * .13, -1, 0).normalized())
				if name_value.begins_with("UpperArm"):
					var drop_local := bone_basis.inverse() * Basis(arm_drop) * bone_basis
					neutral = (neutral * drop_local.get_rotation_quaternion()).normalized()
					skeleton.set_bone_pose_rotation(index, neutral)
		rest.append(neutral)
		var posed_basis := Basis(arm_drop) * bone_basis
		swing_axes.append((posed_basis.inverse() * Vector3.RIGHT).normalized())


func prepare_field_work(model: Node3D) -> void:
	set_walker(model)
	if skeleton == null:
		return
	field_hands = Vector2i(skeleton.find_bone("Hand.L"), skeleton.find_bone("Hand.R"))
	torso = skeleton.find_bone("Abdomen")
	if torso >= 0:
		torso_rest = skeleton.get_bone_pose_rotation(torso)
		var rig := model.global_transform.affine_inverse() * skeleton.global_transform
		var torso_basis := (rig * skeleton.get_bone_global_rest(torso)).basis.orthonormalized()
		torso_axis = (torso_basis.inverse() * Vector3.RIGHT).normalized()


func carry_grip_world() -> Vector3:
	if skeleton == null or field_hands.x < 0 or field_hands.y < 0:
		return to_global(Vector3(0, .65, .29))
	var left_hand := skeleton.get_bone_global_pose(field_hands.x).origin
	var right_hand := skeleton.get_bone_global_pose(field_hands.y).origin
	var grip := to_local(skeleton.to_global((left_hand + right_hand) * .5))
	grip.y = clampf(grip.y, .53, .76)
	grip.z = clampf(grip.z, .19, .39)
	return to_global(grip)


func set_vehicle_wheels(model: Node3D, parts: Array[String] = ["BackWheels", "FrontWheel_R", "FrontWheel_L"]) -> void:
	for name_value: String in parts:
		var wheel := model.find_child(name_value, true, false) as MeshInstance3D
		if wheel == null:
			continue
		var parent := wheel.get_parent() as Node3D
		var pivot := Node3D.new()
		parent.add_child(pivot)
		pivot.position = wheel.transform * wheel.get_aabb().get_center()
		wheel.reparent(pivot, true)
		wheels.append(pivot)
		wheel_axes.append((pivot.global_basis.inverse() * model.global_basis.x).normalized())


func drive(path: Curve3D, speed: float, stops: Vector2, phase: float, resume := false) -> void:
	route = path
	route_length = path.get_baked_length()
	route_closed = true
	route_arrived = false
	trip_stops = stops
	route_distance = stops.x
	route_speed = speed
	next_stop = 1
	moving_speed = 0.0
	wait_remaining = 1.0 + phase * 5.0
	wait_times = Vector2(10.0, 6.0) + Vector2.ONE * phase * 5.0
	if route_length > .01 and not resume:
		waiting_to_join = true
		try_join_route()


func follow_path(path: Curve3D, speed: float) -> void:
	route = path
	route_length = path.get_baked_length()
	route_closed = false
	route_arrived = route_length < .01
	route_distance = 0.0
	route_speed = speed
	wait_remaining = 0.0
	moving_speed = 0.0
	waiting_to_join = false
	yielding_to = null
	note_traffic_block(null, 0.0)


func route_offset(distance: float) -> float:
	return fposmod(distance, route_length) if route_closed else clampf(distance, 0.0, route_length)


func try_join_route() -> void:
	var pose := sample_route_pose(route_distance)
	if route_blocker.is_valid() and route_blocker.call(self, pose, true) != null:
		hide()
		join_retry = .16
		return
	transform = pose
	waiting_to_join = false
	initialized = false
	show()


func move_on_route(delta: float) -> void:
	if route_arrived:
		return
	if waiting_to_join:
		join_retry -= delta
		if join_retry <= 0.0:
			try_join_route()
		return
	if is_instance_valid(yielding_to):
		clear_on_route(delta)
		return
	if wait_remaining > 0.0:
		wait_remaining = maxf(0.0, wait_remaining - delta)
		return
	var distance := fposmod(trip_stops[next_stop] - route_distance, route_length) if route_closed else route_length - route_distance
	var cruise := minf(route_speed, sqrt(maxf(.16, distance * 4.0)))
	moving_speed = move_toward(moving_speed, cruise, delta * 3.0)
	var step := minf(distance, minf(moving_speed * delta, movement_budget))
	var remaining := step
	# Check intermediate poses as well when a frame takes longer than usual.
	while remaining > .00001:
		var advance := minf(.17, remaining)
		var next_distance := route_offset(route_distance + advance)
		var pose := sample_route_pose(next_distance)
		var blocker: StreetMotion = route_blocker.call(self, pose, true) if route_blocker.is_valid() else null
		if blocker != null:
			note_traffic_block(blocker, delta)
			moving_speed = 0.0
			return
		transform = pose
		route_distance = next_distance
		remaining -= advance
	note_traffic_block(null, 0.0)
	if step >= distance:
		moving_speed = 0.0
		if route_closed:
			wait_remaining = wait_times[next_stop]
			next_stop = 1 - next_stop
		else:
			route_arrived = true


func note_traffic_block(blocker: StreetMotion, delta: float) -> void:
	if not is_instance_valid(blocked_by) or blocked_by != blocker:
		blocked_seconds = 0.0
	blocked_by = blocker
	if blocker != null:
		blocked_seconds += delta


func clear_on_route(delta: float) -> void:
	moving_speed = 0.0
	var speed := 1.80 if yield_direction > 0.0 else 1.15
	var remaining := minf(yield_distance_left, minf(delta * speed, movement_budget))
	while remaining > .00001:
		var step := minf(.12, remaining)
		var next_distance := route_offset(route_distance + yield_direction * step)
		if is_equal_approx(next_distance, route_distance):
			yield_distance_left = 0.0
			return
		var pose := sample_route_pose(next_distance)
		var blocker: StreetMotion = route_blocker.call(self, pose, false)
		if blocker != null:
			note_traffic_block(blocker, delta)
			return
		if route_closed and yield_direction > 0.0 and fposmod(trip_stops[next_stop] - route_distance, route_length) <= step:
			next_stop = 1 - next_stop
		transform = pose
		route_distance = next_distance
		yield_distance_left -= step
		remaining -= step
	note_traffic_block(null, 0.0)


func sample_route_pose(distance: float) -> Transform3D:
	var at := route.sample_baked(distance)
	var ahead := route.sample_baked(route_offset(distance + .18))
	var behind := route.sample_baked(route_offset(distance - .18))
	var heading := ahead - behind
	var angle := atan2(heading.x, heading.z) if heading.length_squared() > .001 else rotation.y
	return Transform3D(Basis(Vector3.UP, angle), at)


func _process(delta: float) -> void:
	if route_length > .01:
		move_on_route(delta)
	var current := global_position
	if not initialized:
		previous = current
		initialized = true
		return
	var step := previous.distance_to(current)
	previous = current
	if step > .0001:
		odometer += step
		var spin_direction := yield_direction if is_instance_valid(yielding_to) else (-1.0 if reversing_manually else 1.0)
		traveled += step * spin_direction
	if not pose_visibility.is_on_screen():
		return
	var wheel_step := traveled - last_wheel_distance
	if absf(wheel_step) > .0001:
		var spin := fposmod(wheel_step / wheel_radius, TAU)
		for index in range(wheels.size()):
			wheels[index].rotate(wheel_axes[index], spin)
		last_wheel_distance = traveled
	if skeleton == null:
		return
	var stride := traveled * TAU / 1.05
	var weight := clampf(step / maxf(delta, .001) / .45, 0.0, 1.0)
	var left := sin(stride)
	var right := -left
	var pose := [left * .44, right * .44, maxf(0, -left) * .66, maxf(0, -right) * .66,
		right * .35, left * .35, -.10 - maxf(0, right) * .19 * weight, -.10 - maxf(0, left) * .19 * weight]
	var blend := minf(delta * 19.0, 1.0)
	if torso >= 0:
		var bend := torso_rest * Quaternion(torso_axis, field_work * .61)
		skeleton.set_bone_pose_rotation(torso, skeleton.get_bone_pose_rotation(torso).slerp(bend, blend))
	for i in range(joints.size()):
		if joints[i] >= 0:
			var joint_angle: float = pose[i] * weight if i < 6 else pose[i]
			if i >= 4 and torso >= 0:
				var carry_angle := -.83 if i < 6 else -1.04
				var work_angle := (-.48 if i % 2 == 0 else -.79) if i < 6 else -.68
				joint_angle = lerpf(lerpf(joint_angle, carry_angle, field_carry), work_angle, field_work)
			var target := rest[i] * Quaternion(swing_axes[i], joint_angle)
			var rotation := skeleton.get_bone_pose_rotation(joints[i])
			skeleton.set_bone_pose_rotation(joints[i], rotation.slerp(target, blend))
	if field_carry > .5 and hand_load != null and field_hands.x >= 0 and field_hands.y >= 0:
		var left_hand := skeleton.get_bone_global_pose(field_hands.x).origin
		var right_hand := skeleton.get_bone_global_pose(field_hands.y).origin
		var grip := to_local(skeleton.to_global((left_hand + right_hand) * .5)) + Vector3(0, .036, .025)
		hand_load.position = grip.lerp(to_local(field_drop_position), field_drop)
