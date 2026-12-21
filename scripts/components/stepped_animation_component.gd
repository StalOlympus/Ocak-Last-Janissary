class_name SteppedAnimationComponent
extends Node

@export var model_root: NodePath
@export var step_fps: float = 12.0
@export var clamp_root_motion_xz: bool = true
@export var root_bone_name: String = "mixamorig_Hips"

var anim_player: AnimationPlayer
var skeleton: Skeleton3D
var current_clip: StringName = &""

var _resolved_clip: StringName = &""
var _elapsed: float = 0.0
var _speed: float = 1.0
var _loop: bool = true
var _start_time: float = 0.0
var _end_time: float = 0.1
var _seg_duration: float = 0.1
var _last_step_idx: int = -1
var _root_bone_idx: int = -1
var _rest_root_pos: Vector3 = Vector3.ZERO
var _anim_lookup: Dictionary = {}
var _has_pending_segment: bool = false
var _blend_active: bool = false
var _blend_elapsed: float = 0.0
var _blend_duration: float = 0.0
var _blend_from_pos: PackedVector3Array = PackedVector3Array()
var _blend_from_rot: Array[Quaternion] = []
var _blend_from_scale: PackedVector3Array = PackedVector3Array()


func _ready() -> void:
	call_deferred("_discover_nodes")


func _discover_nodes() -> void:
	var root := get_node_or_null(model_root)
	if root == null:
		push_warning("SteppedAnimationComponent: model_root not found")
		return
	anim_player = _find_type(root, AnimationPlayer) as AnimationPlayer
	skeleton = _find_type(root, Skeleton3D) as Skeleton3D

	if anim_player:
		anim_player.speed_scale = 0.0
		anim_player.callback_mode_process = AnimationPlayer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		var names := anim_player.get_animation_list()
		for anim_name in names:
			_anim_lookup[String(anim_name).to_lower()] = anim_name
		print("[SteppedAnim] Discovered %d clips: %s" % [names.size(), ", ".join(names)])

	if skeleton:
		for candidate in [root_bone_name, "mixamorig_Hips", "mixamorig:Hips"]:
			_root_bone_idx = skeleton.find_bone(candidate)
			if _root_bone_idx >= 0:
				_rest_root_pos = skeleton.get_bone_rest(_root_bone_idx).origin
				print("[SteppedAnim] Root bone '%s' idx=%d clamp_xz=%s" % [candidate, _root_bone_idx, clamp_root_motion_xz])
				break

	if not current_clip.is_empty():
		var clip_to_play := current_clip
		current_clip = &""
		if _has_pending_segment:
			play_segment(clip_to_play, _start_time, _end_time, _speed, true)
		else:
			play(clip_to_play, _loop, _speed, true)


func play(clip_name: StringName, loop: bool = true, speed: float = 1.0, force_restart: bool = false, blend_time: float = 0.0) -> void:
	_loop = loop
	_speed = maxf(speed, 0.05)
	if current_clip == clip_name and not force_restart and not _has_pending_segment:
		return

	current_clip = clip_name
	_has_pending_segment = false
	_elapsed = 0.0
	_last_step_idx = -1

	if anim_player == null:
		return

	_resolved_clip = _resolve_clip_name(clip_name)
	if _resolved_clip.is_empty():
		return

	_capture_blend_snapshot(blend_time)
	var anim := anim_player.get_animation(_resolved_clip)
	var anim_len := maxf(anim.length, 0.05) if anim else 0.1
	_start_time = 0.0
	_end_time = anim_len
	_seg_duration = anim_len
	anim_player.assigned_animation = _resolved_clip
	_apply_step(true)


func play_segment(
	clip_name: StringName,
	start_time: float,
	end_time: float,
	speed: float = 1.0,
	force_restart: bool = true,
	blend_time: float = 0.0
) -> void:
	_loop = false
	_speed = maxf(speed, 0.05)
	if current_clip == clip_name and _has_pending_segment and is_equal_approx(_start_time, start_time) and not force_restart:
		return

	current_clip = clip_name
	_has_pending_segment = true
	_elapsed = 0.0
	_last_step_idx = -1

	if anim_player == null:
		_start_time = start_time
		_end_time = end_time
		_seg_duration = maxf(0.05, end_time - start_time)
		return

	_resolved_clip = _resolve_clip_name(clip_name)
	if _resolved_clip.is_empty():
		return

	_capture_blend_snapshot(blend_time)
	var anim := anim_player.get_animation(_resolved_clip)
	var anim_len := maxf(anim.length, 0.05) if anim else 0.1
	_start_time = clampf(start_time, 0.0, maxf(0.0, anim_len - 0.04))
	_end_time = clampf(end_time, _start_time + 0.04, anim_len)
	_seg_duration = maxf(0.04, _end_time - _start_time)
	anim_player.assigned_animation = _resolved_clip
	_apply_step(true)


func play_normalized_segment(
	clip_name: StringName,
	start_norm: float,
	end_norm: float,
	target_dur: float,
	blend: float = 0.06
) -> void:
	if anim_player == null:
		return
	var resolved := _resolve_clip_name(clip_name)
	var anim := anim_player.get_animation(resolved) if not resolved.is_empty() else null
	var anim_len := anim.length if anim else 1.5
	var start_t := anim_len * start_norm
	var end_t := anim_len * end_norm
	var spd := clampf(maxf(0.05, end_t - start_t) / maxf(0.08, target_dur), 0.5, 3.2)
	play_segment(clip_name, start_t, end_t, spd, true, blend)


func play_windup(clip_name: StringName, duration: float, blend: float = 0.08) -> float:
	if anim_player == null:
		return 0.3
	var resolved := _resolve_clip_name(clip_name)
	var anim := anim_player.get_animation(resolved) if not resolved.is_empty() else null
	var anim_len := anim.length if anim else 1.5
	var split_t := clampf(anim_len * 0.46, 0.25, maxf(0.3, anim_len - 0.35))
	var spd := clampf(split_t / maxf(0.1, duration), 0.5, 2.4)
	play_segment(clip_name, 0.0, split_t, spd, true, blend)
	return split_t


func play_strike(clip_name: StringName, split_t: float, duration: float, blend: float = 0.04) -> void:
	if anim_player == null:
		return
	var resolved := _resolve_clip_name(clip_name)
	var anim := anim_player.get_animation(resolved) if not resolved.is_empty() else null
	var anim_len := anim.length if anim else 1.5
	var end_t := clampf(anim_len * 0.90, split_t + 0.15, anim_len)
	var seg_len := maxf(0.15, end_t - split_t)
	var spd := clampf(seg_len / maxf(0.1, duration), 0.7, 2.8)
	play_segment(clip_name, split_t, end_t, spd, true, blend)


func _process(delta: float) -> void:
	if anim_player == null or _resolved_clip.is_empty():
		return
	_elapsed += delta * _speed
	if _blend_active:
		_blend_elapsed += delta
	_apply_step(false)


func is_finished() -> bool:
	if _loop or _seg_duration <= 0.0:
		return false
	return _elapsed >= _seg_duration


func get_normalized_time() -> float:
	if _seg_duration <= 0.0:
		return 1.0
	return clampf(_elapsed / _seg_duration, 0.0, 1.0)


func _apply_step(force: bool) -> void:
	var local_time := fmod(_elapsed, _seg_duration) if _loop else minf(_elapsed, _seg_duration)
	var step_idx := int(floor(local_time * step_fps))
	if not force and step_idx == _last_step_idx:
		return
	_last_step_idx = step_idx

	var snapped_time := _start_time + float(step_idx) / step_fps
	snapped_time = minf(snapped_time, maxf(0.0, _end_time - 0.001))
	anim_player.seek(snapped_time, true)
	anim_player.advance(0.0)

	if _blend_active and skeleton != null:
		var half_step := 0.5 / maxf(step_fps, 1.0)
		var raw_t := clampf((_blend_elapsed + half_step) / maxf(_blend_duration, 0.001), 0.0, 1.0)
		if raw_t >= 0.995:
			_blend_active = false
		else:
			var eased_t := 1.0 - pow(1.0 - raw_t, 2.0)
			var count := mini(skeleton.get_bone_count(), _blend_from_rot.size())
			for i in range(count):
				var p_to := skeleton.get_bone_pose_position(i)
				var q_from := _blend_from_rot[i]
				var q_to := skeleton.get_bone_pose_rotation(i)
				if q_from.dot(q_to) < 0.0:
					q_to = -q_to
				var s_to := skeleton.get_bone_pose_scale(i)
				skeleton.set_bone_pose_position(i, _blend_from_pos[i].lerp(p_to, eased_t))
				skeleton.set_bone_pose_rotation(i, q_from.slerp(q_to, eased_t).normalized())
				skeleton.set_bone_pose_scale(i, _blend_from_scale[i].lerp(s_to, eased_t))

	if clamp_root_motion_xz and skeleton and _root_bone_idx >= 0:
		var pose_pos := skeleton.get_bone_pose_position(_root_bone_idx)
		skeleton.set_bone_pose_position(_root_bone_idx, Vector3(_rest_root_pos.x, pose_pos.y, _rest_root_pos.z))


func _capture_blend_snapshot(duration: float) -> void:
	if duration <= 0.001 or skeleton == null or anim_player == null or _resolved_clip.is_empty() or anim_player.assigned_animation.is_empty():
		_blend_active = false
		return
	var count := skeleton.get_bone_count()
	_blend_from_pos.resize(count)
	_blend_from_scale.resize(count)
	_blend_from_rot.resize(count)
	for i in range(count):
		_blend_from_pos[i] = skeleton.get_bone_pose_position(i)
		_blend_from_rot[i] = skeleton.get_bone_pose_rotation(i)
		_blend_from_scale[i] = skeleton.get_bone_pose_scale(i)
	_blend_active = true
	_blend_elapsed = 0.0
	_blend_duration = duration


func _resolve_clip_name(wanted: StringName) -> StringName:
	if anim_player == null:
		return &""
	if anim_player.has_animation(wanted):
		return wanted
	var low := String(wanted).to_lower()
	if _anim_lookup.has(low):
		return _anim_lookup[low]
	for k in _anim_lookup.keys():
		if String(k).contains(low):
			return _anim_lookup[k]
	push_warning("SteppedAnimationComponent: animation '%s' not found" % wanted)
	return &""


func _find_type(node: Node, target_type: Variant) -> Node:
	if is_instance_of(node, target_type):
		return node
	for child in node.get_children():
		var found := _find_type(child, target_type)
		if found:
			return found
	return null
