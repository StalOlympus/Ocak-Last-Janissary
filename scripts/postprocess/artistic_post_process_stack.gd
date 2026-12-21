class_name ArtisticPostProcessStack
extends Control

signal presets_changed

const TONEMAPPER_SHADER: Shader = preload("res://shaders/artistic/artistic_tonemapper.gdshader")
const PROPIXELIZER_SHADER: Shader = preload("res://shaders/propixelizer/propixelizer_post.gdshader")
const ONEBIT_SHADER: Shader = preload("res://shaders/artistic/artistic_onebit.gdshader")

@export_enum(
	"Neo-Ottoman AgX",
	"Uchimura Arcade",
	"UE5 ACES Cinema",
	"PBR Neutral Crisp",
	"Uncharted 2 Heroic",
	"ACES 1.3 Wide Gamut",
	"Oklab Perceptual",
	"Technicolor Bazaar",
	"Cross-Process Neon",
	"Vintage Kodachrome",
	"Bleach Bypass Noir",
	"Off"
) var tonemapper_preset: int = 0:
	set(value):
		tonemapper_preset = value
		if is_node_ready() and not _updating_preset:
			select_tonemapper_preset(value)

@export_enum(
	"Neo-Ottoman Crisp",
	"ProP 256-Color",
	"ProP PAL Console",
	"ProP Ocean Cyber",
	"ProP Hatch 2x",
	"ProP NES 8-Bit",
	"ProP GameBoy",
	"Off"
) var propixelizer_preset: int = 0:
	set(value):
		propixelizer_preset = value
		if is_node_ready() and not _updating_preset:
			select_propixelizer_preset(value)

@export_enum(
	"Exec Only",
	"Neo-Ottoman 1-Bit",
	"Woodblock Ink",
	"Crimson Manga",
	"Ottoman Brass",
	"Cyber Phosphor"
) var onebit_preset: int = 0:
	set(value):
		onebit_preset = value
		if is_node_ready() and not _updating_preset:
			select_onebit_preset(value)

@export_enum(
	"Neo-Ottoman Duotone",
	"Woodblock Ink",
	"Crimson Manga",
	"Ottoman Brass",
	"Cyber Phosphor",
	"Off"
) var execution_onebit_style: int = 0:
	set(value):
		execution_onebit_style = value
		if is_node_ready() and not _updating_preset:
			select_execution_onebit_style(value)

@export_group("Custom Profile Overrides")
@export var tonemapper_profile: ArtisticTonemapperProfile
@export var propixelizer_profile: ProPixelizerProfile
@export var onebit_profile: ArtisticOneBitProfile

@onready var _tonemapper_rect: ColorRect = $TonemapperRect
@onready var _propixelizer_rect: ColorRect = $ProPixelizerRect
@onready var _onebit_rect: ColorRect = $OneBitRect

var _tonemapper_mat: ShaderMaterial
var _propixelizer_mat: ShaderMaterial
var _onebit_mat: ShaderMaterial

var _tonemapper_presets: Array[ArtisticTonemapperProfile] = []
var _tonemapper_index: int = 0

var _propixelizer_presets: Array[ProPixelizerProfile] = []
var _propixelizer_index: int = 0

var _onebit_presets: Array[ArtisticOneBitProfile] = []
var _onebit_index: int = 0

var _exec_style_index: int = 0
var _exec_onebit_weight: float = 0.0
var _exec_accent: Color = Color("18D6D0")
var _exec_inverted: bool = false
var _exec_profile: ArtisticOneBitProfile
var _updating_preset: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_presets()
	_tonemapper_index = clampi(tonemapper_preset, 0, _tonemapper_presets.size() - 1)
	_propixelizer_index = clampi(propixelizer_preset, 0, _propixelizer_presets.size() - 1)
	_onebit_index = clampi(onebit_preset, 0, _onebit_presets.size() - 1)
	_exec_style_index = clampi(execution_onebit_style, 0, ArtisticOneBitProfile.get_execution_style_names().size() - 1)
	_exec_profile = ArtisticOneBitProfile.create_execution_style(_exec_style_index, 1.0, _exec_accent, false)

	if _tonemapper_rect:
		_tonemapper_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_tonemapper_mat = ShaderMaterial.new()
		_tonemapper_mat.shader = TONEMAPPER_SHADER
		_tonemapper_rect.material = _tonemapper_mat

	if _propixelizer_rect:
		_propixelizer_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_propixelizer_mat = ShaderMaterial.new()
		_propixelizer_mat.shader = PROPIXELIZER_SHADER
		_propixelizer_rect.material = _propixelizer_mat

	if _onebit_rect:
		_onebit_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_onebit_mat = ShaderMaterial.new()
		_onebit_mat.shader = ONEBIT_SHADER
		_onebit_rect.material = _onebit_mat

	apply_profiles()


func _build_presets() -> void:
	_tonemapper_presets = ArtisticTonemapperProfile.get_all_presets()
	_propixelizer_presets = ProPixelizerProfile.get_all_presets()
	_onebit_presets = ArtisticOneBitProfile.get_all_presets()


func _get_active_tonemapper_profile() -> ArtisticTonemapperProfile:
	if tonemapper_profile != null:
		return tonemapper_profile
	if _tonemapper_presets.is_empty():
		_build_presets()
	return _tonemapper_presets[clampi(_tonemapper_index, 0, _tonemapper_presets.size() - 1)]


func _get_active_propixelizer_profile() -> ProPixelizerProfile:
	if propixelizer_profile != null:
		return propixelizer_profile
	if _propixelizer_presets.is_empty():
		_build_presets()
	return _propixelizer_presets[clampi(_propixelizer_index, 0, _propixelizer_presets.size() - 1)]


func _get_active_onebit_profile() -> ArtisticOneBitProfile:
	if onebit_profile != null:
		return onebit_profile
	if _onebit_presets.is_empty():
		_build_presets()
	return _onebit_presets[clampi(_onebit_index, 0, _onebit_presets.size() - 1)]


func apply_profiles() -> void:
	var tm_prof := _get_active_tonemapper_profile()
	if _tonemapper_rect and _tonemapper_mat and tm_prof:
		tm_prof.apply_to_material(_tonemapper_mat)
		_tonemapper_rect.visible = tm_prof.intensity > 0.001

	var px_prof := _get_active_propixelizer_profile()
	if _propixelizer_rect and _propixelizer_mat and px_prof:
		px_prof.apply_to_material(_propixelizer_mat)
		_propixelizer_rect.visible = px_prof.intensity > 0.001

	_apply_effective_onebit()


func _apply_effective_onebit() -> void:
	if _onebit_rect == null or _onebit_mat == null:
		return
	var active_profile: ArtisticOneBitProfile
	if _exec_onebit_weight > 0.001 and _exec_style_index != 5:
		active_profile = _exec_profile
	else:
		active_profile = _get_active_onebit_profile()
	if active_profile == null:
		_onebit_rect.visible = false
		return
	active_profile.apply_to_material(_onebit_mat)
	_onebit_rect.visible = active_profile.intensity > 0.001


func set_execution_onebit(weight: float, accent_color: Color, inverted: bool) -> void:
	var clamped := clampf(weight, 0.0, 1.0)
	if is_equal_approx(_exec_onebit_weight, clamped) and _exec_accent == accent_color and _exec_inverted == inverted:
		return
	_exec_onebit_weight = clamped
	_exec_inverted = inverted
	if _exec_profile == null:
		_exec_profile = ArtisticOneBitProfile.create_execution_style(_exec_style_index, clamped, accent_color, inverted)
	if _exec_accent != accent_color:
		_exec_accent = accent_color
		if _exec_style_index == 0 and _exec_profile.gradient and _exec_profile.gradient.get_point_count() >= 2:
			_exec_profile.gradient.set_color(1, accent_color)
	_exec_profile.intensity = 0.0 if _exec_style_index == 5 else clamped
	_exec_profile.invert_color = inverted
	_apply_effective_onebit()


func select_tonemapper_preset(index: int) -> String:
	if _tonemapper_presets.is_empty():
		_build_presets()
	if _tonemapper_presets.is_empty():
		return ""
	_tonemapper_index = clampi(index, 0, _tonemapper_presets.size() - 1)
	if not _updating_preset:
		_updating_preset = true
		tonemapper_preset = _tonemapper_index
		_updating_preset = false
	tonemapper_profile = null
	apply_profiles()
	presets_changed.emit()
	return _tonemapper_presets[_tonemapper_index].preset_name


func select_propixelizer_preset(index: int) -> String:
	if _propixelizer_presets.is_empty():
		_build_presets()
	if _propixelizer_presets.is_empty():
		return ""
	_propixelizer_index = clampi(index, 0, _propixelizer_presets.size() - 1)
	if not _updating_preset:
		_updating_preset = true
		propixelizer_preset = _propixelizer_index
		_updating_preset = false
	propixelizer_profile = null
	apply_profiles()
	presets_changed.emit()
	return _propixelizer_presets[_propixelizer_index].preset_name


func select_onebit_preset(index: int) -> String:
	if _onebit_presets.is_empty():
		_build_presets()
	if _onebit_presets.is_empty():
		return ""
	_onebit_index = clampi(index, 0, _onebit_presets.size() - 1)
	if not _updating_preset:
		_updating_preset = true
		onebit_preset = _onebit_index
		_updating_preset = false
	onebit_profile = null
	apply_profiles()
	presets_changed.emit()
	return _onebit_presets[_onebit_index].preset_name


func select_execution_onebit_style(index: int) -> String:
	var names := ArtisticOneBitProfile.get_execution_style_names()
	_exec_style_index = clampi(index, 0, names.size() - 1)
	if not _updating_preset:
		_updating_preset = true
		execution_onebit_style = _exec_style_index
		_updating_preset = false
	var w := _exec_onebit_weight if _exec_onebit_weight > 0.001 else 1.0
	_exec_profile = ArtisticOneBitProfile.create_execution_style(_exec_style_index, w, _exec_accent, _exec_inverted)
	_apply_effective_onebit()
	presets_changed.emit()
	return names[_exec_style_index]


func cycle_tonemapper_preset() -> String:
	if _tonemapper_presets.is_empty():
		_build_presets()
	return select_tonemapper_preset((_tonemapper_index + 1) % _tonemapper_presets.size())


func cycle_propixelizer_preset() -> String:
	if _propixelizer_presets.is_empty():
		_build_presets()
	return select_propixelizer_preset((_propixelizer_index + 1) % _propixelizer_presets.size())


func cycle_onebit_preset() -> String:
	if _onebit_presets.is_empty():
		_build_presets()
	return select_onebit_preset((_onebit_index + 1) % _onebit_presets.size())


func get_tonemapper_preset_names() -> PackedStringArray:
	if _tonemapper_presets.is_empty():
		_build_presets()
	var out: PackedStringArray = []
	for p in _tonemapper_presets:
		out.append(p.preset_name)
	return out


func get_propixelizer_preset_names() -> PackedStringArray:
	if _propixelizer_presets.is_empty():
		_build_presets()
	var out: PackedStringArray = []
	for p in _propixelizer_presets:
		out.append(p.preset_name)
	return out


func get_onebit_preset_names() -> PackedStringArray:
	if _onebit_presets.is_empty():
		_build_presets()
	var out: PackedStringArray = []
	for p in _onebit_presets:
		out.append(p.preset_name)
	return out


func get_execution_style_names() -> PackedStringArray:
	return ArtisticOneBitProfile.get_execution_style_names()


func get_tonemapper_index() -> int:
	return _tonemapper_index


func get_propixelizer_index() -> int:
	return _propixelizer_index


func get_onebit_index() -> int:
	return _onebit_index


func get_execution_style_index() -> int:
	return _exec_style_index


func get_active_pixel_scale() -> int:
	var px_prof := _get_active_propixelizer_profile()
	if px_prof and px_prof.intensity > 0.001:
		return maxi(px_prof.pixel_scale, 1)
	return 1


func get_status_summary() -> String:
	var tm_prof := _get_active_tonemapper_profile()
	var px_prof := _get_active_propixelizer_profile()
	var ob_prof := _get_active_onebit_profile()
	var tm_name := tm_prof.preset_name if tm_prof else "None"
	var px_name := px_prof.preset_name if px_prof else "None"
	var ob_name := ob_prof.preset_name if ob_prof else "None"
	return "TM: %s | PX: %s | 1Bit: %s" % [tm_name, px_name, ob_name]
