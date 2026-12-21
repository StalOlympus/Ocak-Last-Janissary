class_name TimeScaleComponent
extends Node

signal slowmo_visual_updated(
	weight: float,
	flash: float,
	impact_cut: float,
	accent_color: Color,
	letterbox: float,
	zoom_fov_delta: float,
	focus_world: Vector3
)
signal shockwave_updated(progress: float, strength: float, world_pos: Vector3, color: Color)
signal screen_slice_updated(strength: float, world_pos: Vector3, angle_rad: float, color: Color)
signal stage_cinema_updated(blackout_alpha: float, tilt_deg: float, zoom_fov_delta: float, focus_world: Vector3)
signal execution_onebit_updated(weight: float, accent_color: Color, inverted: bool)

const FLASH_DURATION: float = 0.075

var _active: bool = false
var _target_scale: float = 1.0
var _hold_remaining: float = 0.0
var _ramp_duration: float = 0.18
var _ramp_elapsed: float = 0.0
var _last_usec: int = 0

var _accent_color: Color = Color("18D6D0")
var _target_letterbox: float = 0.04
var _target_zoom_fov: float = 3.5
var _focus_world: Vector3 = Vector3.ZERO
var _flash_strength: float = 0.85
var _flash_remaining: float = 0.0
var _impact_cut_remaining: float = 0.0
var _current_weight: float = 0.0

var _sw_active: bool = false
var _sw_elapsed: float = 0.0
var _sw_duration: float = 0.32
var _sw_strength: float = 0.0
var _sw_world_pos: Vector3 = Vector3.ZERO
var _sw_color: Color = Color("18D6D0")

var _slice_active: bool = false
var _slice_elapsed: float = 0.0
var _slice_duration: float = 0.28
var _slice_world_pos: Vector3 = Vector3.ZERO
var _slice_angle: float = -0.24
var _slice_color: Color = Color("E01E48")

var _exec_onebit_active: bool = false
var _exec_onebit_accent: Color = Color("18D6D0")
var _exec_onebit_inverted: bool = false
var _exec_onebit_fade_with_slowmo: bool = false
var _hitstop_remaining: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_last_usec = Time.get_ticks_usec()


func _exit_tree() -> void:
	reset_immediately()


func trigger_slowmo(
	target_scale: float,
	hold_real_sec: float,
	ramp_out_real_sec: float = 0.18,
	accent: Color = Color("18D6D0"),
	letterbox: float = 0.04,
	zoom_fov_delta: float = 3.5,
	focus_world: Vector3 = Vector3.ZERO,
	flash_strength: float = 0.85,
	impact_cut_real_sec: float = 0.0
) -> void:
	var clamped_scale := clampf(target_scale, 0.05, 1.0)
	if _active:
		_target_scale = minf(_target_scale, clamped_scale)
		_hold_remaining = maxf(_hold_remaining, hold_real_sec)
		_ramp_duration = maxf(_ramp_duration, maxf(0.01, ramp_out_real_sec))
		_ramp_elapsed = 0.0
		_accent_color = accent
		_target_letterbox = maxf(_target_letterbox, letterbox)
		_target_zoom_fov = maxf(_target_zoom_fov, zoom_fov_delta)
		if focus_world != Vector3.ZERO:
			_focus_world = focus_world
		_flash_strength = maxf(_flash_strength, flash_strength)
		_flash_remaining = FLASH_DURATION
		_impact_cut_remaining = maxf(_impact_cut_remaining, maxf(0.0, impact_cut_real_sec))
	else:
		_active = true
		_target_scale = clamped_scale
		_hold_remaining = maxf(0.0, hold_real_sec)
		_ramp_duration = maxf(0.01, ramp_out_real_sec)
		_ramp_elapsed = 0.0
		_accent_color = accent
		_target_letterbox = maxf(0.0, letterbox)
		_target_zoom_fov = maxf(0.0, zoom_fov_delta)
		_focus_world = focus_world
		_flash_strength = clampf(flash_strength, 0.0, 1.0)
		_flash_remaining = FLASH_DURATION if _flash_strength > 0.0 else 0.0
		_impact_cut_remaining = maxf(0.0, impact_cut_real_sec)

	_current_weight = 1.0
	Engine.time_scale = _target_scale
	var flash := clampf(_flash_remaining / FLASH_DURATION, 0.0, 1.0) * _flash_strength
	var cut := 1.0 if _impact_cut_remaining > 0.0 else 0.0
	slowmo_visual_updated.emit(_current_weight, flash, cut, _accent_color, _target_letterbox, _target_zoom_fov, _focus_world)


func trigger_shockwave(
	world_pos: Vector3,
	strength: float = 0.032,
	duration_real_sec: float = 0.34,
	color: Color = Color("18D6D0")
) -> void:
	_sw_active = true
	_sw_elapsed = 0.0
	_sw_duration = maxf(0.05, duration_real_sec)
	_sw_strength = clampf(strength, 0.0, 0.08)
	_sw_world_pos = world_pos
	_sw_color = color
	shockwave_updated.emit(0.0, _sw_strength, _sw_world_pos, _sw_color)


func trigger_screen_slice(
	world_pos: Vector3,
	angle_rad: float = -0.24,
	duration_real_sec: float = 0.28,
	color: Color = Color("E01E48")
) -> void:
	_slice_active = true
	_slice_elapsed = 0.0
	_slice_duration = maxf(0.06, duration_real_sec)
	_slice_world_pos = world_pos
	_slice_angle = angle_rad
	_slice_color = color
	screen_slice_updated.emit(1.0, _slice_world_pos, _slice_angle, _slice_color)


func trigger_hitstop(duration_real_sec: float = 0.04) -> void:
	if not _active:
		_hitstop_remaining = maxf(_hitstop_remaining, maxf(0.01, duration_real_sec))
		Engine.time_scale = 0.04


func trigger_impact_cut(duration_real_sec: float = 0.065, accent: Color = Color("FFB224")) -> void:
	_impact_cut_remaining = maxf(_impact_cut_remaining, maxf(0.01, duration_real_sec))
	_accent_color = accent
	var flash := clampf(_flash_remaining / FLASH_DURATION, 0.0, 1.0) * _flash_strength
	slowmo_visual_updated.emit(_current_weight, flash, 1.0, _accent_color, _target_letterbox, _target_zoom_fov, _focus_world)


func set_stage_cinema(
	blackout_alpha: float,
	tilt_deg: float = 0.0,
	zoom_fov_delta: float = 0.0,
	focus_world: Vector3 = Vector3.ZERO
) -> void:
	stage_cinema_updated.emit(clampf(blackout_alpha, 0.0, 0.94), tilt_deg, zoom_fov_delta, focus_world)


func set_execution_onebit(
	weight: float,
	accent: Color = Color("18D6D0"),
	inverted: bool = false,
	fade_with_slowmo: bool = false
) -> void:
	var clamped := clampf(weight, 0.0, 1.0)
	_exec_onebit_active = clamped > 0.001
	_exec_onebit_accent = accent
	_exec_onebit_inverted = inverted
	_exec_onebit_fade_with_slowmo = fade_with_slowmo
	execution_onebit_updated.emit(clamped, accent, inverted)


func reset_immediately() -> void:
	_active = false
	_hold_remaining = 0.0
	_ramp_elapsed = 0.0
	_target_scale = 1.0
	_current_weight = 0.0
	_flash_remaining = 0.0
	_impact_cut_remaining = 0.0
	_target_letterbox = 0.0
	_target_zoom_fov = 0.0
	_focus_world = Vector3.ZERO
	_sw_active = false
	_sw_elapsed = 0.0
	_sw_strength = 0.0
	_slice_active = false
	_slice_elapsed = 0.0
	_exec_onebit_active = false
	_exec_onebit_inverted = false
	_exec_onebit_fade_with_slowmo = false
	_hitstop_remaining = 0.0
	Engine.time_scale = 1.0
	slowmo_visual_updated.emit(0.0, 0.0, 0.0, Color.WHITE, 0.0, 0.0, Vector3.ZERO)
	shockwave_updated.emit(0.0, 0.0, Vector3.ZERO, Color.WHITE)
	screen_slice_updated.emit(0.0, Vector3.ZERO, 0.0, Color.WHITE)
	stage_cinema_updated.emit(0.0, 0.0, 0.0, Vector3.ZERO)
	execution_onebit_updated.emit(0.0, Color.WHITE, false)


func _process(_delta: float) -> void:
	var now_usec := Time.get_ticks_usec()
	var real_dt := clampf(float(now_usec - _last_usec) / 1000000.0, 0.0, 0.1)
	_last_usec = now_usec

	if _sw_active:
		_sw_elapsed += real_dt
		var sw_t := clampf(_sw_elapsed / _sw_duration, 0.0, 1.0)
		var sw_eased := 1.0 - (1.0 - sw_t) * (1.0 - sw_t)
		var cur_strength := _sw_strength * (1.0 - sw_t)
		shockwave_updated.emit(sw_eased, cur_strength, _sw_world_pos, _sw_color)
		if sw_t >= 1.0:
			_sw_active = false
			_sw_strength = 0.0

	if _slice_active:
		_slice_elapsed += real_dt
		var sl_t := clampf(_slice_elapsed / _slice_duration, 0.0, 1.0)
		var sl_strength := pow(1.0 - sl_t, 1.6)
		screen_slice_updated.emit(sl_strength, _slice_world_pos, _slice_angle, _slice_color)
		if sl_t >= 1.0:
			_slice_active = false
			screen_slice_updated.emit(0.0, Vector3.ZERO, 0.0, Color.WHITE)

	if _hitstop_remaining > 0.0:
		_hitstop_remaining = maxf(0.0, _hitstop_remaining - real_dt)
		if _hitstop_remaining <= 0.0 and not _active:
			Engine.time_scale = 1.0

	if not _active:
		if _impact_cut_remaining > 0.0:
			_impact_cut_remaining = maxf(0.0, _impact_cut_remaining - real_dt)
			var standalone_cut := 1.0 if _impact_cut_remaining > 0.0 else 0.0
			slowmo_visual_updated.emit(0.0, 0.0, standalone_cut, _accent_color, 0.0, 0.0, Vector3.ZERO)
		return

	if _flash_remaining > 0.0:
		_flash_remaining = maxf(0.0, _flash_remaining - real_dt)
	if _impact_cut_remaining > 0.0:
		_impact_cut_remaining = maxf(0.0, _impact_cut_remaining - real_dt)

	var flash := clampf(_flash_remaining / FLASH_DURATION, 0.0, 1.0) * _flash_strength
	var cut := 1.0 if _impact_cut_remaining > 0.0 else 0.0

	if _hold_remaining > 0.0:
		_hold_remaining -= real_dt
		_current_weight = 1.0
		Engine.time_scale = _target_scale
		slowmo_visual_updated.emit(_current_weight, flash, cut, _accent_color, _target_letterbox, _target_zoom_fov, _focus_world)
		if _exec_onebit_active and _exec_onebit_fade_with_slowmo:
			execution_onebit_updated.emit(_current_weight, _exec_onebit_accent, _exec_onebit_inverted and (_impact_cut_remaining > 0.0))
		return

	_ramp_elapsed += real_dt
	var t := clampf(_ramp_elapsed / _ramp_duration, 0.0, 1.0)
	var eased := 1.0 - (1.0 - t) * (1.0 - t)
	Engine.time_scale = lerpf(_target_scale, 1.0, eased)
	_current_weight = 1.0 - eased
	slowmo_visual_updated.emit(
		_current_weight,
		flash,
		cut,
		_accent_color,
		_target_letterbox * _current_weight,
		_target_zoom_fov,
		_focus_world
	)
	if _exec_onebit_active and _exec_onebit_fade_with_slowmo:
		execution_onebit_updated.emit(_current_weight, _exec_onebit_accent, _exec_onebit_inverted and (_impact_cut_remaining > 0.0))
	if t >= 1.0:
		reset_immediately()
