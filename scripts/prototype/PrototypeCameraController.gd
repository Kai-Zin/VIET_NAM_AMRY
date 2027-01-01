extends Node3D

@onready var pivot: Node3D = $Pivot
@onready var camera: Camera3D = $Pivot/Camera3D

# Góc nhìn chiến thuật kiểu Defilade trên bản đồ 1km²
const MIN_ZOOM: float = 14.0
const MAX_ZOOM: float = 165.0
const PITCH_NEAR: float = -32.0
const PITCH_FAR: float = -66.0
const BOUND_LIMIT: float = 340.0 # Chặn xa mép 500m để không bao giờ thấy khoảng trống

var target_pos: Vector3 = Vector3(110.0, 0.0, 65.0)
var target_yaw: float = -0.35
var target_zoom: float = 68.0
var smooth_speed: float = 10.0

var active_touches: Dictionary = {}
var last_pinch_dist: float = 0.0
var last_twist_angle: float = 0.0

func _ready() -> void:
	_update_transform(1.0)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			active_touches[event.index] = event.position
		else:
			active_touches.erase(event.index)
		if active_touches.size() == 2:
			var pts := active_touches.values()
			last_pinch_dist = pts[0].distance_to(pts[1])
			last_twist_angle = (pts[1] - pts[0]).angle()

	elif event is InputEventScreenDrag:
		active_touches[event.index] = event.position
		if active_touches.size() == 1:
			_pan(event.relative)
		elif active_touches.size() == 2:
			var pts := active_touches.values()
			var d: float = pts[0].distance_to(pts[1])
			var a: float = (pts[1] - pts[0]).angle()
			target_zoom = clampf(target_zoom - (d - last_pinch_dist) * 0.14, MIN_ZOOM, MAX_ZOOM)
			target_yaw -= wrapf(a - last_twist_angle, -PI, PI)
			last_pinch_dist = d
			last_twist_angle = a

	elif event is InputEventMouseMotion:
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			_pan(event.relative)
		elif Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
			target_yaw -= event.relative.x * 0.0055
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			target_zoom = clampf(target_zoom - 8.0, MIN_ZOOM, MAX_ZOOM)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			target_zoom = clampf(target_zoom + 8.0, MIN_ZOOM, MAX_ZOOM)

func _pan(delta_px: Vector2) -> void:
	var scale_f := target_zoom * 0.0019
	var fwd := -global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var right := global_transform.basis.x
	right.y = 0.0
	right = right.normalized()
	target_pos -= right * delta_px.x * scale_f
	target_pos += fwd * delta_px.y * scale_f
	target_pos.x = clampf(target_pos.x, -BOUND_LIMIT, BOUND_LIMIT)
	target_pos.z = clampf(target_pos.z, -BOUND_LIMIT, BOUND_LIMIT)

func _process(delta: float) -> void:
	_update_transform(clampf(delta * smooth_speed, 0.0, 1.0))

func _update_transform(w: float) -> void:
	global_position = global_position.lerp(target_pos, w)
	rotation.y = lerp_angle(rotation.y, target_yaw, w)
	var t := inverse_lerp(MIN_ZOOM, MAX_ZOOM, target_zoom)
	pivot.rotation_degrees.x = lerpf(pivot.rotation_degrees.x, lerpf(PITCH_NEAR, PITCH_FAR, t), w)
	camera.position.z = lerpf(camera.position.z, target_zoom, w)
