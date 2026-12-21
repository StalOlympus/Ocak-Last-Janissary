class_name CameraRigComponent
extends Node3D

signal pixel_snap_offset_updated(subpixel_offset: Vector2)

@export var target_path: NodePath
@export var fov_deg: float = 25.0
@export var z_distance: float = 14.2
@export var y_offset: float = 1.65
@export var look_ahead_x: float = 0.95
@export var look_ahead_speed: float = 4.5
@export var follow_speed: float = 11.5
@export var min_x: float = -4.2
@export var max_x: float = 4.2
@export var min_y: float = 1.4
@export var max_y: float = 4.2
@export var enable_pixel_snap: bool = true
@export var viewport_pixel_height: float = 270.0
@export var pixel_scale_factor: int = 1

@onready var camera: Camera3D = $Camera3D

var _target: Node3D
var _movement: MovementComponent
var _trauma: float = 0.0
var _shake_time: float = 0.0
var _base_pos: Vector3 = Vector3.ZERO
var _current_look_ahead: float = 0.95

var _zoom_fov_delta: float = 0.0
var _slowmo_weight: float = 0.0
var _focus_world: Vector3 = Vector3.ZERO
var _current_fov: float = 25.0
var _last_usec: int = 0

var _cinema_blackout_target: float = 0.0
var _cinema_blackout_cur: float = 0.0
var _cinema_tilt_target: float = 0.0
var _cinema_tilt_cur: float = 0.0
var _cinema_zoom_target: float = 0.0
var _cinema_focus_world: Vector3 = Vector3.ZERO
var _blackout_quad: MeshInstance3D
var _blackout_mat: StandardMaterial3D
var _target_min_x: float = -4.2
var _target_max_x: float = 4.2


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_last_usec = Time.get_ticks_usec()
	_current_fov = fov_deg
	_target_min_x = min_x
	_target_max_x = max_x
	_target = get_node_or_null(target_path) as Node3D
	if _target:
		_movement = _target.find_child("MovementComponent", true, false) as MovementComponent
		var ts := _target.find_child("TimeScaleComponent", true, false) as TimeScaleComponent
		if ts:
			if not ts.slowmo_visual_updated.is_connected(_on_slowmo_visual_updated):
				ts.slowmo_visual_updated.connect(_on_slowmo_visual_updated)
			if not ts.stage_cinema_updated.is_connected(_on_stage_cinema_updated):
				ts.stage_cinema_updated.connect(_on_stage_cinema_updated)
		_current_look_ahead = (float(_movement.facing) if _movement else 1.0) * look_ahead_x
		_base_pos = _desired_position()
		global_position = _base_pos
		reset_physics_interpolation()
	if camera:
		camera.fov = fov_deg
		camera.current = true
		camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

	_blackout_mat = StandardMaterial3D.new()
	_blackout_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_blackout_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_blackout_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_blackout_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_blackout_mat.render_priority = 0
	_blackout_mat.albedo_color = Color(0.020, 0.024, 0.059, 0.0)

	var qm := QuadMesh.new()
	qm.size = Vector2(28.0, 18.0)
	_blackout_quad = MeshInstance3D.new()
	_blackout_quad.name = "StageBlackoutCurtain"
	_blackout_quad.mesh = qm
	_blackout_quad.material_override = _blackout_mat
	_blackout_quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_blackout_quad.top_level = true
	_blackout_quad.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_blackout_quad.visible = false
	add_child(_blackout_quad)


func _process(_delta: float) -> void:
	var now_usec := Time.get_ticks_usec()
	var real_dt := clampf(float(now_usec - _last_usec) / 1000000.0, 0.0, 0.1)
	_last_usec = now_usec

	var b_rate := 18.0 if _cinema_blackout_target > _cinema_blackout_cur else 8.5
	_cinema_blackout_cur = lerpf(_cinema_blackout_cur, _cinema_blackout_target, 1.0 - exp(-b_rate * real_dt))
	if _blackout_quad and _blackout_mat:
		_blackout_quad.visible = _cinema_blackout_cur > 0.005
		if _blackout_quad.visible:
			_blackout_quad.global_position = Vector3(global_position.x, global_position.y, -0.58)
			_blackout_mat.albedo_color.a = _cinema_blackout_cur

	var tilt_rate := 16.0 if absf(_cinema_tilt_target) > absf(_cinema_tilt_cur) else 11.0
	_cinema_tilt_cur = lerpf(_cinema_tilt_cur, _cinema_tilt_target, 1.0 - exp(-tilt_rate * real_dt))

	if camera:
		var active_zoom := maxf(_zoom_fov_delta * _slowmo_weight, _cinema_zoom_target)
		var target_fov := fov_deg - active_zoom
		var rate := 14.0 if target_fov < _current_fov else 8.5
		_current_fov = lerpf(_current_fov, target_fov, 1.0 - exp(-rate * real_dt))
		camera.fov = _current_fov
		camera.rotation.z = deg_to_rad(_cinema_tilt_cur)


func _physics_process(delta: float) -> void:
	if _target == null:
		return
	var target_ahead := (float(_movement.facing) if _movement else 1.0) * look_ahead_x
	_current_look_ahead = lerpf(_current_look_ahead, target_ahead, 1.0 - exp(-look_ahead_speed * delta))

	var b_lerp := 1.0 - exp(-5.0 * delta)
	min_x = lerpf(min_x, _target_min_x, b_lerp)
	max_x = lerpf(max_x, _target_max_x, b_lerp)
	var desired := _desired_position()
	_base_pos = _base_pos.lerp(desired, 1.0 - exp(-follow_speed * delta))

	var shake_offset := Vector3.ZERO
	if _trauma > 0.001:
		_shake_time += delta * 45.0
		var mag := _trauma * _trauma * 0.22
		shake_offset.x = sin(_shake_time * 1.7) * mag
		shake_offset.y = cos(_shake_time * 2.3) * mag
		_trauma = maxf(0.0, _trauma - delta * 3.0)

	var raw_pos := _base_pos + shake_offset
	if enable_pixel_snap and _trauma <= 0.005 and _cinema_zoom_target <= 0.05 and _slowmo_weight <= 0.02:
		var effective_px_h := maxf(viewport_pixel_height / float(maxi(pixel_scale_factor, 1)), 1.0)
		var texel_size := (2.0 * absf(raw_pos.z) * tan(deg_to_rad(_current_fov * 0.5))) / effective_px_h
		var snapped_x := roundf(raw_pos.x / texel_size) * texel_size
		var snapped_y := roundf(raw_pos.y / texel_size) * texel_size
		global_position = Vector3(snapped_x, snapped_y, raw_pos.z)
		if pixel_scale_factor > 1:
			pixel_snap_offset_updated.emit(Vector2.ZERO)
		else:
			pixel_snap_offset_updated.emit(Vector2((raw_pos.x - snapped_x) / texel_size, (raw_pos.y - snapped_y) / texel_size))
	else:
		global_position = raw_pos
		pixel_snap_offset_updated.emit(Vector2.ZERO)


func set_pixel_scale(p_scale: int) -> void:
	pixel_scale_factor = maxi(p_scale, 1)


func add_trauma(amount: float) -> void:
	_trauma = clampf(_trauma + amount, 0.0, 1.0)


func set_horizontal_bounds(p_min_x: float, p_max_x: float, instant: bool = false) -> void:
	_target_min_x = p_min_x
	_target_max_x = p_max_x
	if instant:
		min_x = p_min_x
		max_x = p_max_x


func _on_slowmo_visual_updated(
	weight: float,
	_flash: float,
	_impact_cut: float,
	_accent_color: Color,
	_letterbox: float,
	zoom_fov_delta: float,
	focus_world: Vector3
) -> void:
	_slowmo_weight = weight
	_zoom_fov_delta = zoom_fov_delta
	_focus_world = focus_world


func _on_stage_cinema_updated(blackout_alpha: float, tilt_deg: float, zoom_fov_delta: float, focus_world: Vector3) -> void:
	_cinema_blackout_target = blackout_alpha
	_cinema_tilt_target = tilt_deg
	_cinema_zoom_target = zoom_fov_delta
	_cinema_focus_world = focus_world


func _desired_position() -> Vector3:
	var tx := _target.global_position.x + _current_look_ahead
	var ty := _target.global_position.y + y_offset - (0.22 * _slowmo_weight)
	if _cinema_zoom_target > 0.1 and _cinema_focus_world != Vector3.ZERO:
		tx = lerpf(tx, _cinema_focus_world.x, 0.55)
		ty = lerpf(ty, _cinema_focus_world.y + 0.35, 0.55)
	elif _slowmo_weight > 0.001 and _focus_world != Vector3.ZERO:
		tx = lerpf(tx, _focus_world.x, _slowmo_weight * 0.35)
		ty = lerpf(ty, _focus_world.y + 0.38, _slowmo_weight * 0.35)
	tx = clampf(tx, min_x, max_x)
	ty = clampf(ty, min_y, max_y)
	return Vector3(tx, ty, z_distance)
