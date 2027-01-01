extends Node3D

@onready var pivot: Node3D = $Pivot
@onready var camera: Camera3D = $Pivot/Camera3D

# Tham số mượt hóa
var target_pos: Vector3 = Vector3(0.0, 0.0, 20.0)
var target_yaw: float = 0.0
var target_zoom: float = 52.0
var smooth_speed: float = 10.0

# Quản lý đa chạm (Multi-touch)
var active_touches: Dictionary = {}
var last_pinch_dist: float = 0.0
var last_twist_angle: float = 0.0

func _ready() -> void:
	_update_camera_transform(1.0)

func _unhandled_input(event: InputEvent) -> void:
	# 1. Xử lý cảm ứng trên điện thoại Android
	if event is InputEventScreenTouch:
		if event.pressed:
			active_touches[event.index] = event.position
		else:
			active_touches.erase(event.index)
		if active_touches.size() == 2:
			_init_two_finger_gesture()

	elif event is InputEventScreenDrag:
		active_touches[event.index] = event.position
		if active_touches.size() == 1:
			_pan_camera(event.relative)
		elif active_touches.size() == 2:
			_handle_two_finger_gesture()

	# 2. Hỗ trợ chuột để dễ kiểm thử trên máy tính
	elif event is InputEventMouseMotion:
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			_pan_camera(event.relative)
		elif Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
			target_yaw -= event.relative.x * 0.006
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			target_zoom = clampf(target_zoom - 5.0, GameConfig.CAMERA_MIN_ZOOM, GameConfig.CAMERA_MAX_ZOOM)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			target_zoom = clampf(target_zoom + 5.0, GameConfig.CAMERA_MIN_ZOOM, GameConfig.CAMERA_MAX_ZOOM)

func _init_two_finger_gesture() -> void:
	var pts := active_touches.values()
	last_pinch_dist = pts[0].distance_to(pts[1])
	last_twist_angle = (pts[1] - pts[0]).angle()

func _handle_two_finger_gesture() -> void:
	var pts := active_touches.values()
	var current_dist: float = pts[0].distance_to(pts[1])
	var current_angle: float = (pts[1] - pts[0]).angle()

	# Pinch zoom
	var dist_delta := current_dist - last_pinch_dist
	target_zoom = clampf(target_zoom - dist_delta * 0.09, GameConfig.CAMERA_MIN_ZOOM, GameConfig.CAMERA_MAX_ZOOM)
	last_pinch_dist = current_dist

	# Xoay 360 độ bằng 2 ngón tay
	var angle_delta := wrapf(current_angle - last_twist_angle, -PI, PI)
	target_yaw -= angle_delta
	last_twist_angle = current_angle

func _pan_camera(screen_delta: Vector2) -> void:
	var pan_scale := target_zoom * 0.0018
	var forward := -global_transform.basis.z
	forward.y = 0.0
	forward = forward.normalized()
	var right := global_transform.basis.x
	right.y = 0.0
	right = right.normalized()

	target_pos -= right * screen_delta.x * pan_scale
	target_pos += forward * screen_delta.y * pan_scale
	_clamp_bounds()

func _clamp_bounds() -> void:
	var limit := GameConfig.MAP_HALF - GameConfig.CAMERA_MARGIN
	target_pos.x = clampf(target_pos.x, -limit, limit)
	target_pos.z = clampf(target_pos.z, -limit, limit)

func reset_camera() -> void:
	target_pos = Vector3(0.0, 0.0, 20.0)
	target_yaw = 0.0
	target_zoom = 52.0

func _process(delta: float) -> void:
	_update_camera_transform(clampf(delta * smooth_speed, 0.0, 1.0))

func _update_camera_transform(weight: float) -> void:
	global_position = global_position.lerp(target_pos, weight)
	rotation.y = lerp_angle(rotation.y, target_yaw, weight)

	# Góc nghiêng tự động điều chỉnh theo mức zoom (gần thì nhìn thấp, xa thì nhìn cao)
	var zoom_t := inverse_lerp(GameConfig.CAMERA_MIN_ZOOM, GameConfig.CAMERA_MAX_ZOOM, target_zoom)
	var pitch_deg := lerpf(GameConfig.CAMERA_PITCH_MAX, GameConfig.CAMERA_PITCH_MIN, zoom_t)
	pivot.rotation_degrees.x = lerpf(pivot.rotation_degrees.x, pitch_deg, weight)

	var current_z := camera.position.z
	camera.position.z = lerpf(current_z, target_zoom, weight)
