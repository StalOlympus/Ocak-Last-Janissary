class_name PixelSnapObjectComponent
extends Node

## Godot 4 port of ProPixelizer's ObjectRenderSnapable:
## Snaps a target visual Node3D to the active Camera3D's virtual texel grid (anti-pixel-creep)
## without perturbing physics body positions.

@export var target_visual_path: NodePath
@export var snap_position: bool = true
@export var snap_euler_angles: bool = false
@export_range(5.0, 90.0, 5.0) var angle_resolution_deg: float = 30.0
@export var virtual_pixel_height: float = 270.0
@export_range(1, 4, 1) var macro_pixel_scale: int = 1

var _target: Node3D
var _base_local_pos: Vector3 = Vector3.ZERO
var _initialized: bool = false


func _ready() -> void:
	_target = get_node_or_null(target_visual_path) as Node3D
	if _target == null:
		_target = get_parent() as Node3D
	if _target:
		_base_local_pos = _target.position
		_initialized = true


func _process(_delta: float) -> void:
	if not _initialized or _target == null or not _target.is_inside_tree():
		return
	var cam := _target.get_viewport().get_camera_3d()
	if cam == null:
		return

	if snap_position:
		var parent_node := _target.get_parent() as Node3D
		var base_world := parent_node.to_global(_base_local_pos) if parent_node else _base_local_pos
		var cam_pos := cam.global_position
		var depth := maxf(absf((base_world - cam_pos).dot(-cam.global_transform.basis.z)), 0.5)
		var eff_h := maxf(virtual_pixel_height / float(max(macro_pixel_scale, 1)), 1.0)
		var texel_size := (2.0 * depth * tan(deg_to_rad(cam.fov * 0.5))) / eff_h

		var cam_right := cam.global_transform.basis.x
		var cam_up := cam.global_transform.basis.y
		var cam_fwd := cam.global_transform.basis.z
		var rel := base_world - cam_pos
		var rx := roundf(rel.dot(cam_right) / texel_size) * texel_size
		var ry := roundf(rel.dot(cam_up) / texel_size) * texel_size
		var rz := rel.dot(cam_fwd)
		var snapped_world := cam_pos + cam_right * rx + cam_up * ry + cam_fwd * rz
		_target.global_position = snapped_world

	if snap_euler_angles and angle_resolution_deg > 0.1:
		var step_rad := deg_to_rad(angle_resolution_deg)
		var rot := _target.rotation
		rot.x = roundf(rot.x / step_rad) * step_rad
		rot.y = roundf(rot.y / step_rad) * step_rad
		rot.z = roundf(rot.z / step_rad) * step_rad
		_target.rotation = rot
